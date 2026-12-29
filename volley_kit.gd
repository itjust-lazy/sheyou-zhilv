extends "res://club_kit.gd"

const MILK:=Color("fffef6")
const ICE:=Color("b6daef")
const BLUE:=Color("2562bd")
const NAVY:=Color("163969")
const HAIR:=Color("191a29")
const LIGHT:=Color("3a4054")
const SHADE:=Color("d88a67")

# Keep the common club sheet's directions and strike timings.
func box(x:int,y:int,w:int,h:int,color:Color):
	if color==SHIRT or color==Color("f37442"):color=MILK
	elif color in [Color("5fbbd9"),Color("15558b")]:color=ICE
	elif color==SOCK:color=BLUE if y==-15 or h==1 or y==-19 else MILK
	super(x,y,w,h,color)

func head(n:int,d:int,side:int,hair:Color):
	# White shorts, cobalt side piping and the dark jersey number.
	box(-5,-10,11,4,ICE)
	box(-4,-10,9,3,MILK)
	box(-5,-10,1,4,BLUE)
	box(5,-10,1,4,BLUE)
	box(0,-8,1,2,NAVY)
	box(-5,-18,11,7,MILK)
	for j in 15:
		if DIGITS[n] & (1<<(14-j)):box(-1+j%3,-16+j/3,1,1,BLUE)
	for s in [-1,1]:
		box(s*5,-18,1,7,ICE)
		box(s*3,-19,1,2,BLUE)
		box(s*7-1,-16,3,1,BLUE)
	box(-2,-18,5,1,NAVY)
	if n!=1:
		super(n,d,side,hair)
		return
	box(-6,-30,13,10,HAIR)
	box(-4,-31,9,13,HAIR)
	box(-5,-28,11,7,SHADE)
	box(-4,-27,9,8,SKIN)
	if d==1:
		box(-6,-29,13,8,HAIR)
		box(-4,-23,9,3,HAIR)
	else:
		for s in [-1,1]:
			if side and side!=s:
				box(-side*4-1,-28,3,7,HAIR)
				continue
			var x:int=2*s+side*2
			box(x-1,-25,3,1,HAIR)
			box(x,-23,1,2,HAIR)
			box(x-1,-23,1,1,MILK)
		box(side*2-1,-20,3,1,Color("a64d45"))
	for s in [-1,1]:
		box(s*4-3,-29,7,4,HAIR)
		box(s*3-2,-32,5,5,HAIR)
		box(s*6-1,-29,3,6,HAIR)
		box(s*3-1,-31,3,1,LIGHT)
		box(s*5,-30,1,3,LIGHT)
		box(s*2,-27,1,2,HAIR)
	box(0,-30,1,3,HAIR)
	if d!=1:box(0,-27,1,2,SKIN)

func make(n:int)->Texture2D:
	super(n)
	for d in 4:
		for k in [20,21,22]:
			base=Vector2i(32+64*k,44+64*d)
			box(-12,-6,19,5,MILK)
			box(-5,-6,2,5,BLUE)
			box(6,-6,1,5,BLUE)
			if n==1:box(8,-9,8,4,HAIR)
		if n!=1:continue
		# Both hands up to catch, then the hitting arm swings through.
		for k in [4,5,14,15,16,19,23]:
			base=Vector2i(32+64*k,44+64*d)
			for s in [-1,1]:
				var lift:int=19 if k==19 else 13 if k==23 and s==1 else 4 if k in [4,5,14,15,16] else -5
				var x:int=s*(9 if k in [19,23] else 6)
				box(x-2,-21-maxi(lift,0),5,7+absi(lift),INK)
				box(x-1,-20-maxi(lift,0),3,5+absi(lift),SKIN)
				box(x-1,-21-lift,3,4,SKIN)
				box(x-1,-18,3,3,MILK)
				box(x-1,-19,3,1,BLUE)
	return ImageTexture.create_from_image(sheet)

func portrait()->Texture2D:
	base=Vector2i(24,0)
	box(-24,0,48,48,Color("296673"))
	for j in 8:box(-24,j*6,48,2,Color("317884"))
	box(-6,29,12,12,SHADE)
	for j in 7:
		box(-12-j*2,35+j*2,24+j*4,2,MILK)
		box(-7+j,35+j,14-j*2,2,BLUE)
		if j<5:box(-5+j,35+j,10-j*2,1,SKIN)
		for s in [-1,1]:box(s*(10+j*2)-1,35+j*2,3,2,BLUE)
	box(-12,10,24,17,HAIR)
	box(-10,22,20,7,HAIR)
	box(-8,28,16,4,HAIR)
	box(-5,31,10,3,SHADE)
	box(-11,11,22,15,SHADE)
	box(-10,12,20,16,SKIN)
	box(-8,25,16,6,SKIN)
	box(-5,30,10,3,SKIN)
	box(-1,22,2,4,SHADE)
	box(-4,28,8,1,Color("b46150"))
	for s in [-1,1]:
		box(12*s-1,20,3,5,SHADE)
		box(5*s-3,17,7,2,HAIR)
		box(5*s-3,20,6,2,MILK)
		box(5*s-3,20,6,1,HAIR)
		box(5*s-1,20,3,3,HAIR)
		box(5*s,20,1,1,MILK)
		box(s*7-2,24,4,1,Color("ee9e7b"))
		for i in 14:
			var top:=3+absi(i-5)/2+maxi(0,i-10)
			var bottom:=11+i/2+maxi(0,i-10)
			box(s*i,top,1,bottom-top,HAIR)
			if i in [2,5,6,10]:box(s*i,top+2,1,5,LIGHT)
		box(8*s-2,2,4,4,HAIR)
		box(s*12-1,12,3,7,HAIR)
		box(s*4,11,1,4,HAIR)
	box(0,4,1,4,LIGHT)
	box(0,43,2,5,BLUE)
	box(-1,44,1,1,BLUE)
	return ImageTexture.create_from_image(sheet.get_region(Rect2i(0,0,48,48)))
