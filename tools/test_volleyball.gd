extends "res://tools/test_npc.gd"

const F=preload("res://combat/fighter.gd")
const C=preload("res://campus_rules.gd")
const DT:=1.0/60
var room
var g
var spike
var boss:F
var victim:F
var helper:F
var origin:=Vector2(1024,0)

func frames(n:int):
	for j in n:await physics_frame

func tick(n:int):
	for j in n:g.tick(DT)

func prepare(point:=Vector2(244,280),offset:=Vector2(25,0)):
	spike.reset()
	spike.boss=boss
	g.phase=g.Phase.PLAY
	g.focus=victim.body
	g.pending=0
	g.guard=false
	for i in g.fighters.size():
		var f=g.fighters[i]
		f.body.position=origin+Vector2(52+38*i,550)
		f.vitals.health=f.vitals.max_health
		f.vitals.stamina=f.vitals.max_stamina
		f.vitals.downed=false
		f.vitals.invulnerable=false
		f.vitals.rage=0
		f.vitals.changed.emit()
		f.body.collision_layer=2
		f.body.collision_mask=3
		f.enter(F.State.HIT,60)
		f.cooldown=0
		f.knock=Vector2.ZERO
		f.connected=false
	victim.body.position=origin+point
	victim.enter(F.State.FREE)
	boss.body.position=victim.body.position+offset
	boss.enter(F.State.FREE)
	boss.vitals.rage=100

func hit_captain():
	helper.body.position=boss.body.position+Vector2(18,0)
	helper.face(Vector2.LEFT)
	helper.strike=helper.rules.punch
	helper.enter(F.State.ACTIVE,0.068)
	tick(1)
	helper.enter(F.State.HIT,60)

func run():
	room=load("res://campus.tscn").instantiate()
	room.save_path=""
	root.add_child(room)
	current_scene=room
	g=room.game
	g.reward_path="user://volley-test.cfg"
	await physics_frame
	room.swap_map("校园广场")
	room.player.position=origin+Vector2(300,264)
	await hold(KEY_E)
	await frames(25)
	check(room.area=="室内排球场" and g.volley and g.club.size()==6,"enter arena")
	var captain=g.club[0].body
	check(g.club[0].v.character_id==C.VOLLEY_ID and g.club[0].v.health==500,"boss stats")
	for i in range(1,6):
		var v=g.club[i].v
		check(v.health==100 and v.stamina==100 and v.style.speed==1 and v.style.punch_power==1 and v.style.kick_power==1 and v.style.block_cost==1,"baseline players")
	await frames(135)
	check(room.player.vitals.full(),"peace")
	room.player.position=captain.position+Vector2(0,26)
	await hold(KEY_E)
	await hold(KEY_ENTER)
	check(g.phase==g.Phase.TALK and g.fighters.is_empty(),"require team")
	await hold(KEY_E)
	room.swap_map("校园广场")
	room.swap_map("301宿舍")
	for actor in room.conversation.residents:room.toggle_member(actor)
	room.swap_map("校园广场")
	room.swap_map("足球场")
	check(g.club.size()==11 and g.club[0].v.character_id==C.CAPTAIN_ID and not g.volley,"independent soccer")
	room.swap_map("校园广场")
	room.swap_map("室内排球场")
	check(g.club[0].body==captain and not g.rosters["足球场"].club[0].body.visible,"cached separate teams")
	await frames(15)
	await capture("volley-team")
	room.player.position=captain.position+Vector2(0,24)
	await hold(KEY_E)
	await capture("volley-talk")
	await hold(KEY_ENTER)
	check(g.phase==g.Phase.READY and g.fighters.size()==12,"lineup")
	await frames(184)
	check(g.phase==g.Phase.PLAY,"fight")
	key(KEY_SHIFT,true)
	await hold(KEY_A,7)
	key(KEY_SHIFT,false)
	check(not g.running,"no indoor sprint")
	room.set_physics_process(false)
	spike=g.pin
	boss=spike.boss
	victim=g.hero
	helper=g.fighters[1]
	check(boss.stamina==150 and boss.style.speed==1.1 and boss.tempo()==1.15 and is_equal_approx(boss.style.block_cost,1/1.1),"captain speed and guard")
	check(is_equal_approx(boss.base_damage(boss.rules.punch),18.2) and is_equal_approx(boss.base_damage(boss.rules.kick),25.3),"attack stats")
	prepare()
	boss.vitals.rage=99
	check(not spike.begin(g.fighters),"no early cast")
	boss.vitals.rage=100
	check(boss.sprite.material!=null,"red outline")
	victim.vitals.invulnerable=true
	check(not spike.begin(g.fighters),"invulnerable")
	victim.vitals.invulnerable=false
	victim.vitals.downed=true
	check(not spike.begin(g.fighters),"downed")
	victim.vitals.downed=false
	victim.body.position.x-=80
	g.fighters[7].body.position=boss.body.position+Vector2(12,0)
	check(not spike.begin(g.fighters),"no remote or friendly")
	prepare(Vector2(270,409),Vector2(0,27))
	check(not spike.begin(g.fighters),"net blocks grab")
	prepare()
	helper.body.position=boss.body.position+Vector2(0,15)
	check(spike.begin(g.fighters) and spike.target==helper,"nearest eligible")
	helper.body.position.y-=90
	tick(1)
	check(spike.stage==spike.Stage.FREE and not spike.target,"out of range cancels")
	prepare()
	tick(12)
	hit_captain()
	check(boss.health<500 and spike.stage==spike.Stage.FREE and not spike.target and victim.ready_to_move() and boss.vitals.rage==0,"windup interrupted")
	tick(19)
	check(not spike.locked(boss) and boss.state in [F.State.FREE,F.State.WINDUP,F.State.ACTIVE,F.State.RECOVERY],"interrupted boss recovers")
	prepare()
	var hp=victim.health
	tick(23)
	check(spike.stage==spike.Stage.WINDUP and not spike.locked(victim),"0.4 s windup")
	tick(1)
	check(spike.stage==spike.Stage.AIR and spike.locked(victim),"caught")
	tick(32)
	await process_frame
	await capture("volley-air")
	check(victim.health==hp and victim.sprite.offset.y < -50,"no early damage")
	tick(8)
	check(spike.stage==spike.Stage.FLIGHT and hp-victim.health==20 and boss.vitals.rage==0,"single spike damage")
	tick(4)
	await process_frame
	await capture("volley-flight")
	check(spike.shake>0 and not spike.trail.is_empty(),"effects")
	for i in 35:
		if spike.stage!=spike.Stage.FLIGHT:break
		tick(1)
	check(spike.stage==spike.Stage.RECOVER and victim.state==F.State.HIT and spike.dust>0,"land")
	check(absf(victim.body.position.y-origin.y-92)<1,"nearest top boundary")
	check(victim.body.collision_layer==2 and victim.body.collision_mask==3 and not victim.vitals.invulnerable,"restore collision")
	tick(47)
	check(spike.locked(victim),"0.8 s stun")
	tick(1)
	check(not spike.locked(victim) and victim.ready_to_move() and victim.health==hp-20,"return without extra damage")
	tick(10)
	check(not spike.locked(boss) and boss.ready_to_move(),"boss recovered")
	for pair in [[Vector2(34,350),Vector2(23,0)],[Vector2(502,480),Vector2(-24,0)],[Vector2(280,753),Vector2(0,-22)],[Vector2(255,414),Vector2(24,0)]]:
		prepare(pair[0],pair[1])
		tick(84)
		var feet:Vector2=victim.body.position-origin
		check(room.outdoor.playable.has_point(feet-Vector2(0,1)) and not victim.body.test_move(victim.body.global_transform,Vector2.ZERO,null,0.001,true),"safe landing "+str(feet))
		check(victim.health==hp-20 and not victim.vitals.downed,"edge single damage")
		if pair[0].y==414:check(feet.y<=416,"no crossing the net")
	for amount in [20.5,20.0,5.0]:
		prepare()
		victim.vitals.health=amount
		tick(65)
		check(victim.health==maxf(amount-20,0) and victim.vitals.downed==(amount<=20),"threshold "+str(amount))
		if amount<=20:check(g.left==5 and victim.state==F.State.DOWN and not spike.target,"elimination")
	prepare()
	tick(37)
	boss.vitals.damage(999,0)
	tick(1)
	check(victim.ready_to_move() and not victim.vitals.invulnerable and not spike.target,"boss KO unlock")
	prepare()
	tick(69)
	g.cleanup()
	check(not victim.vitals.invulnerable and not victim.vitals.in_combat and not spike.target,"reset during flight")
	for v in room.vitals.values():
		v.health=v.max_health
		v.stamina=v.max_stamina
		v.rage=0
	g.visit(true)
	g.start()
	room.set_physics_process(true)
	await frames(185)
	for j in 5400:
		if g.phase!=g.Phase.PLAY:break
		await physics_frame
	print("VOLLEY round ",g.elapsed," remaining ",g.left," : ",g.right)
	check(g.phase!=g.Phase.PLAY,"natural round resolves")
	if g.phase==g.Phase.CELEBRATE:await frames(305)
	check(g.phase==g.Phase.RESULT and g.fighters.is_empty(),"explore")
	await hold(KEY_ENTER)
	await frames(24)
	check(room.area=="校园广场" and room.target()=="室内排球场","return to gym gate")
	print("VOLLEY: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
