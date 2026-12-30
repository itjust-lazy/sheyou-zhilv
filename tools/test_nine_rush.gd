extends "res://tools/test_boss_rush.gd"

func enter_nine():
	var menu=load("res://menu.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	await physics_frame
	await hold(KEY_B)
	check(menu.challenge and menu.rush and not menu.nine,"classic by default")
	await click(menu.NINE_BUTTON.get_center())
	check(menu.nine,"mouse course")
	await hold(KEY_N)
	check(not menu.nine,"switch back to pair")
	await hold(KEY_N)
	await click(menu.card(5).get_center())
	await hold(KEY_2)
	await capture("nine-menu")
	await hold(KEY_ENTER)
	await process_frame
	var arena=current_scene
	check(arena.nine and arena.record_path==arena.duel.Records.NINE_PATH and arena.record_path!=arena.RECORD_PATH,"independent course")
	arena.record_path="user://test-nine-%d.cfg"%Time.get_ticks_usec()
	return arena

func live():
	var arena=await enter_nine()
	var g=arena.duel
	var last=-1
	for j in 18000:
		if g.phase==g.Phase.RESULT:break
		if last!=g.round_index:
			last=g.round_index
			print("round ",last+1," ",g.captain_name," HP ",g.hero.health)
		if g.phase==g.Phase.PLAY:
			var danger=last>=2 and g.venue.key!="kitchen" and g.pin.stage==g.pin.Stage.WARN and g.pin.covers(g.hero.body.position)
			if danger!=g.guard:key(KEY_L,danger)
			if not danger and g.hero.body.position.distance_to(g.rival.body.position)<=40:
				await hold(KEY_K if g.hero.stamina>4 else KEY_J)
				continue
		await physics_frame
	print("Full health run ",g.defeated," bosses, ",g.total,"s, HP ",g.hero.health," vs ",g.rival.health)
	check(g.phase==g.Phase.RESULT and g.defeated==9,"normal nine clear")
	await capture("nine-live")
	print("NINE LIVE: ",cases," checks, ",failures," failures")
	quit(failures)

func run():
	if "live" in OS.get_cmdline_user_args():
		await live()
		return
	var arena=await enter_nine()
	var g=arena.duel
	var path=arena.record_path
	var ids:=[]
	for i in 9:
		check(g.phase==g.Phase.READY and g.fighters.size()==2 and g.club.size()==1 and g.rounds.size()==9,"no duplicates")
		check(g.round_index==i and g.defeated==i and g.captain_name==g.rounds[i],"course order")
		check(g.rival.vitals.character_id not in ids and g.rival.vitals.full(),"unique fresh boss")
		ids.append(g.rival.vitals.character_id)
		if i>0:check(g.hero.health==84 and g.hero.stamina==g.hero.vitals.max_stamina,"intermission recovery")
		if i==2 or i==8:await capture("nine-ready-%d"%i)
		await wait_play(g)
		if i>=2:
			check(g.venue==g.Rivals.CLUBS[i-2],"correct ability")
			g.rival.body.position=g.hero.body.position+Vector2(31,0)
			g.rival.vitals.rage=100
			await physics_frame
			check(g.pin.stage==g.pin.Stage.WARN,"warning")
			await hold(KEY_ESCAPE)
			var elapsed=g.pin.elapsed
			for j in 30:await physics_frame
			check(arena.paused and elapsed==g.pin.elapsed,"pause during cast")
			await hold(KEY_ESCAPE)
			for j in 60:await physics_frame
			check(g.pin.stage in [g.pin.Stage.IMPACT,g.pin.Stage.RECOVER],"skill landed")
			if i==6:check(g.rival.body.position.x>34,"dash stays on pitch")
		g.hero.vitals.health=34
		g.hero.vitals.stamina=15
		g.rival.vitals.health=0
		await physics_frame
		if i<8:
			check(g.phase==g.Phase.CELEBRATE and not FileAccess.file_exists(path),"no early record")
			if i==5:await capture("nine-break")
			for j in 140:await physics_frame
	check(g.phase==g.Phase.RESULT and g.defeated==9,"all nine")
	var file=ConfigFile.new()
	check(file.load(path)==OK and is_equal_approx(file.get_value("boss","1",0.0),g.total),"saved nine time")
	await hold(KEY_ENTER)
	await process_frame
	check(current_scene.nine and current_scene.record_path==path and current_scene.duel.round_index==0,"restart")
	await hold(KEY_ESCAPE)
	await hold(KEY_DOWN)
	await hold(KEY_ENTER)
	await process_frame
	check(current_scene.nine and current_scene.rush and current_scene.selection==5,"reselect")
	await click(current_scene.PAIR_BUTTON.get_center())
	check(not current_scene.nine,"classic still selectable")
	print("NINE RUSH: ",cases," checks, ",failures," failures")
	quit(failures)
