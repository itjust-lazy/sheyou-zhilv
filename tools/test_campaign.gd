extends "res://tools/test_challenge.gd"

var r
var p
var book
var g
var ui
var path:="user://test-story-%d.cfg"%Time.get_ticks_usec()
var relations:=path+".json"

func frames(n):
	for j in n:await physics_frame

func launch(resume=false):
	var menu=load("res://menu.tscn").instantiate()
	menu.story_path=path
	menu.campus_social=relations
	root.add_child(menu)
	current_scene=menu
	await frames(2)
	if resume:
		check(not menu.slot.is_empty(),"slot detected")
		await capture("story-continue")
		await hold(KEY_C)
		await hold(KEY_ENTER)
		check(menu.overlay=="reset","new game protection")
		await hold(KEY_ESCAPE)
		await hold(KEY_ESCAPE)
		await hold(KEY_R)
	else:
		await capture("story-title")
		await hold(KEY_O)
		await hold(KEY_DOWN)
		var prev=menu.tracking
		await hold(KEY_ENTER)
		check(menu.tracking!=prev,"settings toggle")
		await hold(KEY_ENTER)
		await hold(KEY_ESCAPE)
		await hold(KEY_C)
		await capture("story-choose")
		await hold(KEY_ENTER)
	await frames(4)
	r=current_scene
	p=r.player
	g=r.game
	book=r.campaign
	ui=book.ui

func gate(dest):
	if r.outdoor:p.position=r.ORIGIN+(r.outdoor.DOORS[dest]+Vector2(0,21) if r.area=="校园广场" else (r.outdoor.GYM_EXIT if g.volley else r.outdoor.EXIT)-Vector2(0,18))
	else:p.position=Vector2(150,331)
	await hold(KEY_E)
	await frames(26)
	check(r.area==dest and not r.switching,"travel "+dest)

func fight(first,won):
	p.position=g.club[0].body.position+Vector2(0,21)
	await hold(KEY_E)
	if first:
		check(ui.page=="story","captain scene")
		await capture("story-captain-"+book.faction().key)
		await hold(KEY_ESCAPE)
	check(g.phase==g.Phase.TALK and g.requirement()=="","challenge ready")
	await hold(KEY_ENTER)
	await frames(185)
	check(g.phase==g.Phase.PLAY,"battle start")
	if g.volley:
		var hire=g.fighters[5]
		check(hire.vitals.character_id=="football_02","hired fighter")
		hire.vitals.health=0
		await frames(2)
		check(g.sideline.recovering.has(hire) and hire.vitals.invulnerable,"sideline")
	for fighter in g.fighters:
		if fighter.team==(2 if won else 1):
			fighter.vitals.health=0
			fighter.vitals.stamina=2
	if not won:
		await defeat()
		return
	await frames(4)
	if won:
		check(g.phase==g.Phase.CELEBRATE,"victory")
		await frames(310)
		if ui.page=="story":await hold(KEY_ESCAPE)
	check(g.phase==g.Phase.RESULT,"exploration")

func defeat():
	var roster=r.party.keys()
	var hired=book.data.hired.duplicate()
	var area=r.area
	var side=book.faction().key
	var balance=g.coins
	await frames(1)
	check(g.phase==g.Phase.DEFEAT and g.timer==5.0,"five second defeat")
	var pos=p.position
	await hold(KEY_ENTER)
	await hold(KEY_W,30)
	await frames(100)
	await capture("defeat-"+side)
	check(p.position==pos and not r.switching and g.fighters.size()>0,"no movement or early return")
	while g.timer>0.02 and g.phase==g.Phase.DEFEAT:await physics_frame
	check(g.timer>0 and g.timer<0.017,"still playing at frame 299")
	await frames(1)
	check(g.timer==0 and g.phase==g.Phase.DEFEAT,"finished at frame 300")
	await hold(KEY_E)
	await hold(KEY_SPACE)
	await frames(30)
	check(r.area==area and not r.switching and p.vitals.health==0,"wait for enter")
	await capture("defeat-ready")
	await hold(KEY_KP_ENTER if side=="volley" else KEY_ENTER)
	await frames(28)
	check(r.area=="301宿舍" and not r.switching and g.fighters.is_empty(),"return to dorm")
	check(ui.page=="story" and ui.resume=="recover" and book.data.debrief==side,"post-match dialogue")
	await capture("debrief-"+side)
	await hold(KEY_E)
	check(p.vitals.health==0 and p.vitals.stamina==2 and not p.vitals.resting,"no early healing")
	if side=="volley":await hold(KEY_ESCAPE)
	else:
		for i in range(ui.index,ui.lines.size()):await hold(KEY_ENTER)
	await frames(3)
	check(p.seated.visible and p.vitals.resting and ui.page=="","seated after dialogue")
	for actor in book.actors.values():
		check(actor.vitals.full(),"full after dialogue "+actor.profile.display_name)
		if r.party.has(actor):check(r.party[actor]==null,"back on seat or bench")
	check(roster==r.party.keys() and hired==book.data.hired and balance==g.coins,"roster and wallet preserved")
	var slot=book.load_slot(path)
	check(not slot.has("debrief") and slot.active==book.data.active and slot.hired==hired,"recovery saved")
	await capture("defeat-rest")
	await hold(KEY_E)
	await frames(3)
	check(not p.vitals.resting and p.is_physics_processing(),"stand after recovery")
	for a in r.party:check(is_instance_valid(r.party[a]),"following again")

func plaza():
	await hold(KEY_ENTER)
	await frames(26)
	check(r.area=="校园广场","return to hub")

func legacy_wallet():
	var legacy=load("res://campus.tscn").instantiate()
	legacy.game.reward_path=path+".wallet"
	legacy.game.coins=347
	legacy.game.fame=56
	legacy.game.save_rewards()
	legacy.game=legacy.Match.new(legacy)
	legacy.game.reward_path=path+".wallet"
	legacy.game.read_wallet()
	legacy.configure_story(path+".migration",{},path+".friends",false,true)
	root.add_child(legacy)
	check(legacy.campaign.data.coins==347 and legacy.campaign.data.fame==56,"legacy wallet")
	check(legacy.campaign.data.chapter==0 and not legacy.campaign.unlocked(legacy.campaign.offers[0]),"legacy fame cannot skip story")
	legacy.queue_free()
	await frames(2)

func run():
	await legacy_wallet()
	await launch()
	var start=g.coins
	if not FileAccess.file_exists(g.reward_path):check(start==100,"initial coins")
	check(ui.page=="story" and book.data.chapter==0,"prologue")
	await capture("story-intro")
	var spawn=p.position
	await hold(KEY_W,10)
	check(p.position==spawn,"freeze")
	await hold(KEY_E)
	check(ui.index==1,"advance")
	await hold(KEY_ESCAPE)
	await capture("story-dorm")
	p.position=Vector2(150,330)
	await hold(KEY_E)
	check(not r.switching,"cannot skip gathering")
	await hold(KEY_T)
	await hold(KEY_TAB)
	await hold(KEY_E)
	check(book.data.hired.is_empty(),"locked players")
	await hold(KEY_ESCAPE)
	for a in r.conversation.residents:
		p.position=r.seat_exit(a.profile.character_id)
		await frames(2)
		await hold(KEY_E)
		check(ui.page=="story","first conversation "+a.profile.display_name)
		await hold(KEY_E)
		check(r.conversation.speaker==a,"talk "+a.profile.display_name)
		await hold(KEY_7)
	check(r.party.size()==5 and book.data.met.size()==5,"all roommates")
	await gate("校园广场")
	check(book.data.chapter==1 and ui.page=="story","chapter one")
	await hold(KEY_ESCAPE)
	await capture("story-plaza")
	p.position=r.ORIGIN+Vector2(300,264)
	await hold(KEY_E)
	check(not r.switching,"no volleyball before football")
	await gate("足球场")
	await fight(true,false)
	check(g.coins==start and book.data.chapter==1 and book.data.records.football.losses==1,"defeat")
	r.queue_free()
	await frames(2)
	await launch(true)
	check(book.data.chapter==1 and book.data.records.football.losses==1 and ui.page=="" and p.vitals.full(),"resume after defeat")
	await gate("校园广场")
	await gate("足球场")
	await fight(false,true)
	check(g.coins==start+100 and book.data.chapter==2 and "室内排球场" in book.data.areas,"first reward")
	check(g.drops and g.closest_loot()>=0,"first victory can loot")
	await plaza()
	await hold(KEY_M)
	await capture("story-second")
	await hold(KEY_ESCAPE)
	await hold(KEY_T)
	await hold(KEY_TAB)
	await capture("story-market")
	await hold(KEY_E)
	await hold(KEY_E)
	check(g.coins==start+50 and ui.page=="party" and book.data.hired.size()==1,"hire")
	await hold(KEY_E)
	check(r.party.size()==5 and not r.party.has(book.actors.football_02),"limit")
	await hold(KEY_DOWN)
	await hold(KEY_DOWN)
	await hold(KEY_E)
	await hold(KEY_UP)
	await hold(KEY_UP)
	await hold(KEY_E)
	check(r.party.has(book.actors.football_02) and r.party.size()==5,"swap")
	await capture("story-team")
	await hold(KEY_ESCAPE)
	await gate("室内排球场")
	await fight(true,false)
	check(book.data.chapter==2 and book.data.records.volley.losses==1,"volleyball defeat")
	await gate("校园广场")
	await gate("室内排球场")
	await fight(false,true)
	check(g.coins==start+200 and book.data.chapter==3 and g.fame>=30,"second victory")
	await plaza()
	await hold(KEY_M)
	await capture("story-tasks")
	var fame=g.fame
	await hold(KEY_R)
	await frames(5)
	check(current_scene!=r,"save and exit")
	current_scene.queue_free()
	await frames(2)
	await launch(true)
	check(g.fame==fame and g.coins==start+200 and book.data.chapter==3,"load")
	check(ui.page=="" and r.party.has(book.actors.football_02) and book.actors.football_02.vitals.health==0,"restore active roster and vitals")
	var elite=book.offers.filter(func(item):return item.id=="volley_06")[0]
	check(book.unlocked(elite) and not book.hire(book.offers[0]),"unlock and no double charges")
	check(book.hire(elite) and g.coins==start+100,"elite")
	var balance=g.coins
	g.coins=49
	check(not book.hire(book.offers[1]) and g.coins==49,"insufficient coins")
	g.coins=balance
	p.position=r.seat_exit(p.CHARACTER_ID)
	await hold(KEY_E)
	await frames(60)
	check(book.actors.football_02.vitals.health>0 and not r.party[book.actors.football_02],"guest recovers on bench")
	await hold(KEY_E)
	for v in book.actors.values():v.vitals.health=v.vitals.max_health
	await gate("校园广场")
	await gate("足球场")
	check(g.club[1].bar.title=="12号","replacement on opposing side")
	await fight(false,true)
	check(g.coins==start+110 and g.fame==fame and g.closest_loot()==-1 and g.drops==false,"reduced rematch")
	await plaza()
	check(book.data.records.football.wins==2 and book.data.records.volley.wins==1,"records")
	for j in 2:
		await gate("足球场")
		await fight(false,true)
		await plaza()
		check(g.coins==start+115 and g.fame==fame and g.prize==(5 if j==0 else 0),"rematch cap")
	print("STORY: ",cases," checks, ",failures," failures")
	quit(failures)
