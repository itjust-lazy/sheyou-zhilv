extends "res://tools/test_skills.gd"

func arena():
	await start(&"boss")
	var spots:=[Vector2(111,99),Vector2(189,99),Vector2(115,314),Vector2(186,315),Vector2(140,300)]
	for i in d.bots.size():
		var bot=d.bots[i]
		bot.body.position=spots[i]
		bot.enter(F.State.GUARD)
		bot.brain.guard=90
		bot.brain.wait=90
	enemy.body.position=BASE+Vector2(34,0)
	enemy.facing=2

func draw_socks():
	await cast()
	check(h.state==F.State.CAST and h.duration==0.5 and h.vitals.drawing_socks,"half-second draw")
	await frames(20)
	await pic("socks-draw")
	check(not h.tech.dancing() and player.position==BASE,"stationary windup")
	for i in 14:
		if h.tech.dancing():break
		await physics_frame
	check(h.tech.buff==5 and h.vitals.dance_left==5 and not h.vitals.drawing_socks,"five seconds")
	await pic("socks-ready")

func player_test():
	await arena()
	check(h.vitals.seat_id=="L2" and h.vitals.health==100 and h.stamina==110,"identity and base")
	h.vitals.rage=99
	await hold(KEY_I)
	check(h.state==F.State.FREE,"undercharged")
	h.vitals.gain(1)
	check(h.sprite.material!=null,"glow")
	await draw_socks()
	h.vitals.gain(50)
	h.vitals.rage=100
	check(h.vitals.rage==0 and not h.tech.begin(h),"no accumulation or stacking")
	h.move_body(Vector2.RIGHT,82,1.0/60)
	check(is_equal_approx(h.body.velocity.length(),82*1.10*1.1),"buff movement")
	player.position=BASE
	extra.body.position=BASE+Vector2(24,21)
	extra.facing=0
	for victim in [enemy,extra]:
		victim.strike=d.rules.punch
		victim.enter(F.State.RECOVERY,0.5)
	friend.body.position=BASE+Vector2(21,-18)
	var hp1:float=enemy.health
	var hp2:float=extra.health
	var cost:float=h.stamina
	var third
	for bot in d.bots:
		if bot!=enemy and bot!=extra and bot.team!=h.team:third=bot
	third.body.position=BASE+Vector2(-36,0)
	await hold(KEY_J)
	check(h.sweeping() and h.tech.hand==1 and is_equal_approx(h.duration,0.09/1.05/1.5),"J faster draw")
	check(h.stamina==cost-1.5 and is_equal_approx(h.strike.reach,24*1.15*1.35),"one discounted cost, extended reach")
	check(h.covers(Vector2(37,0)) and not h.covers(Vector2(38,0)),"edge")
	for i in 9:
		if d.freeze>0:break
		await physics_frame
	print(h.tech.victims," ",enemy.health," vs ",hp1," ",extra.health," vs ",hp2," blocked ",d.blocked)
	check(h.tech.victims.size()==2 and enemy.health==hp1-17 and extra.health==hp2-17,"two targets hit")
	check(friend.health==friend.vitals.max_health and third.health==third.vitals.max_health,"no allies or behind")
	check(h.vitals.rage==0 and h.vitals.dance_left>0 and not h.in_range(enemy),"no rage and no duplicate")
	await pic("socks-hit")
	await frames(5)
	await pic("socks-arc")
	await frames(12)
	check(enemy.health==hp1-17 and extra.health==hp2-17,"one hit per sweep")
	check(h.cooldown<=0 and h.state==F.State.FREE,"short recovery")
	await hold(KEY_J)
	check(h.tech.hand==-1 and h.tech.victims.is_empty() and h.stamina==cost-3,"second hand")
	await frames(7)
	await pic("socks-left")
	await frames(18)
	check(h.vitals.rage==0 and h.tech.hand==-1,"no passive repeated swing")
	var before:float=h.stamina
	await hold(KEY_K)
	check(h.strike==d.rules.kick and not h.sweeping() and is_equal_approx(h.duration,0.185/1.05) and h.stamina==before-3,"kick unmodified")
	await frames(50)
	key(KEY_L,true)
	await frames(2)
	check(h.state==F.State.GUARD,"L guard")
	before=h.stamina
	enemy.strike=d.rules.punch
	enemy.body.position=player.position+F.DIR[h.facing]*22
	d.impact(enemy,h)
	check(h.vitals.rage==0 and h.health==100 and h.stamina==before-4,"guard standard, rage locked")
	key(KEY_L,false)
	await frames(16)
	d.impact(enemy,h)
	check(h.health<100 and h.vitals.rage==0 and h.tech.dancing(),"vulnerable throughout")
	await frames(20)
	await pic("socks-clock")
	for i in 320:
		if not h.tech.dancing():break
		await physics_frame
	check(not h.tech.dancing() and h.vitals.dance_left==0 and not h.fx.visible,"clock and art removed")
	h.move_body(Vector2.RIGHT,82,1.0/60)
	check(is_equal_approx(h.body.velocity.length(),82*1.1),"speed restored")
	before=h.stamina
	await hold(KEY_J)
	check(h.strike==d.rules.punch and h.stamina==before and is_equal_approx(h.duration,0.09/1.05),"J restored")
	check(is_equal_approx(h.reach(h.strike),27.6) and h.base_damage(h.strike)==14,"normal stats restored")
	h.vitals.gain(10)
	check(h.vitals.rage==10,"can build rage again")

func npc_test():
	await start(&"lazy",&"boss")
	reset_actor(enemy)
	enemy.vitals.rage=100
	enemy.body.position=BASE+Vector2(65,0)
	check(not enemy.tech.wants(enemy,h),"wait for range")
	enemy.body.position=BASE+Vector2(31,0)
	enemy.brain.wait=0
	await frames(2)
	check(enemy.state==F.State.CAST and enemy.vitals.rage==0,"NPC casts")
	await frames(31)
	check(enemy.tech.dancing() and enemy.sweeping(),"NPC selects J")
	await frames(20)
	check(h.health==105-roundi(14*1.2*0.78) and enemy.vitals.rage==0,"NPC lands a swing")
	enemy.vitals.health=1
	h.strike=d.rules.punch
	d.impact(h,enemy)
	check(enemy.vitals.downed and not enemy.tech.dancing() and enemy.vitals.dance_left==0 and d.phase==P.FIGHT,"down ends buff before team loses")

func end_test():
	await arena()
	await draw_socks()
	for f in d.bots:
		if f.team!=h.team:
			f.vitals.health=1
			f.enter(F.State.FREE)
			h.strike=d.rules.punch
			d.impact(h,f)
	check(d.phase==P.FALL and h.vitals.dance_left==0 and not h.tech.dancing(),"battle end removes buff")
	await wait_for(P.IDLE,500)
	check(not player.vitals.in_combat and player.vitals.dance_left==0 and player.vitals.rage==0,"clean return")

func expiry_test():
	await arena()
	await draw_socks()
	while h.tech.buff>0.02:await physics_frame
	check(h.tech.dancing() and h.tech.buff<0.02,"still active before five seconds")
	h.attack(d.rules.punch)
	await frames(1)
	check(not h.tech.dancing() and h.tech.hand==0 and h.strike==d.rules.punch and h.state!=F.State.ACTIVE,"expiration cancels last swing")
	await frames(16)
	check(enemy.health==enemy.vitals.max_health and not h.fx.visible,"no late damage or ghost")

func no_stunlock():
	await arena()
	await draw_socks()
	h.attack(d.rules.punch)
	enemy.enter(F.State.FREE)
	d.impact(h,enemy)
	check(enemy.state==F.State.HIT and enemy.duration==0.09,"short stun")
	enemy.tick(0.2)
	h.enter(F.State.FREE)
	h.attack(d.rules.punch)
	d.impact(h,enemy)
	check(enemy.state==F.State.FREE and enemy.health==enemy.vitals.max_health-34,"damage but no repeated stun")
	h.body.position=Vector2(108,197)
	h.facing=3
	h.enter(F.State.FREE)
	h.attack(d.rules.punch)
	h.enter(F.State.ACTIVE,0.05)
	enemy.body.position=Vector2(89,198)
	check(not h.in_range(enemy),"furniture blocks swings")

func run():
	await player_test()
	await npc_test()
	await end_test()
	await expiry_test()
	await no_stunlock()
	print("SOCKS: %d checks, %d failures"%[cases,failures])
	quit(int(failures>0))
