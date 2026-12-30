extends "res://tools/test_npc.gd"

func run():
	var menu=load("res://menu.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	await hold(KEY_V)
	check(menu.challenge and not menu.campus and menu.choosing,"1v5 from menu")
	await hold(KEY_2)
	await hold(KEY_ENTER)
	await process_frame
	var arena=current_scene
	var d=arena.duel
	check(arena.get_script()==preload("res://challenge.gd") and arena.difficulty==1,"independent arena")
	check(d.participants.size()==6 and d.bots.size()==5 and d.hero.team==2,"one versus five")
	for bot in d.bots:check(bot.team==1 and bot.vitals.in_combat,"opponent")
	await hold(KEY_ESCAPE)
	check(d.paused,"pause")
	await hold(KEY_ESCAPE)
	for step in 186:await physics_frame
	check(not d.paused and d.phase==d.Phase.FIGHT,"combat started")
	await hold(KEY_J)
	for step in 2400:
		if d.finished:break
		await physics_frame
	check(d.finished and d.received>0,"combat settled")
	check(d.celebrating,"1V5 plays victory celebration")
	for step in 305:
		if not d.celebrating:break
		await physics_frame
	check(not d.celebrating,"celebration released controls")
	d.choose(2)
	await process_frame
	await process_frame
	check(current_scene.get_script()==preload("res://menu.gd") and root.canvas_transform==Transform2D.IDENTITY,"menu restored")
	print("1V5: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
