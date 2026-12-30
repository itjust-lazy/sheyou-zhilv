extends "res://room.gd"

const MapArt = preload("res://campus_map.gd")
const Places = preload("res://campus_places.gd")
const C=preload("res://campus_rules.gd")
const Match=preload("res://football.gd")
var party:={}
var squad=preload("res://campus_party.gd").new(self)
var game=Match.new(self)
var campaign
var social_file:=""

func configure_story(file:String,state:Dictionary,relations:String,reset:bool,track:bool):
	campaign=preload("res://campaign.gd").new(self,file,state)
	campaign.tracking=track
	social_file=relations
	save_path="" if reset else relations

func make_player():
	return preload("res://campus_player.gd").new()

func make_conversation():
	return preload("res://campus_chat.gd").new()

func make_vitals(id,maximum,actor) -> Vitals:
	return preload("res://campus_vitals.gd").new(id,seat_for(id),maximum,actor)

func toggle_member(actor):
	if party.has(actor):
		squad.seat(actor)
		party.erase(actor)
	elif party.size()+1<C.PARTY_SIZE:
		party[actor]=null
		squad.stand(actor)
	conversation.refresh()
	if campaign:
		if party.has(actor):squad.regroup()
		campaign.save()

func can_run()->bool:
	return area in ["校园广场","足球场","篮球场"] and not switching and game.phase in [Match.Phase.IDLE,Match.Phase.RESULT] and not conversation.busy and not conversation.speaker and not player.vitals.downed and not player.vitals.resting
const OPEN := ["301宿舍","校园广场","足球场","室内排球场","篮球场","健身房","食堂","图书馆","教学楼及教室","教室","教师办公室"]
const ORIGIN := Vector2(1024,0)
var area := "301宿舍"
var outdoor: MapArt
var switching := false
var hud := preload("res://combat/pixel_panel.gd").new()
var curtain := ColorRect.new()

func _init():
	save_path="user://campus-v1.json"

func _ready():
	super()
	# Recruits also get compact labels when they join.
	for view in bars:
		view.compact_when_idle=view.stats!=player.vitals
	squad.rebuild()
	var layer := CanvasLayer.new()
	layer.layer=5
	add_child(layer)
	layer.add_child(hud)
	hud.draw.connect(draw_route)
	curtain.size=Vector2(301,384)
	curtain.color=Color.BLACK
	curtain.modulate.a=0
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)
	if campaign:
		social.path=social_file
		add_child(campaign.ui)
		campaign.begin()

func target() -> String:
	if switching or game.phase!=Match.Phase.IDLE or conversation.busy or conversation.speaker or player.vitals.in_combat or player.vitals.downed or player.vitals.resting:
		return ""
	if outdoor:
		return outdoor.nearby(player.position-ORIGIN)
	if absf(player.position.x-150)<=32 and player.position.y>=320:
		return "校园广场"
	return ""

func _input(event):
	if campaign and not switching and event is InputEventKey:
		var code:int=event.keycode if event.keycode else event.physical_keycode
		if event.pressed and not event.echo and campaign.ui.handle(code):
			get_viewport().set_input_as_handled()
			return
		if campaign.ui.page!="":
			get_viewport().set_input_as_handled()
			return
		if event.pressed and not event.echo and code==KEY_E and game.phase==Match.Phase.IDLE and game.near_captain() and campaign.captain():
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and not event.echo and not switching:
		var key:int=event.keycode if event.keycode else event.physical_keycode
		if game.phase!=Match.Phase.IDLE or (key==KEY_E and game.near_captain()):
			game.input(event,key)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode if event.keycode else event.physical_keycode)==KEY_E:
		var dest := target()
		if switching or dest!="":
			get_viewport().set_input_as_handled()
			if dest in OPEN and (not campaign or campaign.door(dest)):
				travel(dest)

func travel(dest: String):
	switching=true
	player.running=false
	C.stride(player.sprite,0,0,false)
	player.set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(curtain,"modulate:a",1.0,0.16)
	tween.tween_callback(swap_map.bind(dest))
	tween.tween_property(curtain,"modulate:a",0.0,0.18)
	await tween.finished
	player.set_physics_process(not campaign or campaign.ui.page=="")
	switching=false

func swap_map(dest: String):
	if game.phase==Match.Phase.DEFEAT:game.cleanup()
	if outdoor:
		outdoor.free()
		outdoor=null
	var inside := dest=="301宿舍"
	conversation.visible=inside
	conversation.process_mode=Node.PROCESS_MODE_INHERIT if inside else Node.PROCESS_MODE_DISABLED
	for view in bars:
		view.visible=inside or view==bars[0]
	if inside:
		get_viewport().canvas_transform=Transform2D.IDENTITY
		player.position=Vector2(150,333)
		conversation.refresh()
	else:
		outdoor=Places.new(dest) if Places.SIZES.has(dest) else MapArt.new()
		outdoor.field=dest=="足球场"
		outdoor.gym=dest=="室内排球场"
		outdoor.position=ORIGIN
		outdoor.z_index=-1
		add_child(outdoor)
		var source:="教学楼及教室" if area=="教室" and dest=="校园广场" else area
		player.position=ORIGIN+outdoor.arrival(source)
		follow()
	bars[0].leader.visible=inside
	area=dest
	var club:Dictionary=campaign.faction() if campaign else {}
	game.venue=club if club.has("move") else {}
	game.visit(area in ["足球场","室内排球场"] or not game.venue.is_empty())
	if campaign and game.club.size()>0:campaign.fill_reserves()
	squad.regroup()
	if campaign:campaign.arrived()

func follow():
	var corner: Vector2 = (game.focus.position if game.focus else player.position)-ORIGIN-Vector2(150,192)
	corner=corner.round().clamp(Vector2.ZERO,outdoor.bounds-Vector2(301,384))
	if outdoor.gym and game.volley and game.pin.shake>0:
		corner=(corner+game.pin.shake_offset()).clamp(Vector2.ZERO,outdoor.bounds-Vector2(301,384))
	get_viewport().canvas_transform=Transform2D(0,-ORIGIN-corner)

func hud_offset() -> int:
	if area in Places.SIZES and player.position.y<190:return 343
	return 343 if player.position.y+get_viewport().canvas_transform.origin.y<72 else 0

func _physics_process(dt):
	if switching or conversation.busy:return
	if campaign:
		if campaign.ui.page!="":return
		campaign.tick(dt)
	game.tick(dt)
	if campaign and game.phase==Match.Phase.RESULT and campaign.data.pending!="":
		campaign.scene(campaign.data.pending)
		return
	if game.phase in [Match.Phase.IDLE,Match.Phase.RESULT] and not party.is_empty():squad.follow(dt)

func _process(dt):
	if outdoor:
		follow()
		var views:=[]
		var offset:=get_viewport().canvas_transform.origin
		for view in bars+game.club.map(func(n):return n.bar):
			var v=view.stats
			var present:bool=v==player.vitals or party.has(v._occupant) or (game.phase!=Match.Phase.RESULT and not vitals.has(v.character_id) and v.chair==null and not v._occupant is Sprite2D)
			if outdoor.gym and game.phase==Match.Phase.PLAY and game.pin.hide_tag(v):present=false
			view.visible=game.phase!=Match.Phase.DEFEAT and present and not v.downed and Rect2(-20,-10,341,450).has_point(v.feet()+offset)
			view.leader.visible=view.visible
			if view.visible:views.append(view)
		StatusBar.arrange(views,offset)
	elif campaign:
		var views:=[]
		for bar in bars:
			bar.visible=campaign.ui.resume!="recover" and (bar.stats.chair!=null or party.get(bar.stats._occupant)!=null)
			if bar.visible:views.append(bar)
		var prompt:=Rect2()
		if conversation.nearby and not conversation.speaker:
			prompt=Rect2(int(conversation.nearby.global_position.x)-58,conversation.prompt_y,116,28)
		StatusBar.arrange(views,Vector2.ZERO,prompt)
	else:super(dt)
	hud.queue_redraw()

func draw_route():
	if campaign and campaign.ui.page!="":
		campaign.ui.draw()
		return
	draw_map_hud()
	if campaign:
		hud.draw_set_transform(Vector2.ZERO)
		if game.phase==Match.Phase.IDLE and not conversation.speaker and not conversation.busy:
			campaign.ui.tracker()
		campaign.ui.draw()

func draw_map_hud():
	game.draw(hud)
	if game.phase!=Match.Phase.IDLE:return
	if outdoor:hud.draw_set_transform(Vector2(0,hud_offset()))
	if not conversation.speaker and not conversation.busy:
		hud.panel(3,3,106,22,hud.INK,hud.GOLD)
		hud.text_at(9,18,"队伍 %d/%d  币%d"%[party.size()+1,C.PARTY_SIZE,game.coins],hud.PAPER)
		if not outdoor:
			hud.panel(194,3,104,22,hud.TEAL,hud.GOLD)
			hud.text_at(202,18,"校园声望 %d"%game.fame,hud.PAPER)
	if outdoor:
		hud.panel(206,7,87,23,hud.TEAL,hud.GOLD)
		hud.text_at(214,23,"教学楼走廊" if area=="教学楼及教室" else area,hud.PAPER,14)
		var sign := "↑宿舍 ↓足球" if area=="校园广场" else "↓ 广场出口"
		if campaign and area=="校园广场" and campaign.data.chapter>=2:
			var goal:String=campaign.destination()
			if goal=="教室":goal="教学楼及教室"
			if outdoor.DOORS.has(goal):
				var diff:Vector2=ORIGIN+outdoor.DOORS[goal]-player.position
				sign=("→" if diff.x>0 else "←") if absf(diff.x)>absf(diff.y) else ("↓" if diff.y>0 else "↑")
				sign+=" "+("教学楼" if goal=="教学楼及教室" else goal)
		if area=="教室":sign="↓ 教学走廊"
		if area=="教学楼及教室":sign="←教室 办公→"
		if area=="教师办公室":sign="↓ 走廊 / 广场"
		if not game.club.is_empty() and (game.venue.is_empty() or campaign.destination()==area):
			var diff:Vector2=game.club[0].body.position-player.position
			sign=("→" if diff.x>0 else "←") if absf(diff.x)>absf(diff.y) else ("↓" if diff.y>0 else "↑")
			sign+=" 队长 %d"%int(diff.length())
		hud.panel(111,5,90,22,hud.INK,hud.TEAL)
		hud.text_at(116,21,sign,hud.PAPER,12)
		hud.draw_set_transform(Vector2.ZERO)
	var dest := target()
	if dest.is_empty():return
	var msg := "按 E 进入"+dest
	if dest=="教学楼及教室":msg="按 E 进入教学楼走廊"
	if dest=="校园广场":msg="按 E 前往校园广场"
	if campaign and dest=="室内排球场" and dest not in campaign.data.areas:msg="排球馆 · 先战胜足球队"
	var y := 54 if player.position.y+get_viewport().canvas_transform.origin.y>280 else (304 if hud_offset()>0 else 338)
	hud.panel(54,y,193,28,hud.TEAL,hud.GOLD)
	hud.text_at(150-int(hud.font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x/2),y+19,msg,hud.PAPER,14)

func _exit_tree():
	if outdoor:get_viewport().canvas_transform=Transform2D.IDENTITY
