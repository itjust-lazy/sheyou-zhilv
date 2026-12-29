extends "res://tools/test_npc.gd"

const P := preload("res://combat/duel.gd").Phase
const F := preload("res://combat/fighter.gd")
const SEATS := {&"waic":"L1", &"boss":"L2", &"su":"L3", &"huoshan":"R1", &"lazy":"R2", &"pc":"R3"}
var room
var player
var d
var ui
var actor
var boss

func setup(id: StringName):
	if room:
		room.queue_free()
		await process_frame
	room=load("res://room.tscn").instantiate()
	room.choose_player(id)
	root.add_child(room)
	await physics_frame
	player=room.player
	ui=room.conversation
	d=room.duel
	boss=room.vitals.boss
	for npc in ui.residents:
		if npc.vitals==boss:actor=npc

func wait_for(stage,limit):
	for i in limit:
		if d.phase==stage:return true
		await physics_frame
	check(false,"phase timeout %d current %d"%[stage,d.phase])
	return false

func begin():
	await hold(KEY_Q)
	if not await wait_for(P.FIGHT,210):return false
	for i in d.bots.size():d.bots[i].brain.rng.seed=301+i
	return true

func run():
	await setup(&"lazy")
	for id in SEATS:
		var v=room.vitals[id]
		var left:bool=SEATS[id].begins_with("L")
		check(v.character_id==id and v.seat_id==SEATS[id] and v.chair==room.chairs[SEATS[id]],"seat "+id)
		check(v.initial_team==(1 if left else 2) and v.initial_team==v.current_team,"team "+id)
		for other in SEATS:
			if other==id:continue
			var same:bool=left==SEATS[other].begins_with("L")
			check(v.friendly(room.vitals[other])==same and v.hostile(room.vitals[other])!=same,"relations %s %s"%[id,other])
	check(actor.visible and actor.facing==3 and actor.get_parent()==boss.chair,"L2 seated facing left")
	check(room.bars.size()==6 and room.bars.back().stats==boss,"six overhead bars")
	var poses:={}
	for i in 200:
		poses[actor.frame]=true
		await physics_frame
	check(poses.size()==3,"seated breathe and blink")
	await hold(KEY_W,78)
	await hold(KEY_A,26)
	check(ui.nearby==actor and ui.show_challenge and not ui.busy,"approach L2")
	await hold(KEY_E)
	check(ui.speaker==actor and actor.facing==2 and not player.vitals.resting,"talk with BOSS")
	await capture("boss-dialogue")
	await hold(KEY_E)
	check(actor.facing==3 and not player.sit_down(boss.chair),"no other occupant")
	check(not boss.start_rest(room.chairs.L3,actor),"BOSS cannot rest elsewhere")
	if not await begin():
		quit(1)
		return
	check(d.participants.size()==6 and d.bot.vitals==boss and d.bot.sprite.texture==actor.profile.combat_sheet,"3v3 starts with BOSS")
	for fighter in d.participants:
		check(fighter.vitals.hostile(d.nearest_enemy(fighter).vitals),"enemy target only")
	var walked:=false
	var attacked:=false
	var overlaps:=0
	var step_max:=0.0
	var last:Vector2=d.bot.body.position
	var seen:={}
	for step in 3600:
		if d.phase!=P.FIGHT:break
		if step==1:key(KEY_L,true)
		if step==72:key(KEY_L,false)
		if step==12:await capture("boss-teams")
		if d.bot.walking: walked=true
		seen[d.bot.sprite.frame%24]=true
		if d.bot.state==F.State.ACTIVE and not attacked:
			attacked=true
			await capture("boss-strike")
		if step>72 and d.hero.ready_to_move() and d.hero.cooldown<=0 and d.hero.vitals.can_act():
			var k:=KEY_K if (step/60)%2 else KEY_J
			key(k,true)
			key(k,false)
		for a in 6:
			for j in a:
				if Rect2(room.bars[a].position,Vector2(42,21)).intersects(Rect2(room.bars[j].position,Vector2(42,21))):overlaps+=1
		step_max=maxf(step_max,last.distance_to(d.bot.body.position))
		last=d.bot.body.position
		await physics_frame
	key(KEY_L,false)
	print("BOSS HP ",boss.health," step ",step_max," phase ",d.phase," overlaps ",overlaps," poses ",seen.keys())
	check(d.phase==P.FALL and attacked and walked and step_max<3,"NPC walk and strike")
	check(overlaps==0,"distinct bars")
	var before:=Vector2(boss.health,boss.stamina)
	if not await wait_for(P.SIT,700):
		quit(1)
		return
	if boss.resting:
		check(boss._aligned(actor) and boss.health>=before.x and boss.stamina>=before.y,"early knockout rests on chair")
	else:
		check(before==Vector2(boss.health,boss.stamina),"no healing during return")
	await wait_for(P.IDLE,80)
	check(actor.visible and actor.get_parent()==room.chairs.L2 and boss.resting,"rest after returning to L2")
	check(not boss.damage(80,80) and not boss.available(),"rest immunity")
	OS.delay_msec(200)
	await process_frame
	await process_frame
	check(boss.health>before.x and boss.stamina>before.y and not boss.full(),"linear recovery starts")
	await capture("boss-return")
	await setup(&"su")
	player.position=room.seat_exit(&"boss")
	await hold(KEY_Q)
	check(d.phase==P.IDLE and ui.confirming,"SU needs confirmation to challenge BOSS")
	await hold(KEY_ESCAPE)
	player.position=Vector2(186,232)
	if await begin():
		var partner=d.bots.back()
		check(partner.vitals==boss and boss.in_combat and d.participants.size()==6,"BOSS helps SU")
		before=Vector2(boss.health,boss.stamina)
		d.hero.strike=d.rules.punch
		d.impact(d.hero,partner)
		partner.take_hit(d.hero)
		check(before==Vector2(boss.health,boss.stamina) and partner.knock==Vector2.ZERO,"no friendly damage or knockback")
	await setup(&"lazy")
	boss.damage(60,60)
	check(boss.start_rest(boss.chair,actor),"L2 rest")
	player.position=room.seat_exit(&"boss")
	await hold(KEY_Q)
	check(d.phase==P.IDLE and not ui.show_challenge,"rest cannot be interrupted")
	player.position=Vector2(114,231)
	if await begin():
		check(boss.resting and not boss.in_combat and d.participants.size()==5,"resting BOSS excluded")
	print("BOSS: ",cases," checks, ",failures," failures")
	quit(failures)
