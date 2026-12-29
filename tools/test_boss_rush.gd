extends "res://tools/test_challenge.gd"

func wait_play(g):
	for i in 360:
		if g.phase==g.Phase.PLAY:return
		await physics_frame
	check(false,"play timeout")

func run():
	var menu=load("res://menu.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	await hold(KEY_V)
	await click(menu.RUSH_TAB.get_center())
	check(menu.rush and menu.challenge,"mouse tab")
	await hold(KEY_V)
	check(not menu.rush,"switch back")
	await hold(KEY_B)
	check(menu.rush,"keyboard tab")
	await capture("rush-menu")
	var path:="user://rush-test-%d.cfg"%Time.get_ticks_usec()
	for i in 6:
		await click(menu.card(i).get_center())
		await click(menu.difficulty_rect(i%3).get_center())
		var profile=menu.ROSTER[i]
		await hold(KEY_ENTER)
		await process_frame
		var arena=current_scene
		arena.record_path=path
		var g=arena.duel
		check(arena.outdoor.field and g.fighters.size()==2 and g.club.size()==1 and g.volley,"pitch and solo")
		check(g.hero.body.profile==profile and g.hero.vitals.full(),"selected hero")
		check(g.rival.health==500*g.Records.SCALE[i%3] and g.rival.vitals.character_id==g.C.VOLLEY_ID,"first boss")
		if i==0:
			await capture("rush-countdown")
			await hold(KEY_ESCAPE)
			var stamp=g.timer
			await hold(KEY_J,12)
			check(arena.paused and g.timer==stamp,"pause")
			await hold(KEY_ESCAPE)
		await wait_play(g)
		if i==0:
			key(KEY_SHIFT,true)
			key(KEY_W,true)
			for j in 10:await physics_frame
			check(g.running,"outdoor run")
			key(KEY_W,false)
			key(KEY_SHIFT,false)
			for j in 1800:
				if g.phase==g.Phase.RESULT:break
				await physics_frame
			check(g.phase==g.Phase.RESULT and g.hero.health==0 and not FileAccess.file_exists(path),"natural defeat")
			await hold(KEY_ENTER)
			await process_frame
			arena=current_scene
			g=arena.duel
			check(g.round_index==0 and g.hero.vitals.full(),"retry from first")
			await wait_play(g)
		if i==1:
			g.hero.body.position=Vector2(185,440)
			g.pin.target=g.hero
			var mask=g.hero.body.collision_mask
			g.hero.body.collision_mask=1
			g.pin.aim()
			check(g.pin.direction==Vector2.UP and g.pin.remaining>390,"spike avoids left goal")
			g.hero.body.collision_mask=mask
			g.pin.target=null
			g.hero.body.position=Vector2(635,440)
			g.rival.body.position=Vector2(659,440)
			g.rival.vitals.rage=100
			for j in 56:await physics_frame
			check(g.pin.stage==g.pin.Stage.AIR,"volley spike on pitch")
			for j in 130:await physics_frame
			check(g.hero.health==g.hero.vitals.max_health-20 and g.hero.body.position.y<50 and g.hero.body.position.y>=34,"pitch boundary")
			g.rival.enter(g.F.State.FREE)
		g.hero.vitals.health=28
		g.hero.vitals.stamina=22
		g.hero.vitals.rage=40
		g.hero.body.position=Vector2(600,440)
		g.rival.body.position=Vector2(619,440)
		g.rival.vitals.health=1
		g.rival.enter(g.F.State.HIT,1.0)
		await hold(KEY_J,18)
		check(g.phase==g.Phase.CELEBRATE and g.defeated==1,"punch ends first")
		var rage=g.hero.vitals.rage
		var first=g.total
		if i==0:await capture("rush-break")
		for j in 140:await physics_frame
		check(g.phase==g.Phase.READY and not g.volley and g.fighters.size()==2 and g.rival.vitals.character_id==g.C.CAPTAIN_ID,"second boss only")
		check(g.hero.health==78 and g.hero.stamina==g.hero.vitals.max_stamina and g.hero.vitals.rage==rage,"rest and rage")
		await wait_play(g)
		if i==1:
			g.rival.body.position=g.hero.body.position+Vector2(26,0)
			g.rival.vitals.rage=100
			for j in 35:await physics_frame
			check(g.pin.stage==g.pin.Stage.HOLD,"pin works")
			await capture("rush-pin")
			for j in 300:await physics_frame
			check(g.phase==g.Phase.RESULT and g.defeated==1,"second stage defeat")
			await hold(KEY_ESCAPE)
			await process_frame
			menu=current_scene
			check(menu.rush and menu.selection==i,"return to rush tab")
			continue
		g.rival.vitals.health=1
		g.rival.body.position=g.hero.body.position+Vector2(21,0)
		g.rival.enter(g.F.State.HIT,1.0)
		await hold(KEY_K,23)
		check(g.phase==g.Phase.RESULT and g.defeated==2 and g.total>first,"two victories")
		var file=ConfigFile.new()
		check(file.load(path)==OK and file.has_section_key(profile.character_id,str(i%3)),"separate record")
		await click(Vector2(138,260 if i<5 else 295))
		menu=current_scene
		check(root.canvas_transform==Transform2D.IDENTITY,"restore menu camera")
	check(not menu.choosing,"home")
	await hold(KEY_V)
	await hold(KEY_B)
	await click(menu.card(5).get_center())
	await hold(KEY_2)
	await hold(KEY_ENTER)
	await process_frame
	var match_scene=current_scene
	match_scene.record_path=path
	var fight=match_scene.duel
	for j in 4800:
		if fight.phase==fight.Phase.RESULT:break
		if fight.phase==fight.Phase.PLAY and fight.hero.body.position.distance_to(fight.rival.body.position)<=40:
			await hold(KEY_K)
		else:await physics_frame
	print("Normal run ",fight.defeated," bosses, ",fight.total,"s, HP ",fight.hero.health," vs ",fight.rival.health)
	check(fight.phase==fight.Phase.RESULT and fight.defeated==2,"normal full-health clear")
	await capture("rush-win")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("BOSS RUSH: ",cases," checks, ",failures," failures")
	quit(failures)
