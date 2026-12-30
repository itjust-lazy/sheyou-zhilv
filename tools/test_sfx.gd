extends "res://tools/test_npc.gd"

const Sfx=preload("res://combat/sfx.gd")
const F=preload("res://combat/fighter.gd")
var events:=[]
var mixer

func clear():
	for v in mixer.voices:v.stop()
	mixer.busy_until.clear()
	events.clear()

func run():
	var room=preload("res://debug_room.gd").new()
	root.add_child(room)
	current_scene=room
	await physics_frame
	var d=room.duel
	d.set_physics_process(false)
	var h=d.hero
	var target=d.bots[0]
	Sfx.volume=80
	mixer=Sfx.new()
	mixer.name="CombatAudio"
	root.add_child(mixer)
	mixer.played.connect(func(kind,i):events.append([kind,i]))
	for bank in mixer.bank.values():
		check(bank.size()==3,"variants")
		for stream in bank:
			check(stream.get_length()>0.08 and stream.get_length()<0.26 and stream.data.decode_s16(800)!=0,"PCM")
	for move in [d.rules.punch,d.rules.kick]:
		var kind="punch" if move==d.rules.punch else "kick"
		for mode in ["miss","hit","guard"]:
			clear()
			h.enter(F.State.FREE)
			target.enter(F.State.GUARD if mode=="guard" else F.State.FREE)
			target.body.position=h.body.position-Vector2(0,80 if mode=="miss" else 16)
			target.face(Vector2.DOWN)
			h.face(Vector2.UP)
			check(h.attack(move) and events.is_empty(),"no sound while guarding or winding up")
			h.tick(h.remaining+0.001)
			check(events.size()==1 and events[0][0]==kind+"_air","swing")
			if h.in_range(target):d.impact(h,target)
			if mode=="miss":check(events.size()==1,"whiff")
			else:check(events.size()==2 and events[1][0]==("block" if mode=="guard" else kind),"contact "+mode)
	clear()
	target.enter(F.State.DOWN,1)
	target.enter(F.State.DOWN,1)
	check(events.size()==1 and events[0][0]=="fall","fall once")
	clear()
	for i in 20:mixer.trigger("kick")
	check(events.size()==5,"polyphony")
	for i in range(1,events.size()):check(events[i]!=events[i-1],"no repeats")
	Sfx.volume=0
	mixer.trigger("block")
	check(events.size()==5 and mixer.voices.all(func(v):return not v.playing),"mute")
	if not mixer.silent:
		var capture:=AudioEffectCapture.new()
		capture.buffer_length=0.5
		AudioServer.add_bus_effect(0,capture)
		await create_timer(0.35).timeout
		Sfx.volume=80
		for kind in mixer.bank:
			capture.clear_buffer()
			mixer.trigger(kind)
			await create_timer(0.25).timeout
			var peak:=0.0
			for sample in capture.get_buffer(capture.get_frames_available()):
				peak=maxf(peak,absf(sample.x))
			print(kind," peak ",peak)
			check(peak>0.001 and peak<1,"audio mix "+kind)
			await create_timer(0.26).timeout
		AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	print("SFX: ",cases," checks, ",failures," failures")
	quit(failures)
