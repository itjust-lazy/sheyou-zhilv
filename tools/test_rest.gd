extends "res://tools/test_npc.gd"

const Fighter := preload("res://combat/fighter.gd")
const Vitals := preload("res://combat/vitals.gd")
var room
var p
var actor
var a: Vitals
var b: Vitals
var ui
var timed := false

func verify_immune(data: Vitals):
	var incoming := CharacterBody2D.new()
	var receiver := CharacterBody2D.new()
	root.add_child(incoming)
	root.add_child(receiver)
	var source_data := Vitals.new(&"test",null,100,incoming)
	incoming.add_child(source_data)
	source_data.set_combat(true)
	var source := Fighter.new(incoming,room.duel.rules,true,source_data)
	var target := Fighter.new(receiver,room.duel.rules,false,data)
	source.strike = room.duel.rules.kick
	source.enter(Fighter.State.ACTIVE,0.1)
	receiver.position = Vector2(0,12)
	check(not source.in_range(target),"invulnerable not targetable")
	var original := Vector2(data.health,data.stamina)
	target.take_hit(source)
	check(not data.damage(40,30) and original==Vector2(data.health,data.stamina),"damage ignored")
	check(target.knock==Vector2.ZERO and target.state==Fighter.State.FREE,"no knock or stagger")
	check(not target.attack(room.duel.rules.punch),"no attack from chair")
	incoming.queue_free()
	receiver.queue_free()

func run():
	room = load("res://room.tscn").instantiate()
	root.add_child(room)
	p = room.player
	ui = room.conversation
	actor = ui.residents[0]
	a = p.vitals
	b = actor.vitals
	timed = OS.get_cmdline_user_args().has("timed")
	await physics_frame
	check(a.chair==room.chairs.R2 and b.chair==room.chairs.R1,"independent seats")
	check(not a.resting and not b.resting,"full NPC seated and available")
	b.damage(5,5)
	check(b.start_rest(room.chairs.R1,actor),"resting ally")
	verify_immune(b)
	p.position = Vector2(197,169)
	await hold(KEY_E)
	check(ui.speaker==actor and not a.resting,"R1 talks only")
	await hold(KEY_E)
	check(not p.sit_down(room.chairs.R1),"Lazy cannot use R1")
	b.stop_rest()
	check(not b.start_rest(room.chairs.R2,actor),"resident cannot use R2")
	check(b.start_rest(room.chairs.R1,actor),"resident owns R1")
	p.position = room.seat_exit(&"boss")
	await hold(KEY_E)
	check(not a.resting and ui.speaker and ui.speaker.profile.character_id==&"boss","Lazy talks at L2 instead of resting")
	await hold(KEY_ESCAPE)
	a.damage(200,80)
	p.position = Vector2(190,199)
	await physics_frame
	await physics_frame
	check(ui.seat_near and not ui.nearby,"R2 prompt alone")
	await capture("rest-prompt")
	await hold(KEY_E)
	check(a.resting and not ui.speaker and p.seated.visible and p.position==Vector2(214,206),"seated and aligned")
	verify_immune(a)
	var fixed: Vector2 = p.position
	for code in [KEY_J,KEY_K,KEY_L,KEY_Q,KEY_D]:
		await hold(code)
	check(p.position==fixed and room.duel.phase==0 and not room.duel.held and not room.duel.buffered,"no moves on chair")
	key(KEY_E,true,true)
	await physics_frame
	key(KEY_E,false)
	check(a.resting,"key repeat ignored")
	await hold(KEY_E)
	check(not a.resting and p.is_physics_processing() and p.position==room.seat_exit(&"lazy"),"stood up outside R2")
	var idle := Vector2(a.health,a.stamina)
	await hold(KEY_A,5)
	await hold(KEY_D,5)
	check(idle==Vector2(a.health,a.stamina),"standing pauses both")
	check(a.damage(0,1),"standing vulnerable immediately")
	var before := a.health
	var stamp := Time.get_ticks_usec()
	for i in 12:
		key(KEY_E,true)
		key(KEY_E,false)
		key(KEY_E,true)
		key(KEY_E,false)
	var bound := (Time.get_ticks_usec()-stamp)*100.0/30000000.0
	check(not a.resting and a.health-before<=bound+0.0001,"rapid toggles no free tick")
	var partial := a.health
	await hold(KEY_E)
	check(a.resting and a.health>=partial and a.health<partial+1,"resume previous value")
	await hold(KEY_E)
	p.position = Vector2(188,169)
	b.current_team = Vitals.Team.LEFT
	room.vitals.su.current_team = Vitals.Team.NEUTRAL
	room.vitals.waic.current_team = Vitals.Team.NEUTRAL
	room.vitals.pc.current_team = Vitals.Team.NEUTRAL
	room.vitals.boss.current_team = Vitals.Team.NEUTRAL
	a.damage(200,0)
	await hold(KEY_Q)
	check(not ui.busy and room.duel.phase==0,"zero hp blocks Q")
	a.health = 60
	b.stop_rest()
	b.damage(200,0)
	await hold(KEY_Q)
	check(not ui.busy and room.duel.phase==0,"zero hp rival cannot fight")
	b.health = 70
	b.start_rest(room.chairs.R1,actor)
	await hold(KEY_Q)
	check(not ui.busy and b.resting,"taunt cannot interrupt rest")
	b.stop_rest()
	await hold(KEY_Q)
	check(ui.busy and a.in_combat and b.in_combat and not b.resting,"taunt after rest")
	for i in 170:
		await physics_frame
	check(room.duel.phase==room.duel.Phase.FIGHT,"active fight")
	p.position = Vector2(190,199)
	room.duel.hero.enter(Fighter.State.HIT,0.25)
	await hold(KEY_E)
	check(room.duel.hero.state==Fighter.State.HIT and not a.resting and not p.seated.visible,"cannot cancel hitstun with E")
	check(not p.sit_down(a.chair) and not b.start_rest(b.chair,actor),"combat lock")
	check(a.health==60 and b.health<71,"combat does not heal")
	if timed:
		room.queue_free()
		await process_frame
		await measure_recovery()
	print("REST: ",cases," checks, ",failures," failures")
	quit(failures)

func measure_recovery():
	room = load("res://room.tscn").instantiate()
	root.add_child(room)
	await physics_frame
	p = room.player
	a = p.vitals
	b = room.vitals.huoshan
	b.stop_rest()
	b.damage(60,100)
	a.damage(200,80)
	var wc = room.vitals.waic
	wc.damage(200,100)
	p.position = Vector2(189,199)
	var t0 := Time.get_ticks_usec()
	b.start_rest(b.chair,room.conversation.residents[0])
	check(wc.start_rest(wc.chair,room.conversation.residents[2]),"WaiC recovers at L1")
	key(KEY_E,true)
	key(KEY_E,false)
	check(a.resting and b.resting,"both seated")
	for seconds in [3,9,15,24,30,31]:
		while Time.get_ticks_usec()-t0 < seconds*1000000:
			await process_frame
		await process_frame
		var t := (Time.get_ticks_usec()-t0)/1000000.0
		var gain := t/30.0
		print("real seconds ",snappedf(t,0.001)," | Lazy ",a.health," ",a.stamina," | Huoshan ",b.health," ",b.stamina)
		check(absf(a.health-minf(105,105*gain))<0.3 and absf(a.stamina-minf(110,30+110*gain))<0.3,"linear Lazy")
		check(absf(b.health-minf(120,60+120*gain))<0.3 and absf(b.stamina-minf(100,100*gain))<0.3,"linear Huoshan")
		check(absf(wc.health-minf(150,150*gain))<0.3 and absf(wc.stamina-minf(50,50*gain))<0.3,"linear WaiC")
		if seconds==9:
			await capture("resting")
		if seconds==15: check(b.health==120,"60 to 120")
		if seconds==24: check(a.stamina==110,"30 to 110")
		if seconds>=30: check(a.full() and b.full(),"capped at full")
	check(wc.full() and not wc.resting and wc.available(),"WaiC can rejoin after recovery")
	await hold(KEY_E)
	check(not a.resting and p.is_physics_processing(),"full health can leave chair")
