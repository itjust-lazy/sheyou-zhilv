extends "res://tools/test_boss.gd"

const A:=&"lazy"
const B:=&"su"
const OTHERS:=[&"huoshan",&"waic",&"pc",&"boss"]
var r
var v
var actors:={}
var timed:=false

# Each entry expresses a bystander's affinity difference, never a team or a mode.
func start(diffs:Array):
	await setup(A)
	r=room.social
	v=room.vitals
	actors.clear()
	for i in 4:
		var id=OTHERS[i]
		r.pair(id,A).favor=diffs[i]
		r.pair(id,B).favor=0
	player.position=room.seat_exit(B)
	await hold(KEY_Q)
	check(d.phase==P.TAUNT and not d.bout.taunt.is_empty() and not d.bout.reply.is_empty(),"Q directly to exchange")
	if not await wait_for(P.FIGHT,230):return
	for f in d.participants:
		actors[f.vitals.character_id]=f
		if f.rival:
			# Hold AI still to control hit timing independently of automated full fights.
			f.brain.wait=600
			f.brain.guard=600
	check(actors.size()==2+diffs.size()-diffs.count(0),"only stronger preferences")
	for i in 4:
		var id=OTHERS[i]
		var side:int=0 if not diffs[i] else (v.lazy.battle_side if diffs[i]>0 else v.su.battle_side)
		check(v[id].display_team==side and v[id].battle_side==side and v[id].in_combat==(side!=0) and actors.has(id)==(side!=0),"side "+id)
	check(v.lazy.hostile(v.su) and v.lazy.battle_side!=0,"opposed")
	check(r.favor(A,B)==0 and not r.pair(A,B).conflict and not d.bout.settled,"unsettled")

func knock(attacker,defender):
	var f=actors[attacker]
	var t=actors[defender]
	t.vitals.health=1
	t.vitals.stamina=1
	t.enter(F.State.FREE)
	f.strike=d.rules.punch
	d.impact(f,t)
	check(t.vitals.downed and t.vitals.health==0 and not t.vitals.can_act(),"down "+defender)

func seated(id):
	var f=actors[id]
	var last:Vector2=f.body.position
	var stepped:=false
	for i in 420:
		if f.vitals.resting:break
		if f.vitals.health!=0 or last.distance_to(f.body.position)>3:
			check(false,"healing before seat or discontinuity "+id)
			break
		if last.distance_to(f.body.position)>0.2:stepped=true
		last=f.body.position
		await physics_frame
	check(stepped and f.vitals.resting and f.vitals._aligned(f.vitals._occupant),"returns on foot to own seat "+id)
	check(not f.vitals.damage(80,80) and not f.vitals.can_act(),"rest invulnerable")
	check(f.vitals.battle_side==d.bout.sides[id] and d.phase==P.FIGHT,"retains side on chair")

func rotation():
	await start([50,-10,0,0])
	var side_a:int=v.lazy.battle_side
	var side_b:int=v.su.battle_side
	r.add(A,&"huoshan",-70)
	check(v.huoshan.friendly(v.lazy) and not v.huoshan.hostile(v.lazy),"locked despite changed relationship")
	actors.huoshan.strike=d.rules.punch
	d.impact(actors.huoshan,d.hero)
	check(v.lazy.health==v.lazy.max_health and not actors.huoshan.in_range(d.hero),"same side protected")
	d.hero.body.position=Vector2(140,237)
	d.bot.body.position=Vector2(163,237)
	await capture("freefight-start")
	knock(A,B)
	knock(&"waic",A)
	var t0:=Time.get_ticks_msec()
	await seated(B)
	await seated(A)
	check(player.seated.visible and actors.su.resident.visible,"real sitting animations")
	var before:Vector2=player.position
	for input in [KEY_Q,KEY_E,KEY_J,KEY_K,KEY_L,KEY_D]:await hold(input)
	check(player.position==before and v.lazy.resting and not ui.speaker and not d.buffered,"chair cannot be bypassed")
	check(d.nearest_enemy(actors.waic)==actors.huoshan and d.nearest_enemy(actors.huoshan)==actors.waic,"both initiators out, helpers fight on")
	if OS.get_cmdline_user_args().has("capture"):
		for id in [B,A]:v[id]._last_usec-=int(25*30000000/v[id].max_health)
		for i in 3:await physics_frame
		await capture("freefight-rest")
	check(r.favor(A,B)==0 and r.advantage(A,B)==0 and v.su.loyalty==60,"no early credit")
	if timed:
		var stamp:=Time.get_ticks_usec()
		var initial:float=v.lazy.health
		while v.lazy.resting and Time.get_ticks_usec()-stamp<17000000:
			await physics_frame
		var measured:float=(Time.get_ticks_usec()-stamp)/1000000.0
		print("Real seconds to 50: ",measured," from ",initial," HP, now ",v.lazy.health)
		check(absf(measured-(50-initial)*30/v.lazy.max_health)<0.25,"wall clock half recovery")
	else:
		for id in [B,A]:v[id]._last_usec-=int((48-v[id].health)*30000000/v[id].max_health)
		for i in 5:await physics_frame
		check(v.lazy.resting and v.su.resting and v.lazy.health>=48 and v.lazy.health<50,"below threshold")
		for id in [B,A]:v[id]._last_usec-=650000
	for i in (480 if timed else 40):
		if v.lazy.can_act() and v.su.can_act():break
		await physics_frame
	print("Rotation ",Time.get_ticks_msec()-t0," ms, ",v.lazy.health," / ",v.su.health)
	check(v.lazy.can_act() and v.su.can_act() and v.lazy.health>=50 and v.lazy.health<52 and v.su.health>=50 and v.su.health<52,"player and NPC rejoin")
	check(v.lazy.battle_side==side_a and v.su.battle_side==side_b and not player.seated.visible and not actors.su.resident.visible,"same side and correct sprites")
	check(d.participants.size()==4 and player.collision_layer==2 and player.collision_mask==3,"no duplicate or ghost")
	await hold(KEY_J)
	check(d.hero.state==F.State.WINDUP,"control restored on rejoin")
	await capture("freefight-rejoin")
	knock(A,B)
	knock(A,&"waic")
	check(d.phase==P.FALL and d.bout.winner==side_a and not d.bout.settled,"elimination despite neutral spectators")
	if not await wait_for(P.IDLE,540):return
	check(r.favor(A,B)==-20 and r.advantage(A,B)==10 and r.advantage(A,&"waic")==10,"repeated opponent counted once")
	check(v.lazy.loyalty==65 and v.su.loyalty==55 and v.pc.loyalty==60,"joint outcome once, neutral unchanged")
	check(v.lazy.battle_side==0 and v.su.battle_side==0 and v.pc.display_team==2 and v.boss.display_team==1 and v.su.resting and not v.lazy.resting,"normal recovery")
	d.bout.settle(side_b)
	check(r.advantage(A,B)==10 and v.lazy.loyalty==65,"cannot settle twice")

func wipe_while_seated():
	await start([40,0,0,0])
	var side:int=v.su.battle_side
	knock(B,A)
	await seated(A)
	knock(B,&"huoshan")
	check(d.phase==P.FALL and d.bout.winner==side,"seated members do not prevent loss")
	v.lazy._last_usec-=16000000
	if not await wait_for(P.IDLE,500):return
	check(v.lazy.resting and v.lazy.health>=50 and not v.lazy.in_combat and not v.lazy.downed,"no late rejoin")
	await hold(KEY_E)
	check(player.is_physics_processing() and player.collision_layer==1 and not v.lazy.resting,"normal E after battle")

func draw_case():
	await start([0,0,0,0])
	d.hero.body.position=Vector2(143,245)
	d.bot.body.position=Vector2(161,245)
	for f in [d.hero,d.bot]:
		f.vitals.health=1
		f.vitals.stamina=1
		f.strike=d.rules.punch
		f.enter(F.State.ACTIVE,0.1)
		f.facing=2 if f==d.hero else 3
	await physics_frame
	await physics_frame
	check(d.phase==P.FALL and d.bout.winner==0 and v.lazy.downed and v.su.downed,"same frame mutual strikes")
	for i in 32:await physics_frame
	await capture("freefight-draw")
	if not await wait_for(P.IDLE,480):return
	check(d.bout.settled and r.advantage(A,B)==0 and v.lazy.loyalty==60 and v.su.loyalty==60 and r.favor(A,B)==-20,"draw penalties, no winner bonus")
	check(ui.notices[0][1]=="平局" and v.lazy.resting and v.su.resting,"draw feedback, both at home")

func autonomous():
	await setup(A)
	for id in OTHERS:
		room.social.pair(id,A).favor=-15
		room.social.pair(id,B).favor=10
	player.position=room.seat_exit(B)
	if not await begin():return
	var enemy_side:int=d.bot.team
	check(d.bots.size()==5 and d.bots.all(func(n):return n.team==enemy_side),"all five NPCs face solo player")
	for i in 1800:
		if d.phase!=P.FIGHT:break
		await physics_frame
	check(d.phase==P.FALL and d.bout.winner==enemy_side and player.vitals.exhausted(),"AI-only offense ends without input")
	if not await wait_for(P.IDLE,640):return
	check(player.vitals.resting and d.bout.settled and not d.bout.contacts.is_empty(),"walk back after solo loss")
	await hold(KEY_E)
	check(player.is_physics_processing() and not ui.busy and not room.social.locked,"free movement and interaction restored")

func run():
	timed=OS.get_cmdline_user_args().has("timed")
	await rotation()
	if not timed:
		await autonomous()
		await wipe_while_seated()
		await draw_case()
		for diffs in [[-40,0,0,0],[10,10,10,10],[-10,-10,-10,-10],[40,-40,40,-40],[5,5,0,-5]]:
			await start(diffs)
			var side:int=v.lazy.battle_side
			if diffs.count(10)==4:await capture("freefight-uneven")
			for f in d.bots:
				if f.vitals.battle_side!=side:knock(A,f.vitals.character_id)
			check(d.phase==P.FALL and d.bout.winner==side,"eliminate "+str(diffs))
			await wait_for(P.IDLE,580)
			check(r.advantage(A,B)==10 and r.favor(A,B)==-20 and d.bout.settled,"one result "+str(diffs))
	print("FREE FIGHT: %d checks, %d failures"%[cases,failures])
	quit(int(failures>0))
