extends "res://campus_furniture.gd"

const SIZES:={
	"篮球场":Vector2(640,960),"健身房":Vector2(584,496),
	"食堂":Vector2(608,544),"图书馆":Vector2(600,568),
	"教学楼及教室":Vector2(672,400),"教室":Vector2(448,480),
	"教师办公室":Vector2(440,416)
}
const HALL:="教学楼及教室"
const PLAZA:="校园广场"
const OFFICE:="教师办公室"
const CLASS:="教室"
var place:String
var gates:={}
var w:int
var h:int

func _init(title:String):
	place=title
	bounds=SIZES[place]
	w=int(bounds.x)
	h=int(bounds.y)

func setup_venue()->bool:
	var top:=32 if place=="篮球场" else 80
	for r in [Rect2(0,0,w,top),Rect2(0,h-34,w,34),Rect2(0,top,16,h-top-34),Rect2(w-16,top,16,h-top-34)]:
		wall(r)
	gates[PLAZA]=Vector2(w/2,h-34)
	match place:
		"篮球场":
			for y in [101,839]:put("hoop",309,y,22,21)
			for x in [64,474]:
				for y in [55,885]:put("bench",x,y,102,20)
		"健身房":
			for x in [44,142,340,438]:put("rack",x,84,96,36)
			for y in [171,265,359]:
				put("mill",42,y,40,64)
				put("mill",94,y,40,64)
				put("pulley",490,y,54,64)
			for x in [190,334]:put("press",x,340,62,66)
			put("barbell",256,142,72,24)
		"食堂":
			for x in [36,174,312]:put("serving",x,80,121,38)
			put("counter",468,80,106,38)
			for x in [52,174,350,472]:
				for y in [171,276,381]:put("meal",x,y,84,56)
			for x in [21,565]:put("pot",x,466,22,19)
		"图书馆":
			for x in [44,184,336,476]:
				for y in [100,198]:put("case",x,y,80,48)
			for x in [56,198,356,482]:put("study",x,307,88,57)
			put("counter",74,433,126,42)
			put("case",408,414,140,48)
			for x in [36,536]:put("lamp",x,278,18,16)
			for x in [28,550]:put("pot",x,487,22,19)
		HALL:
			gates[CLASS]=Vector2(184,80)
			gates[OFFICE]=Vector2(488,80)
			for x in [26,286,546]:put("files",x,80,100,48)
			for x in [70,506]:put("bench",x,308,96,20)
			for x in [36,614]:put("pot",x,307,22,19)
		CLASS:
			gates.clear()
			gates[HALL]=Vector2(w/2,h-34)
			put("desk",184,97,80,32)
			for x in [52,130,278,356]:
				for y in [178,252,326]:put("school",x,y,40,37)
			put("pot",23,95,22,19)
		OFFICE:
			gates[HALL]=Vector2(112,h-34)
			gates[PLAZA]=Vector2(328,h-34)
			put("files",26,80,100,48)
			put("case",152,80,140,48)
			put("files",314,80,100,48)
			for x in [56,292]:
				for y in [173,262]:put("work",x,y,92,50)
			put("pot",24,274,22,19)
			put("pot",392,170,22,19)
	return true

func arrival(source:String)->Vector2:
	var gate:Vector2=gates[source]
	return gate+Vector2(0,29 if gate.y==80 else -29)

func nearby(feet:Vector2)->String:
	for dest in gates:
		if feet.distance_to(gates[dest])<=38:return dest
	return ""

func _draw():
	if place=="篮球场":basketball()
	else:interior()
	furnishings()
	for dest in gates:
		var p:Vector2=gates[dest]
		if p.y==80:
			door(p.x,dest)
		else:
			bar(p.x-42,p.y-5,84,5,GOLD)
			plaque(p.x,p.y+3,"▼ "+("教学楼走廊" if dest==HALL else dest))

func door(x:int,label:String):
	panel(x-38,12,76,68,TIMBER,INK)
	for dx in [-33,1]:
		panel(x+dx,20,32,58,OAK,TIMBER)
		panel(x+dx+4,24,24,25,Color("86c7cf"),PAPER)
		bar(x+dx+5,27,22,4,WHITE)
		bar(x+dx+12,59,9,3,INK)
	bar(x-38,80,76,4,GOLD)
	plaque(x,5,"↑ "+label)

func window_at(x:int,width:int):
	panel(x,11,width,52,Color("93ccda"),DARK)
	bar(x+3,14,width-6,13,Color("bbe5ea"))
	for i in range(4,width-9,9):
		var height:=6+(x+i*3)%11
		bar(x+i,59-height,8,height,Color("69ac83"))
	for i in range(6,width-18,28):
		for j in 12:bar(x+i+j/2,34-j,4,1,Color("ffffff99"))
	bar(x+2,36,width-4,3,PAPER)
	for i in range(24,width-10,24):bar(x+i,13,3,46,PAPER)
	bar(x-2,61,width+4,4,WHITE)
	bar(x,65,width,2,TIMBER)

func interior():
	var tile:=24
	var grout:=Color("b7ac9c")
	var fill:=Color("e8dfcb")
	var accent:=TEAL
	match place:
		"健身房":
			tile=32
			grout=DARK
			fill=Color("414b5c")
			accent=CORAL
		"食堂":
			grout=Color("a1beb7")
			fill=Color("e1efe1")
			accent=Color("c45a37")
		"图书馆":
			grout=Color("946347")
			fill=Color("c79460")
			accent=Color("345c4e")
		HALL:
			grout=Color("a6b5bc")
			fill=Color("e1e8ed")
			accent=BLUE
		CLASS:
			grout=Color("b99a73")
			fill=Color("e3c699")
		OFFICE:
			tile=16
			grout=Color("837885")
			fill=Color("ae9e9e")
			accent=Color("65445e")
	bar(0,0,w,h,grout)
	var wood:=place in ["图书馆",CLASS]
	var tw:=56 if wood else tile
	var th:=12 if wood else tile
	for y in range(80,h,th):
		for x in range(0,w+tw,tw):
			var xx:=x-((y/12)%3)*18 if wood else x
			var tone:=fill if (x/tw+y/th)%3 else fill.darkened(.046)
			bar(xx,y,tw-1,th-1,tone)
			bar(xx,y,tw-1,1,tone.lightened(.13))
			if wood:bar(xx+9,y+5,17,1,Color("82562d22"))
			if place=="食堂" and (x+y)%96==8:bar(xx+9,y+9,5,5,Color("9ccfc0"))
	bar(0,0,w,80,Color("efe2c4"))
	bar(0,0,w,7,INK)
	bar(0,50,w,30,accent)
	bar(0,74,w,6,INK)
	bar(0,80,w,6,SHADOW)
	for x in [0,w-16]:
		bar(x,0,16,h,INK)
		bar(x+3,5,10,h-12,accent)
		for y in range(98,h-52,72):bar(x+4,y,8,3,PAPER)
	bar(0,h-34,w,34,INK)
	bar(5,h-30,w-10,24,accent)
	match place:
		"食堂":canteen()
		"健身房":fitness()
		"图书馆":
			for x in [42,176,330,464]:window_at(x,94)
			carpet(26,286,548,101,Color("507665"))
			plaque(137,398,"借阅服务")
			for x in [156,310,454]:
				bar(x-22,5,44,6,WHITE)
				bar(x-20,11,40,3,GOLD)
		HALL:
			for x in [35,296,556]:window_at(x,82)
			for y in [162,276]:
				bar(16,y,w-32,6,BLUE)
				bar(16,y+6,w-32,2,GOLD)
			carpet(229,190,214,55,BLUE)
			text_at(248,223,"← 教室    1F    办公室 →",PAPER,14)
			for x in [112,496]:
				for j in 44:bar(x-j/2,165+j,49,1,Color("ffffff42"))
		CLASS:
			for x in [24,358]:window_at(x,66)
			panel(103,10,242,58,Color("285647"),TIMBER)
			text_at(116,34,"课堂笔记",PAPER,14)
			bar(116,39,68,1,PAPER)
			text_at(117,56,"a² + b² = c²",PAPER)
			bar(226,8,108,55,WHITE)
			bar(223,6,114,5,BLUE)
			bar(224,62,112,3,BLUE)
			bar(248,20,64,5,STEEL)
			for j in 3:bar(240,33+j*7,45-j*6,2,STEEL)
			for j in 4:bar(286+j*8,49-j*5,6,6+j*5,JADE)
		OFFICE:
			for x in [34,316]:window_at(x,90)
			panel(146,12,148,53,TIMBER,INK)
			for i in 6:
				papers(154+i*22,18+i%3*5)
				bar(160+i*22,18+i%3*5,3,3,CORAL)
			text_at(177,57,"教师公告栏",PAPER,13)
			carpet(195,157,78,178,Color("775675"))

func carpet(x:int,y:int,width:int,height:int,c:Color):
	bar(x,y,width,height,c.darkened(.25))
	bar(x+2,y+2,width-4,height-4,c)
	draw_rect(Rect2(x+5,y+5,width-10,height-10),Color("ffe7aa99"),false,1)

func canteen():
	var labels:=["面食","家常菜","小炒","收银台"]
	for i in 4:
		var x:int=[36,174,312,468][i]
		var width:=121 if i<3 else 106
		panel(x,5,width,72,Color("693d32"),INK)
		bar(x+4,9,width-8,29,Color("38554d"))
		text_at(x+11,28,labels[i],WHITE,14)
		for k in 3:bar(x+width-49,14+k*7,35-5*k,2,PAPER)
		bar(x+4,40,width-8,34,Color("b1c2b9"))
		for j in range(8,width-15,25):
			panel(x+j,52,19,15,BOOKS[(j+i)%7],WHITE)
			bar(x+j+3,49,13,4,STEEL)
		bar(x+2,71,width-4,5,WHITE)
		for k in range(0,width-10,12):bar(x+k,36,12,7,CORAL if k%24 else PAPER)
	for x in [34,286,538]:
		for j in 6:bar(x+j*6,135,4,3,CORAL)

func fitness():
	for x in [24,160,296,432]:
		panel(x,9,128,59,Color("81a5b5"),STEEL)
		bar(x+3,43,122,4,Color("506f83"))
		for j in 47:
			bar(x+13+j/2,60-j,9,1,Color("ffffff44"))
			bar(x+28+j/2,60-j,3,1,Color("ffffff55"))
		bar(x+65,13,2,50,WHITE)
	draw_rect(Rect2(162,188,260,123),GOLD,false,2)
	for x in [180,386]:
		for i in 3:bar(x+i*6,204,4,12,GOLD)
	text_at(237,259,"F I T N E S S",Color("c1cddb"),15)
	for x in [148,445]:bar(x,145,3,273,CORAL)

func basketball():
	bar(0,0,w,h,Color("508568"))
	bar(22,32,w-44,h-66,Color("b55a43"))
	bar(80,96,480,768,Color("367b91"))
	for i in 16:
		if i%2:bar(82,97+48*i,476,46,Color("42879a"))
	for side in [0,1]:
		var y:int=96+side*768
		var d:int=1-2*side
		var ring:=Vector2(320,y+d*42)
		var lane:=Rect2(254,y-167*side,132,167)
		draw_rect(lane,Color("d96947"))
		draw_rect(lane,WHITE,false,3)
		draw_circle(Vector2(320,y+d*167),64,WHITE,false,3)
		draw_arc(ring,202,PI*side,PI*(side+1),96,WHITE,3)
		for x in [118,522]:bar(x-1,mini(y,int(ring.y)),3,43,WHITE)
		for j in 4:
			for x in [242,386]:bar(x,y+d*(51+j*24),12,3,WHITE)
		draw_arc(ring,32,PI*side,PI*(side+1),32,WHITE,3)
	draw_rect(Rect2(80,96,480,768),WHITE,false,3)
	bar(80,479,480,3,WHITE)
	draw_circle(Vector2(320,480),62,WHITE,false,3)
	draw_circle(Vector2(320,480),37,Color("285f78"))
	text_at(296,488,"301",PAPER,25)
	for x in [0,w-16]:
		bar(x,0,16,h,DARK)
		bar(x+5,0,4,h,STEEL)
		for y in range(0,h,36):bar(x+1,y,14,6,BLUE)
	for y in [0,h-34]:
		bar(0,y,w,34,DARK)
		for j in range(0,w,8):
			draw_line(Vector2(j,y+3),Vector2(j+16,y+30),STEEL)
			draw_line(Vector2(j,y+30),Vector2(j+16,y+3),STEEL)
		bar(0,y+1,w,3,BLUE)
		bar(0,y+30,w,3,BLUE)
		for j in range(1,w,64):bar(j,y,5,33,TEAL)
