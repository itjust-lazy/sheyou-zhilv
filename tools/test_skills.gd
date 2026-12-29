extends "res://tools/test_boss.gd"

const DATA:={
	&"waic":[150,50,0.75,0.8,3.2,"沙县小吃"],&"su":[90,120,1.2,1.2,4.4,"后场扣杀"],
	&"boss":[100,110,1.1,1.05,4.0,"刺桐风影"],&"huoshan":[120,100,1,1,3.6,"南平加练"],
	&"lazy":[105,110,1.05,1,4.0,"黄金左脚"],&"pc":[105,110,1.1,1.05,4.0,"李家妈篮球"]
}
const BASE:=Vector2(144,216)
var h
var enemy
var friend
var extra
var captured:={}
var all_poses:=false

func frames(n):
	for i in n:await physics_frame

func pic(label):
	if captured.has(label):return
	captured[label]=true
	await capture("skills-"+label)

func start(id,opponent=&""):
	await setup(id)
	if opponent==&"":opponent=&"lazy" if SEATS[id].begins_with("L") else &"su"
	player.position=room.seat_exit(opponent)
	if not await begin():return
	h=d.hero
	enemy=d.bot
	check(enemy.vitals.character_id==opponent and d.participants.size()==6,"challenge "+id)
	var i:=0
	for f in d.bots:
		f.enter(F.State.HIT,120)
		f.brain.wait=200
		f.body.position=Vector2(110+20*i,95)
		i+=1
		if f==enemy:continue
		if f.team==h.team:friend=f
		else:extra=f
	player.position=BASE
	enemy.body.position=BASE+Vector2(22,0)
	h.facing=2
	h.knock=Vector2.ZERO

func reset_actor(f):
	f.enter(F.State.FREE)
	f.cooldown=0
	f.connected=false
	f.knock=Vector2.ZERO
	f.vitals.health=f.vitals.max_health
	f.vitals.stamina=f.vitals.max_stamina
	f.vitals.rage=0
	f.tech.buff=0
	f.tech.flash=0
	f.body.velocity=Vector2.ZERO

func cast():
	h.vitals.rage=100
	await hold(KEY_I)
	check(h.special() and h.vitals.rage==0 and h.sprite.material==null,"I consumes charge "+h.tech.kind)

func basics(id):
	await start(id)
	var values=DATA[id]
	check(h.health==values[0] and h.stamina==values[1] and h.tech.cfg.name==values[5],"identity and limits "+id)
	check(h.vitals.rage==0 and not h.tech.begin(h),"empty locked")
	await hold(KEY_S,6)
	check(is_equal_approx(player.velocity.length(),0.0) or is_equal_approx(player.velocity.length(),82.0*values[2]),"key movement")
	h.move_body(Vector2.DOWN,82,1.0/60)
	check(is_equal_approx(player.velocity.length(),82.0*values[2]),"speed "+id)
	player.position=BASE
	check(h.attack(d.rules.punch) and is_equal_approx(h.duration,0.09/values[3]),"tempo "+id)
	h.tick(h.duration+0.001)
	h.tick(h.duration+0.001)
	check(is_equal_approx(h.duration,0.14/values[3]),"recovery "+id)
	reset_actor(h)
	h.attack(d.rules.kick)
	check(is_equal_approx(h.stamina,values[1]-(3.3 if id==&"lazy" else 3.0)),"kick cost")
	h.tick(h.duration+0.001)
	h.tick(h.duration+0.001)
	check(is_equal_approx(h.duration,0.235*(1.1 if id==&"lazy" else 1.0)/values[3]),"kick recovery")
	check(h.vitals.rage==0,"empty swing")
	reset_actor(h)
	h.facing=2
	h.enter(F.State.GUARD)
	enemy.strike=d.rules.punch
	var before:float=enemy.vitals.rage
	d.impact(enemy,h)
	check(h.health==values[0] and is_equal_approx(h.stamina,values[1]-values[4]) and h.vitals.rage==15 and enemy.vitals.rage==before,"block "+id)
	reset_actor(h)
	h.strike=d.rules.punch
	d.impact(h,friend)
	check(h.vitals.rage==0 and friend.vitals.rage==0,"friendly ignored")
	d.impact(h,enemy)
	check(h.vitals.rage==10 and enemy.vitals.rage==10,"hit and receive")
	h.vitals.rage=95
	d.impact(h,enemy)
	check(h.vitals.rage==100 and h.sprite.material!=null,"charged outline")
	h.vitals.rage=0
	check(h.sprite.material==null,"outline cleared")
	check(is_equal_approx(h.reach(d.rules.punch),24.0*float({&"boss":1.15,&"huoshan":0.9}.get(id,1.0))),"punch range")
	check(is_equal_approx(h.reach(d.rules.kick),32.0*float({&"boss":1.15,&"lazy":1.2}.get(id,1.0))),"kick range")
	check(is_equal_approx(h.base_damage(d.rules.punch),14.0*float({&"pc":1.1,&"huoshan":1.2}.get(id,1.0))),"punch power")
	check(is_equal_approx(h.base_damage(d.rules.kick),23.0*float({&"pc":1.1,&"lazy":1.25}.get(id,1.0))),"kick power")
	check(enemy.vitals.max_health==DATA[enemy.vitals.character_id][0],"same profile on NPC")

func interrupted(id):
	await start(id)
	await cast()
	var before:=Vector2(h.health,h.stamina)
	enemy.strike=d.rules.punch
	d.impact(enemy,h)
	check(h.state==F.State.HIT and h.vitals.rage==10 and h.health<before.x,"interruptible "+id)
	var after:=Vector2(h.health,h.stamina)
	await frames(88)
	check(not h.special() and h.tech.buff==0 and after==Vector2(h.health,h.stamina),"no delayed reward")
	h.vitals.downed=true
	h.vitals.rage=100
	check(not h.tech.begin(h),"no down cast")
	h.vitals.downed=false

func meals():
	await start(&"waic")
	h.vitals.damage(70,35)
	await cast()
	var pos:Vector2=player.position
	for code in [KEY_I,KEY_L,KEY_J,KEY_K,KEY_A]:await hold(code)
	await frames(20)
	await pic("waic")
	check(h.state==F.State.CAST and h.health==80 and player.position==pos,"locked while eating")
	await frames(46)
	check(h.health==110 and h.stamina==35 and h.state==F.State.FREE,"snack +30 +20")
	h.vitals.health=146
	h.vitals.stamina=49
	await cast()
	await frames(74)
	check(h.health==150 and h.stamina==50,"cap")
	await start(&"huoshan")
	await cast()
	await frames(14)
	await pic("huoshan")
	await frames(30)
	await pic("flex")
	check(h.tech.buff==0 and h.state==F.State.CAST,"charge first")
	await frames(17)
	check(h.tech.buff>7.85 and h.tech.buff<=8,"eight seconds")
	h.strike=d.rules.punch
	check(is_equal_approx(h.push(),55*1.15*1.25) and is_equal_approx(h.base_damage(h.strike),14*1.2*1.3),"buff multiplies baseline")
	check(h.health==120 and h.base_damage(d.rules.kick)==23 and h.style.speed==1,"no other buff")
	h.vitals.rage=100
	check(not h.tech.begin(h),"no stacking")
	h.vitals.rage=0
	await frames(60)
	await pic("trained")
	enemy.strike=d.rules.punch
	d.impact(enemy,h)
	check(is_equal_approx(h.knock.length(),55*0.7),"reduced knockback")
	await frames(430)
	check(h.tech.buff==0 and is_equal_approx(h.push(),55*1.15) and is_equal_approx(h.base_damage(h.strike),14*1.2),"buff expired")

func counter():
	await start(&"boss")
	enemy.body.position=BASE+Vector2(22,0)
	extra.body.position=BASE+Vector2(17,15)
	await cast()
	await frames(6)
	await pic("boss")
	check(player.position.x<BASE.x and h.state==F.State.EVADE,"backstep")
	enemy.facing=3
	enemy.strike=d.rules.punch
	enemy.enter(F.State.ACTIVE,0.06)
	check(enemy.in_range(h),"incoming would hit old position")
	await frames(3)
	check(h.state==F.State.DASH and h.health==100 and h.tech.counter_id==enemy.vitals.character_id,"lock real source")
	await frames(8)
	await pic("counter")
	check(enemy.health==enemy.vitals.max_health-28 and extra.health==extra.vitals.max_health and h.health==100,"one counter no collateral")
	await frames(38)
	check(h.state==F.State.FREE,"short recovery")
	await start(&"boss")
	await cast()
	await frames(19)
	check(h.state==F.State.ENDLAG and h.tech.counter_id==&"" and enemy.health==105 and absf(BASE.x-player.position.x-22)<2,"miss no counter")
	await frames(18)
	check(h.state==F.State.FREE and h.vitals.rage==0,"evade expiry")

func offense(id):
	await start(id)
	var kind=h.tech.kind
	h.vitals.rage=100
	await frames(2)
	if id==&"lazy":await pic("rage")
	var distance:float=50 if kind=="gold" else 59
	enemy.body.position=BASE+Vector2(distance,0)
	extra.body.position=BASE+Vector2(39,20)
	friend.body.position=BASE+Vector2(33,-14)
	var other
	for f in d.bots:
		if f.team!=h.team and f!=extra and f!=enemy:other=f
	other.body.position=BASE+Vector2(-29,0)
	var before:float=enemy.health
	await cast()
	await frames(7)
	await pic(kind+"-prep")
	if kind=="dunk":
		await frames(28)
		await pic("jump")
	for n in 70:
		if d.freeze>0:break
		await physics_frame
	await pic(kind)
	var expected:=roundi(23.0*float({&"su":1.8,&"lazy":2.5,&"pc":1.1*1.8}[id]))
	check(d.freeze>0 and enemy.health==before-expected and enemy.state==F.State.HIT,"damage and stop "+kind)
	check(is_equal_approx(enemy.knock.length(),h.tech.hit.push),"knock "+kind)
	if kind=="dunk":check(d.shake_left>0 and absf(player.position.x-BASE.x-38.4)<2,"dash and shake")
	if kind=="gold":check(is_equal_approx(h.tech.hit.reach,57.6) and is_equal_approx(h.tech.hit.push,239.4),"gold dimensions")
	if kind=="smash":check(absf(player.position.x-BASE.x-40)<2,"smash travel")
	if kind!="smash":check(extra.health==extra.vitals.max_health-expected,"multi enemy")
	check(friend.health==friend.vitals.max_health and other.health==other.vitals.max_health,"ally, out of range")
	await frames(13)
	await pic(kind+"-impact")
	print(kind," hp ",enemy.health," expected ",before-expected," phase ",h.state," remaining ",h.remaining)
	for tick in 12:
		if h.state==F.State.ENDLAG:break
		await physics_frame
	check(enemy.health==before-expected and h.state==F.State.ENDLAG,"no repeated hits and recovery "+kind)
	await frames(48)
	check(h.state==F.State.FREE and h.vitals.rage==10*h.tech.victims.size(),"finished "+kind)
	await start(id)
	enemy.body.position=BASE+Vector2(distance,0)
	enemy.facing=3
	enemy.enter(F.State.GUARD)
	enemy.brain.guard=3
	await cast()
	for i in 80:
		if d.blocked:break
		await physics_frame
	check(d.blocked and enemy.health==enemy.vitals.max_health and enemy.vitals.rage==15 and h.vitals.rage==0,"block "+kind)

func geometry(id):
	await start(id)
	player.position=Vector2(108,197)
	enemy.body.position=Vector2(88,183)
	h.facing=3
	if id==&"boss":h.facing=2
	await cast()
	var x:=108.0
	var wall_block:=false
	for n in 85:
		x=minf(x,player.position.x)
		if h.state==F.State.SPECIAL:
			enemy.body.position=Vector2(89,198)
			wall_block=not h.in_range(enemy)
		await physics_frame
	check(x>=102.8 and x<108,"chair blocks movement "+id)
	if id!=&"boss":check(wall_block,"chair blocks hit "+id)

func bot_use(id):
	var main:=&"lazy" if SEATS[id].begins_with("L") else &"su"
	await start(main,id)
	enemy.body.position=BASE+Vector2(44,0)
	reset_actor(enemy)
	enemy.vitals.rage=100
	if id==&"waic":
		check(not enemy.tech.wants(enemy,h),"no overheal")
		enemy.vitals.health=70
	if id==&"boss":
		check(not enemy.tech.wants(enemy,h),"no blind counter")
		enemy.body.position=BASE+Vector2(20,0)
		h.attack(d.rules.punch)
	await frames(2)
	check(enemy.special() and enemy.vitals.rage==0,"NPC activates "+id)
	check(not enemy.tech.begin(enemy),"no repeat "+id)

func run():
	all_poses=OS.get_cmdline_user_args().has("capture")
	for id in DATA:
		await basics(id)
		await bot_use(id)
		if id!=&"boss":await interrupted(id)
	await meals()
	await counter()
	for id in [&"su",&"lazy",&"pc"]:await offense(id)
	for id in [&"su",&"pc",&"boss"]:await geometry(id)
	print("SKILLS: %d checks, %d failures"%[cases,failures])
	quit(int(failures>0))
