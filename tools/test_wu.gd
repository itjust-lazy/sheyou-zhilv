extends "res://tools/test_npc.gd"
const F=preload("res://combat/fighter.gd")
const C=preload("res://campus_rules.gd")
var room
var g
var pin
var wu:F
var victim:F
var helper:F
var center:=Vector2(1664,440)
const DT:=1.0/60.0

func tick(n:int):
	for j in n:g.tick(DT)

func prepare():
	pin.reset()
	pin.boss=wu
	g.phase=g.Phase.PLAY
	g.focus=victim.body
	for i in g.fighters.size():
		var f=g.fighters[i]
		f.vitals.health=f.vitals.max_health
		f.vitals.stamina=f.vitals.max_stamina
		f.vitals.invulnerable=false
		f.vitals.downed=false
		f.vitals.rage=0
		f.body.collision_layer=2
		f.body.position=center+Vector2(-360+42*i,180)
		f.enter(F.State.HIT,60)
		f.knock=Vector2.ZERO
		f.cooldown=0
	wu.body.position=center+Vector2(26,0)
	wu.enter(F.State.FREE)
	wu.vitals.rage=100
	victim.body.position=center
	victim.enter(F.State.FREE)

func punch():
	helper.body.position=wu.body.position+Vector2(18,0)
	helper.face(Vector2.LEFT)
	helper.strike=helper.rules.punch
	helper.connected=false
	helper.enter(F.State.ACTIVE,0.06)
	tick(1)
	helper.enter(F.State.HIT,60)

func run():
	room=load("res://campus.tscn").instantiate()
	room.save_path=""
	room.choose_player(&"waic")
	root.add_child(room)
	current_scene=room
	await physics_frame
	for a in room.conversation.residents:room.toggle_member(a)
	room.swap_map("校园广场")
	room.swap_map("足球场")
	await physics_frame
	g=room.game
	g.reward_path="user://wu-test.cfg"
	room.player.position=g.club[0].body.position+Vector2(0,24)
	await hold(KEY_E)
	await capture("wu-talk")
	await hold(KEY_ENTER)
	room.set_physics_process(false)
	pin=g.pin
	wu=pin.boss
	victim=g.hero
	helper=g.fighters[1]
	await physics_frame
	check(g.fighters.size()==17 and wu.vitals.character_id==C.CAPTAIN_ID,"6v11 id")
	check(wu.health==500 and wu.stamina==150 and wu.tech.kind!="socks","independent boss")
	check(wu.style.speed==1.1 and wu.tempo()==1.1 and is_equal_approx(wu.style.block_cost,1/1.15),"speed and guard")
	check(is_equal_approx(wu.base_damage(wu.rules.punch),16.8) and is_equal_approx(wu.base_damage(wu.rules.kick),32.2) and is_equal_approx(wu.reach(wu.rules.kick),38.4),"attack ratios")
	for i in range(7,17):check(g.fighters[i].health==70,"member hp")
	prepare()
	wu.vitals.rage=99
	check(not pin.begin(g.fighters),"rage required")
	tick(1)
	check(wu.strike==wu.rules.kick and wu.state==F.State.WINDUP,"prioritize kick")
	prepare()
	check(wu.sprite.material!=null,"charged outline")
	victim.vitals.invulnerable=true
	check(not pin.begin(g.fighters),"ignore invulnerable")
	victim.vitals.invulnerable=false
	victim.vitals.downed=true
	check(not pin.begin(g.fighters),"ignore down")
	victim.vitals.downed=false
	victim.body.position=center-Vector2(80,0)
	g.fighters[7].body.position=center+Vector2(18,0)
	check(not pin.begin(g.fighters) and wu.vitals.rage==100,"no ally or remote grab")
	wu.body.position=room.ORIGIN+Vector2(105,382)
	victim.body.position=room.ORIGIN+Vector2(129,401)
	check(not pin.begin(g.fighters),"goal blocks grab")
	prepare()
	helper.body.position=center+Vector2(26,18)
	check(pin.begin(g.fighters) and pin.target==helper,"nearest only")
	helper.body.position+=Vector2(200,0)
	tick(1)
	check(pin.stage==pin.Stage.RECOVER and helper.health==helper.vitals.max_health,"escaped charge")
	prepare()
	tick(29)
	check(pin.stage==pin.Stage.WINDUP,"0.5 second windup")
	tick(1)
	check(pin.stage==pin.Stage.HOLD and pin.target==victim,"pin started")
	var source=wu.body.position
	var pos=victim.body.position
	key(KEY_A,true)
	key(KEY_J,true)
	key(KEY_L,true)
	tick(59)
	check(victim.health==150 and victim.body.position==pos and wu.body.position==source,"no movement or early hit")
	check(victim.state==F.State.HIT and g.pending==0,"no guard or attack")
	key(KEY_A,false)
	key(KEY_J,false)
	key(KEY_L,false)
	tick(1)
	for i in 5:
		if i>0:tick(60)
		check(is_equal_approx(victim.health,150.0-[10,25,47.5,81.25,131.875][i]),"fractional tick %d"%i)
		if i==1:
			await process_frame
			await capture("wu-pin")
	check(pin.stage==pin.Stage.RECOVER and wu.vitals.rage==0 and victim.ready_to_move(),"release")
	tick(59)
	check(pin.locked(wu),"recovery lasts")
	tick(1)
	check(not pin.locked(wu) and wu.ready_to_move(),"one second recovery")
	prepare()
	tick(30+2*60+10)
	punch()
	check(wu.health<500 and pin.stage==pin.Stage.RECOVER and victim.ready_to_move(),"teammate interrupts")
	tick(55)
	check(victim.health==125 and wu.vitals.rage==0,"no deferred ticks")
	prepare()
	tick(10)
	punch()
	check(pin.stage==pin.Stage.RECOVER and victim.health==150,"interrupt windup")
	prepare()
	victim.vitals.health=21
	tick(151)
	check(victim.vitals.downed and victim.health==0 and pin.target==null and g.left==5,"early KO")
	prepare()
	tick(45)
	wu.vitals.damage(999,0)
	tick(1)
	check(wu.vitals.downed and not pin.locked(victim) and victim.ready_to_move(),"captain KO")
	prepare()
	tick(56)
	g.finish()
	check(pin.stage==pin.Stage.FREE and pin.target==null and victim.ready_to_move(),"match end clears control")
	g.cleanup()
	check(not victim.vitals.in_combat and not pin.boss,"cleanup")
	print("WU: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
