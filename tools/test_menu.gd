extends "res://tools/test_npc.gd"

const P := preload("res://combat/duel.gd").Phase

func click(position: Vector2):
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=root.get_final_transform()*position
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		root.push_input(event,false)
	await process_frame
	await physics_frame

func run():
	check(ProjectSettings.get_setting("application/config/name")=="301格斗","project name")
	var entry = load(ProjectSettings.get_setting("application/run/main_scene"))
	var window_size := root.size
	for i in range(6):
		if i==2:root.size=Vector2i(521,692)
		if i==3:root.size=window_size
		await process_frame
		var menu=entry.instantiate()
		menu.save_path=""
		root.add_child(menu)
		current_scene=menu
		await physics_frame
		check(not menu.choosing,"title screen")
		print("Window ",root.size," transform ",root.get_final_transform())
		if i==0:
			await capture("boss-title")
			await hold(KEY_F)
			check(menu.choosing,"keyboard start")
			await hold(KEY_DOWN)
			check(menu.selection==4,"keyboard reaches PC")
			await hold(KEY_UP)
			await hold(KEY_LEFT)
			check(menu.selection==5,"keyboard reaches BOSS across from Lazy")
			await hold(KEY_ESCAPE)
			check(not menu.choosing,"keyboard back")
			await click(menu.START.get_center())
			await click(Vector2(150,356))
			check(not menu.choosing,"mouse back")
		await click(menu.START.get_center())
		check(menu.choosing,"start click")
		await click(menu.card(i).get_center())
		check(menu.selection==i,"select by mouse")
		var data=menu.ROSTER[i]
		if i==5:await capture("boss-select")
		if i==2:await hold(KEY_ENTER)
		else:await click(Vector2(151,312))
		await process_frame
		await physics_frame
		var room=current_scene
		if not room or room==menu:
			check(false,"enter room")
			quit(1)
			return
		var p=room.player
		var ui=room.conversation
		var d=room.duel
		check(p.CHARACTER_ID==data.character_id and p.sprite.texture==data.walk_sheet,"play as "+data.display_name)
		check(room.assigned_seats.size()==6 and room.bars.size()==6 and ui.residents.size()==5,"one of each roommate")
		check(p.vitals.seat_id==data.seat_id and p.vitals.initial_team==(1 if i in [0,2,5] else 2),"own chair and team")
		check(p.get_child(0).shape.size.x==data.foot_width,"own collision width")
		var ally
		var opponent
		for npc in ui.residents:
			check(npc.profile.character_id!=p.CHARACTER_ID and npc.get_parent()==npc.vitals.chair,"seated NPC")
			if npc.vitals.friendly(p.vitals):ally=npc
			elif npc.profile.seat_id in ["L1","R1"]:opponent=npc
		check(ally!=null and opponent!=null,"3v3 rosters")
		if i==3:await capture("boss-room")
		if i==5:await capture("boss-standing")
		await hold(KEY_W,16)
		check(p.position.y<300 and p.facing==1,"walk")
		p.position=room.seat_exit(data.character_id)
		await hold(KEY_E)
		check(p.vitals.resting and p.seated.visible and p.seated.texture.atlas==data.appearance,"E rests on personal seat")
		if i==5:await capture("boss-seated")
		await hold(KEY_E)
		check(not p.vitals.resting and p.is_physics_processing(),"leaves chair")
		p.position=room.seat_exit(ally.profile.character_id)
		await hold(KEY_E)
		check(ui.speaker==ally,"talk to ally")
		await hold(KEY_ESCAPE)
		p.position=room.seat_exit(opponent.profile.character_id)
		await hold(KEY_E)
		check(ui.speaker==opponent,"talk to opponent")
		await hold(KEY_E)
		await hold(KEY_Q)
		check(d.phase==P.TAUNT and d.hero.sprite.texture==data.combat_sheet,"challenge in own outfit")
		if i==5:await capture("boss-taunt")
		for j in 200:
			if d.phase==P.FIGHT:break
			await physics_frame
		check(d.phase==P.FIGHT and d.participants.size()==6,"both sides join")
		for j in d.bots.size():
			d.bots[j].brain.rng.seed=301+j
		await hold(KEY_J)
		check(d.hero.strike==d.rules.punch,"punch")
		if not OS.get_cmdline_user_args().has("capture"):
			for frame in 3700:
				if d.phase==P.IDLE:break
				await physics_frame
			check(d.phase==P.IDLE and not ui.busy,"back to room after fight")
			if p.vitals.resting:
				check(p.vitals._aligned(p) and p.seated.visible,"own seat on defeat")
				await hold(KEY_E)
			check(p.is_physics_processing() and not p.vitals.resting,"controls after match")
			for npc in ui.residents:
				check(npc.visible and npc.get_parent()==npc.vitals.chair,"participant returns home")
		print("Played ",data.display_name," ",p.SEAT_ID," team ",p.vitals.initial_team)
		room.queue_free()
		await process_frame
	print("MENU: ",cases," checks, ",failures," failures")
	quit(failures)
