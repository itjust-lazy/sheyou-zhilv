extends "res://tools/test_npc.gd"

var room
var p

func cross_to(dest:String):
	var old=room.area
	await physics_frame
	check(room.area==old and not room.switching,"no automatic travel")
	check(room.target()==dest,"target "+dest)
	await hold(KEY_E)
	check(room.switching,"fade locks input")
	await hold(KEY_E)
	for i in 28:await physics_frame
	check(room.area==dest and not room.switching and p.is_physics_processing(),"arrive "+dest)
	check(room.player==p and room.vitals.size()==6 and room.conversation.residents.size()==5,"same residents")
	check(p.vitals.health==51 and p.vitals.stamina==37 and p.vitals.rage==12,"retain stats")
	check(room.social.favor(&"lazy",&"su")==23,"retain favor")

func run():
	var menu=load("res://menu.tscn").instantiate()
	menu.story_path="user://map-test-%d.cfg"%Time.get_ticks_usec()
	menu.campus_social=menu.story_path+".json"
	root.add_child(menu)
	await hold(KEY_C)
	check(menu.campus and menu.choosing,"campus menu")
	await hold(KEY_ENTER)
	await process_frame
	room=current_scene
	p=room.player
	check(room.social.path!=room.social.SAVE and room.area=="301宿舍","isolated start")
	await hold(KEY_ESCAPE)
	# Map regression starts with both venues open. test_campaign covers unlocking.
	room.campaign.data.chapter=2
	room.campaign.data.areas=room.OPEN.duplicate()
	room.campaign.data.met=["huoshan","boss","pc","waic","su"]
	room.social.pair(&"lazy",&"su").favor=23
	p.vitals.health=51
	p.vitals.stamina=37
	p.vitals.rage=12
	await hold(KEY_S,40)
	check(p.position.y<=347,"dorm wall")
	await cross_to("校园广场")
	var origin=room.ORIGIN
	await hold(KEY_W,30)
	check(p.position.y>=146,"dorm facade collision")
	for title in room.outdoor.DOORS:
		check(title in room.OPEN,"open gate "+title)
	p.position=origin+Vector2(450,264)
	await hold(KEY_A,105)
	await cross_to("室内排球场")
	await hold(KEY_W,240)
	check(p.position.y>=431 and p.position.y<433,"net collision")
	await hold(KEY_A,125)
	await hold(KEY_W,95)
	check(p.position.y<330,"walk around net")
	await hold(KEY_S,340)
	check(p.position.y<=762,"gym boundary")
	await hold(KEY_D,125)
	await cross_to("校园广场")
	check(room.target()=="室内排球场","gym return")
	p.position=origin+Vector2(450,170)
	await hold(KEY_S,430)
	await cross_to("足球场")
	p.position=origin+Vector2(640,440)
	await process_frame
	await process_frame
	check(root.canvas_transform*p.position==Vector2(150,192),"camera follows")
	p.position=origin+Vector2(165,440)
	await hold(KEY_A,30)
	check(p.position.x>=origin.x+144,"goal collision")
	p.position=origin+Vector2(640,815)
	await cross_to("校园广场")
	check(room.target()=="足球场","return at field gate")
	await hold(KEY_W,430)
	await cross_to("301宿舍")
	check(root.canvas_transform==Transform2D.IDENTITY and room.conversation.visible,"restore dorm")
	p.position=room.seat_exit(p.CHARACTER_ID)
	await hold(KEY_E)
	check(p.vitals.resting and not room.switching,"chair")
	await hold(KEY_E)
	check(not p.vitals.resting,"stand")
	room.social.path=""
	p.position=room.seat_exit(&"huoshan")
	await hold(KEY_E)
	check(room.conversation.speaker!=null and not room.switching,"talk")
	await hold(KEY_E)
	check(room.conversation.speaker==null and not room.switching,"close conversation")
	print("CAMPUS: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
