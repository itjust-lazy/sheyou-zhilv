extends "res://tools/test_npc.gd"

const V := preload("res://combat/vitals.gd")
const F := preload("res://combat/fighter.gd")
const P := preload("res://combat/duel.gd").Phase
var room
var ui
var player
var d
var lazy
var fire
var su

func setup_room(full_roster := false):
	if room:
		room.queue_free()
		await process_frame
	room = load("res://room.tscn").instantiate()
	# Preserve the original 2v1 and 2v2 test fixtures.
	room.roommates = room.roommates.filter(func(data): return data.character_id not in [&"pc",&"boss"])
	if not full_roster:
		room.roommates = room.roommates.filter(func(data): return data.character_id != &"waic")
	root.add_child(room)
	await physics_frame
	ui = room.conversation
	player = room.player
	d = room.duel
	lazy = room.vitals.lazy
	fire = room.vitals.huoshan
	su = room.vitals.su

func wait_until(phase,timeout):
	for i in timeout:
		if d.phase==phase:
			return true
		await physics_frame
	check(false,"phase %s timeout: %s"%[phase,d.phase])
	return false

func challenge():
	await hold(KEY_Q)
	check(ui.busy and d.phase==P.TAUNT,"explicit challenge")
	if not ui.busy:
		return false
	d.brain.rng.seed = 406
	await hold(KEY_Q)
	await hold(KEY_E)
	check(not ui.speaker and d.phase==P.TAUNT,"no double start")
	for step in 82:
		await physics_frame
	if cases<25:
		await capture("su-taunt")
	return await wait_until(P.FIGHT,160)

func run():
	await setup_room()
	for id in ["L1","L2","L3","R1","R2","R3"]:
		check(room.chairs[id].get_meta("initial_team")== (1 if id[0]=="L" else 2),id)
	check(lazy.friendly(fire) and lazy.hostile(su),"initial teams")
	check(su.seat_id=="L3" and fire.seat_id=="R1" and lazy.seat_id=="R2","seats")
	check(room.bars.size()==3 and ui.residents.size()==2,"one overhead bar per person")
	await capture("teams")
	await hold(KEY_W,56)
	await hold(KEY_A,26)
	for i in 90: await physics_frame
	check(d.phase==P.IDLE and ui.nearby==ui.residents[1],"no passive aggro")
	await hold(KEY_E)
	check(ui.speaker==ui.residents[1] and ui.speaker.profile.display_name=="SU","cross-team conversation")
	await capture("su-dialogue")
	await hold(KEY_E)
	su.current_team=V.Team.NEUTRAL
	await physics_frame
	check(d.phase==P.IDLE and not lazy.hostile(su),"neutral safe")
	su.current_team=V.Team.RIGHT
	await hold(KEY_Q)
	check(d.phase==P.IDLE and su.initial_team==V.Team.LEFT and su.seat_id=="L3","changed team, same seat")
	await hold(KEY_ESCAPE)
	su.current_team=V.Team.LEFT
	lazy.damage(90,80)
	if not await challenge():
		quit(1)
		return
	check(d.participants.size()==3 and d.bots.size()==2,"two versus one")
	if d.bots.size()!=2:
		quit(1)
		return
	var ally = d.bots[1]
	ally.brain.rng.seed=889
	check(ally.vitals==fire and d.bot.vitals==su and fire.in_combat,"correct helper")
	check(d.nearest_enemy(ally)==d.bot and d.nearest_enemy(d.hero)==d.bot,"targets")
	var start: Vector2 = ally.body.position
	ally.body.position = d.hero.body.position+Vector2(15,0)
	d.hero.facing=2
	check(d.bot.sprite.texture.resource_path=="res://art/su_combat.png","SU combat sheet")
	var old := Vector2(fire.health,fire.stamina)
	d.hero.strike=d.rules.kick
	d.hero.enter(F.State.ACTIVE,0.05)
	check(not d.hero.in_range(ally),"teammate in punch range is not a valid hit")
	d.impact(d.hero,ally)
	ally.take_hit(d.hero)
	check(ally.state==F.State.FREE and ally.knock==Vector2.ZERO and old==Vector2(fire.health,fire.stamina),"friendly fire suppressed")
	d.hero.enter(F.State.FREE)
	ally.body.position = start
	var seen_down := false
	var helper_hit := false
	var helper_walk := false
	var duel_continued := false
	var strike := false
	var last: Vector2 = ally.body.position
	var max_step := 0.0
	for i in 2600:
		if d.phase!=P.FIGHT: break
		if i==22: await capture("support")
		if i==50: await capture("three-fight")
		if ally.walking: helper_walk=true
		if ally.connected and not helper_hit:
			helper_hit=true
			await capture("ally-hit")
		if d.bot.state==F.State.ACTIVE and not strike:
			strike=true
			await capture("su-attack")
		if lazy.downed:
			seen_down=true
			if d.nearest_enemy(d.bot)==ally and ally.vitals.can_act():
				duel_continued=true
		max_step=maxf(max_step,ally.body.position.distance_to(last))
		last=ally.body.position
		await physics_frame
	print("BOUT ",d.phase," HP ",lazy.health," ",fire.health," ",su.health," max movement ",max_step)
	check(strike and seen_down and duel_continued,"SU attacks; first knockout does not end fight")
	check(helper_hit and helper_walk and su.health<100 and max_step<3,"ally walks and damages SU")
	check(d.phase==P.FALL and (su.exhausted() or fire.exhausted()),"one side eliminated")
	var remaining := Vector2(lazy.health,lazy.stamina)
	var npc_remaining := Vector2(su.health,fire.health)
	if not await wait_until(P.RETURN,200):
		quit(1)
		return
	check(npc_remaining==Vector2(su.health,fire.health),"no heal before going home")
	if not await wait_until(P.IDLE,520):
		quit(1)
		return
	check(not ui.busy and room.seat_for(&"su")==ui.residents[1].get_parent() and ui.residents[1].visible,"SU returned to L3")
	check(ui.residents[0].visible and room.seat_for(&"huoshan")==ui.residents[0].get_parent(),"Huoshan returned to R1")
	check((su.full() or su.resting) and (fire.full() or fire.resting),"only injured NPCs rest")
	check(lazy.resting and lazy.health>=remaining.x and lazy.stamina>=remaining.y and lazy._aligned(player),"downed player rests at own chair")
	await capture("team-return")
	# Fresh room, default values. Both teammates have to contribute in this bout.
	await setup_room()
	player.position=Vector2(114,231)
	if not await challenge():
		quit(1)
		return
	ally=d.bots[1]
	ally.brain.rng.seed=812
	var assists := false
	var punched := false
	var kicked := false
	var guarded := false
	var overlaps := 0
	for step in 1700:
		if d.phase!=P.FIGHT: break
		for i in 3:
			for j in range(i):
				if Rect2(room.bars[i].position,Vector2(42,21)).intersects(Rect2(room.bars[j].position,Vector2(42,21))):
					overlaps+=1
		if step==25: await capture("team-approach")
		if step==82: await capture("two-v-one")
		if step==1: key(KEY_L,true)
		if step==88: key(KEY_L,false)
		if d.hero.state==F.State.BLOCKED: guarded=true
		if ally.connected and not assists:
			assists=true
			await capture("teammate")
		if step>90 and d.hero.state==F.State.FREE:
			var delta_pos: Vector2 = d.bot.body.position-player.position
			if delta_pos.length()>20:
				Input.action_press("west" if delta_pos.x<0 else "east")
			else:
				Input.action_release("west")
				Input.action_release("east")
			if d.hero.cooldown<=0:
				var code := KEY_K if punched else KEY_J
				key(code,true)
				key(code,false)
		if d.hero.connected:
			punched = punched or d.hero.strike==d.rules.punch
			kicked = kicked or d.hero.strike==d.rules.kick
		await physics_frame
	Input.action_release("west")
	Input.action_release("east")
	print("FULL ", d.phase," guard ",guarded," ally ",assists," J ",punched," K ",kicked," HP ",lazy.health," ",fire.health," ",su.health)
	check(overlaps==0,"distinct head bars throughout the fight")
	check(assists and punched and kicked and guarded,"cooperative attacks and guard")
	check(d.phase==P.FALL and su.exhausted(),"full health bout ends")
	await setup_room()
	player.position=Vector2(190,169)
	await hold(KEY_Q)
	check(d.phase==P.IDLE and ui.confirming,"Q alone cannot harm original teammate")
	await hold(KEY_ESCAPE)
	await hold(KEY_E)
	check(ui.speaker==ui.residents[0],"friendly E chat")
	await hold(KEY_ESCAPE)
	fire.damage(50,50)
	fire.start_rest(room.chairs.R1,ui.residents[0])
	player.position=Vector2(114,231)
	if not await challenge():
		quit(1)
		return
	check(d.bots.size()==1 and fire.resting and not fire.in_combat and not fire.damage(80,90),"resting ally protected and excluded")
	await setup_room()
	player.position=Vector2(114,231)
	su.damage(70,70)
	su.start_rest(su.chair,ui.residents[1])
	await hold(KEY_Q)
	check(d.phase==P.IDLE and su.resting and not su.damage(1,1),"resting target immune")
	su.stop_rest()
	fire.downed=true
	if await challenge():
		check(d.bots.size()==1 and not fire.in_combat,"downed ally excluded")
	await setup_room()
	player.position=Vector2(114,231)
	room.social.pair(&"huoshan",&"su").favor=50
	if await challenge():
		check(d.bots.size()==2 and fire.friendly(su) and fire.hostile(lazy),"diagonal support without radius cutoff")
	print("TEAMS: ",cases," checks, ",failures," failures")
	quit(failures)
