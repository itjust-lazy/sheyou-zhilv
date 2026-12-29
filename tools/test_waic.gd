extends "res://tools/test_teams.gd"

func begin_bout():
	await hold(KEY_Q)
	check(d.phase==P.TAUNT,"Q starts one bout")
	if d.phase!=P.TAUNT: return false
	d.brain.rng.seed=406
	if not await wait_until(P.FIGHT,200): return false
	for i in d.bots.size():
		d.bots[i].brain.rng.seed=406+i
	return true

func touches_furniture(body) -> bool:
	var feet := Rect2(body.position-Vector2(6,6),Vector2(12,6))
	for item in room.get_children():
		if item is StaticBody2D:
			var hit = item.get_child(0)
			if feet.intersects(Rect2(hit.global_position-hit.shape.size/2,hit.shape.size)):
				return true
	return false

func run():
	await setup_room(true)
	var wc = room.vitals.waic
	var actor = ui.residents[2]
	check(actor.vitals==wc and wc.chair==room.chairs.L1 and wc.seat_id=="L1" and actor.facing==3,"WaiC at L1")
	check(wc.initial_team==V.Team.LEFT and wc.friendly(su) and wc.hostile(fire) and wc.hostile(lazy),"left side ally")
	check(room.bars.size()==4 and room.bars[3].stats==wc and room.bars[3].title=="歪C","independent status")
	check(actor.profile.portrait.get_size()==Vector2(40,40) and actor.texture.get_size()==Vector2(60,128),"portrait and seated art")
	check(actor.profile.combat_sheet.get_size()==Vector2(1536,256),"four directions 24 frames each")
	check(not wc.start_rest(room.chairs.L3,actor) and not player.sit_down(wc.chair),"exclusive L1")
	await capture("waic-room")
	await hold(KEY_W,100)
	await hold(KEY_A,26)
	check(ui.nearby==actor and ui.show_challenge and d.phase==P.IDLE,"walk from door, no passive hostility")
	await hold(KEY_E)
	check(ui.speaker==actor and actor.talking and actor.facing==2 and not lazy.resting,"cross team E conversation")
	await capture("waic-dialogue")
	await hold(KEY_ESCAPE)
	check(not ui.speaker and actor.facing==3,"back to left desk")
	if not await begin_bout():
		quit(1)
		return
	check(d.participants.size()==4 and d.bot.vitals==wc and su.in_combat and fire.in_combat,"both teams supported")
	var bot = d.bot
	check(bot.entrance==Vector2(105,169) and bot.body.get_child(0).shape.size==Vector2(12,6),"wide feet at clear exit")
	check(bot.sprite.texture==actor.profile.combat_sheet and not actor.visible,"no duplicate sprite")
	check(bot.body.test_move(bot.body.global_transform,Vector2(-4,0)) and not bot.body.test_move(bot.body.global_transform,Vector2(0,10)),"chair blocks feet, aisle clear")
	check(d.nearest_enemy(bot).vitals==lazy and not bot.in_range(d.bots[2]),"no allied targeting")
	var walked := false
	var attacked := false
	var hit := false
	var blocked := false
	var overlap := false
	var last: Vector2 = bot.body.position
	var max_step := 0.0
	for step in 3000:
		if d.phase!=P.FIGHT: break
		if step==1: key(KEY_L,true)
		if step==84: key(KEY_L,false)
		if step==25: await capture("waic-team")
		if bot.state==F.State.ACTIVE and not attacked:
			attacked=true
			await capture("waic-attack")
		if bot.walking: walked=true
		if bot.connected: hit=true
		for i in 4:
			for j in range(i):
				if Rect2(room.bars[i].position,Vector2(42,21)).intersects(Rect2(room.bars[j].position,Vector2(42,21))):
					overlap=true
		if touches_furniture(bot.body): blocked=true
		max_step=maxf(max_step,last.distance_to(bot.body.position))
		last=bot.body.position
		if step>85 and d.hero.state==F.State.FREE and lazy.can_act() and d.hero.cooldown<=0:
			var code := KEY_J if (step/60)%2==0 else KEY_K
			key(code,true)
			key(code,false)
		await physics_frame
	key(KEY_L,false)
	print("2v2 ",d.phase," HP ",lazy.health," ",fire.health," ",su.health," ",wc.health," step ",max_step)
	check(not overlap,"four distinct overhead bars")
	check(walked and attacked and hit,"WaiC walks and strikes")
	check(not blocked and max_step<3,"continuous movement outside furniture")
	check(d.phase==P.FALL and ((wc.downed and su.downed) or (lazy.downed and fire.downed)),"bout completed")
	if d.phase!=P.FALL:
		quit(1)
		return
	var left := Vector2(wc.health,wc.stamina)
	if not await wait_until(P.RETURN,200):
		quit(1)
		return
	for i in 500:
		if d.phase!=P.RETURN: break
		if touches_furniture(bot.body): blocked=true
		await physics_frame
	check(not blocked and d.phase==P.SIT and bot.body.position.distance_to(bot.entrance)<1.5,"returns to L1 without clipping")
	if wc.resting:
		check(wc._aligned(actor) and wc.health>=left.x and wc.stamina>=left.y,"early knockout rests on chair")
	else:
		check(left==Vector2(wc.health,wc.stamina),"preserve both values before seating")
	await wait_until(P.IDLE,60)
	check(actor.visible and actor.get_parent()==room.chairs.L1 and wc.resting and not wc.in_combat,"rest at L1")
	check(not wc.damage(80,80) and not wc.can_act(),"rest immunity")
	await capture("waic-return")
	OS.delay_msec(120)
	await process_frame
	await process_frame
	check(wc.health>left.x and wc.stamina>left.y and not wc.full(),"gradual health and stamina")
	await setup_room(true)
	wc=room.vitals.waic
	player.position=Vector2(114,231)
	if await begin_bout():
		check(d.bot.vitals==su and d.bots.back().vitals==wc and wc.in_combat,"WaiC assists SU")
		check(d.bots.back().body.get_child(0).shape.size.x==12,"helper uses own collider")
		# Place the helper by the left lockers. The direct path cuts through L3.
		d.set_physics_process(false)
		bot=d.bots.back()
		bot.body.collision_mask=1
		bot.body.position=Vector2(85,270)
		check(not bot.brain.routes.clear(bot.body.position,bot.entrance),"route needs a detour")
		var clipped := false
		for i in 240:
			if bot.body.position.distance_to(bot.entrance)<1.5: break
			var heading = bot.brain.routes.heading(bot.body.position,bot.entrance,1.0/60)
			bot.move_body(heading,88,1.0/60)
			if touches_furniture(bot.body): clipped=true
			await physics_frame
		check(not clipped and bot.body.position.distance_to(bot.entrance)<1.5,"path around L3 and L2 to L1")
	await setup_room(true)
	wc=room.vitals.waic
	wc.damage(50,50)
	check(wc.start_rest(wc.chair,ui.residents[2]),"WaiC resting")
	player.position=Vector2(114,169)
	await hold(KEY_Q)
	check(d.phase==P.IDLE and wc.resting and not ui.show_challenge,"no challenge while resting")
	player.position=Vector2(114,231)
	if await begin_bout():
		check(d.participants.size()==3 and not wc.in_combat and wc.resting,"no resting helper")
	print("WAIC: ",cases," checks, ",failures," failures")
	quit(failures)
