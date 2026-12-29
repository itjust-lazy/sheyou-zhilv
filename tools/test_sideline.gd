extends "res://tools/test_npc.gd"

const F=preload("res://combat/fighter.gd")
var room
var g
var origin:=Vector2(1024,0)
const DT:=1.0/60

func tick(count:int):
	for i in count:
		# Keep the dummy opponents alive for long clock tests.
		for f in g.fighters:
			if f.team==2 and f.health>0:
				f.enter(F.State.HIT,1)
				f.vitals.health=f.vitals.max_health
		g.tick(DT)

func begin_round():
	for v in room.vitals.values():
		v.health=v.max_health
		v.stamina=v.max_stamina
		v.rage=0
	g.visit(true)
	g.start()
	g.phase=g.Phase.PLAY
	for f in g.fighters:
		if f.team==2 or f!=g.fighters[1]:f.enter(F.State.HIT,300)

func down(f):
	f.vitals.damage(999,0)

func wait_at_pad(f):
	for j in 500:
		if f.vitals.resting:break
		tick(1)
	check(f.vitals.resting and f.health==0,"arrives at zero")
	check(f.body.position.distance_to(g.sideline.recovering[f].goal)<0.1,"reaches assigned point")

func test_area(title:String):
	room.swap_map("校园广场")
	room.swap_map(title)
	await physics_frame
	begin_round()
	var squad=g.fighters.slice(1,6)
	var enemy=g.fighters[7]
	var boss=g.pin.boss
	var first=squad[0]
	var start:Vector2=origin+(Vector2(156,378) if g.volley else Vector2(178,421))
	first.body.position=start
	first.vitals.stamina=11
	var actor=first.body
	for cycle in 2:
		down(first)
		tick(1)
		check(g.left==5 and first.vitals.downed and first.vitals.invulnerable,"out of fight")
		check(not first.vitals.can_act() and not first.attack(first.rules.punch),"cannot attack")
		check(first.body.collision_layer==0 and first.body.collision_mask==1,"non blocking")
		check(not first.vitals.damage(5,5) and first.stamina==11,"protected while retreating")
		wait_at_pad(first)
		tick(450)
		check(is_equal_approx(first.health,25.0),"7.5 seconds exactly 25")
		check(first.stamina==11 and first.vitals.invulnerable and first.vitals.resting,"protected rest only HP")
		check(not first.take_hit(boss) and not first.vitals.damage(9,1) and first.health>24.99,"no damage while resting")
		check(not g.attackable(boss,first) and not g.pin.legal(first) and g.nearest(boss)!=first,"AI and grab ignore")
		check(not first.attack(first.rules.kick),"no attacks while resting")
		if cycle==0:
			g.focus=actor
			await process_frame
			await process_frame
			await capture("rest-"+("volley" if g.volley else "soccer"))
		tick(449)
		check(first.health<50 and first.vitals.resting,"still resting at tick 899")
		tick(1)
		check(first.health==50 and not first.vitals.downed and not first.vitals.resting and not first.vitals.invulnerable,"50 fixed hp at 15 seconds")
		check(first.vitals.can_act() and first.body==actor and first.body.collision_layer==2 and first.body.collision_mask==3 and g.left==6,"same fighter returns")
		check(g.attackable(boss,first) and not g.sideline.recovering.has(first),"targetable after returning")
		var before:Vector2=actor.position
		tick(5)
		check(actor.position.distance_to(before)>1,"walk back automatically")
	# Simultaneous retreats beside a goal or the net.
	for i in squad.size():
		var f=squad[i]
		f.body.position=start+Vector2(21*i,0)
		down(f)
	down(enemy)
	tick(1)
	var places:=[]
	for f in squad:
		var dest=g.sideline.recovering[f].goal
		check(dest!=Vector2.ZERO and not places.has(dest),"unique pads")
		places.append(dest)
	check(g.left==1 and g.sideline.recovering.size()==5 and enemy.vitals.downed,"no opponent return")
	tick(420)
	for f in squad:
		check(f.vitals.resting and places.has(f.body.position) and not f.body.test_move(f.body.global_transform,Vector2.ZERO,null,0.001,true),"five safe arrivals")
	tick(910)
	check(g.left==6 and g.sideline.recovering.is_empty(),"all five back")
	check(enemy.vitals.downed and enemy.health==0,"enemy permanently out")
	# Victory interrupts a partial rest and a retreat.
	down(first)
	tick(1)
	wait_at_pad(first)
	tick(100)
	var saved_hp=first.health
	down(squad[1])
	tick(1)
	saved_hp=first.health
	for f in g.fighters:
		if f.team==2:down(f)
	tick(1)
	check(g.phase==g.Phase.CELEBRATE and g.sideline.recovering.is_empty(),"instant stop on victory")
	tick(1250)
	check(g.phase==g.Phase.RESULT and first.health==saved_hp and squad[1].health==0 and g.fighters.is_empty(),"no late recovery")
	check(not first.vitals.resting and not first.vitals.invulnerable,"no stale status")
	begin_round()
	first=g.fighters[1]
	down(first)
	tick(1)
	wait_at_pad(first)
	tick(899)
	saved_hp=first.health
	for f in g.fighters:
		if f.team==1 and f!=first:down(f)
	tick(1)
	check(g.phase==g.Phase.RESULT and g.left==0 and first.health==saved_hp,"last fighter eliminated on return frame")
	tick(1100)
	check(g.sideline.recovering.is_empty() and first.health==saved_hp and g.fighters.is_empty(),"no delayed rejoin after defeat")
	begin_round()
	var hero=g.hero
	down(hero)
	down(g.pin.boss)
	tick(1000)
	check(g.phase==g.Phase.PLAY and hero.vitals.downed and g.fighters[6].vitals.downed and g.sideline.recovering.is_empty(),"player and boss stay eliminated")
	g.cleanup()
	print("Verified ",title)

func run():
	room=load("res://campus.tscn").instantiate()
	room.save_path=""
	root.add_child(room)
	current_scene=room
	await physics_frame
	room.set_physics_process(false)
	room.player.set_physics_process(false)
	for a in room.conversation.residents:room.toggle_member(a)
	g=room.game
	g.reward_path="user://test-sideline.cfg"
	await test_area("足球场")
	await test_area("室内排球场")
	print("SIDELINE: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
