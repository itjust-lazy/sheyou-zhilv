extends "res://tools/test_npc.gd"

const P := preload("res://combat/duel.gd").Phase
const F := preload("res://combat/fighter.gd")
var room
var player
var d
var ui
var actor
var pc

func setup(id: StringName):
	if room:
		room.queue_free()
		await process_frame
	room=load("res://room.tscn").instantiate()
	# This fixture covers the original 2v3 fight. test_boss uses all six.
	room.roommates=room.roommates.filter(func(data): return data.character_id!=&"boss")
	room.choose_player(id)
	root.add_child(room)
	await physics_frame
	player=room.player
	ui=room.conversation
	d=room.duel
	pc=room.vitals.pc
	for npc in ui.residents:
		if npc.vitals==pc:actor=npc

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
	check(pc.character_id==&"pc" and pc.seat_id=="R3" and pc.chair==room.chairs.R3 and pc.initial_team==2,"R3 and right team")
	check(pc.friendly(room.vitals.lazy) and pc.friendly(room.vitals.huoshan) and pc.hostile(room.vitals.su),"PC allegiance")
	check(actor.visible and actor.facing==2 and actor.get_parent()==pc.chair,"PC seated facing desk")
	check(room.bars.size()==5 and room.bars.back().stats==pc,"PC bar")
	var poses:={}
	for i in 200:
		poses[actor.frame]=true
		await physics_frame
	check(poses.size()==3,"breathing and blinking")
	await hold(KEY_W,55)
	await hold(KEY_D,27)
	await hold(KEY_E)
	check(ui.speaker==actor and actor.facing==3 and not player.vitals.resting,"PC E dialogue")
	await capture("pc-dialogue")
	await hold(KEY_E)
	await hold(KEY_Q)
	check(d.phase==P.IDLE and ui.confirming and not player.sit_down(pc.chair),"allied Q requires confirmation and no stolen seat")
	await hold(KEY_ESCAPE)
	check(not pc.start_rest(room.chairs.R2,actor),"PC cannot use Lazy's chair")
	player.position=Vector2(114,231)
	if not await begin():
		quit(1)
		return
	var helper=d.bots.back()
	check(helper.vitals==pc and pc.in_combat and d.participants.size()==5,"supports right team")
	check(d.nearest_enemy(helper).vitals.hostile(pc),"opponent only")
	var before:=Vector2(pc.health,pc.stamina)
	d.hero.strike=d.rules.punch
	d.impact(d.hero,helper)
	helper.take_hit(d.hero)
	check(before==Vector2(pc.health,pc.stamina) and helper.knock==Vector2.ZERO,"friendly fire suppressed")
	await setup(&"su")
	player.position=Vector2(186,232)
	await physics_frame
	check(ui.nearby==actor and ui.show_challenge,"PC available to other team")
	if not await begin():
		quit(1)
		return
	check(d.bot.vitals==pc and d.bot.sprite.texture==actor.profile.combat_sheet,"PC combat sheet")
	var walked:=false
	var attacked:=false
	var overlap:=false
	var step_max:=0.0
	var last:Vector2=d.bot.body.position
	for step in 3400:
		if d.phase!=P.FIGHT:break
		if step==1:key(KEY_L,true)
		if step==76:key(KEY_L,false)
		if step==20:await capture("pc-fight")
		if d.bot.walking: walked=true
		if d.bot.state==F.State.ACTIVE and not attacked:
			attacked=true
			await capture("pc-strike")
		if step>76 and d.hero.ready_to_move() and d.hero.cooldown<=0 and d.hero.vitals.can_act():
			key(KEY_K,true)
			key(KEY_K,false)
		for a in 5:
			for j in a:
				if Rect2(room.bars[a].position,Vector2(42,21)).intersects(Rect2(room.bars[j].position,Vector2(42,21))):overlap=true
		step_max=maxf(step_max,last.distance_to(d.bot.body.position))
		last=d.bot.body.position
		await physics_frame
	key(KEY_L,false)
	print("PC HP ",pc.health," step ",step_max," phase ",d.phase)
	check(d.phase==P.FALL and attacked and walked and step_max<3,"full bout and movement")
	check(not overlap,"five distinct bars")
	before=Vector2(pc.health,pc.stamina)
	if not await wait_for(P.SIT,700):
		quit(1)
		return
	if pc.resting:
		check(pc._aligned(actor) and pc.health>=before.x and pc.stamina>=before.y,"early knockout rests on chair")
	else:
		check(before==Vector2(pc.health,pc.stamina),"no healing until seated")
	await wait_for(P.IDLE,80)
	check(actor.visible and actor.get_parent()==room.chairs.R3 and pc.resting,"R3 return")
	check(not pc.damage(50,50) and not pc.available(),"rest invincibility")
	OS.delay_msec(200)
	await process_frame
	await process_frame
	check(pc.health>before.x and pc.stamina>before.y and not pc.full(),"gradual recovery at R3")
	await capture("pc-return")
	await setup(&"lazy")
	pc.damage(50,50)
	check(pc.start_rest(pc.chair,actor),"R3 rest")
	player.position=Vector2(114,231)
	if await begin():
		check(pc.resting and not pc.in_combat and d.participants.size()==4,"resting PC excluded")
	print("PC: ",cases," checks, ",failures," failures")
	quit(failures)
