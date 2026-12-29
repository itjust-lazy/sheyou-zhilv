extends RefCounted

# Draw each pose into the same 24 x 4 layout as the dorm fighters.
const DIGITS:=[0b111101101101111,0b010110010010111,0b111001111100111,0b111001111001111,0b101101111001001,0b111100111001111,0b111100111101111,0b111001010010010,0b111101111101111,0b111101111001111]
const INK:=Color("25213c")
const SOCK:=Color("fff3ca")
const SHIRT:=Color("137eac")
const SKIN:=Color("ffbe83")
var sheet:=Image.create(64*24,64*4,false,Image.FORMAT_RGBA8)
var base:Vector2i

func box(x:int,y:int,w:int,h:int,color:Color):
	sheet.fill_rect(Rect2i(base+Vector2i(x,y),Vector2i(w,h)),color)

func make(n:int)->Texture2D:
	var hair:Color=[Color("322236"),Color("6d392e"),Color("202944"),Color("ad5830")][n%4]
	for d in 4:
		for pose in 24:
			base=Vector2i(pose*64+32,d*64+44)
			var side:=1 if d==2 else -1 if d==3 else 0
			var front:=1 if d==0 else -1 if d==1 else 0
			if pose in [20,21,22]:
				box(-14,-7,28,7,INK)
				box(-11,-6,13,4,SOCK)
				box(-2,-8,11,7,SHIRT)
				box(8,-9,8,8,hair)
				box(8,-5,5,4,SKIN)
				continue
			if pose in [1,4,9,14,17,19,23]:base.y+=1
			for s in [-1,1]:
				var leg:int=s*3
				var step:int=s*(3 if pose==2 else -3 if pose==3 else 0)
				var lift:=0
				if pose in [11,12] and s==1:
					step=side*15
					lift=8-front*6
					box(mini(leg,leg+step),-11,abs(step)+4,5,INK)
					box(mini(leg,leg+step),-10,abs(step)+4,3,SOCK)
				box(leg+step-2,-8-lift,5,8,INK)
				box(leg+step-1,-7-lift,3,5,SOCK)
				box(leg+step-2,-2-lift,5,2,Color("f37442"))
			box(-6,-12,13,6,INK)
			box(-5,-9,3,2,Color("43436a"))
			box(2,-9,3,2,Color("43436a"))
			box(-7,-19,15,10,INK)
			box(-6,-20,13,12,INK)
			box(-5,-19,11,10,SHIRT)
			box(-5,-19,11,2,SOCK)
			box(-4,-17,1,7,Color("5fbbd9"))
			box(4,-17,2,8,Color("15558b"))
			box(-2,-19,5,2,Color("ae6043"))
			for j in 15:
				if DIGITS[n%10] & (1<<(14-j)):box((1 if n>=10 else -1)+j%3,-16+j/3,1,1,SOCK)
				if n>=10 and DIGITS[1] & (1<<(14-j)):box(-3+j%3,-16+j/3,1,1,SOCK)
			for s in [-1,1]:
				var reach:=13 if pose in [6,7] and s==1 else 0
				var hx:int=s*7+side*reach
				var hy:int=-14+front*reach/2
				if pose in [14,15,16]:
					hy=-21
					hx=s*4+side*4
				box(mini(s*7,hx)-2,mini(-16,hy),abs(hx-s*7)+5,abs(hy+16)+4,INK)
				box(hx-1,hy,3,3,SKIN)
				box(s*7-1,-17,3,2,GOLD if n==1 else SHIRT)
				box(s*7-1,-15,3,1,SOCK)
			head(n,d,side,hair)
	return ImageTexture.create_from_image(sheet)

const GOLD:=Color("ffca39")

func head(n:int,d:int,side:int,hair:Color):
	box(-7,-28,15,7,INK)
	box(-6,-30,13,10,INK)
	box(-4,-31,9,13,INK)
	box(-5,-27,11,7,Color("d77d58"))
	box(-4,-26,9,7,SKIN)
	box(-6,-24,13,3,SKIN)
	box(-6,-28,13,3,hair)
	box(-5,-29,11,3,hair)
	box(-4,-30,9,3,hair)
	var shine:=hair.lightened(0.22)
	match n:
		1,5:
			box(-4,-32,6,3,INK)
			box(-3,-31,5,3,hair)
			box(-4,-29,5,1,shine)
			if n==5:box(-7,-29,4,6,hair)
		2,6:
			for k in 4:
				box(-6+k*3,-31-k%2,2,5,hair)
				box(-6+k*3,-30-k%2,1,2,shine)
		3,7:
			box(-6,-28,12,1,shine)
			box(-6,-27,4,3,hair)
			box(1,-26,3,2,hair)
		4,8:
			box(0,-32,5,4,INK)
			box(1,-31,3,4,hair)
			box(0,-30,3,1,shine)
	if d==1:
		box(-6,-26,13,5,hair)
		box(-4,-21,9,2,hair)
	else:
		box(-6,-26,2,4,hair)
		box(5,-26,2,4,hair)
		if side!=0:box(-3*side-2,-26,5,5,hair)
		for s in [-1,1]:
			if side and s!=side:continue
			var x:int=s*3+side
			box(x-1,-24,3,1,INK)
			box(x,-23,1,2,INK)
		box(side*3-1,-20,3,1,Color("ad5944"))
	if n==1:
		box(-6,-27,13,2,GOLD)
		box(-4,-27,5,1,SOCK)
