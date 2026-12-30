extends "res://tools/test_campaign.gd"

const Growth=preload("res://campus_growth.gd")
var initial:={}
var sounds:=[]

func capture(label:String):
	if label.begins_with("growth-"):await super(label)

func start_match():
	p.position=g.club[0].body.position+Vector2(0,22)
	await hold(KEY_E)
	if ui.page=="story":await hold(KEY_ESCAPE)
	await hold(KEY_ENTER)
	await frames(182)
	check(g.phase==g.Phase.PLAY,"kickoff")

func verify_skill(id,t):
	var v=book.actors[id].vitals
	var s=v.style.skill
	var orig=initial[id].skill
	var scale=1+[0.0,.1,.2,.3][t]
	var area=1.15 if t==3 else 1.0
	check(orig.name==s.name and orig.windup==s.windup,id+" timing and name")
	match id:
		"boss":check(s.duration==5 and is_equal_approx(s.tempo,orig.tempo*scale),"dance")
		"waic":check(is_equal_approx(s.heal,30*scale) and is_equal_approx(s.restore,20*scale),"snack")
		"huoshan":check(s.duration==orig.duration+t,"training")
		"su":check(is_equal_approx(s.distance,40*area) and is_equal_approx(s.damage,orig.damage*scale),"smash")
		"pc","lazy":check(is_equal_approx(s.reach_scale,orig.reach_scale*area) and is_equal_approx(s.damage,orig.damage*scale),"range "+id)
	check(v.style.speed==initial[id].speed and v.style.tempo==initial[id].tempo and v.style.kick_reach==initial[id].kick_reach,"unchanged base "+id)

func fresh():
	await launch()
	await hold(KEY_ESCAPE)
	for id in book.actors:
		initial[id]=book.growth.bases[id].duplicate(true)
		check(book.data.growth[id]=={"level":1,"xp":0,"tier":0},"new "+id)
	book.data.erase("growth")
	book.data.erase("exp_tasks")
	book.data.legacy_note="still here"
	book.save()
	r.queue_free()
	await frames(3)
	await launch(true)
	check(book.data.growth.size()==6 and book.data.legacy_note=="still here","old save")
	for a in r.conversation.residents:
		p.position=r.seat_exit(a.profile.character_id)
		await frames(2)
		await hold(KEY_E)
		await hold(KEY_E)
		if a.profile.character_id in [&"waic",&"su"]:await capture("growth-chat-"+String(a.profile.character_id))
		await hold(KEY_7)
	await gate("校园广场")
	await hold(KEY_ESCAPE)
	check(book.data.growth.lazy.xp==40 and book.growth.quest("plaza")==0,"quest once")
	await gate("足球场")
	var before=book.data.growth.duplicate(true)
	await fight(true,false)
	check(before==book.data.growth,"no defeat exp")
	await gate("校园广场")
	await gate("足球场")
	await start_match()
	var fallen=g.fighters[1]
	var mixer=root.get_node("CombatAudio")
	mixer.played.connect(func(kind,_i):sounds.append(kind))
	fallen.vitals.health=0
	var dead=g.fighters[7]
	dead.vitals.health=0
	await frames(3)
	check(g.sideline.recovering.has(fallen) and dead.vitals.downed,"sideline and elimination")
	dead.vitals.downed=false
	dead.vitals.health=5
	await frames(1)
	p.vitals.health=38
	p.vitals.stamina=27
	for f in g.fighters:
		if f.team==2:f.vitals.health=0
	await frames(2)
	check(g.phase==g.Phase.CELEBRATE and book.growth.report.total==300,"10 unique enemies, first boss and quest")
	check(book.growth.report.rows.size()==6 and book.growth.report.up,"all six")
	for id in book.actors:
		check(book.data.growth[id]=={"level":3,"xp":140,"tier":1},"shared "+id)
		verify_skill(id,1)
	check(fallen.vitals.downed and fallen.health==0 and p.vitals.health==38 and p.vitals.stamina==27,"no revive or refill on upgrade")
	check(g.club[0].v.max_health==500 and g.club[1].v.max_health==70,"no scaling of opponents")
	book.settle(true)
	check(book.data.growth.lazy.xp==140 and book.data.records.football.wins==1,"no duplicate settlement")
	await frames(64)
	if mixer.volume>0:check(sounds.count("skill_level_up")==1,"one level-up cue for the team")
	await capture("growth-win")
	await frames(245)
	await hold(KEY_ESCAPE)
	await hold(KEY_TAB)
	await capture("growth-report")
	await hold(KEY_TAB)
	await plaza()
	await hold(KEY_T)
	await capture("growth-team")
	await hold(KEY_G)
	await capture("growth-detail")
	await hold(KEY_ESCAPE)
	await hold(KEY_ESCAPE)
	check(book.hire(book.offers[0]),"add recruit")
	var bench=book.actors[String(fallen.vitals.character_id)]
	r.toggle_member(bench)
	r.toggle_member(book.actors.football_02)
	await gate("足球场")
	await start_match()
	check(is_equal_approx(g.hero.base_damage(g.hero.rules.kick),23*1.25*1.06),"regular growth")
	check(is_equal_approx(g.hero.tech.strike_damage,23*1.25*2*1.1),"skill uses unscaled base")
	for f in g.fighters:
		if f.team==2:f.vitals.health=0
	await frames(3)
	check(book.growth.report.total==130 and book.growth.report.task==0 and book.data.growth.lazy.xp==110,"rematch")
	check(book.data.growth[bench.vitals.character_id].xp==140 and book.data.growth.football_02.xp==50,"bench excluded, recruit included")
	await frames(308)
	await plaza()

func advance():
	for id in initial:
		var s=book.data.growth[id]
		var amount=0
		for lvl in range(s.level,6):amount+=Growth.need(lvl)
		book.growth.grant(id,amount-s.xp)
		check(s.level==6 and s.xp==0 and s.tier==2,"exact tier "+id)
		verify_skill(id,2)
		book.growth.grant(id,99999)
		book.growth.grant(id,99999)
		var v=book.actors[id].vitals
		check(s.level==10 and s.xp==0 and s.tier==3,"cap "+id)
		verify_skill(id,3)
		var base=initial[id]
		check(v.max_health==roundi(base.health*1.45) and v.max_stamina==roundi(base.stamina*1.27),"max values "+id)
		check(is_equal_approx(v.style.basic_power,1.27) and is_equal_approx(v.style.block_cost,.82*base.block_cost),"attack and guard "+id)
	check(book.actors.waic.vitals.max_health==218 and p.vitals.max_health==152,"examples")
	book.growth.grant("football_02",69)
	check(book.data.growth.football_02.xp==119,"one below")
	book.growth.grant("football_02",1)
	check(book.data.growth.football_02.level==3 and book.data.growth.football_02.xp==0,"level at threshold")
	book.save()

func switch_modes():
	var saved=book.data.growth.duplicate(true)
	var p_hp=p.vitals.health
	r.queue_free()
	await frames(2)
	for code in [KEY_F,KEY_V,KEY_F3,KEY_B,KEY_N]:
		var m=load("res://menu.tscn").instantiate()
		m.story_path=path
		m.save_path=relations+".free"
		root.add_child(m)
		current_scene=m
		await frames(2)
		if code==KEY_N:await hold(KEY_B)
		await hold(code)
		await hold(KEY_ENTER)
		await frames(4)
		var other=current_scene
		var v=other.player.vitals
		check(v.character_id==&"lazy" and v.max_health==105 and v.max_stamina==110,"base vitals "+str(code))
		check(v.style==initial.lazy and v.style.skill.damage==2,"original skills "+str(code))
		for view in other.bars:
			check(view.progress.is_empty(),"no levels "+str(code))
			if initial.has(view.stats.character_id):check(view.stats.style==initial[view.stats.character_id],"base teammate stats")
		if code==KEY_F3:await capture("growth-debug")
		if code!=KEY_F:
			var hero=other.duel.hero
			check(is_equal_approx(hero.base_damage(hero.rules.kick),23*1.25) and is_equal_approx(hero.tech.strike_damage,23*1.25*2),"unmodified attacks")
			await hold(KEY_K,10)
		other.queue_free()
		await frames(3)
		check(load("res://campaign.gd").load_slot(path).growth==saved,"no XP leak "+str(code))
	await launch(true)
	check(book.data.growth==saved and p.vitals.health==p_hp and p.vitals.max_health==152,"restored without refill")
	for id in initial:verify_skill(id,3)
	await capture("growth-dorm")
	await gate("校园广场")
	await capture("growth-plaza")
	await gate("足球场")
	check(book.data.growth==saved and g.club[0].v.max_health==500,"travel retains XP")
	await start_match()
	check(is_equal_approx(g.hero.tech.strike_damage,23*1.25*2*1.3),"cap damage no stacking")
	check(is_equal_approx(g.hero.tech.hit.reach,32*1.2*1.5*1.15),"cap radius")
	await capture("growth-fight")
	var attacker=g.fighters[6]
	attacker.strike=attacker.rules.kick
	g.hero.face(attacker.body.position-g.hero.body.position)
	g.hero.enter(g.F.State.GUARD)
	var sp=g.hero.stamina
	var hp=g.hero.health
	check(g.hero.take_hit(attacker) and g.hero.health==hp and is_equal_approx(sp-g.hero.stamina,4*.82),"guard reduces stamina cost, no chip damage")
	r.queue_free()
	await frames(3)

func all_heroes():
	var template=load("res://campaign.gd").load_slot(path)
	for i in 6:
		var profile=load("res://menu.gd").ROSTER[i]
		var id=String(profile.character_id)
		var state=template.duplicate(true)
		state.hero=id
		state.active=initial.keys()
		state.active.erase(id)
		state.stats.clear()
		var campus=load("res://campus.tscn").instantiate()
		campus.configure_story(path+".roles",state,relations+".roles",true,false)
		campus.choose_player(profile.character_id)
		root.add_child(campus)
		current_scene=campus
		await frames(2)
		campus.swap_map("校园广场")
		campus.swap_map("足球场")
		var match_=campus.game
		match_.start()
		var hero=match_.hero
		var base=initial[id]
		check(hero.vitals.max_health==roundi(base.health*1.45) and campus.bars[0].progress.level==10,id+" max hero")
		hero.vitals.rage=100
		hero.vitals.health=5
		hero.vitals.stamina=10
		check(hero.tech.begin(hero),id+" casts")
		hero.tick(hero.tech.cfg.windup+.001)
		match id:
			"boss":
				check(hero.tech.buff==5 and hero.attack(hero.rules.punch) and is_equal_approx(hero.tempo(),base.tempo*1.5*1.3),"real dance timing")
				check(is_equal_approx(hero.tech.strike_damage,14*1.2),"dance damage unchanged")
			"waic":check(hero.health==44 and hero.stamina==36,"real snack")
			"huoshan":check(hero.tech.buff==11,"real training")
			"su":check(is_equal_approx(hero.tech.distance,46) and is_equal_approx(hero.tech.strike_damage,23*1.8*1.3),"real smash")
			"pc":check(is_equal_approx(hero.tech.hit.reach,32*1.3*1.15) and is_equal_approx(hero.tech.strike_damage,23*1.1*1.8*1.3),"real dunk")
			"lazy":check(is_equal_approx(hero.tech.strike_damage,23*1.25*2*1.3),"real gold")
		campus.queue_free()
		await frames(2)
		for mode in ["room.tscn","challenge.gd","debug_room.gd","rush_arena.gd"]:
			var other=load("res://"+mode).instantiate() if mode=="room.tscn" else load("res://"+mode).new()
			other.choose_player(profile.character_id)
			root.add_child(other)
			current_scene=other
			await frames(2)
			var v=other.player.vitals
			check(v.style==base and v.max_health==base.health and v.max_stamina==base.stamina,mode+" base "+id)
			check(other.bars[0].progress.is_empty(),mode+" no progression "+id)
			if mode!="room.tscn":check(other.duel.hero.tech.cfg==base.skill,mode+" skill "+id)
			other.queue_free()
			await frames(2)
		check(load("res://campaign.gd").load_slot(path)==template,"unchanged save "+id)

func run():
	await fresh()
	advance()
	await switch_modes()
	await all_heroes()
	print("GROWTH: ",cases," checks, ",failures," failures")
	quit(failures)
