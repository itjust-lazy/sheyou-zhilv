extends "res://combat/pixel_panel.gd"

const DOORS := {
	"室内排球场":Vector2(300,240),
	"301宿舍":Vector2(450,140), "足球场":Vector2(450,754),
	"篮球场":Vector2(136,160), "健身房":Vector2(764,160),
	"食堂":Vector2(136,400), "图书馆":Vector2(764,400),
	"教学楼及教室":Vector2(136,640), "教师办公室":Vector2(764,640)
}
const EXIT := Vector2(640,840)
const WHITE := Color("fff9dd")
var field := false
var gym := false
const GYM_FLOOR:=Rect2(26,86,488,676)
var playable:=GYM_FLOOR
const GYM_EXIT := Vector2(270,762)
var bounds := Vector2(900,800)
var gardens := []
var lamps := []

func arrival(source: String) -> Vector2:
	if gym:return GYM_EXIT-Vector2(0,28)
	if field:return EXIT-Vector2(0,24)
	return DOORS[source]+Vector2(0,-24 if source=="足球场" else 24)

func nearby(feet: Vector2) -> String:
	if gym:return "校园广场" if feet.distance_to(GYM_EXIT)<36 else ""
	if field:return "校园广场" if feet.distance_to(EXIT)<36 else ""
	for title in DOORS:
		if feet.distance_to(DOORS[title])<36:return title
	return ""

func wall(rect: Rect2):
	var body := StaticBody2D.new()
	var hit := CollisionShape2D.new()
	hit.shape=RectangleShape2D.new()
	hit.shape.size=rect.size
	body.position=rect.get_center()
	body.add_child(hit)
	add_child(body)

func setup_venue()->bool:
	return false

func _ready():
	super()
	if setup_venue():return
	if gym:
		bounds=Vector2(540,800)
		var edge:=playable.end
		for r in [Rect2(0,0,bounds.x,playable.position.y),Rect2(0,edge.y,bounds.x,bounds.y-edge.y),
				Rect2(0,playable.position.y,playable.position.x,playable.size.y),
				Rect2(edge.x,playable.position.y,bounds.x-edge.x,playable.size.y),Rect2(112,416,316,9)]:
			wall(r)
		return
	if field:
		bounds=Vector2(1280,880)
		playable=Rect2(14,28,1252,838)
	for r in [Rect2(0,0,bounds.x,28),Rect2(0,bounds.y-14,bounds.x,14),
			Rect2(0,0,14,bounds.y),Rect2(bounds.x-14,0,14,bounds.y)]:
		wall(r)
	if field:
		for x in [116,1136]:wall(Rect2(x,388,28,104))
		wall(Rect2(580,840,120,26))
		return
	for title in DOORS:
		var p:Vector2=DOORS[title]
		if title=="足球场":wall(Rect2(390,754,120,32))
		elif title=="室内排球场":wall(Rect2(234,142,132,98))
		else:wall(Rect2(p.x-94,p.y-110,188,110))
	for x in [284,540]:
		for y in [78,290,530,694]:
			gardens.append(Vector2(x,y))
			wall(Rect2(x,y,76,42))
	for x in [378,522]:
		for y in [172,362,584,726]:
			lamps.append(Vector2(x,y))
			wall(Rect2(x-5,y-7,10,9))

func _draw():
	if gym:
		volleyball()
		return
	if field:pitch()
	else:plaza()
	bar(0,14,int(bounds.x),14,Color("24564a"))
	for x in range(0,int(bounds.x),16):
		bar(x,14,14,10,Color("448f54"))
		bar(x+2,14,9,4,Color("94bf59"))
	for y in [0,int(bounds.y)-14]:
		bar(0,y,int(bounds.x),14,INK)
		bar(0,y+2,int(bounds.x),4,Color("8799a3"))
		for x in range(0,int(bounds.x),24):bar(x,y,4,13,Color("526275"))
	for x in [0,int(bounds.x)-14]:
		bar(x,0,14,int(bounds.y),INK)
		bar(x+4,0,6,int(bounds.y),Color("667b88"))

func plaque(x:int,y:int,title:String):
	panel(x-59,y,118,26,TEAL,GOLD)
	text_at(x-int(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x/2),y+18,title,WHITE,14)

func building(x:int,y:int,title:String):
	var roof:=Color("b35142") if title=="301宿舍" else Color("416480")
	bar(x-87,y-103,190,111,Color("35555366"))
	bar(x-94,y-110,188,110,INK)
	bar(x-91,y-90,182,87,Color("edcc91"))
	for j in range(0,81,9):bar(x-91,y-87+j,182,1,Color("dcb482"))
	bar(x-91,y-107,182,23,roof)
	for i in range(-88,90,8):bar(x+i,y-106,3,21,roof.lightened(.19))
	bar(x-93,y-85,186,5,INK)
	bar(x-91,y-80,182,4,Color("af735a"))
	for i in [-78,-50,30,58]:
		for j in [-71,-36]:
			bar(x+i,y+j,21,24,INK)
			bar(x+i+2,y+j+2,17,19,Color("52839a"))
			bar(x+i+2,y+j+3,17,6,Color("a8e2df"))
			bar(x+i+9,y+j,2,22,INK)
			bar(x+i-2,y+j+22,25,3,WHITE)
	bar(x-23,y-42,46,42,INK)
	for i in [-20,1]:
		bar(x+i,y-39,19,36,TEAL)
		bar(x+i+2,y-36,15,17,Color("80bdcb"))
		bar(x+i+8,y-16,3,4,GOLD)
	bar(x-28,y,56,5,Color("94877e"))
	bar(x-29,y,58,2,WHITE)
	plaque(x,y-71,"宿舍楼 · 301" if title=="301宿舍" else title)

func plaza():
	bar(0,0,900,800,Color("80b86c"))
	for y in range(0,800,16):
		for x in range(0,900,16):
			var road:bool=abs(x-448)<80 or abs(x-128)<48 or abs(x-768)<48 or (y+80)%240<96
			if road:
				bar(x,y,16,16,Color("bba995"))
				bar(x,y,15,15,Color("dccbb0") if (x+y)%48 else Color("d6c3a8"))
			else:
				bar(x+y%7,y+4,4,2,Color("69a362"))
				bar(x+7,y+x%11,2,3,Color("aed078"))
	for x in [392,506]:
		bar(x,142,2,610,Color("fff0b3"))
	for title in DOORS:
		var p:Vector2=DOORS[title]
		if title=="足球场":plaque(p.x,p.y,"▼ 足球场")
		elif title=="室内排球场":
			panel(234,142,132,98,Color("cc7350"),INK)
			for i in 12:
				bar(237+i*10,146,8,26,Color("9bd7da"))
				bar(237+i*10,150,8,5,WHITE)
			bar(277,198,46,42,INK)
			for x in [280,301]:bar(x,202,19,34,TEAL)
			plaque(300,174,title)
			bar(270,240,60,4,WHITE)
			bar(368,253,70,17,TEAL)
			text_at(373,266,"← 排球馆",WHITE)
		else:building(p.x,p.y,title)
	for p in gardens:
		panel(p.x,p.y,76,42,Color("47845a"),WHITE)
		for i in [15,38,61]:
			var x:int=p.x+i
			bar(x-3,p.y+10,7,22,Color("744936"))
			for j in [0,1,2]:
				var w:int=17-j*4
				bar(x-w,p.y-5-j*8,w*2,22,[Color("276050"),Color("419555"),Color("8dc858")][j])
			bar(x-6,p.y-18,7,3,Color("c4e678"))
			bar(x+3,p.y+32,4,4,GOLD)
	for p in lamps:
		bar(p.x-5,p.y-7,10,9,INK)
		bar(p.x-2,p.y-40,4,35,INK)
		bar(p.x,p.y-35,1,28,Color("9396a6"))
		panel(p.x-7,p.y-50,14,16,GOLD,INK)
		bar(p.x-3,p.y-47,6,9,WHITE)
		bar(p.x-9,p.y-51,18,3,INK)

func volleyball():
	# 木地板与两侧防撞软包
	bar(0,0,540,800,INK)
	for row in 68:
		var y:=86+row*10
		bar(24,y,492,10,Color("bc7952"))
		for col in 8:
			var x:=24+col*64-(row%3)*21
			bar(x,y,63,9,[Color("edb978"),Color("f3c68a"),Color("e8ad70")][(col+row*2)%3])
			bar(x+8,y+3,22,1,Color("fff2bd55"))
	for x in [0,514]:
		for i in 17:panel(x,86+i*40,26,40,Color("285478"),Color("437a95"))
	# 高窗、电子记分牌和出口
	bar(0,0,540,86,Color("495476"))
	for x in [30,108,360,438]:
		panel(x,8,72,52,Color("85cfde"),WHITE)
		for j in [18,36,54]:bar(x+j,10,3,49,INK)
		bar(x,30,72,3,INK)
	bar(0,66,540,20,TEAL)
	panel(196,6,148,68,INK,GOLD)
	text_at(207,25,"主队        客队",WHITE,14)
	text_at(213,59,"00 : 00",GOLD,26)
	bar(0,762,540,38,INK)
	plaque(270,767,"▼ 校园广场")
	# 9:18 场地，进攻线距中线为半场长度的三分之一
	draw_rect(Rect2(135,150,270,540),Color("e576383d"))
	draw_rect(Rect2(135,150,270,540),WHITE,false,3)
	for y in [330,420,510]:
		bar(135,y-1,270,3,WHITE)
		for x in [94,109,415,430]:bar(x,y-1,9,3,WHITE)
	bar(113,423,315,6,Color("54374c55"))
	for x in range(117,425,6):bar(x,386,1,28,Color("263048bb"))
	for y in range(386,415,5):bar(117,y,307,1,Color("263048bb"))
	bar(117,384,307,4,WHITE)
	bar(117,413,307,2,WHITE)
	for x in [112,416]:
		panel(x,374,12,51,Color("225b91"),INK)
		bar(x+2,378,3,39,Color("679cc2"))
		for j in 5:bar(x+5,365+j*4,3,4,WHITE if j%2 else Color("cf463b"))

func pitch():
	bar(0,0,1280,880,Color("488664"))
	for i in 5:
		var r:=i*16
		var track:=StyleBoxFlat.new()
		track.bg_color=Color("bd5948") if i<4 else Color("439459")
		track.set_corner_radius_all(230-r)
		track.set_border_width_all(2)
		track.border_color=WHITE
		track.anti_aliasing=false
		draw_style_box(track,Rect2(22+r,24+r,1236-2*r,808-2*r))
	for i in 16:
		bar(144+62*i,146,62,588,Color("57aa61") if i%2 else Color("50a05c"))
	draw_rect(Rect2(144,146,992,588),WHITE,false,3)
	bar(639,146,3,588,WHITE)
	draw_circle(Vector2(640,440),82,WHITE,false,3)
	draw_circle(Vector2(640,440),5,WHITE)
	for side in [0,1]:
		var x:int=144+992*side
		for box in [Vector2(150,314),Vector2(54,166)]:
			draw_rect(Rect2(x-side*box.x,440-box.y/2,box.x,box.y),WHITE,false,3)
		draw_circle(Vector2(x+105*(1-2*side),440),4,WHITE)
		var gx:int=x-28+28*side
		bar(gx,388,28,104,Color("23555688"))
		for i in range(0,28,4):bar(gx+i,388,1,104,WHITE)
		for i in range(0,104,4):bar(gx,388+i,28,1,WHITE)
		draw_rect(Rect2(gx,388,28,104),WHITE,false,3)
	plaque(640,840,"▼ 校园广场")
