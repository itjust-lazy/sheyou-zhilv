extends Node2D

const RECORD_PATH:=preload("res://challenge_records.gd").RUSH_PATH
const ORIGIN:=Vector2.ZERO
const Bar=preload("res://combat/status_bar.gd")
const Stats=preload("res://campus_vitals.gd")
const Rush=preload("res://boss_rush.gd")
const Roster=[
	preload("res://npc/waic.tres"),preload("res://npc/huoshan.tres"),
	preload("res://npc/su.tres"),preload("res://npc/lazy.tres"),
	preload("res://npc/pc.tres"),preload("res://npc/boss.tres")
]
var record_path:=RECORD_PATH
var difficulty:=1
var player=preload("res://player.gd").new()
var outdoor=preload("res://campus_map.gd").new()
var squad=preload("res://campus_party.gd").new(self)
var duel=Rush.new(self)
var party:={}
var bars:=[]
var hud=preload("res://combat/pixel_panel.gd").new()
var paused:=false
var leaving:=false
var option:=0
var nine:=false

func set_course(extended:bool):
	nine=extended
	record_path=Rush.Records.NINE_PATH if nine else RECORD_PATH

func choose_player(id:StringName)->bool:
	for data in Roster:
		if data.character_id==id:
			player.profile=data
			return true
	return false

func _ready():
	y_sort_enabled=true
	outdoor.field=true
	outdoor.z_index=-1
	add_child(outdoor)
	squad.rebuild()
	add_child(player)
	player.set_physics_process(false)
	player.collision_layer=2
	var data=Stats.new(player.CHARACTER_ID,null,100,player)
	add_child(data)
	player.vitals=data
	var layer:=CanvasLayer.new()
	add_child(layer)
	var bar:=Bar.new()
	bar.bind(data,player.DISPLAY_NAME)
	layer.add_child(bar)
	bars.append(bar)
	var front:=CanvasLayer.new()
	front.layer=5
	add_child(front)
	front.add_child(hud)
	hud.draw.connect(draw_overlay)
	duel.begin_round()
	camera()

func _physics_process(dt):
	if not paused and not leaving:duel.tick(dt)

func camera():
	var delta_pos:Vector2=duel.rival.body.position-player.position
	var center:Vector2=player.position+(delta_pos*0.5).limit_length(94)
	var shake:=Vector2.ZERO
	if duel.volley and duel.pin.shake>0:shake=duel.pin.shake_offset()
	var corner:Vector2=(center-Vector2(150,192)+shake).round().clamp(Vector2.ZERO,outdoor.bounds-Vector2(301,384))
	get_viewport().canvas_transform=Transform2D(0,-corner)
	var views:=[]
	for bar in [bars[0],duel.club[0].bar]:
		var pos:Vector2=bar.stats.feet()-corner
		bar.visible=Rect2(0,34,301,371).has_point(pos) and not bar.stats.downed and not (duel.volley and duel.pin.hide_tag(bar.stats))
		if bar.visible:views.append(bar)
	Bar.arrange(views,-corner)

func _process(_dt):
	if leaving:return
	camera()
	hud.queue_redraw()

func choice(i:int)->Rect2:
	return Rect2(57,210+i*36,187,29)

func draw_overlay():
	duel.draw(hud)
	if not paused and duel.phase!=Rush.Phase.RESULT:return
	hud.bar(0,0,301,384,Color("15132d99"))
	hud.panel(26,67,249,268,hud.INK,hud.GOLD)
	var win:bool=duel.defeated==duel.rounds.size()
	var title:String="连战暂停" if paused else "连战通关" if win else "连战失败"
	hud.text_at(98,106,title,hud.GOLD,24)
	hud.text_at(51,137,"击败 %d / %d    用时 %.2f 秒"%[duel.defeated,duel.rounds.size(),duel.total+(duel.elapsed if paused and duel.phase==Rush.Phase.PLAY else 0)],hud.PAPER,14)
	hud.text_at(51,164,player.DISPLAY_NAME+"  ·  "+duel.Records.LEVELS[difficulty]+"  ·  足球场",hud.PAPER,14)
	var note:String="回车确认 · Esc 继续" if paused else duel.record_note if win else "止步于 "+duel.captain_name
	hud.text_at(51,191,note,hud.GOLD,13)
	for i in 3:
		var rect:=choice(i)
		hud.panel(rect.position.x,rect.position.y,187,29,hud.TEAL if option==i else hud.INK,hud.GOLD if option==i else hud.TEAL)
		var title_i:String=["继续战斗" if paused else "重新连战","重新选角","返回首页"][i]
		hud.text_at(119,rect.position.y+20,title_i,hud.PAPER,15)

func _input(event):
	if leaving:return
	var result:bool=duel.phase==Rush.Phase.RESULT
	if event is InputEventKey and not event.echo:
		var code:int=event.keycode if event.keycode else event.physical_keycode
		if code==KEY_ESCAPE and event.pressed:
			if result:choose(1)
			else:
				paused=not paused
				duel.guard=false
				duel.pending=0
				option=0
		elif paused or result:
			if event.pressed:
				match code:
					KEY_UP,KEY_W:option=posmod(option-1,3)
					KEY_DOWN,KEY_S:option=(option+1)%3
					KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:choose(option)
		elif duel.phase==Rush.Phase.PLAY:duel.input(event,code)
		get_viewport().set_input_as_handled()
	elif (paused or result) and (event is InputEventMouseMotion or event is InputEventMouseButton):
		for i in 3:
			if not choice(i).has_point(event.position):continue
			option=i
			if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:choose(i)
			break

func choose(i:int):
	if leaving:return
	if i==0 and paused:
		paused=false
		return
	leaving=true
	navigate.call_deferred(i)

func navigate(i:int):
	var next
	if i==0:
		next=get_script().new()
		next.set_course(nine)
		next.difficulty=difficulty
		next.record_path=record_path
		next.choose_player(player.CHARACTER_ID)
	else:
		next=load("res://menu.tscn").instantiate()
		if i==1:
			next.selection=Roster.find(player.profile)
			next.difficulty=difficulty
	get_viewport().canvas_transform=Transform2D.IDENTITY
	get_tree().root.add_child(next)
	get_tree().current_scene=next
	if i==1:
		next.activate(next.CHALLENGE_ACTION)
		next.select_challenge(true,nine)
	queue_free()

func _exit_tree():
	if not leaving:get_viewport().canvas_transform=Transform2D.IDENTITY
