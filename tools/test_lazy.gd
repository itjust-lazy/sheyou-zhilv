extends "res://tools/test_teams.gd"

func run():
	await setup_room(true)
	check(lazy.character_id==&"lazy" and lazy.initial_team==V.Team.RIGHT and lazy.seat_id=="R2","identity and seat")
	check(player.sprite.texture.get_size()==Vector2(120,128),"exploration frames")
	check(player.seated.texture.get_size()==Vector2(60,32),"desk frames")
	check(d.rules.hero_sheet.get_size()==Vector2(1536,256),"duel frames")
	check(preload("res://art/lazy_portrait.png").get_size()==Vector2(40,40),"portrait dimensions")
	await capture("lazy-room")
	for i in 4:
		var code: Key = [KEY_S,KEY_W,KEY_D,KEY_A][i]
		key(code,true)
		var poses := {}
		for step in 30:
			await physics_frame
			if player.walking and player.facing==i:
				poses[player.sprite.frame]=true
			if i==2 and step==4: await capture("lazy-walk")
		key(code,false)
		await physics_frame
		check(poses.size()==4,"walk direction "+str(i))
	await hold(KEY_W,78)
	await hold(KEY_D,27)
	await hold(KEY_E)
	check(lazy.resting and player.seated.visible and not player.sprite.visible,"R2 rest")
	await capture("lazy-rest")
	var desk := {}
	for step in 200:
		desk[player.seated.frame]=true
		await physics_frame
	check(desk.size()==3,"desk breath and blink")
	await hold(KEY_E)
	check(not lazy.resting and player.sprite.visible and player.facing==3,"stand up")
	await hold(KEY_A,61)
	await hold(KEY_W,23)
	await hold(KEY_Q)
	check(d.phase==P.TAUNT and d.resident.profile.character_id==&"waic","opening dialogue")
	if d.phase!=P.TAUNT:
		quit(1)
		return
	d.brain.rng.seed=406
	for i in 85: await physics_frame
	await capture("lazy-dialogue")
	if not await wait_until(P.FIGHT,150):
		quit(1)
		return
	check(d.hero.sprite.texture.resource_path=="res://art/hero_combat.png","Lazy duel sheet")
	for i in d.bots.size(): d.bots[i].brain.rng.seed=406+i
	await hold(KEY_J)
	for i in 5: await physics_frame
	await capture("lazy-punch")
	await hold(KEY_L,48)
	var used := {}
	for step in 2000:
		if d.phase not in [P.FIGHT,P.FALL]: break
		if step<65 and d.hero.state==F.State.FREE and d.hero.cooldown<=0:
			key(KEY_K,true)
			key(KEY_K,false)
		var pose: int = d.hero.sprite.frame%24
		if not used.has(pose):
			if pose==11: await capture("lazy-kick")
			if pose==21: await capture("lazy-down")
			used[pose]=true
		await physics_frame
	print("Lazy poses ",used.keys()," remaining HP ",lazy.health)
	check(used.has(11) and used.has(21),"kick and knocked down")
	if await wait_until(P.RISE,180):
		await physics_frame
		check(d.hero.sprite.frame%24==22,"rise frame")
	print("LAZY: ",cases," checks, ",failures," failures")
	quit(failures)
