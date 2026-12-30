extends "res://club_kit.gd"

# Share every combat frame with the existing athletes. The captain gets
# a personal haircut, uniform and accessories in all four directions.
var club:Dictionary
var cloth:Color
var trim:Color
var captain_hair:Color
var boss:=false

func _init(data:Dictionary):
	club=data
	cloth=Color(data.color)
	trim=Color(data.trim)
	captain_hair=Color(data.hair)

func make(n:int)->Texture2D:
	boss=n==1
	return super(n)

func box(x:int,y:int,w:int,h:int,color:Color):
	if color==SHIRT:color=cloth
	elif color==SOCK:color=trim
	elif color==Color("5fbbd9"):color=cloth.lightened(.35)
	elif color==Color("15558b"):color=cloth.darkened(.3)
	elif color==Color("f37442"):color=trim.darkened(.1)
	elif color==Color("43436a"):color=cloth.darkened(.38)
	elif boss and color==Color("6d392e"):color=captain_hair
	super(x,y,w,h,color)

func head(n:int,d:int,side:int,hair:Color):
	var tone:=captain_hair if boss else hair
	super(n,d,side,tone)
	var shine:=tone.lightened(.32)
	var front:=d==0
	var glasses:bool=club.key in ["pages","chalk","finals"]
	if boss:
		super.box(-6,-27,13,2,tone)
		super.box(-4,-30,9,2,shine)
		super.box(-5,-29,8,2,tone)
	match club.key:
		"hoops":
			super.box(-6,-27,13,2,trim if boss else cloth)
			if boss:
				for x in [-6,-3,0,3]:
					super.box(x,-33+absi(x)/3,3,4,INK)
					super.box(x+1,-32+absi(x)/3,2,4,tone)
				super.box(-2,-27,4,2,cloth)
				super.box(-8,-16,2,4,trim)
		"iron":
			super.box(-8,-18,3,4,cloth.lightened(.15))
			super.box(6,-18,3,4,cloth.lightened(.15))
			if boss:
				super.box(-7,-30,15,4,INK)
				super.box(-6,-30,13,1,shine)
				super.box(-8,-26,2,4,trim)
				super.box(7,-26,2,4,trim)
				if front:super.box(-3,-20,7,2,tone)
		"kitchen":
			super.box(-7,-31,15,5,INK)
			super.box(-6,-30,13,4,trim)
			if boss:
				for x in [-7,-2,3]:
					super.box(x,-34,6,5,INK)
					super.box(x+1,-33,4,5,trim)
				super.box(-6,-29,13,2,Color("e5c39b"))
				super.box(-4,-16,9,7,trim)
				super.box(-3,-14,7,1,cloth)
			super.box(-6,-27,13,1,cloth)
		"pages":
			super.box(-7,-19,15,2,trim)
			super.box(3,-17,2,6,trim)
			if boss:
				super.box(-8,-28,3,10,tone)
				super.box(6,-29,3,10,tone)
				super.box(-6,-33,6,4,INK)
				super.box(-5,-32,4,3,shine)
		"relay":
			super.box(-7,-31,15,5,INK)
			super.box(-6,-30,13,4,cloth)
			super.box(-6+side*4,-27,13,2,trim)
			if boss:
				super.box(-2,-30,5,2,trim)
				for k in 9:super.box(k-4,-18+k,2,1,trim)
		"chalk":
			if boss:
				for x in [-6,-2,3]:
					super.box(x,-32,3,6,tone)
					super.box(x,-31,1,3,shine)
				super.box(6,-31,1,7,Color("fff8ba"))
			super.box(-3,-19,7,2,trim)
		"finals":
			if boss:
				for x in [-6,4]:super.box(x,-28,3,5,Color("cdd1d2"))
				super.box(-5,-31,10,2,shine)
			if front:
				for k in 4:super.box(-4+k,-19+k,9-2*k,1,Color.WHITE)
				super.box(-1,-17,3,7,Color("bd363c"))
	if d!=1 and glasses and (boss or n%2==0):
		if front:super.box(-4,-24,9,1,INK)
		for s in [-1,1]:
			if side and side!=s:continue
			var x:int=side+s*3
			super.box(x-2,-25,5,4,INK)
			super.box(x-1,-24,3,2,Color("a2e5ec"))
			super.box(x,-24,1,2,INK)
	if boss:super.box(-8,-17,3,2,GOLD)
	elif n%10==6:
		# Gold clips and a double stripe mark the vice captain in every kit.
		for x in [-6,4]:
			super.box(x,-29,3,2,GOLD)
			super.box(x,-27,3,1,INK)
		for y in [-16,-14]:super.box(6,y,3,1,GOLD)

var art:Image

func patch(x:int,y:int,w:int,h:int,tone:Color):
	art.fill_rect(Rect2i(x,y,w,h),tone)

# Portraits use a separate 48 px grid for eyes, facial expressions and uniforms.
func portrait()->Texture2D:
	art=Image.create(48,48,false,Image.FORMAT_RGBA8)
	art.fill(cloth.darkened(.57))
	for y in 48:
		for x in 48:
			if (x+y)%15<4:art.set_pixel(x,y,cloth.darkened(.38))
	var k:String=club.key
	var hair:=captain_hair
	var shine:=hair.lightened(.23)
	var skin:=Color("eaa36c") if k in ["iron","hoops"] else Color("ffbf8b")
	var blush:=skin.darkened(.16)
	var shadow:=Color("ba6252")
	var smile:=k in ["kitchen","hoops","relay"]
	var broad:=k in ["iron","kitchen"]
	var paper:=Color("fff4dc")
	# Shoulders and collar
	for j in 10:
		var w:=mini(24,10+j*2+(3 if broad else 0))
		patch(24-w,38+j,2*w,1,INK)
		patch(26-w,38+j,2*w-4,1,cloth.darkened(.23) if j==9 else cloth)
		patch(26-w,38+j,3,1,trim)
		patch(19+w,38+j,3,1,cloth.darkened(.35))
	patch(17,34,14,9,INK)
	patch(18,34,12,7,shadow)
	patch(18,38,9,4,skin)
	for j in 6:
		patch(14+j,38+j,4,2,trim)
		patch(30-j,38+j,4,2,trim)
	if k=="finals":
		patch(18,39,12,9,paper)
		patch(21,40,6,3,RED_TIE)
		patch(22,43,4,5,RED_TIE)
		patch(35,43,4,2,trim)
	elif k=="kitchen":
		patch(12,41,24,7,trim)
		for x in [15,30]:patch(x,44,2,2,cloth)
	elif k=="relay":
		for i in 9:patch(32-i*2,39+i,6,1,trim)
	elif k=="iron":
		for x in [12,32]:patch(x,39,4,9,INK)
	else:
		patch(34,42,5,5,trim)
		patch(35,43,3,2,cloth)
	# Jaw and cheeks
	for row in 28:
		var w:int=12+int(broad)-maxi(0,row-(22 if broad else 20))
		patch(24-w,10+row,2*w,1,INK)
		if row==27:break
		patch(25-w,10+row,2*w-2,1,shadow)
		patch(25-w,10+row,2*w-4,1,blush if row>23 else skin)
	for x in [9,34]:
		patch(x,21,5,8,INK)
		patch(x+1,22,3,6,blush)
		patch(x+2,24,2,3,shadow)
	patch(21,27,4,2,blush)
	patch(22,28,3,1,shadow)
	patch(22,25,2,2,paper)
	for side in [-1,1]:
		var x:int=23+5*side
		patch(x-3,21,6,4,paper)
		patch(x-2,21,3,4,INK)
		patch(x-1,21,1,1,paper)
		patch(x-3,20,6,1,INK)
		patch(x-3,26,5,1,blush)
		patch(x-4,17,8,2,hair.darkened(.33))
		if k!="kitchen":patch(x-2*side-1,18,3,2,INK)
	if smile:
		patch(17,30,12,2,shadow)
		patch(18,31,10,3,shadow)
		patch(18,30,10,2,paper)
		patch(19,32,8,1,paper)
	else:
		patch(19,31,8,1,Color("843c40"))
		patch(22,33,4,1,skin)
		if k=="iron":
			patch(18,29,11,2,hair)
			patch(20,34,8,3,hair)
	if k in ["pages","chalk","finals"]:
		patch(11,21,25,2,INK)
		for x in [13,24]:
			patch(x,19,10,8,INK)
			patch(x+1,20,8,6,Color("abd6e5"))
			patch(x+3,21,3,4,INK)
			for i in 4:patch(x+7-i,20+i,2,1,Color("eaffff"))
	# Fringe, crown and headgear
	patch(10,11,28,5,INK)
	patch(12,7,24,6,INK)
	patch(15,5,18,4,INK)
	patch(14,8,20,6,hair)
	patch(17,6,14,4,hair)
	patch(12,12,24,3,hair)
	patch(15,9,11,2,shine)
	for x in [10,34]:
		patch(x,14,4,8,INK)
		patch(x+1,14,2,6,hair)
	match k:
		"hoops":
			for i in 6:
				var y:=2+(i*5)%4
				patch(11+i*4,y,5,8,INK)
				patch(12+i*4,y+1,3,8,hair)
				patch(12+i*4,y+2,1,4,shine)
			patch(10,12,28,4,trim)
			patch(20,13,6,2,cloth)
		"iron":
			patch(11,6,26,8,INK)
			patch(12,7,24,6,hair)
			patch(12,7,24,2,shine)
			for x in [9,34]:
				patch(x,14,5,3,trim)
				patch(x,18,5,1,trim)
		"kitchen":
			for x in [9,18,27]:
				var y:=1 if x==18 else 3
				patch(x,y,12,10,INK)
				patch(x+1,y+1,10,10,trim)
				patch(x+1,y+4,2,6,Color("e6c5a1"))
			patch(11,11,26,5,trim)
			patch(11,14,26,2,cloth)
		"pages":
			patch(9,3,10,8,INK)
			patch(10,4,7,5,shine)
			for i in 7:patch(25-i,10+i,11,1,hair)
			patch(10,14,3,18,hair)
			patch(34,14,3,18,hair)
			patch(10,30,3,3,trim)
		"relay":
			patch(10,9,28,6,cloth)
			patch(14,6,20,5,cloth)
			patch(18,5,12,4,cloth)
			patch(20,8,5,4,trim)
			patch(5,13,32,2,trim)
			patch(6,15,23,1,INK)
		"chalk":
			for i in 5:
				patch(12+i*5,3+(i%2)*3,4,10,hair)
				patch(13+i*5,5+(i%2)*3,2,5,shine)
			patch(35,11,2,10,trim)
			patch(35,12,2,6,paper)
		"finals":
			for x in [11,33]:patch(x,13,4,6,Color("ccd6e3"))
			for j in 4:patch(14+j*2,10-j,13,1,shine)
	return ImageTexture.create_from_image(art)

const RED_TIE:=Color("ce344d")
