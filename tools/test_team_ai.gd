extends "res://tools/test_wu.gd"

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
	g.reward_path="user://team-ai-test.cfg"
	room.player.set_physics_process(false)
	room.set_physics_process(false)
	g.start()
	pin=g.pin
	wu=pin.boss
	victim=g.hero
	helper=g.fighters[1]
	var second=g.fighters[2]
	var weak=g.fighters[7]
	var other=g.fighters[8]
	await physics_frame
	prepare()
	wu.body.position=center+Vector2(300,0)
	helper.body.position=center+Vector2(0,20)
	second.body.position=center-Vector2(0,20)
	weak.body.position=center+Vector2(60,0)
	other.body.position=center+Vector2(40,20)
	weak.vitals.health=9
	g.plan_team()
	check(g.assignments[helper]==weak and g.assignments[second]==weak,"two bots focus wounded opponent over closer healthy target")
	check(not g.assignments.has(victim) and not g.assignments.has(wu),"no player or club override")
	weak.vitals.invulnerable=true
	g.plan_team()
	check(g.assignments[helper]==other and g.assignments[second]==other,"ignore invulnerability")
	weak.vitals.invulnerable=false
	other.body.position=helper.body.position+Vector2(18,0)
	g.plan_team()
	check(g.assignments[helper]==other and g.assignments[second]==weak,"engage immediate threat without losing focus")
	weak.vitals.health=0
	g.plan_team()
	check(g.shared_target==null and g.assignments[second]==other,"retarget after elimination")
	prepare()
	tick(30)
	check(pin.stage==pin.Stage.HOLD,"hero pinned")
	helper.body.position=wu.body.position+Vector2(95,0)
	weak.body.position=helper.body.position+Vector2(0,18)
	weak.vitals.health=1
	helper.enter(F.State.FREE)
	helper.vitals.rage=100
	second.body.position=wu.body.position+Vector2(210,0)
	other.body.position=second.body.position+Vector2(0,18)
	g.plan_team()
	check(g.assignments[helper]==wu and g.assignments[second]==other,"rescue overrides low hp only nearby")
	for j in 180:
		tick(1)
		if pin.stage!=pin.Stage.HOLD:break
	check(wu.health<500 and pin.stage==pin.Stage.RECOVER and victim.ready_to_move(),"autonomous approach and rescue")
	check(weak.health==1 and victim.health>=125,"rescue first")
	prepare()
	victim.body.position=center+Vector2(-120,0)
	second.body.position=center
	tick(30)
	check(pin.target==second and pin.stage==pin.Stage.HOLD,"AI teammate pinned")
	helper.enter(F.State.FREE)
	helper.body.position=wu.body.position+Vector2(22,0)
	weak.body.position=wu.body.position+Vector2(11,0)
	weak.vitals.health=1
	for j in 25:
		tick(1)
		if pin.stage!=pin.Stage.HOLD:break
	check(wu.health<500 and weak.health==1 and second.ready_to_move(),"hit captain through crowded melee")
	g.plan_team()
	check(g.assignments[helper]==weak,"resume focus after release")
	g.cleanup()
	check(g.assignments.is_empty() and g.shared_target==null,"clear round targets")
	print("TEAM AI: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
