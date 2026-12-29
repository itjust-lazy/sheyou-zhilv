extends "res://tools/test_npc.gd"

const Duel := preload("res://combat/duel.gd")
const S := preload("res://combat/fighter.gd").State
const P := Duel.Phase
var room
var d
var p

func frames(n: int):
	for i in n:
		await physics_frame

func until(stage: int, limit: int):
	for i in limit:
		if d.phase==stage:
			return true
		await physics_frame
	printerr("Timeout at ",d.phase," player ",p.position," NPC ",d.bot.body.position if d.bot else "none")
	failures += 1
	return false

func start_bout():
	await hold(KEY_Q)
	check(d.phase==P.TAUNT,"Q starts challenge")
	d.brain.rng.seed = 406
	var brain = d.brain
	await hold(KEY_Q)
	await hold(KEY_E)
	check(brain==d.brain and not room.conversation.speaker,"Q, E locked")
	await frames(80)
	await capture("taunt")
	if not await until(P.FIGHT,130):
		return false
	check(d.bot.body.position==Vector2(197,169) and not d.resident.visible,"stood up outside R1")
	check(d.bot.body.get_meta("seat_id")=="R1" and d.bot.sprite.texture.resource_path=="res://art/huoshan_combat.png","fighter carries R1 and correct artwork")
	await frames(10)
	check(d.bot.state==S.FREE and d.bot.sprite.frame%24<2,"standing pose")
	await capture("standing")
	return true

func edge_checks():
	# A full swing must not land twice or hit a target outside its forward half.
	d.hero.strike = d.rules.punch
	p.position = Vector2(150,197)
	for i in range(4):
		d.hero.facing = i
		d.hero.enter(S.ACTIVE,0.075)
		d.hero.connected = false
		var offset: Vector2 = d.hero.DIR[i]*20
		d.bot.body.position = p.position+offset
		check(d.hero.in_range(d.bot),"in front %s"%i)
		d.hero.connected = true
		check(not d.hero.in_range(d.bot),"already hit %s"%i)
		d.hero.connected = false
		d.bot.body.position = p.position-offset
		check(not d.hero.in_range(d.bot),"behind %s"%i)
	d.hero.enter(S.FREE)
	d.hero.cooldown = 0
	d.bot.enter(S.FREE)
	d.bot.body.position = Vector2(128,197)
	d.brain.wait = 3
	d.brain.retreat = 0
	d.brain.guard = 0
	await hold(KEY_J)
	for i in 30:
		if d.hero.state==S.RECOVERY and d.hero.remaining<=0.042: break
		await physics_frame
	await hold(KEY_J)
	await frames(6)
	check(d.hero.state==S.WINDUP,"late buffered second punch")
	await frames(28)
	# Walk from tight chair gaps and wall corners to the original chair.
	d.change_phase(P.RETURN)
	d.bot.body.collision_mask = 1
	for corner in [Vector2(84.08,184),Vector2(216.92,218),Vector2(244,65),Vector2(68.08,340)]:
		d.bot.body.position = corner
		d.brain.routes.repath = 0
		for i in 260:
			if d.phase!=P.RETURN: break
			await physics_frame
		check(d.phase==P.SIT,"route from "+str(corner))
		if d.phase!=P.SIT: print("stuck at ",d.bot.body.position)
		d.change_phase(P.RETURN)
	d.bot.body.collision_mask = 3
	d.change_phase(P.FIGHT)
	d.bot.knock = Vector2.ZERO
	d.hero.knock = Vector2.ZERO
	d.bot.enter(S.FREE)
	d.hero.enter(S.FREE)

func run():
	room = load("res://room.tscn").instantiate()
	root.add_child(room)
	p = room.player
	d = room.duel
	await physics_frame
	# Exercise the original isolated duel by changing only runtime allegiance.
	room.vitals.huoshan.current_team = 1
	room.vitals.su.current_team = 0
	room.vitals.waic.current_team = 0
	room.vitals.pc.current_team = 0
	room.vitals.boss.current_team = 0
	await hold(KEY_Q)
	check(d.phase==P.IDLE,"no distant challenge")
	await hold(KEY_W,100)
	await hold(KEY_D,27)
	await capture("approach")
	await hold(KEY_E)
	await hold(KEY_Q)
	check(room.conversation.speaker!=null and d.phase==P.IDLE,"chat blocks Q")
	await hold(KEY_ESCAPE)
	# Enter the round below full health to detect a hidden reset even on a clean win.
	p.vitals.damage(13,7)
	if not await start_bout():
		quit(1)
		return
	await hold(KEY_Q)
	check(d.phase==P.FIGHT,"no duplicate bout")
	key(KEY_L,true)
	await frames(5)
	check(d.hero.state==S.GUARD,"L guard")
	await hold(KEY_J)
	check(d.hero.state==S.GUARD,"cannot hit from guard")
	var swung := false
	for i in 100:
		if d.bot.state==S.ACTIVE and not swung:
			swung = true
			await capture("huoshan-strike")
		if d.blocked:
			break
		await physics_frame
	check(swung and d.blocked and d.hero.health==92 and d.hero.stamina==99 and d.freeze>0,"guard effect, stop, no damage")
	await capture("block")
	key(KEY_L,false)
	await frames(15)
	check(d.hero.state==S.FREE,"release guard")
	var hp = d.bot.stamina
	key(KEY_J,true)
	await frames(2)
	check(d.hero.state==S.WINDUP and d.bot.stamina==hp,"J windup")
	for i in 14:
		if d.bot.stamina < hp:
			break
		await physics_frame
	check(is_equal_approx(d.bot.stamina,hp-14*0.8) and d.freeze>0,"punch hit")
	await capture("punch")
	var before: Vector2 = d.bot.body.position
	await frames(2)
	check(before==d.bot.body.position,"hitstop freezes motion")
	await frames(23)
	key(KEY_J,false)
	check(is_equal_approx(d.bot.stamina,hp-14*0.8),"one hit per key press")
	# Isolate reach, block geometry and per-swing latching.
	d.brain.wait = 3
	p.position = Vector2(159,205)
	d.bot.body.position = Vector2(115,205)
	d.bot.enter(S.FREE)
	d.hero.enter(S.FREE)
	d.hero.cooldown = 0
	d.hero.knock = Vector2.ZERO
	d.bot.knock = Vector2.ZERO
	hp = d.bot.stamina
	await hold(KEY_J)
	await hold(KEY_K)
	await frames(13)
	check(d.bot.stamina==hp and d.hero.strike==d.rules.punch,"short miss, no early cancel")
	await frames(9)
	check(d.hero.strike==d.rules.punch,"expired early press")
	d.bot.body.position = Vector2(130,205)
	p.position = Vector2(162,205)
	await hold(KEY_K)
	await frames(5)
	check(d.hero.state==S.WINDUP,"K longer startup")
	for i in 15:
		if d.bot.stamina<hp:
			break
		await physics_frame
	check(is_equal_approx(d.bot.stamina,hp-29*0.8) and d.bot.knock.length()>d.rules.punch.push,"K hit and push")
	await capture("kick")
	await frames(39)
	p.position = Vector2(88,186)
	d.bot.body.position = Vector2(88,212)
	await physics_frame
	d.hero.strike = d.rules.kick
	d.hero.connected = false
	d.hero.facing = 0
	d.hero.enter(S.ACTIVE,0.09)
	check(not d.hero.in_range(d.bot),"chair blocks kick")
	d.hero.enter(S.FREE)
	await edge_checks()
	# Complete the round using actual attacks and movement.
	p.position = Vector2(149,205)
	d.bot.body.position = Vector2(126,205)
	d.brain.wait = 0.4
	var did_guard := false
	var did_retreat := false
	for i in 1450:
		if d.phase!=P.FIGHT:
			break
		if d.bot.state==S.GUARD: did_guard = true
		if d.brain.retreat>0: did_retreat = true
		var gap: float = p.position.x-d.bot.body.position.x
		if gap>23: Input.action_press("west")
		else: Input.action_release("west")
		if d.hero.state==S.FREE and d.hero.cooldown<=0 and absf(gap)<28:
			key(KEY_K,true)
			key(KEY_K,false)
		await physics_frame
	Input.action_release("west")
	check(d.phase==P.FALL and d.loser==d.bot,"rival down")
	var won_with := Vector2(d.hero.health,d.hero.stamina)
	check(d.bot.health==0 and d.bot.stamina==0,"rival exhausted")
	print("First bout: ",d.phase," ",d.hero.stamina," / ",d.bot.stamina," guard=",did_guard," retreat=",did_retreat)
	await frames(25)
	await capture("down")
	if not await until(P.RISE,100) or not await until(P.RETURN,100):
		quit(1)
		return
	check(d.bot.health==0 and d.bot.stamina==0 and not d.bot.vitals.resting,"no wake-up reset")
	check(Vector2(p.vitals.health,p.vitals.stamina)==won_with,"no recovery during knockout")
	if not await until(P.IDLE,360):
		quit(1)
		return
	check(Vector2(p.vitals.health,p.vitals.stamina)==won_with,"winner keeps both values")
	check(room.vitals.huoshan.resting and room.vitals.huoshan.health<1,"only R1 begins recovery")
	check(p.is_physics_processing() and room.conversation.residents[0].visible,"back to seat")
	check(room.conversation.residents[0].get_parent()==room.chairs.R1 and d.entrance==room.seat_exit(&"huoshan"),"defeated resident returned to R1")
	p.position = Vector2(187,169)
	await frames(2)
	await hold(KEY_E)
	check(room.conversation.speaker!=null,"chat after recovery")
	await hold(KEY_E)
	await hold(KEY_Q)
	check(d.phase==P.IDLE and room.vitals.huoshan.resting,"rest blocks rematch")
	room.vitals.huoshan.stop_rest()
	if not await start_bout():
		quit(1)
		return
	check(Vector2(d.hero.health,d.hero.stamina)==won_with and d.bot.health>0 and d.bot.health<100,"new round keeps partial values")
	var rival_remaining := Vector2(d.bot.health,d.bot.stamina)
	key(KEY_S,true)
	var strides := {}
	for step in 96:
		await physics_frame
		if d.bot.walking and d.bot.sprite.frame%24 in [2,3]:
			strides[d.bot.sprite.frame%24] = true
			if strides.size()==2 and step>45 and not strides.has("captured"):
				await capture("walking")
				strides["captured"] = true
	key(KEY_S,false)
	await physics_frame
	check(strides.has(2) and strides.has(3),"both walking poses")
	check(strides.has("captured"),"extended pursuit")
	await hold(KEY_A,32)
	var last: Vector2 = d.bot.body.position
	var largest := 0.0
	for i in 1900:
		if d.phase!=P.FIGHT:
			break
		largest = maxf(largest,last.distance_to(d.bot.body.position))
		last = d.bot.body.position
		did_guard = did_guard or d.bot.state==S.GUARD
		did_retreat = did_retreat or d.brain.retreat>0
		await physics_frame
	check(d.phase==P.FALL and d.loser==d.hero,"player down after pursuit")
	var lost_with := Vector2(d.hero.health,d.hero.stamina)
	check(d.hero.vitals.exhausted() and minf(d.hero.health,d.hero.stamina)==0,"health or stamina depleted")
	print("Defeated player's HP / stamina: ",lost_with)
	check(Vector2(d.bot.health,d.bot.stamina)==rival_remaining,"no regeneration in duel")
	check(did_guard and did_retreat,"AI guards and steps back")
	check(largest<3.0,"no teleport")
	print("Second bout: ",d.phase," ",p.position," / ",last," max_step ",largest)
	if not await until(P.RETURN,180):
		quit(1)
		return
	var last_pos:Vector2=p.position
	await hold(KEY_Q)
	check(d.phase==P.RETURN and p.vitals.downed,"no challenge during forced return")
	var longest_step:=0.0
	for frame in 500:
		if p.vitals.resting:break
		longest_step=maxf(longest_step,last_pos.distance_to(p.position))
		last_pos=p.position
		if Vector2(p.vitals.health,p.vitals.stamina)!=lost_with:check(false,"healed while walking")
		await physics_frame
	check(longest_step<5 and p.vitals.resting,"lost player walks home")
	check(p.seated.visible and not p.is_physics_processing() and p.vitals._aligned(p),"auto seat on defeat")
	if not await until(P.IDLE,600):
		quit(1)
		return
	check(p.vitals.resting and p.collision_layer==0,"return does not override seated collision")
	await hold(KEY_E)
	check(p.collision_layer==1 and p.collision_mask==1,"world collision restored")
	check(not room.conversation.busy and p.is_physics_processing(),"controls restored")
	check(p.vitals.health>0 and p.vitals.health<100 and not p.vitals.resting,"only time seated heals")
	p.position = Vector2(187,169)
	p.vitals.damage(100,0)
	await hold(KEY_Q)
	check(d.phase==P.IDLE and not room.conversation.busy,"no challenge at zero")
	print("COMBAT: ",cases," checks, ",failures," failures")
	quit(failures)
