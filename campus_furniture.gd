extends "res://campus_map.gd"

const TIMBER:=Color("995942")
const OAK:=Color("e9ad68")
const BLUE:=Color("3d627a")
const STEEL:=Color("8da4b5")
const DARK:=Color("243047")
const CORAL:=Color("ce5544")
const LEAF:=Color("478456")
const JADE:=Color("5fbfa7")
const SHADOW:=Color("27233944")
const BOOKS:=[CORAL,BLUE,Color("648963"),GOLD,Color("93465a"),Color("648db2"),PAPER]

# The floor footprint is also the rectangle used for physics and party routing.
var fixtures:=[]

func put(kind:String,x:int,y:int,w:int,h:int):
	var rect:=Rect2(x,y,w,h)
	fixtures.append([kind,rect])
	wall(rect)

func furnishings():
	for item in fixtures:
		var r:Rect2=item[1]
		var w:=int(r.size.x)
		var h:=int(r.size.y)
		draw_set_transform(r.position)
		bar(3,4,w,h,SHADOW)
		match item[0]:
			"serving":serving(w,h,r.position.x)
			"bench":bench(w)
			"pot":plant()
			"case":shelf(w,h)
			"files":cabinet(w,h)
			"meal","study","work","school","desk","counter":table(item[0],w,h)
			"rack","press","mill","pulley","barbell":machine(item[0],w,h)
			"hoop":hoop()
			"lamp":lamp()
	draw_set_transform(Vector2.ZERO)

func serving(w:int,h:int,x:int):
	panel(0,0,w,h,STEEL,DARK)
	bar(2,2,w-4,21,Color("d9e0d6"))
	for j in 4:
		var dx:=6+j*28
		panel(dx,4,24,16,TIMBER,WHITE)
		var food:Color=[GOLD,LEAF,CORAL,OAK][(x/2+j)%4]
		bar(dx+2,6,20,11,food)
		for k in 6:
			bar(dx+4+k*3,8+(k*7+j)%6,2,2,WHITE if k%2 else food.darkened(.26))
		bar(dx+15,4,3,7,BLUE)
		bar(dx+14,9,5,4,PAPER)
	bar(2,23,w-4,3,WHITE)
	for j in 3:bar(w/2-14,28+j*2,28,1,BLUE)

func bench(w:int):
	for x in [5,w-12]:bar(x,2,6,18,INK)
	for y in [-2,4,10]:
		bar(0,y,w,6,TIMBER)
		bar(1,y,w-2,4,OAK)
		bar(1,y,w-2,1,PAPER)
		for x in [7,w-10]:bar(x,y+1,2,2,TIMBER)

func plant():
	panel(2,5,18,14,TIMBER,CORAL)
	bar(1,6,20,3,OAK)
	bar(10,-10,2,16,LEAF)
	for i in 3:
		for side in [-1,1]:
			var x:int=6+side*(9-2*i)
			bar(x,-2-i*6,11,7,TEAL)
			bar(x+1,-4-i*6,8,6,LEAF)
			bar(x+2,-3-i*6,5,2,Color("9dcb74"))

func chair(x:int,y:int,c:Color):
	panel(x,y,19,16,c,c.lightened(.24))
	bar(x+2,y+11,15,4,INK)
	bar(x+2,y+10,15,3,c.lightened(.32))

func shelf(w:int,h:int):
	panel(0,-5,w,h+5,TIMBER,INK)
	bar(2,-4,w-4,5,OAK)
	var row:=0
	for y in range(4,h-9,14):
		bar(4,y,w-8,12,Color("503340"))
		for j in range(6,w-9,5):
			var n:=(j*19+row*11)%7
			var tall:=8+n%4
			bar(j,y+11-tall,4,tall,BOOKS[n])
			bar(j,y+9-tall/2,4,1,Color("fff0b588"))
		bar(2,y+12,w-4,2,OAK)
		row+=1
	for x in range(40,w-10,40):bar(x,1,3,h-3,TIMBER)

func cabinet(w:int,h:int):
	panel(0,0,w,h,BLUE,STEEL)
	for x in range(3,w-20,24):
		bar(x,3,21,h-7,Color("b4cac8"))
		for y in [6,h/2+2]:
			bar(x,y+2,21,1,BLUE)
			bar(x+5,y+5,11,5,PAPER)
			bar(x+6,y+12,9,2,INK)

func monitor(x:int,y:int):
	bar(x+7,y+9,5,11,DARK)
	bar(x+3,y+18,14,2,DARK)
	panel(x-4,y-3,28,19,DARK,STEEL)
	bar(x-1,y,22,12,Color("4c899d"))
	bar(x+1,y+2,10,2,WHITE)
	for i in 2:bar(x+1,y+6+i*3,17-i*5,1,JADE)
	bar(x-3,y+21,26,5,DARK)
	for j in 7:bar(x-1+j*3,y+22,2,3,STEEL)

func papers(x:int,y:int):
	bar(x,y+2,15,12,TIMBER)
	bar(x,y,14,12,PAPER)
	bar(x+2,y+2,6,2,CORAL)
	for j in 3:bar(x+2,y+5+j*2,10-j,1,STEEL)

func lamp():
	bar(2,9,14,7,TEAL)
	bar(8,-6,2,20,INK)
	bar(1,-5,16,7,LEAF)
	bar(3,-8,12,5,JADE)
	bar(0,1,18,2,PAPER)
	bar(5,3,8,2,GOLD)

func table(kind:String,w:int,h:int):
	var paired:=kind in ["meal","study"]
	var y:=13 if paired else 0
	var height:=h-y-(13 if paired or kind in ["work","school"] else 0)
	if paired:
		for x in [10,w-29]:
			chair(x,0,TEAL if kind=="study" else CORAL)
			chair(x,h-16,TEAL if kind=="study" else CORAL)
	elif kind in ["work","school"]:chair(w/2-9,h-16,BLUE if kind=="work" else TIMBER)
	var top:=Color("f5d7a3") if kind=="meal" else OAK
	panel(0,y,w,height,TIMBER,INK)
	bar(2,y+2,w-4,height-8,top)
	bar(3,y+2,w-6,2,PAPER)
	bar(3,y+height-8,w-6,2,Color("bf7548"))
	match kind:
		"meal":
			for x in [9,w-29]:
				panel(x,y+6,21,14,STEEL,WHITE)
				bar(x+3,y+9,7,7,WHITE)
				bar(x+12,y+9,6,3,LEAF)
				bar(x+12,y+13,6,3,CORAL)
			bar(w/2-5,y+9,10,8,TEAL)
			bar(w/2-3,y+6,6,4,WHITE)
		"study":
			for x in [8,w-32]:
				papers(x,y+5)
				bar(x+15,y+6,9,12,BLUE)
				bar(x+16,y+8,7,2,PAPER)
			bar(w/2-1,y,2,12,TEAL)
			bar(w/2-8,y-4,16,7,LEAF)
			bar(w/2-8,y+3,16,2,WHITE)
		"work","counter":
			monitor(14,1)
			papers(w-24,9)
			for j in 3:bar(w-41,18-j*4,13,4,BOOKS[j])
			if kind=="counter":
				for x in range(4,w-5,8):bar(x,h-6,2,5,OAK)
		"school":
			papers(5,4)
			bar(w-11,6,2,8,BLUE)
		"desk":
			papers(12,6)
			bar(w-28,4,16,12,TEAL)
			bar(w-26,7,10,2,PAPER)

func weights(x:int,y:int,size:int):
	bar(x,y+size/2-1,27,3,STEEL)
	for a in [x+2,x+18]:
		bar(a,y,7,size,DARK)
		bar(a+2,y+1,2,size-3,STEEL)

func machine(kind:String,w:int,h:int):
	panel(0,0,w,h,Color("3d4659"),DARK)
	match kind:
		"rack":
			for y in [4,20]:
				bar(3,y+11,w-6,3,STEEL)
				for x in range(6,w-22,30):weights(x,y,10)
		"barbell","press":
			if kind=="press":
				panel(w/2-10,8,20,h-12,CORAL,DARK)
				bar(w/2-7,23,14,2,Color("932f3b"))
				for x in [10,w-15]:bar(x,3,5,34,STEEL)
			bar(3,10,w-6,3,WHITE)
			for x in [8,w-17]:
				bar(x,2,9,19,DARK)
				bar(x+2,3,3,17,CORAL)
		"mill":
			panel(5,4,w-10,h-9,DARK,STEEL)
			for y in range(22,h-9,6):bar(9,y,w-18,1,BLUE)
			for x in [2,w-6]:bar(x,10,4,25,STEEL)
			panel(3,0,w-6,17,BLUE,DARK)
			bar(8,5,w-16,6,DARK)
			bar(10,7,8,2,JADE)
			bar(w-14,7,4,2,CORAL)
		"pulley":
			for x in [4,w-9]:bar(x,2,5,h-5,STEEL)
			for y in range(8,h-14,6):bar(w-22,y,12,4,DARK)
			bar(2,3,w-4,5,STEEL)
			bar(16,6,2,17,WHITE)
			bar(8,22,19,4,GOLD)
			panel(10,h-22,20,16,CORAL,DARK)

func hoop():
	panel(1,3,20,18,BLUE,DARK)
	bar(8,-29,6,47,DARK)
	bar(10,-27,2,39,STEEL)
	panel(-13,-40,48,28,Color("b1deeb"),WHITE)
	draw_rect(Rect2(1,-32,20,16),CORAL,false,2)
	for i in 5:bar(4+i*3,-13,1,11,WHITE)
	for i in 3:bar(4,-11+i*3,13,1,WHITE)
	bar(1,-16,20,4,CORAL)
	bar(3,-15,16,1,GOLD)
