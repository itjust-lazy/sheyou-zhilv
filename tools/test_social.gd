extends "res://tools/test_boss.gd"

const Bout := preload("res://social/bout.gd")
const A := &"lazy"
const B := &"su"
const H := &"huoshan"
const X := &"boss"
var r
var v

func fresh():
	await setup(A)
	r=room.social
	v=room.vitals

func verify_initial():
	check(r.pairs.size()==15,"15 pairs")
	for id in SEATS:
		check(v[id].loyalty==60 and v[id].role=="original","original "+id)
		for other in SEATS:
			if id==other:continue
			var value:=40 if SEATS[id][0]==SEATS[other][0] else 0
			check(r.favor(id,other)==value and r.advantage(id,other)==0,"pair "+id+other)
		for event in ["chat","taunt","reply","mood0","mood1","mood2","mood3","mood4","ally","ally_no","peace","peace_no","subject","subject_no","apology","apology_no","betray","betrayed","win","lose","draw","leave","special","team","wavering","outmatched"]:
			var pool:Array=r.VOICES.data[id][event]
			check(pool.size()>=(15 if event=="chat" else (10 if event in ["taunt","reply"] else 2)) and r.line(id,event)!=r.line(id,event),str(id," ",event))
	for level in 5:
		for n in [[-100,-60],[-59,-20],[-19,19],[20,59],[60,100]][level]:
			check(r.tier(n)==level,"tier "+str(n))
	r.add(A,B,200)
	check(r.favor(B,A)==100 and r.favor(A,H)==40,"positive clamp and independence")
	r.add(B,A,-250)
	check(r.favor(A,B)==-100,"negative clamp")
	for i in 7:r.triumph(A,B)
	check(r.advantage(A,B)==50 and r.advantage(B,A)==-50,"signed clamp")
	for i in 11:r.triumph(B,A)
	check(r.advantage(A,B)==-50,"reverse clamp")
	r.loyal(A,180)
	check(v.lazy.loyalty==100,"loyalty max")
	r.loyal(A,-200)
	check(v.lazy.loyalty==0,"loyalty min")

func click_button(index:int):
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=root.get_final_transform()*ui.option_rect(index).get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		root.push_input(event,false)
	await physics_frame

func conversation():
	player.position=Vector2(114,231)
	await hold(KEY_E)
	check(ui.speaker==ui.residents[1] and r.favor(A,B)==2,"E chat SU")
	var first:String=ui.speech
	await hold(KEY_1)
	check(ui.speech!=first and r.favor(A,B)==2 and r.remaining(B,A,"chat") in [29,30],"chat switches without farming")
	await click_button(1)
	check(r.favor(B,A)==7,"mouse friendly chat")
	await hold(KEY_2)
	check(r.favor(B,A)==7 and r.remaining(B,A,"special")>0,"special separate cooldown")
	await hold(KEY_3)
	await hold(KEY_3)
	check(r.favor(A,B)==17 and r.remaining(B,A,"apology") in [59,60],"apology cooldown")
	r.pair(A,B).conflict=true
	await hold(KEY_4)
	check(not r.pair(A,B).conflict,"peace cleared")
	await hold(KEY_5)
	check(v.su.current_team==1 and ui.speech in r.VOICES.data.su.ally_no,"unavailable feedback")
	r.add(A,B,43)
	check(v.su.current_team==1 and r.reason(A,B,"ally")=="","manual only at 60")
	await click_button(4)
	check(v.su.role=="ally" and v.su.loyalty==80 and v.su.current_team==2 and v.su.seat_id=="L3","invited")
	await capture("social-ally")
	r.loyal(B,-5)
	await hold(KEY_5)
	check(v.su.loyalty==75,"cannot reset loyalty by repeated invitation")
	await hold(KEY_E)
	await hold(KEY_Q)
	check(ui.confirming,"invitation immediately changes Q")
	await hold(KEY_ESCAPE)
	check(not ui.speaker and d.phase==P.IDLE and r.favor(A,B)==60 and v.su.loyalty==75,"cancel does nothing")
	r.pair(A,B).until.chat=0
	check(r.interact(B,A,"chat").ok and r.favor(A,B)==62,"cooldown expiry")

func reconcile():
	r.add(A,B,-80)
	r.pair(A,B).conflict=true
	check(not r.interact(A,B,"peace").ok,"enemy cannot reconcile")
	for i in 2:
		r.pair(A,B).until.apology=0
		for seed_value in 50:
			r.rng.seed=seed_value
			if r.rng.randf()>=0.75:
				r.rng.seed=seed_value
				break
		check(not r.interact(A,B,"apology").ok and r.remaining(A,B,"apology")>0,"refusal")
	r.pair(A,B).until.apology=0
	check(r.interact(A,B,"apology").ok and r.favor(A,B)==-70 and r.pair(A,B).refusals==0,"guaranteed acceptance")
	r.add(A,B,50)
	check(not r.interact(A,B,"peace").ok,"-20 locked")
	r.add(A,B,1)
	check(r.interact(A,B,"peace").ok and not r.pair(A,B).conflict,"-19 reconciled")

func submission():
	for i in 3:
		var round_=Bout.new(r)
		round_.open(A,B,[],false)
		for n in 5:round_.contact(A,B,false)
		round_.settle(round_.sides[A])
		round_.settle(round_.sides[B])
		for id in [A,B]:v[id].set_combat(false)
		r.locked=false
		check(r.advantage(A,B)==10*(i+1) and r.favor(A,B)==-20*(i+1),"single verdict "+str(i))
		if i<2:check(not r.interact(A,B,"subject").ok,"not yet")
	player.position=Vector2(114,231)
	await hold(KEY_E)
	await hold(KEY_6)
	check(v.su.recruiter==A and v.su.role=="subject" and v.su.loyalty==40 and r.same(A,B) and r.favor(A,B)==-58,"submission independent of affection")
	await capture("social-subject")
	await hold(KEY_ESCAPE)

func rebellion():
	for i in 3:r.triumph(B,H)
	check(r.interact(B,H,"subject").ok,"NPC as recruiter")
	r.add(A,H,40)
	var duel_=Bout.new(r)
	duel_.open(A,B,[ui.residents[0]],false)
	check(duel_.sides[H]==duel_.sides[A] and v.huoshan.current_team==1,"preference overrides long team")
	duel_.contact(H,B,false)
	duel_.settle(duel_.sides[A])
	check(r.advantage(B,H)==20 and v.huoshan.loyalty==25 and v.huoshan.current_team==1,"subject beats recruiter")
	r.triumph(H,B)
	check(r.departures().is_empty(),"ten still holds")
	r.triumph(H,B)
	v.huoshan.loyalty=35
	check(r.departures().is_empty(),"35 still holds")
	v.huoshan.loyalty=34
	check(r.departures()==[H] and v.huoshan.current_team==0,"subject leaves")

func support():
	var round_=Bout.new(r)
	r.add(&"pc",B,40)
	check(round_.preference(&"pc",A,B)==&"","tie neutral")
	round_.open(A,B,ui.residents.slice(0,1)+ui.residents.slice(2),false)
	check(not round_.sides.has(&"pc") and r.favor(A,B)==0,"no early penalty")
	check(not r.interact(A,B,"chat").ok,"no social actions during fight")
	round_.contact(A,B,false)
	round_.contact(H,B,true)
	check(r.favor(A,H)==40 and v.lazy.loyalty==60,"block not aid")
	for i in 4:round_.contact(H,B,false)
	check(round_.assists.size()==1 and r.favor(A,H)==40 and r.favor(H,B)==0 and v.lazy.loyalty==60,"record only, no early rewards")
	round_.contact(B,A,false)
	round_.settle(round_.sides[A])
	check(r.favor(A,H)==50 and r.favor(H,B)==-10 and r.favor(A,B)==-20,"one assist and penalty")
	check(v.lazy.loyalty==70 and v.huoshan.loyalty==65 and v.su.loyalty==55 and v.boss.loyalty==55,"joint result once")
	check(r.advantage(A,B)==10 and r.advantage(H,B)==10 and r.advantage(A,X)==0 and r.favor(A,X)==0,"only active opponents")

func betrayal():
	player.position=Vector2(187,169)
	v.huoshan.loyalty=55
	await hold(KEY_Q)
	check(ui.confirming and ui.selected==0,"confirm defaults to cancel")
	await capture("social-confirm")
	await hold(KEY_ENTER)
	check(d.phase==P.IDLE and r.favor(A,H)==40,"cancel by enter")
	await hold(KEY_Q)
	await hold(KEY_RIGHT)
	await hold(KEY_ENTER)
	await hold(KEY_Q)
	check(d.phase==P.TAUNT and r.favor(A,H)==40 and v.huoshan.loyalty==55 and r.favor(A,&"pc")==40,"betrayal pending")
	check(v.huoshan.current_team==2 and v.lazy.hostile(v.huoshan) and d.helpers.is_empty(),"tied bystanders, hostile for fight only")
	for tick in 80:await physics_frame
	await capture("social-taunt")
	if not await wait_for(P.FIGHT,210):return
	check(r.favor(A,H)==40,"no early engagement penalty")
	d.hero.strike=d.rules.kick
	v.huoshan.health=1
	d.impact(d.hero,d.bot)
	check(d.phase==P.FALL and v.huoshan.current_team==2 and v.lazy.hostile(v.huoshan),"defer exit past knockout")
	if not await wait_for(P.IDLE,480):return
	check(r.favor(A,H)==5 and r.advantage(A,H)==10 and v.huoshan.current_team==0 and v.huoshan.role=="free" and v.huoshan.resting,"neutral return")
	check(not ui.notices.is_empty() and ui.notices[0][0].character_id==H and v.huoshan.display_team==0,"leave notice and colors")
	await capture("social-leave")

func real_battle():
	r.add(B,&"pc",50)
	r.add(A,X,40)
	player.position=Vector2(114,231)
	await hold(KEY_Q)
	if not await wait_for(P.FIGHT,210):return
	check(v.pc.hostile(v.lazy) and v.pc.friendly(v.su) and not v.boss.in_combat,"cross support and tie")
	r.add(B,&"pc",-80)
	check(v.pc.friendly(v.su) and v.pc.current_team==2,"side locked")
	var helper
	for npc in d.bots:
		if npc.vitals==v.pc:helper=npc
	if helper:
		var hp:float=v.su.health
		helper.strike=d.rules.punch
		d.impact(helper,d.bot)
		check(v.su.health==hp,"temporary side immunity")
	await capture("social-battle")

func boundary_cases():
	var b=Bout.new(r)
	r.add(A,B,59)
	check(not r.interact(A,B,"ally").ok,"59 not enough")
	r.pair(A,B).adv=24*r.direction(A,B)
	check(not r.interact(A,B,"subject").ok,"24 not enough")
	r.pair(A,B).adv=25*r.direction(A,B)
	check(r.interact(A,B,"subject").ok,"25 enough")
	v.su.loyalty=21
	check(r.departures().is_empty() and r.loyalty_text(B)=="动摇","21 stays")
	v.su.loyalty=20
	check(r.departures()==[B] and not r.same(A,B),"20 leaves")
	r.add(A,B,1)
	check(r.interact(A,B,"ally").ok and v.su.current_team==2,"neutral can rejoin")
	r.add(B,X,20)
	r.add(H,B,20)
	b.open(A,B,[],true)
	b.settle(b.sides[A])
	check(r.favor(A,H)==30 and r.favor(A,X)==-10,"betrayed member's allies lose affinity once")
	check(v.su.loyalty==45 and r.favor(A,B)==25,"betrayal values")
	r.locked=false
	check(r.interact(A,B,"apology").ok and r.interact(A,B,"peace").ok and not r.pair(B,A).conflict,"repair after betrayal")

func contextual_lines():
	for i in 5:
		r.pair(A,B).favor=[-60,-20,0,20,60][i]
		r.recent["su:topic"]=1
		check(r.topic(B,A) in r.VOICES.data.su["mood"+str(i)],"mood %d"%i)
	v.su.current_team=2
	v.su.loyalty=34
	for i in 3:r.triumph(A,B)
	r.recent["su:topic"]=2
	for pool in ["team","wavering","outmatched"]:
		check(r.topic(B,A) in r.VOICES.data.su[pool],"context "+pool)
	v.su.current_team=0
	check(r.interact(B,A,"ally").ok and v.su.loyalty==80 and v.su.current_team==2,"neutral initiator joins by invitation")

func check_profiles():
	for actor_ in ui.residents:
		var id=actor_.profile.character_id
		player.position=room.seat_exit(id)
		await hold(KEY_E)
		check(ui.speaker==actor_ and ui.speech in r.VOICES.data[id].chat,"E selects "+id)
		if id==H:await capture("social-chat")
		await hold(KEY_ESCAPE)
		for event in r.VOICES.data[id]:
			var widest:=0.0
			for phrase in r.VOICES.data[id][event]:
				widest=maxf(widest,ui.font.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)
			check(widest<=(250 if event=="chat" else 204),str(id," ",event," width ",widest))

func run():
	await fresh()
	await check_profiles()
	await fresh()
	verify_initial()
	await fresh()
	boundary_cases()
	await fresh()
	contextual_lines()
	await fresh()
	await conversation()
	await fresh()
	reconcile()
	await fresh()
	await submission()
	await fresh()
	rebellion()
	await fresh()
	support()
	await fresh()
	await betrayal()
	await fresh()
	await real_battle()
	print("SOCIAL: %d checks, %d failures"%[cases,failures])
	quit(int(failures>0))
