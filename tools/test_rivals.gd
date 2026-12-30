extends "res://tools/test_campaign.gd"

const Clubs=preload("res://campus_rivals.gd")

func prepare():
	await launch()
	await hold(KEY_ESCAPE)
	for a in r.conversation.residents:
		book.data.met.append(String(a.profile.character_id))
		r.toggle_member(a)
	book.data.chapter=3
	book.data.areas=r.OPEN.duplicate()
	book.data.records={"football":{"wins":1,"losses":0,"best":23.0},"volley":{"wins":1,"losses":0,"best":22.0}}
	g.fame=30
	g.coins=350
	book.save()
	r.queue_free()
	await frames(3)
	await launch(true)
	check(book.destination()=="篮球场" and r.party.size()==5,"old ending leads to basketball")
	await gate("校园广场")

func enter_arena(cfg):
	if cfg.key=="chalk":
		await gate("教学楼及教室")
		p.position=r.ORIGIN+r.outdoor.arrival("教室")
		await hold(KEY_E)
		await frames(26)
		check(r.area=="教室","class door")
	else:await gate(cfg.area)
	check(g.club.size()==6 and g.captain_name==cfg.boss,"lineup "+cfg.key)
	p.position=g.club[0].body.position+Vector2(0,18)
	await frames(2)
	await hold(KEY_E)
	if ui.page=="story":
		await capture("rival-"+cfg.key)
		await hold(KEY_ESCAPE)
	check(g.phase==g.Phase.TALK and g.requirement()=="","challenge "+cfg.key)
	await capture("team-"+cfg.key)
	await hold(KEY_ENTER)
	check(g.fighters.size()==12 and g.phase==g.Phase.READY,"6v6 "+cfg.key)
	for f in g.fighters:
		var tile=Vector2i(((f.body.position-r.ORIGIN)/5).round())
		check(not r.squad.grid.is_point_solid(tile),"safe spawn "+cfg.key+str(tile))
	check(g.sideline.pads.points.size()>=5,"safe pads "+cfg.key)
	await frames(182)
	check(g.phase==g.Phase.PLAY,"play "+cfg.key)

func exercise(cfg):
	r.set_physics_process(false)
	var pin=g.pin
	var b=pin.boss
	b.body.position=r.ORIGIN+cfg.home
	p.position=b.body.position+Vector2(31,0)
	if cfg.key=="finals":
		g.fighters[1].body.position=p.position+Vector2(0,38)
		g.fighters[2].body.position=p.position-Vector2(0,38)
	b.vitals.health-=52
	b.vitals.rage=100
	p.vitals.rage=60
	var hp=p.vitals.health
	var before=b.health
	var mate=g.fighters.back()
	var ally_hp=mate.health
	check(not pin.begin([b,mate]),"ignore own team")
	check(pin.begin(g.fighters),"cast "+cfg.key)
	pin.advance(cfg.wind*.5)
	pin.pose()
	if cfg.key=="finals":check(pin.marks.size()==3,"triple")
	if cfg.key=="iron":check(not pin.covers(pin.origin+Vector2(10,0)),"inner safe")
	if cfg.key=="chalk":check(not pin.covers(p.position+Vector2(20,20)),"diagonal safe")
	if cfg.key=="pages":check(not pin.covers(pin.origin-30*pin.heading),"behind safe")
	await frames(2)
	await capture("move-"+cfg.key)
	pin.advance(cfg.wind*.5+.01)
	check(b.vitals.rage==0 and mate.health==ally_hp,"consumption and allies "+cfg.key)
	if cfg.key=="kitchen":check(b.health==before+cfg.heal and p.vitals.health==hp,"heal")
	else:check(p.vitals.health<hp,"damage "+cfg.key)
	if cfg.key=="pages":check(p.vitals.rage<60,"silence")
	var after=p.vitals.health
	for n in 60:pin.advance(1./60)
	check(not pin.locked(b) and p.vitals.health==after,"one hit only "+cfg.key)
	b.body.position=r.ORIGIN+cfg.home
	b.vitals.rage=100
	check(pin.begin(g.fighters),"recast "+cfg.key)
	b.vitals.health-=Clubs.BREAK_DAMAGE
	pin.advance(.1)
	check(pin.interrupted and b.vitals.rage==0,"interrupt "+cfg.key)
	pin.advance(.7)
	check(not pin.locked(b),"released")
	for i in range(1,6):
		var f=g.fighters[i]
		f.vitals.health=0
		f.vitals.downed=true
		g.sideline.retire(f)
	for n in 1400:g.sideline.advance(1.0/60)
	for i in range(1,6):
		var f=g.fighters[i]
		check(f.health==50 and f.vitals.can_act() and not f.vitals.invulnerable,"return "+cfg.key+str(i))
	r.set_physics_process(true)

func run():
	await prepare()
	await hold(KEY_M)
	await hold(KEY_TAB)
	for i in 9:
		check(ui.page=="guide" and ui.index==(2+i)%9,"guide navigation")
		await capture("guide-"+book.D.FACTIONS[ui.index].key)
		await hold(KEY_RIGHT)
	await hold(KEY_T)
	check(ui.page=="hire" and book.offers[ui.index].club=="hoops","open team from guide")
	await hold(KEY_ESCAPE)
	await gate("教师办公室")
	check(not book.allowed(),"no chapter skip")
	p.position=g.club[0].body.position+Vector2(0,20)
	await hold(KEY_E)
	check(g.phase==g.Phase.IDLE and ui.page=="","locked")
	p.position=r.ORIGIN+r.outdoor.arrival("校园广场")
	await hold(KEY_E)
	await frames(26)
	for cfg in Clubs.CLUBS:
		var balance=g.coins
		check(book.destination()==cfg.area and cfg.need==g.fame,"next "+cfg.key)
		await enter_arena(cfg)
		await exercise(cfg)
		for f in g.fighters:
			if f.team==2:f.vitals.health=0
		await frames(308)
		check(ui.page=="story" and g.phase==g.Phase.RESULT,"win dialogue "+cfg.key)
		await hold(KEY_ESCAPE)
		check(g.coins==balance+cfg.coins and g.fame==cfg.need+cfg.fame,"reward "+cfg.key)
		await plaza()
		var offers=book.offers.filter(func(o):return o.club==cfg.key)
		check(offers.size()==5 and book.unlocked(offers[0]),"five offers")
		check(book.hire(offers.back()) and not book.hire(offers.back()),"sign "+cfg.key)
		check(g.coins==balance+cfg.coins-100 and book.actors[offers.back().id].vitals.max_health==cfg.elite.health,"elite "+cfg.key)
		for a in book.actors.values():
			a.vitals.health=a.vitals.max_health
			a.vitals.stamina=a.vitals.max_stamina
			a.vitals.rage=0
		print("cleared ",cfg.key, " errors ",failures)
	await hold(KEY_M)
	await capture("rival-records")
	await hold(KEY_ESCAPE)
	await hold(KEY_T)
	await hold(KEY_TAB)
	for i in 9:await hold(KEY_PAGEDOWN)
	await capture("rival-sign")
	await hold(KEY_ESCAPE)
	book.save()
	r.queue_free()
	await frames(2)
	await launch(true)
	check(book.data.chapter==10 and book.data.hired.size()==7 and book.data.records.size()==9 and book.destination()=="自由探索","save and load finale")
	await gate("校园广场")
	await enter_arena(Clubs.CLUBS[0])
	check(g.club[5].bar.title=="16号","reserve")
	for f in g.fighters:
		if f.team==1:
			f.vitals.health=0
			f.vitals.stamina=2
	await defeat()
	# Exercise the full 35-person pool including bench players and replacements.
	g.coins=5000
	var names:={}
	for item in book.offers:
		if not item.faction.has("move"):continue
		check(not names.has(item.name),"unique "+item.name)
		names[item.name]=true
		if item.id not in book.data.hired:check(book.hire(item),"sign "+item.id)
		var v=book.actors[item.id].vitals
		var stats=Clubs.stats(item.faction,item.number)
		check(v.full() and v.max_health==stats.health and v.max_stamina==stats.stamina,item.id+" stats")
	check(names.size()==35 and book.data.hired.size()==35,"all new recruits")
	book.save()
	r.queue_free()
	await frames(2)
	await launch(true)
	check(book.actors.size()==41 and r.party.size()==5,"roster load")
	await gate("校园广场")
	await gate("篮球场")
	for i in range(1,6):
		check(g.club[i].reserve==11+i,"replacement after load")
	print("RIVALS: ",cases," checks, ",failures," failures")
	quit(failures)
