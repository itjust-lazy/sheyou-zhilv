extends "res://tools/test_npc.gd"

var room
var p
var game
const C=preload("res://campus_rules.gd")

func frames(n):
	for i in n:await physics_frame

func portal(dest):
	await hold(KEY_ENTER if game.phase==game.Phase.RESULT else KEY_E)
	await frames(25)
	check(room.area==dest and not room.switching,"travel "+dest)
	for a in room.party:check(room.party[a].position.distance_to(p.position)<95,"follow through gate")

func recruit(a):
	p.position=room.seat_exit(a.profile.character_id)
	await frames(2)
	await hold(KEY_E)
	check(room.conversation.speaker==a,"select "+a.profile.display_name)
	if room.party.size()==0:await capture("campus-invite")
	await hold(KEY_7)
	check(not room.conversation.speaker,"exit dialog")

func challenge():
	p.position=game.club[0].body.position+Vector2(0,20)
	await hold(KEY_E)
	check(game.phase==game.Phase.TALK,"talk captain")
	await hold(KEY_ENTER)
	check(game.phase==game.Phase.READY and game.fighters.size()==17,"lineup")
	await capture("campus-lineup")
	await hold(KEY_E)
	await frames(165)
	check(game.phase==game.Phase.READY and room.area=="足球场","countdown and lock")
	await frames(14)
	check(game.phase==game.Phase.PLAY,"start combat")

func play_round():
	for v in room.vitals.values():
		v.health=v.max_health
		v.stamina=v.max_stamina
		v.rage=0
	p.position=room.ORIGIN+Vector2(450,730)
	await portal("足球场")
	await challenge()
	var actions=["west","east","north","south"]
	var kicks:=0
	for i in 1000:
		if game.phase!=game.Phase.PLAY:break
		for action in actions:Input.action_release(action)
		var enemy=game.nearest(game.hero)
		if enemy and p.vitals.can_act():
			var gap:Vector2=enemy.body.position-p.position
			if gap.length()>36:
				if absf(gap.x)>16:Input.action_press("east" if gap.x>0 else "west")
				if absf(gap.y)>16:Input.action_press("south" if gap.y>0 else "north")
			else:
				var button=KEY_I if p.vitals.charged() else KEY_K
				key(button,true)
				key(button,false)
		await frames(4)
		if i==108:await capture("campus-match")
		if game.hero and game.hero.state==game.F.State.ACTIVE and game.hero.strike==game.hero.rules.kick:kicks+=1
	for action in actions:Input.action_release(action)
	print("Active fight: ",game.elapsed," remaining ",game.left," : ",game.right)
	if game.phase==game.Phase.CELEBRATE:
		await frames(60)
		await capture("campus-score")
		await frames(245)
	check(kicks>0 and game.phase==game.Phase.RESULT,"kick and finish active round")
	if game.phase==game.Phase.RESULT:await portal("校园广场")

func run():
	room=load("res://campus.tscn").instantiate()
	room.save_path=""
	root.add_child(room)
	current_scene=room
	p=room.player
	game=room.game
	game.reward_path="user://test-football.cfg"
	var before=game.coins
	var fame=game.fame
	await physics_frame
	key(KEY_SHIFT,true)
	await hold(KEY_W,12)
	check(not p.running,"indoor shift")
	p.position=Vector2(150,333)
	await portal("校园广场")
	key(KEY_S,true)
	await frames(18)
	check(p.running and is_equal_approx(p.velocity.length(),p.SPEED*p.vitals.style.speed*1.6) and p.vitals.full(),"free run")
	key(KEY_SHIFT,false)
	await frames(2)
	check(not p.running and is_equal_approx(p.velocity.length(),p.SPEED*p.vitals.style.speed),"release shift")
	key(KEY_S,false)
	p.position=room.ORIGIN+Vector2(450,730)
	await portal("足球场")
	check(game.club.size()==11 and game.club[0].v.health==500 and game.club[1].v.health==70,"club")
	await capture("campus-captain")
	p.position=game.club[0].body.position
	await hold(KEY_E)
	await hold(KEY_ENTER)
	check(game.phase==game.Phase.TALK and game.fighters.is_empty(),"reject incomplete")
	await hold(KEY_E)
	p.position=room.ORIGIN+Vector2(640,816)
	await portal("校园广场")
	p.position=room.ORIGIN+Vector2(450,164)
	await portal("301宿舍")
	var first=room.conversation.residents[0]
	await recruit(first)
	check(room.party.has(first),"invite")
	p.position=room.party[first].position
	await hold(KEY_E)
	await hold(KEY_7)
	check(room.party.is_empty(),"dismiss")
	for a in room.conversation.residents:await recruit(a)
	check(room.party.size()==5,"full party")
	p.position=Vector2(150,333)
	await portal("校园广场")
	await hold(KEY_S,210)
	await frames(160)
	for b in room.party.values():check(b.position.distance_to(p.position)<85,"catch up")
	p.position=room.ORIGIN+Vector2(300,264)
	await portal("室内排球场")
	key(KEY_SHIFT,true)
	await hold(KEY_W,230)
	check(not p.running,"gym indoor")
	key(KEY_SHIFT,false)
	await hold(KEY_A,124)
	await hold(KEY_W,154)
	await frames(350)
	for b in room.party.values():check(b.position.y<410,"route past net")
	p.position=room.ORIGIN+Vector2(270,734)
	await portal("校园广场")
	p.position=room.ORIGIN+Vector2(450,730)
	await portal("足球场")
	await challenge()
	key(KEY_SHIFT,true)
	key(KEY_D,true)
	await frames(60)
	check(game.running and absf(p.vitals.stamina-0.95*p.vitals.max_stamina)<0.3,"5 percent drain")
	key(KEY_L,true)
	await frames(3)
	check(not game.running and game.hero.state==game.F.State.GUARD,"guard")
	key(KEY_L,false)
	p.vitals.stamina=0.01
	await frames(3)
	check(not game.running and p.vitals.can_act(),"stamina zero alive")
	key(KEY_SHIFT,false)
	key(KEY_D,false)
	await hold(KEY_J)
	check(game.hero.state==game.F.State.WINDUP,"punch")
	var max_frames=5000
	while game.phase==game.Phase.PLAY and max_frames>0:
		max_frames-=1
		await physics_frame
	print("Natural fight: ",game.elapsed," remaining ",game.left," : ",game.right)
	check(game.phase==game.Phase.RESULT and game.elapsed>3,"real elimination bout")
	if max_frames==0:
		quit(1)
		return
	var hp=p.vitals.health
	var sp=p.vitals.stamina
	await portal("校园广场")
	check(p.vitals.health==hp and p.vitals.stamina==sp and game.fighters.is_empty(),"no auto heal")
	await play_round()
	# Exercise both settlement branches with a controlled last hit.
	for win in [true,false]:
		for v in room.vitals.values():
			v.health=v.max_health
			v.stamina=v.max_stamina
		before=game.coins
		fame=game.fame
		p.position=room.ORIGIN+Vector2(450,730)
		await portal("足球场")
		await challenge()
		p.vitals.rage=100
		await hold(KEY_I)
		check(game.hero.special(),"skill")
		for f in game.fighters:
			if f.team==(2 if win else 1):f.vitals.damage(999,0)
		await physics_frame
		if win:
			check(game.phase==game.Phase.CELEBRATE and game.timer==5.0,"victory start")
			await hold(KEY_ENTER)
			await frames(297)
			check(game.phase==game.Phase.CELEBRATE and not room.switching,"still celebrating before 5 seconds")
			await physics_frame
			check(game.phase==game.Phase.RESULT,"exactly five seconds")
		check(game.phase==game.Phase.RESULT and (game.left>0)==win,"result")
		check(game.coins==before+(40 if win else 0) and game.fame==fame+(10 if win else 0),"reward")
		var stored=ConfigFile.new()
		check(stored.load(game.reward_path)==OK and stored.get_value("campus","coins")==game.coins,"saved")
		var reward=game.coins
		var start=p.position
		await hold(KEY_S,12)
		check(p.position.y>start.y+8 and room.area=="足球场","free movement after match")
		p.position=room.ORIGIN+Vector2(640,816)
		await hold(KEY_E)
		check(not room.switching and game.coins==reward,"no gate or remote loot")
		if win:
			for i in game.club.size():
				p.position=game.club[i].body.position+Vector2(20,0)
				await frames(2)
				if i==2:await capture("campus-loot")
				await hold(KEY_E)
				await hold(KEY_E)
				check(game.coins==reward+5+2*i and game.searched.size()==i+1,"one search per opponent")
			check(stored.load(game.reward_path)==OK and stored.get_value("campus","coins")==reward+25,"loot saved")
			start=p.position
			await hold(KEY_A,120)
			check(room.area=="足球场" and not room.switching and p.position.x<start.x-100,"stay after last search")
		else:
			p.position=game.club[0].body.position
			await hold(KEY_E)
			check(game.coins==reward and game.searched.is_empty(),"no loss loot")
		await portal("校园广场")
	check(p.vitals.health==0,"KO retained")
	p.position=room.ORIGIN+Vector2(450,164)
	await portal("301宿舍")
	p.position=room.seat_exit(p.CHARACTER_ID)
	await hold(KEY_E)
	await frames(5)
	for v in room.vitals.values():check(v.resting and v.health>0,"rest after loss")
	await hold(KEY_E)
	await frames(2)
	check(room.party.size()==5 and not p.vitals.resting,"resume")
	print("FOOTBALL: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
