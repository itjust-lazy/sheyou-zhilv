extends "res://combat/pixel_panel.gd"

const ROOM := preload("res://room.tscn")
const Relations := preload("res://social/relations.gd")
var save_path := Relations.SAVE
var saved_members := {}
const BACKGROUND := preload("res://art/rooftop.png")
const LOGO := preload("res://art/title301.png")
const ROSTER := [
	preload("res://npc/waic.tres"), preload("res://npc/huoshan.tres"),
	preload("res://npc/su.tres"), preload("res://npc/lazy.tres"),
	preload("res://npc/pc.tres"), preload("res://npc/boss.tres")
]
const PRIMARY := 10
const SECONDARY := 11
const COLUMNS := [[0,5,2],[1,3,4]]
const NIGHT := Color("191932")
const SUN := Color("ffcf53")
const LIGHT := Color("fff6ca")
const ORANGE := Color("ff8145")
const BLUE := Color("66e0ea")
const START := Rect2(13,303,135,33)
const CAMPUS := Rect2(13,254,161,39)
const RESUME := Rect2(177,254,111,39)
const SETTINGS := Rect2(13,342,84,30)
const EXIT := Rect2(204,342,84,30)
const DEBUG_BUTTON:=Rect2(101,342,99,30)
const DEBUG_ACTION:=18
var training:=false
const CHALLENGE := Rect2(153,303,135,33)
const Story=preload("res://campaign.gd")
const OPTIONS="user://301-settings.cfg"
var story_path:=Story.D.SAVE
var campus_social:=Story.D.SOCIAL
var slot:={}
var continuing:=false
var overlay:=""
var tracking:=true
var fullscreen:=false
var opt:=0
const Sfx=preload("res://combat/sfx.gd")
const CHALLENGE_ACTION := 13
const Arena := preload("res://challenge.gd")
const SOLO_TAB := Rect2(20,10,126,31)
const RUSH_TAB := Rect2(155,10,126,31)
const PAIR_BUTTON := Rect2(20,45,126,23)
const NINE_BUTTON := Rect2(155,45,126,23)
var rush:=false
var nine:=false
const Records := preload("res://challenge_records.gd")
var challenge := false
var difficulty := 1
var records := ConfigFile.new()

func difficulty_rect(i:int) -> Rect2:
	return Rect2(21+i*88,286,83,24)

const CAMPUS_ACTION := 12
const CAMPUS_ROOM := preload("res://campus.tscn")
var campus := false
const CONFIRM := Rect2(64,294,173,36)
const BACK := Rect2(94,342,113,27)
var choosing := false
var launching := false
var selection := 3
var hover := -1
var time := 0.0
var previous_tick := -1
var bold := SystemFont.new()

func _ready():
	super()
	slot=Story.load_slot(story_path)
	var cfg:=ConfigFile.new()
	if cfg.load(OPTIONS)==OK:
		tracking=cfg.get_value("settings","tracking",true)
		fullscreen=cfg.get_value("settings","fullscreen",false)
		if fullscreen:get_window().mode=Window.MODE_FULLSCREEN
	saved_members=Relations.read_save(save_path).get("people",{})
	bold.font_names=PackedStringArray(["Microsoft YaHei","SimHei","Noto Sans CJK SC"])
	bold.font_weight=700
	bold.antialiasing=TextServer.FONT_ANTIALIASING_NONE
	bold.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_DISABLED
	bold.hinting=TextServer.HINTING_NORMAL

func _process(dt: float):
	time+=dt
	if int(time*12)!=previous_tick:
		previous_tick=int(time*12)
		queue_redraw()

func card(i: int) -> Rect2:
	var col := int(i in COLUMNS[1])
	var row: int = COLUMNS[col].find(i)
	return Rect2(18+138*col,72+row*72,127,64)

func at(point: Vector2) -> int:
	if overlay!="":
		for i in (4 if overlay=="options" else 3):
			if option_button(i).has_point(point):return 31+i
		return -1
	if not choosing and RESUME.has_point(point):return 16 if not slot.is_empty() else -1
	if not choosing and DEBUG_BUTTON.has_point(point):return DEBUG_ACTION
	if not choosing and SETTINGS.has_point(point):return 17
	if not choosing and CHALLENGE.has_point(point):return CHALLENGE_ACTION
	if not choosing and CAMPUS.has_point(point):return CAMPUS_ACTION
	if choosing:
		if challenge:
			if SOLO_TAB.has_point(point):return 14
			if RUSH_TAB.has_point(point):return 15
			if rush and PAIR_BUTTON.has_point(point):return 23
			if rush and NINE_BUTTON.has_point(point):return 24
			for i in 3:
				if difficulty_rect(i).has_point(point):return 20+i
		for i in ROSTER.size():
			if card(i).has_point(point): return i
	if choosing and challenge:
		if Rect2(21,320,165,36).has_point(point):return PRIMARY
		if Rect2(191,324,89,27).has_point(point):return SECONDARY
		return -1
	if (CONFIRM if choosing else START).has_point(point): return PRIMARY
	if (BACK if choosing else EXIT).has_point(point): return SECONDARY
	return -1

func focus_at(point: Vector2):
	hover=at(point)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover>=0 else Input.CURSOR_ARROW)
	queue_redraw()

func _exit_tree():
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _input(event: InputEvent):
	if launching: return
	if event is InputEventMouseMotion:
		focus_at(event.position)
	elif event is InputEventMouseButton and event.pressed and not event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
		activate(at(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.keycode if event.keycode else event.physical_keycode
		if overlay!="":
			match code:
				KEY_UP,KEY_DOWN,KEY_W,KEY_S:opt=posmod(opt+(-1 if code in [KEY_UP,KEY_W] else 1),4 if overlay=="options" else 3)
				KEY_LEFT,KEY_RIGHT:
					if overlay=="options" and opt==2:activate(35 if code==KEY_LEFT else 36)
				KEY_ENTER,KEY_SPACE,KEY_KP_ENTER:activate(31+opt)
				KEY_ESCAPE:overlay=""
			queue_redraw()
			get_viewport().set_input_as_handled()
			return
		match code:
			KEY_F:
				if not choosing:activate(PRIMARY)
			KEY_R:
				if not choosing:activate(16)
			KEY_O:
				if not choosing:activate(17)
			KEY_F3:
				if not choosing:activate(DEBUG_ACTION)
			KEY_V:
				if not choosing:activate(CHALLENGE_ACTION)
				elif challenge:activate(14)
			KEY_B:
				if not choosing:activate(CHALLENGE_ACTION)
				if choosing and challenge:activate(15)
			KEY_N:
				if choosing and challenge and rush:activate(23 if nine else 24)
			KEY_TAB:
				if choosing and challenge:activate(14 if rush else 15)
			KEY_1,KEY_2,KEY_3:
				if choosing and challenge:activate(20+code-KEY_1)
			KEY_C:
				if not choosing:activate(CAMPUS_ACTION)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: activate(PRIMARY if choosing else CAMPUS_ACTION if slot.is_empty() else 16)
			KEY_ESCAPE:
				if choosing: activate(SECONDARY)
			KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D:
				if choosing:
					var side := int(selection in COLUMNS[1])
					selection=COLUMNS[1-side][COLUMNS[side].find(selection)]
			KEY_UP,KEY_DOWN,KEY_W,KEY_S:
				if choosing:
					var column: Array=COLUMNS[int(selection in COLUMNS[1])]
					var step := -1 if code in [KEY_UP,KEY_W] else 1
					selection=column[posmod(column.find(selection)+step,column.size())]
			_: return
		hover=-1
		queue_redraw()
	else: return
	get_viewport().set_input_as_handled()

func select_challenge(bosses:bool,extended:=false):
	rush=bosses
	nine=rush and extended
	records=ConfigFile.new()
	records.load(Records.NINE_PATH if nine else Records.RUSH_PATH if rush else Records.PATH)
	queue_redraw()

func activate(index: int):
	if index<0 or launching: return
	if overlay!="":
		if index==(34 if overlay=="options" else 33):overlay=""
		elif overlay=="reset":
			if index==31:
				launching=true
				launch.call_deferred()
			else:overlay=""
		else:
			if index==31:
				fullscreen=not fullscreen
				get_window().mode=Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
			elif index==32:tracking=not tracking
			else:
				opt=2
				var step:=-10 if index==35 else 10
				Sfx.volume=0 if index==33 and Sfx.volume==100 else clampi(Sfx.volume+step,0,100)
				Sfx.emit_sound(self,"punch")
			var cfg:=ConfigFile.new()
			cfg.set_value("settings","sfx",Sfx.volume)
			cfg.set_value("settings","tracking",tracking)
			cfg.set_value("settings","fullscreen",fullscreen)
			cfg.save(OPTIONS)
	elif index==17:
		opt=0
		overlay="options"
	elif index==16:
		if slot.is_empty():return
		training=false
		continuing=true
		challenge=false
		campus=true
		launching=true
		launch.call_deferred()
	elif choosing and challenge and rush and index in [23,24]:
		select_challenge(true,index==24)
	elif index in [20,21,22]:
		difficulty=index-20
	elif choosing and challenge and index in [14,15]:
		select_challenge(index==15)
	elif index<ROSTER.size():
		selection=index
	elif index==SECONDARY:
		if not choosing:
			get_tree().quit()
			return
		choosing=false
	elif not choosing:
		training=index==DEBUG_ACTION
		challenge=index==CHALLENGE_ACTION
		campus=index==CAMPUS_ACTION
		if challenge:select_challenge(false)
		saved_members={} if training or challenge or campus else Relations.read_save(save_path).get("people",{})
		choosing=true
	elif campus and not slot.is_empty():
		overlay="reset"
		opt=1
	else:
		launching=true
		launch.call_deferred()
	focus_at(get_viewport().get_mouse_position())

func launch():
	var room = preload("res://debug_room.gd").new() if training else (load("res://rush_arena.gd").new() if rush else Arena.new()) if challenge else (CAMPUS_ROOM if campus else ROOM).instantiate()
	if challenge:
		room.difficulty=difficulty
		if rush:room.set_course(nine)
	elif campus:room.configure_story(story_path,slot if continuing else {},campus_social,not continuing and not slot.is_empty(),tracking)
	elif not training:room.save_path=save_path
	if not room.choose_player(StringName(slot.hero) if continuing else ROSTER[selection].character_id):
		room.free()
		launching=false
		push_error("无法载入角色")
		return
	var tree := get_tree()
	tree.root.add_child(room)
	tree.current_scene=room
	queue_free()

func center(x: int, y: int, title: String, color: Color, size: int, shadow:=false):
	var pos := Vector2(x-floorf(bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2),y)
	if shadow:
		draw_string(bold,pos+Vector2(1,2),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,NIGHT)
	draw_string(bold,pos,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func block(rect: Rect2, fill: Color, edge: Color):
	var x:=int(rect.position.x)
	var y:=int(rect.position.y)
	var w:=int(rect.size.x)
	var h:=int(rect.size.y)
	bar(x+3,y,w-6,h,NIGHT)
	bar(x,y+3,w,h-6,NIGHT)
	bar(x+4,y+2,w-8,h-4,edge)
	bar(x+2,y+4,w-4,h-8,edge)
	bar(x+4,y+4,w-8,h-8,fill)

func play_button(rect: Rect2, title: String):
	var active := hover==(CAMPUS_ACTION if rect==CAMPUS else PRIMARY)
	var y:=int(rect.position.y)-(1 if active else 0)
	var x:=int(rect.position.x)
	var w:=int(rect.size.x)
	var h:=int(rect.size.y)
	block(Rect2(x,y+4,w,h),Color("c14332"),Color("c14332"))
	block(Rect2(x,y,w,h),Color("ffe987") if active else SUN,Color("fff2ad"))
	bar(x+4,y+h-6,w-8,4,ORANGE)
	for i in 3:
		bar(x+6,y+6+i*3,12-i*3,2,LIGHT)
		bar(x+w-18+i*3,y+h-9-i*3,12-i*3,2,Color("ffad3f"))
	var pulse:=int(time*2)%2
	for i in 6:
		bar(x+27+i+pulse,y+h/2-5+i,2,11-i*2,NIGHT)
	center(x+w/2+5,y+h/2+6,title,NIGHT,18)

func small_button(rect: Rect2, label: String):
	block(rect,Color("45365b") if hover==SECONDARY else Color("292748"),SUN if hover==SECONDARY else Color("69638f"))
	center(int(rect.get_center().x),int(rect.position.y)+18,label,LIGHT,13)

func star(x: int,y: int,sz: int):
	bar(x-sz,y,sz*2+1,1,LIGHT)
	bar(x,y-sz-1,1,sz*2+3,LIGHT)
	if sz>=3:bar(x-1,y-1,3,3,LIGHT)

func title_screen():
	for i in 3:
		for s in [-1,1]:
			bar(150+s*(38+i*6)-2,27,4,3,ORANGE if i==0 else SUN)
	block(Rect2(119,15,63,26),Color("22475c"),Color("83e4dc"))
	center(150,33,"F3-301",LIGHT,13)
	draw_texture(LOGO,Vector2(0,43))
	star(46,56,2+int(time*2)%3)
	star(265,103,4-int(time*2)%3)
	# Draw the two teams facing one another using their actual combat sheets.
	for i in [0,1,5,4,2,3]:
		var x:int=[24,276,113,187,232,68][i]
		var y:int=[229,229,247,247,238,238][i]
		bar(x-17,y-6,34,6,Color("4d233eb0"))
		bar(x-13,y-7,26,8,Color("44213e90"))
		var pose:=int(time*2.6+i*0.6)%2
		var row:=2 if i in COLUMNS[0] else 3
		draw_texture_rect_region(ROSTER[i].combat_sheet,Rect2(x-32,y-62,64,68),Rect2(16+64*pose,row*64+13,32,34))
	# Central match emblem against the setting sun.
	for s in [-1,1]:
		for i in 3:
			bar(150+s*(14+i*2)-1,202+3*i,3,1,LIGHT)
	center(150,215,"VS",NIGHT,18,true)
	center(150,213,"VS",LIGHT,18)
	play_button(CAMPUS,"校园征服")
	bar(147,259,20,16,ORANGE)
	center(157,272,"C",NIGHT,12)
	block(RESUME,TEAL if not slot.is_empty() else NIGHT,SUN if hover==16 else BLUE if not slot.is_empty() else Color("69638f"))
	center(232,271,"继续游戏 [R]",LIGHT if not slot.is_empty() else Color("ada4b9"),13)
	center(232,286,Story.D.TITLES[slot.chapter].get_slice("  ",1) if not slot.is_empty() else "暂无存档",BLUE if not slot.is_empty() else Color("ada4b9"),12)
	for item in [[START,"宿舍自由 [F]",PRIMARY,TEAL],[CHALLENGE,"1V5 挑战 [V]",CHALLENGE_ACTION,Color("994553")],[DEBUG_BUTTON,"Debug [F3]",DEBUG_ACTION,TEAL],[SETTINGS,"设置 [O]",17,Color("292748")],[EXIT,"退出游戏",SECONDARY,Color("292748")]]:
		var rect:Rect2=item[0]
		var active:bool=hover==item[2]
		block(rect,item[3],SUN if active else BLUE if item[2]==PRIMARY else ORANGE if item[2]==CHALLENGE_ACTION else Color("69638f"))
		center(int(rect.get_center().x),int(rect.get_center().y)+5,item[1],LIGHT,14)

func option_button(i:int)->Rect2:
	return Rect2(44,153+i*40,213,33)

func draw_options():
	bar(0,0,301,384,Color("17152bc9"))
	block(Rect2(23,84,255,245 if overlay=="options" else 209),NIGHT,SUN)
	var reset:=overlay=="reset"
	center(150,114,"新游戏" if reset else "游戏设置",SUN,19)
	center(150,138,"将覆盖当前校园进度及关系" if reset else "↑ ↓ 选择  回车切换  ← → 调音量",LIGHT,13)
	var items:=["确认覆盖","取消","返回"] if reset else ["全屏显示   "+("开" if fullscreen else "关"),"主线追踪   "+("开" if tracking else "关"),"音效音量   %d%%"%Sfx.volume,"返回"]
	for i in items.size():
		var selected:bool=(hover-31 if hover>=31 else opt)==i
		block(option_button(i),TEAL if selected else NIGHT,SUN if selected else TEAL)
		center(150,175+i*40,items[i],LIGHT,14)

func select_screen():
	bar(0,0,301,384,Color("151530a9"))
	if challenge:
		block(SOLO_TAB,TEAL if not rush else NIGHT,SUN if not rush else BLUE if hover==14 else TEAL)
		block(RUSH_TAB,Color("994553") if rush else NIGHT,SUN if rush else BLUE if hover==15 else TEAL)
		center(83,31,"1V5 挑战 [V]",LIGHT,15)
		center(218,31,"Boss 连战 [B]",LIGHT,15)
		if rush:
			block(PAIR_BUTTON,TEAL if not nine else NIGHT,SUN if not nine else BLUE if hover==23 else TEAL)
			block(NINE_BUTTON,TEAL if nine else NIGHT,SUN if nine else BLUE if hover==24 else TEAL)
			center(83,61,"经典双战",LIGHT if not nine else BLUE,13)
			center(218,61,"九人连战 [N]",LIGHT if nine else BLUE,13)
		else:center(150,59,"选择一名角色，迎战其余五人",BLUE,13)
	else:
		for x in [39,208]:
			bar(x,24,54,2,SUN)
			bar(x+8,29,38,1,ORANGE)
		center(150,35,"Debug" if training else "校园征服" if campus else "选择角色",LIGHT,22,true)
		if training:center(150,59,"空宿舍  ·  10000 血陪练  ·  不攻击",BLUE,13)
		if campus:center(150,59,"新游戏  ·  选择你的队长",BLUE,14)
	for col in (0 if training or challenge or campus else 2):
		var x:=81+col*138
		var c:=ORANGE if col==0 else BLUE
		block(Rect2(x-33,43,67,24),NIGHT,c)
		center(x,59,"左侧" if col==0 else "右侧",c,13)
	for i in ROSTER.size():
		var data:Resource=ROSTER[i]
		var rect:=card(i)
		var x:=int(rect.position.x)
		var y:=int(rect.position.y)
		var selected:=i==selection
		var team:=int(saved_members.get(data.character_id,{}).get("team",1 if i in COLUMNS[0] else 2))
		var accent:Color=[Color("cbc4db"),ORANGE,BLUE][team]
		var bg:Color=[Color("60576f"),Color("994553"),Color("246079")][team]
		var edge:=SUN if selected else (LIGHT if hover==i else accent.darkened(0.18))
		block(rect,NIGHT,edge)
		bar(x+4,y+4,57,56,bg)
		for j in range(3):
			for k in 57:
				bar(x+4+k,y+21+j*13-k/4,1,4,accent.darkened(0.25))
		draw_texture(data.portrait,Vector2(x+12,y+20))
		center(x+91,y+29,data.display_name,SUN if selected else LIGHT,16)
		bar(x+64,y+36,57,16,edge if selected else bg)
		var detail:String=Records.label(records,data.character_id,difficulty) if challenge else data.seat_id+" "+Relations.TEAMS[team]
		if training:detail="可选择" if not selected else "已选择"
		if campus:detail="座位 "+data.seat_id
		center(x+92,y+49,detail,NIGHT if selected else LIGHT,12)
		if selected:
			bar(x+3,y+3,19,18,SUN)
			for k in 4:bar(x+6+k,y+11+k,2,3,NIGHT)
			for k in 8:bar(x+10+k,y+14-k,2,3,NIGHT)
	if challenge:
		for i in 3:
			var r:=difficulty_rect(i)
			block(r,TEAL if difficulty==i else NIGHT,SUN if difficulty==i else BLUE if hover==20+i else TEAL)
			center(int(r.get_center().x),303,str(i+1)+" "+Records.LEVELS[i],LIGHT,13)
		play_button(Rect2(21,320,165,36),"开始连战" if rush else "开始挑战")
		small_button(Rect2(191,324,89,27),"返回首页")
		center(150,378,("足球场 · 九战 · 中场回50血，体力回满" if nine else "足球场 · 勾巴哥 → 吴启轩 · 中场回50血") if rush else "角色下方显示该难度最快用时",LIGHT,12)
		return
	play_button(CONFIRM,"开始练习" if training else "新游戏" if campus else "进入宿舍")
	small_button(BACK,"返回首页")

func _draw():
	draw_texture(BACKGROUND,Vector2.ZERO)
	if choosing:select_screen()
	else:title_screen()
	if overlay!="":draw_options()
