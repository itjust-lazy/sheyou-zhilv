extends "res://tools/test_rivals.gd"

func rest():
	await gate("301宿舍")
	p.position=r.seat_exit(p.CHARACTER_ID)
	await hold(KEY_E)
	await frames(4)
	check(p.vitals.resting,"chair")
	# Simulate 31 seconds on the dorm clock, including signed athletes.
	for v in r.vitals.values():
		if v.resting:v._last_usec-=31000000
	book.tick(31)
	await process_frame
	await frames(3)
	await hold(KEY_E)
	for a in r.party.keys()+[p]:check(a.vitals.full(),"rested "+a.profile.display_name)
	await gate("校园广场")

func sign_elite(cfg,old):
	var offer=book.offers.filter(func(item):return item.club==cfg.key and item.grade)[0]
	await hold(KEY_T)
	await hold(KEY_TAB)
	var target=book.offers.find(offer)
	for i in int(target/5):await hold(KEY_PAGEDOWN)
	for i in target%5:await hold(KEY_DOWN)
	await hold(KEY_E)
	await hold(KEY_E)
	check(book.actors.has(offer.id) and ui.page=="party","signed "+cfg.key)
	await hold(KEY_ESCAPE)
	r.toggle_member(book.actors[old])
	r.toggle_member(book.actors[offer.id])
	check(r.party.has(book.actors[offer.id]),"field "+cfg.key)

# Seed the chapter and a rested squad before each fight. Only key input after kickoff.
func run():
	await prepare()
	var limit:=38
	var args=OS.get_cmdline_user_args()
	if args.size()>0 and args[0].is_valid_int():limit=int(args[0])
	var tour="tour" in args
	var benches=["waic","huoshan","su","pc","boss"]
	var n=0
	var tries=0
	while n<Clubs.CLUBS.size():
		var cfg=Clubs.CLUBS[n]
		if tour:
			check(book.allowed()==false and book.data.chapter==3+n and g.fame==cfg.need,"progression")
			limit=[40,36,33,42,29][tries]
		else:
			g.fame=cfg.need
			book.data.chapter=3+n
			for a in book.actors.values():
				a.vitals.health=a.vitals.max_health
				a.vitals.stamina=a.vitals.max_stamina
				a.vitals.rage=0
		await enter_arena(cfg)
		var casts=0
		var hits=0
		var cancelled=0
		var prev=g.pin.stage
		for j in 1500:
			if g.phase!=g.Phase.PLAY:break
			if prev!=g.pin.stage:
				prev=g.pin.stage
				if prev==g.pin.Stage.WARN:casts+=1
				if prev==g.pin.Stage.IMPACT:hits+=1
				if prev==g.pin.Stage.RECOVER and g.pin.interrupted:cancelled+=1
			for action in ["west","east","north","south"]:Input.action_release(action)
			var foe=g.nearest(g.hero)
			if foe and g.hero.vitals.can_act():
				var gap:Vector2=foe.body.position-p.position
				if gap.length()>limit or not g.hero.clear_path(foe):
					var v=gap.normalized() if g.hero.clear_path(foe) else r.squad.detour(p.position,foe.body.position)
					if absf(v.x)>.35:Input.action_press("east" if v.x>0 else "west")
					if absf(v.y)>.35:Input.action_press("south" if v.y>0 else "north")
				else:
					var code=KEY_I if p.vitals.charged() else KEY_K if g.hero.stamina>4 else KEY_J
					key(code,true)
					key(code,false)
			await frames(3)
		for action in ["west","east","north","south"]:Input.action_release(action)
		print("fight: ",cfg.key," ",g.left,":",g.right," time ",snappedf(g.elapsed,.1)," casts ",casts," impacts ",hits," interrupted ",cancelled)
		check(g.phase in [g.Phase.CELEBRATE,g.Phase.DEFEAT],"battle settled "+cfg.key)
		if g.phase==g.Phase.PLAY:
			for f in g.fighters:print(f.vitals.character_id," ",f.body.position-r.ORIGIN," ",f.health," ",f.state)
			quit(1)
			return
		await frames(310)
		if g.phase==g.Phase.DEFEAT:
			await hold(KEY_ENTER)
			await frames(28)
			await hold(KEY_ESCAPE)
			check(r.area=="301宿舍" and p.vitals.full() and p.vitals.resting,"defeat rest")
			await hold(KEY_E)
			await gate("校园广场")
			if tour:
				tries+=1
				if tries==5:break
				continue
		else:
			if ui.page=="story":await hold(KEY_ESCAPE)
			await plaza()
			if tour and n<6:
				if n<benches.size():await sign_elite(cfg,benches[n])
				await rest()
		tries=0
		n+=1
	if tour:check(book.data.chapter==10,"won the whole tour")
	print("LIVE RIVALS: ",cases," checks, ",failures," failures")
	quit(failures)
