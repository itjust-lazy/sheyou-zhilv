extends "res://tools/test_npc.gd"

func check_tags(room,exploring:bool):
	for view in room.bars:
		var compact:bool=exploring and view.stats!=room.player.vitals
		check(view.name_only()==compact,"name only "+view.title)
		check((view.tag_size().y<view.SIZE.y)==compact,"tag layout "+view.title)

func run():
	for profile in preload("res://menu.gd").ROSTER:
		var r=load("res://campus.tscn").instantiate()
		r.save_path=""
		check(r.choose_player(profile.character_id),"choose player")
		root.add_child(r)
		current_scene=r
		await physics_frame
		var p=r.player
		check_tags(r,true)
		if profile.character_id==&"lazy":await capture("compact-dorm")
		for a in r.conversation.residents:
			p.position=r.seat_exit(a.profile.character_id)
			await hold(KEY_E)
			check(r.conversation.speaker==a,"invite "+a.profile.display_name)
			await hold(KEY_7)
		check(r.party.size()==5,"all members")
		r.swap_map("校园广场")
		check_tags(r,true)
		if profile.character_id==&"lazy":
			await hold(KEY_S,58)
			await capture("compact-plaza")
		r.swap_map("足球场")
		check_tags(r,true)
		for npc in r.game.club:check(not npc.bar.name_only(),"rival tags")
		await physics_frame
		p.position=r.ORIGIN+Vector2(640,620)
		key(KEY_SHIFT,true)
		for i in 4:
			var code=[KEY_S,KEY_W,KEY_D,KEY_A][i]
			key(code,true)
			for j in 6:await physics_frame
			check(p.running and p.facing==i and p.sprite.frame/6==i,"run pose")
			check(is_equal_approx(p.velocity.length(),82.0*p.vitals.style.speed*1.6),"character speed")
			key(code,false)
		key(KEY_SHIFT,false)
		var game=r.game
		p.position=game.club[0].body.position
		await hold(KEY_E)
		await hold(KEY_ENTER)
		for j in 181:await physics_frame
		check(game.phase==game.Phase.PLAY,"play")
		check_tags(r,false)
		if profile.character_id==&"lazy":await capture("compact-combat")
		if game.phase!=game.Phase.PLAY:
			quit(1)
			return
		for f in game.fighters:
			if f.team==1:
				check(f.tech.kind!="" and f.sprite.texture!=null,"original skill")
			else:
				check(f.tech.kind=="" and is_equal_approx(f.base_damage(f.rules.kick),f.rules.kick.damage*(1.4 if f==game.fighters[6] else 1.1)),"club kick")
		var mate=game.fighters[1]
		var hp=mate.health
		game.hero.strike=game.hero.rules.punch
		mate.take_hit(game.hero)
		check(mate.health==hp,"no friendly fire")
		p.vitals.rage=100
		await hold(KEY_I)
		check(game.hero.special(),"cast "+profile.display_name)
		for j in 115:await physics_frame
		game.cleanup()
		check_tags(r,true)
		r.queue_free()
		await process_frame
	print("CAMPUS ROSTER: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
