extends "res://tools/test_npc.gd"

const Sfx=preload("res://combat/sfx.gd")
const F=preload("res://combat/fighter.gd")
var mixer
var cues:=[]
var expected={
	"lazy":["charge","boot"],
	"huoshan":["packet","crunch","flex"],
	"waic":["lid","bite0","bite1","bite2","heal"],
	"su":["rush","racket"],
	"pc":["bounce","bounce","bounce","leap","dunk"],
	"boss":["draw0","draw1"]
}

func advance(f,n):
	for i in n:
		f.tick(1.0/60)
		await physics_frame

func run():
	Sfx.volume=80
	mixer=Sfx.new()
	mixer.name="CombatAudio"
	root.add_child(mixer)
	mixer.played.connect(func(k,_i):
		if k.begins_with("skill_"):cues.append(k.trim_prefix("skill_")))
	for id in expected:
		var room=preload("res://debug_room.gd").new()
		room.choose_player(id)
		root.add_child(room)
		current_scene=room
		var d=room.duel
		d.set_physics_process(false)
		var f=d.hero
		var target=d.bots[0]
		cues.clear()
		f.vitals.rage=100
		f.vitals.rage=120
		check(cues==["ready"],"ready once")
		cues.clear()
		check(f.tech.begin(f),"cast")
		await advance(f,80)
		check(cues==expected[id],id+" sequence on whiff "+str(cues))
		if id=="boss":
			for hand in 2:
				check(f.attack(f.rules.punch),"sweep")
				await advance(f,6)
				check(cues.back()=="slice"+str(hand),"hand")
				target.take_hit(f)
				check(cues.back()=="slap","slap")
				await advance(f,20)
			await advance(f,240)
			check(cues.back()=="sheathe","expiry")
		elif id in ["lazy","su","huoshan"]:
			if id=="huoshan":f.strike=f.rules.punch
			target.take_hit(f)
			check(cues.back()=={"lazy":"goal","su":"shuttle","huoshan":"power"}[id],"contact sound")
		f.enter(F.State.FREE)
		f.tech.stop_buff(f)
		f.vitals.rage=100
		f.tech.begin(f)
		f.enter(F.State.HIT,0.1)
		cues.clear()
		await advance(f,30)
		check(cues.is_empty(),"interrupted "+id)
		room.queue_free()
		await process_frame
		check(mixer.busy_until.is_empty(),"scene cleanup")
	await campus_skills()
	if not mixer.silent:
		await create_timer(0.5).timeout
		var capture:=AudioEffectCapture.new()
		capture.buffer_length=0.6
		AudioServer.add_bus_effect(0,capture)
		await create_timer(0.25).timeout
		check(mixer.skills.size()==32,"full sound bank")
		for key in mixer.skills:
			capture.clear_buffer()
			mixer.trigger(key)
			await create_timer(mixer.skills[key].get_length()+0.12).timeout
			var peak:=0.0
			for sample in capture.get_buffer(capture.get_frames_available()):
				peak=maxf(peak,absf(sample.x))
			check(peak>0.001 and peak<1,key+" output")
		AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	print("SKILL AUDIO: ",cases," checks, ",failures," failures")
	quit(failures)

class Court extends Node2D:
	var playable:=Rect2(0,0,300,320)

func pawn(court,id,side,x):
	var body=preload("res://campus_party.gd").pawn(10)
	court.add_child(body)
	body.position=Vector2(x,150)
	var v=preload("res://campus_vitals.gd").new(id,null,100,body)
	court.add_child(v)
	v.battle_side=side
	v.set_combat(true)
	v.health=500
	return F.new(body,preload("res://combat/duel.tres"),true,v)

func campus_skills():
	var court=Court.new()
	root.add_child(court)
	current_scene=court
	var captain=pawn(court,&"football_wu_qixuan",1,120)
	var victim=pawn(court,&"waic",2,140)
	var pin=preload("res://wu_pin.gd").new()
	pin.boss=captain
	cues.clear()
	captain.vitals.rage=100
	check(pin.begin([victim]),"pin start")
	pin.advance(0.5)
	check(cues==["ready","pin"],"pin grab")
	for i in 5:
		for j in 17:await physics_frame
		pin.advance(1)
		check(cues.count("pound")==i+1,"one sound per damage tick")
	pin.advance(1)
	captain.vitals.rage=100
	pin.begin([victim])
	pin.advance(0.5)
	captain.vitals.damage(1,0)
	cues.clear()
	pin.advance(1)
	pin.advance(3)
	check(cues.is_empty(),"pin interrupted on hit frame")
	captain.body.queue_free()
	await process_frame
	var boss=pawn(court,&"volleyball_goubage",1,120)
	var spike=preload("res://volley_spike.gd").new(court)
	for lethal in [false,true]:
		for j in 24:await physics_frame
		spike.reset()
		spike.boss=boss
		victim.body.position=Vector2(140,150)
		victim.vitals.health=20 if lethal else 21
		cues.clear()
		boss.vitals.rage=100
		check(spike.begin([victim]),"spike start")
		spike.advance(0.41)
		check(cues==["ready","grab","rise"],"volley grab and rise")
		for j in 32:await physics_frame
		spike.advance(0.67)
		if not lethal:spike.advance(0.3)
		check(cues.slice(3)==["spike","finish" if lethal else "wall"],"landing "+str(cues))
	court.queue_free()
	await process_frame
