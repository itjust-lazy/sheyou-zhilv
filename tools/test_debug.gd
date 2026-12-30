extends "res://tools/test_npc.gd"

func run():
	var menu=load("res://menu.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	check(menu.at(menu.DEBUG_BUTTON.get_center())==menu.DEBUG_ACTION,"button")
	await hold(KEY_F3)
	for i in 6:
		check(menu.training and menu.choosing,"debug selection")
		menu.activate(i)
		await hold(KEY_ENTER)
		await process_frame
		var room=current_scene
		var d=room.duel
		var bot=d.bots[0]
		check(room.chairs.is_empty() and room.get_children().filter(func(n):return n is StaticBody2D).size()==4,"walls only")
		check(d.bots.size()==1 and bot.health==10000 and bot.vitals.hostile(d.hero.vitals),"single target")
		bot.vitals.rage=100
		var guarded=false
		for t in 240:
			await physics_frame
			guarded=guarded or bot.state==bot.State.GUARD
			check(bot.strike==null and not bot.special(),"passive")
		check(guarded and d.received==0,"follow guard")
		for j in 5:await hold(KEY_J,28)
		check(bot.health<10000 and d.dealt==10000-bot.health,"damage")
		await hold(KEY_ESCAPE)
		check(d.paused,"pause")
		d.choose(1)
		await process_frame
		await physics_frame
		menu=current_scene
	print("DEBUG: ",cases," checks, ",failures," failures")
	quit(failures)
