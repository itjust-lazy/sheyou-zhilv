extends "res://tools/test_npc.gd"

const HALL:="教学楼及教室"
const OFFICE:="教师办公室"
const CLASS:="教室"
const PLAZA:="校园广场"
const NAMES:={"篮球场":"court","健身房":"fitness","食堂":"dining","图书馆":"library",HALL:"hall",CLASS:"class",OFFICE:"office"}
var room
var p
var ids:=[]
var origin:=Vector2(1024,0)

func frames(n:int):
	for j in n:await physics_frame

func go(dest:String):
	var from=room.area
	await frames(2)
	check(room.target()==dest and room.area==from,"prompt "+from+" to "+dest)
	await hold(KEY_E)
	await hold(KEY_E)
	await frames(26)
	check(room.area==dest and not room.switching and p.is_physics_processing(),"arrive "+dest)
	check(room.target()==from,"reciprocal spawn "+from+" in "+dest)
	check(room.party.values()==ids and room.player==p and room.vitals.size()==6,"same group")
	check(p.vitals.health==48 and p.vitals.stamina==36 and p.vitals.rage==18 and room.social.favor(&"lazy",&"su")==37,"state unchanged")
	for body in [p]+ids:
		check(body.position.distance_to(p.position)<85 and not body.test_move(body.global_transform,Vector2.ZERO,null,0.01,true),"safe spawn "+dest)

func walk_to(point:Vector2):
	var nav=room.squad
	var path=nav.grid.get_point_path(nav.cell(p.position),nav.cell(origin+point))
	check(path.size()>0,"route to "+str(point))
	var index:=0
	var steps:=0
	while index<path.size() and steps<1350:
		var gap:Vector2=origin+path[index]-p.position
		if gap.length()<2:
			index+=1
			continue
		var axis:=gap.normalized()
		if absf(axis.x)>.35:Input.action_press("east" if axis.x>0 else "west")
		if absf(axis.y)>.35:Input.action_press("south" if axis.y>0 else "north")
		await physics_frame
		for action in ["west","east","north","south"]:Input.action_release(action)
		steps+=1
	await frames(2)
	check(p.position.distance_to(origin+point)<7,"walk "+room.area+" to "+str(point)+" reached "+str(p.position-origin))

func shots():
	if not OS.get_cmdline_user_args().has("capture"):return
	await process_frame
	await capture("place-"+NAMES[room.area])
	var viewport:=SubViewport.new()
	viewport.size=room.outdoor.bounds
	viewport.disable_3d=true
	viewport.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(load("res://campus_places.gd").new(room.area))
	await RenderingServer.frame_post_draw
	check(viewport.get_texture().get_image().save_png("res://tools/map-"+NAMES[room.area]+".png")==OK,"overview")
	viewport.queue_free()

func inspect_place():
	var map=room.outdoor
	var label=room.area
	var start:Vector2=p.position
	var dir:=KEY_S if start.y<145 else KEY_W
	key(KEY_SHIFT,true)
	key(dir,true)
	await frames(7)
	check(p.running==(label=="篮球场"),"shift "+label)
	key(dir,false)
	key(KEY_SHIFT,false)
	await frames(2)
	for item in map.fixtures:
		var r:Rect2=item[1]
		for other in map.fixtures:
			if item!=other and r.intersects(other[1]):check(false,"overlap "+label+" "+item[0]+" / "+other[0])
		var transform:=Transform2D(0,origin+r.get_center())
		check(p.test_move(transform,Vector2.ZERO,null,0.01,true),"collider "+label+" "+item[0])
	for corner in [Vector2(26,91),map.bounds-Vector2(26,44)]:
		p.position=origin+corner
		await frames(2)
		var camera:Vector2=-root.canvas_transform.origin-origin
		check(camera==(Vector2.ZERO if corner.x==26 else map.bounds-Vector2(301,384)),"camera "+label)
		var side:=1 if corner.x>26 else -1
		check(p.test_move(p.global_transform,Vector2(side*60,0)) and p.test_move(p.global_transform,Vector2(0,side*60)),"bounds "+label)
	p.position=start
	var center:Vector2=map.bounds/2
	if label=="图书馆":center=Vector2(304,272)
	if label=="食堂":center=Vector2(304,243)
	if label==HALL:center=Vector2(336,264)
	if label==OFFICE:center=Vector2(236,214)
	await walk_to(center)
	await frames(135)
	for b in ids:check(b.position.distance_to(p.position)<105,"party catches up "+label+" "+str(b.position-origin))
	await shots()
	print("Explored ",label," / ",map.fixtures.size()," fixtures")

func gate(dest:String):
	var spot:Vector2=room.outdoor.gates[dest]
	await walk_to(spot+Vector2(0,24 if spot.y==80 else -24))
	await go(dest)

func run():
	room=load("res://campus.tscn").instantiate()
	room.save_path=""
	root.add_child(room)
	current_scene=room
	p=room.player
	await physics_frame
	for a in room.conversation.residents:room.toggle_member(a)
	ids=room.party.values()
	p.vitals.health=48
	p.vitals.stamina=36
	p.vitals.rage=18
	room.social.pair(&"lazy",&"su").favor=37
	p.position=Vector2(150,333)
	await go(PLAZA)
	for title in ["篮球场","健身房","食堂","图书馆",HALL,OFFICE]:
		await walk_to(room.outdoor.DOORS[title]+Vector2(0,24))
		await go(title)
		await inspect_place()
		if title==HALL:
			await gate(CLASS)
			await inspect_place()
			await gate(HALL)
			await gate(OFFICE)
			await gate(HALL)
		await gate(PLAZA)
	await walk_to(Vector2(450,164))
	await go("301宿舍")
	check(root.canvas_transform==Transform2D.IDENTITY,"restore dorm camera")
	print("PLACES: ",cases," checks, ",failures," failures")
	quit(int(failures>0))
