extends "res://tools/test_npc.gd"

func click(point:Vector2):
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		root.push_input(event,true)
	await process_frame
	await physics_frame

func run():
	var menu=load("res://menu.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	await capture("challenge-title")
	await click(menu.CHALLENGE.get_center())
	var path:="user://test-1v5-%d.cfg"%Time.get_ticks_usec()
	for i in 6:
		check(menu.challenge and menu.choosing,"selection")
		if i==0:await capture("challenge-selection")
		var profile=menu.ROSTER[i]
		await click(menu.card(i).get_center())
		await click(menu.difficulty_rect(i%3).get_center())
		await click(Vector2(100,335))
		var room=current_scene
		var d=room.duel
		d.record_path=path
		var h=d.hero
		check(room.player.profile==profile and d.bots.size()==5 and d.bout==null,"roster")
		if i==0:await capture("challenge-countdown")
		check(h.body.position==Vector2(150,308) and h.health==h.style.health,"spawn")
		for f in d.participants:
			check(f.stamina==f.vitals.max_stamina and f.vitals.rage==0 and f.health==f.vitals.max_health,"full")
			if f==h:continue
			check(f.health==f.style.health*d.Records.SCALE[i%3] and f.power==d.Records.SCALE[i%3],"difficulty")
			check(f.body.position==room.seat_exit(f.vitals.character_id),"home")
			check(f.vitals.friendly(d.bots[0].vitals) and f.vitals.hostile(h.vitals),"teams")
		await hold(KEY_W,60)
		check(h.body.position==Vector2(150,308) and d.seconds==0,"countdown")
		while d.phase==d.Phase.STAND:await physics_frame
		await hold(KEY_ESCAPE)
		check(d.paused,"pause")
		if i==0:await capture("challenge-pause")
		var stamp=d.seconds
		await hold(KEY_K,5)
		check(d.seconds==stamp,"frozen")
		await click(Vector2(140,243))
		key(KEY_SHIFT,true)
		await hold(KEY_D,6)
		key(KEY_SHIFT,false)
		check(absf(h.body.position.x-150-6*82*h.style.speed/60)<0.2,"shift disabled")
		for f in d.bots:check(f.body.position.distance_to(f.entrance)>1,"all moving")
		check(not room.player.sit_down(h.vitals.chair) and not h.vitals.start_rest(h.vitals.chair,h.body),"rest blocked")
		h.vitals.rage=100
		check(h.sprite.material!=null,"rage glow")
		await hold(KEY_I)
		check(h.special() and not h.vitals.charged(),"skill "+profile.display_name)
		print(profile.display_name," ",h.tech.kind)
		if i==0:
			for frame in 1600:
				if frame==75:await capture("challenge-brawl")
				if d.finished:break
				await physics_frame
			check(d.finished and h.health==0 and d.received>=h.vitals.max_health,"AI defeat")
			stamp=d.seconds
			await hold(KEY_J,10)
			check(d.seconds==stamp and not FileAccess.file_exists(path),"loss frozen")
			check(d.celebrating and d.winners.size()==5 and h.state==h.State.DOWN,"team celebrates")
			await hold(KEY_R)
			await hold(KEY_ENTER)
			check(current_scene==room and d.celebrating,"early keys ignored")
			while d.celebrating:await physics_frame
			check(absf(d.elapsed-5)<0.001,"five seconds")
			await hold(KEY_R)
			room=current_scene
			d=room.duel
			d.record_path=path
			h=d.hero
			check(h.body.profile==profile and d.difficulty==0 and d.knocked==0 and d.seconds==0,"retry")
			while d.phase==d.Phase.STAND:await physics_frame
		h.enter(h.State.FREE)
		h.vitals.stamina=0
		check(h.vitals.can_act() and not h.attack(d.rules.kick),"HP elimination and kick cost")
		h.enter(h.State.GUARD)
		check(h.state==h.State.FREE,"no free guard")
		h.strike=d.rules.punch
		d.bots[0].strike=d.rules.punch
		var hp=d.bots[1].health
		d.impact(d.bots[0],d.bots[1])
		check(hp==d.bots[1].health,"no friendly damage")
		for f in d.bots:
			# Force the distance and charge prerequisites, then let the AI decide.
			var start=f.body.position
			var health=f.health
			f.body.position=h.body.position-Vector2(0,40)
			f.vitals.health=health*0.5
			f.vitals.rage=100
			d.steer(f,h,1.0/60)
			check(f.special(),"AI "+f.tech.kind)
			f.enter(f.State.FREE)
			f.body.position=start
			f.vitals.health=1
			if f==d.bots.back():
				f.body.position=h.body.position-Vector2(0,18)
				await hold(KEY_J,22)
				check(f.vitals.downed,"last KO from J input")
				break
			d.impact(h,f)
			check(f.vitals.downed and not f.vitals.can_act(),"KO")
			if d.knocked==1:
				await hold(KEY_E,12)
				check(not f.vitals.resting and f.health==0,"no rejoin")
		check(d.celebrating and d.winners==[h],"solo celebration")
		check(d.bots.all(func(f):return f.state==f.State.DOWN),"team down")
		stamp=d.seconds
		var jumped:=false
		while d.celebrating:
			if h.sprite.offset.y<0:jumped=true
			await physics_frame
		for frame in 35:await physics_frame
		check(jumped and h.sprite.offset==Vector2.ZERO and absf(d.elapsed-5)<0.001,"jump and stop")
		check(current_scene==room and d.seconds==stamp,"idle results")
		if i==0:await capture("challenge-win")
		check(d.finished and d.knocked==5 and d.dealt==5,"win")
		var cfg:=ConfigFile.new()
		check(cfg.load(path)==OK and cfg.has_section_key(profile.character_id,str(i%3)),"record")
		check(d.Records.record(profile.character_id,i%3,d.seconds+1,path).begins_with("最佳"),"slower")
		if i<5:await click(Vector2(140,278))
		else:await hold(KEY_ENTER)
		menu=current_scene
	check(not menu.choosing,"title")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CHALLENGE: ",cases," checks, ",failures," failures")
	quit(failures)
