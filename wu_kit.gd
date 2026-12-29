extends "res://club_kit.gd"

const BLACK:=Color("191828")
const HAIR:=Color("2c2938")
const LIGHT:=Color("514755")
const RED:=Color("e33049")
const WINE:=Color("961b3d")
const SHADE:=Color("cc795e")
const WHITE:=Color("fffaf1")
const TRIM:=Color("ffba54")

func portrait()->Texture2D:
	# Separate 48px portrait, drawn at dialog resolution.
	base=Vector2i(24,0)
	box(-24,0,48,48,Color("31536c"))
	for j in 12:box(-24,j*4,48,2,Color("3e6176"))
	box(-12,10,24,17,BLACK)
	box(-10,22,20,8,BLACK)
	box(-8,28,16,5,BLACK)
	box(-6,32,12,6,SHADE)
	for i in 6:
		box(-13-i*2,36+i*2,26+i*4,2,WINE)
		box(-12-i*2,36+i*2,24+i*4,1,RED)
		box(-7+i,36+i,14-i*2,1,BLACK)
		if i<4:box(-5+i,36+i,10-i*2,1,SKIN)
	box(10,40,5,5,TRIM)
	box(11,41,3,3,WHITE)
	box(12,42,1,2,WINE)
	wordmark(-6,43)
	box(-11,11,22,15,SHADE)
	box(-10,13,19,14,SKIN)
	box(-9,22,18,7,SKIN)
	box(-7,28,14,4,SKIN)
	box(-5,31,10,2,SHADE)
	box(-1,23,2,3,SHADE)
	box(-5,27,10,2,Color("963b45"))
	box(-4,27,8,1,WHITE)
	for s in [-1,1]:
		box(11*s-1,20,3,5,SHADE)
		box(5*s-3,17,7,2,HAIR)
		box(5*s-3,20,6,2,WHITE)
		box(5*s-3,20,6,1,BLACK)
		box(5*s-1,20,3,3,BLACK)
		box(5*s,21,1,1,WHITE)
		box(7*s-1,24,3,1,Color("ec9975"))
	box(-13,9,26,6,BLACK)
	box(-11,6,23,6,BLACK)
	box(-8,4,16,4,HAIR)
	for i in 9:
		var x:=-12+i*3
		var y:int=[9,6,5,3,5,2,5,4,8][i]
		box(x,y,2,12-y,HAIR)
		box(x,y+2,1,3,LIGHT)
		var end:int=[21,16,13,17,19,15,18,14,21][i]
		box(x,12,1,end-12,BLACK)
		box(x-1,11,2,3,HAIR)
	return ImageTexture.create_from_image(sheet.get_region(Rect2i(0,0,48,48)))

func wordmark(x:int,y:int):
	# WU in a five-pixel varsity face.
	for col in [0,4,6,9]:box(x+col,y,1,4,WHITE)
	box(x+2,y+2,1,2,WHITE)
	for col in [1,3,7,8]:box(x+col,y+4,1,1,WHITE)

func face_wu(d:int,side:int):
	box(-6,-32,13,11,BLACK)
	box(-5,-33,11,13,BLACK)
	box(-3,-34,7,15,BLACK)
	box(-5,-29,11,7,SHADE)
	box(-4,-28,9,8,SKIN)
	box(-5,-32,11,4,HAIR)
	box(-3,-34,3,2,HAIR)
	box(1,-35,2,3,BLACK)
	box(4,-33,3,3,BLACK)
	box(-4,-31,3,1,LIGHT)
	box(1,-32,2,1,LIGHT)
	if d==1:
		box(-5,-29,11,7,HAIR)
		box(-3,-23,7,2,BLACK)
		return
	if side:box(-side*4-1,-28,3,6,HAIR)
	for s in [-1,1]:
		if side and side!=s:continue
		var x:int=s*3+side
		box(x-1,-26,3,1,BLACK)
		box(x,-25,1,2,BLACK)
		box(x-1,-24,1,1,WHITE)
	for x in [-4,-1,1,4]:
		box(x,-29,1,4 if x==1 else 3,BLACK)
	box(side*2-1,-21,3,1,Color("ad4844"))

func make(_n:int)->Texture2D:
	for d in 4:
		for k in 24:
			base=Vector2i(k*64+32,d*64+44)
			var side:=1 if d==2 else -1 if d==3 else 0
			var front:=1 if d==0 else -1 if d==1 else 0
			if k in [20,21,22]:
				box(-17,-8,34,8,BLACK)
				box(-16,-6,9,5,WHITE)
				box(-2,-8,10,7,RED)
				for x in [-1,2,5]:box(x,-7,1,6,WINE)
				box(9,-9,6,7,SKIN)
				box(11,-8,1,3,BLACK)
				box(14,-10,4,9,HAIR)
				continue
			var crouch:int=4 if k in [5,8,16,19,23] else 1 if k in [1,4,9,14,18] else 0
			var stride:int=1 if k==2 else -1 if k==3 else 0
			for s in [-1,1]:
				var x:int=s*3+s*stride*(4 if side else 1)
				var y:int=-2 if stride==s else 0
				if k in [10,11,12,13] and s==1:
					var reach:=16 if k in [11,12] else 6
					x+=side*reach
					y=-10+front*6
					box(mini(x,1),y-4,abs(x-1)+4,5,BLACK)
					box(mini(x,1)+1,y-3,abs(x-1)+2,3,WHITE)
				box(x-2,y-11,5,11,BLACK)
				box(x-1,y-10,3,3,SKIN)
				box(x-1,y-7,3,6,WHITE)
				box(x-1,y-6,3,1,RED)
				box(x-2+side,y-2,5,2,WHITE)
			base.y+=crouch
			if k in [17,18,19]:base.x-=side*3
			box(-6,-14,13,6,BLACK)
			box(-4,-10,3,1,LIGHT)
			box(2,-10,3,1,LIGHT)
			box(-6,-22,13,11,BLACK)
			box(-5,-21,11,9,RED)
			for y in [-20,-17,-14]:box(-5,y,11,1,WINE)
			if d!=1:
				for j in 3:
					box(-3+j,-21+j,2,1,BLACK)
					box(2-j,-21+j,2,1,BLACK)
				box(3,-19,2,2,TRIM)
				wordmark(-5,-17)
			else:
				box(0,-19,2,6,WHITE)
				box(-1,-18,1,1,WHITE)
			for s in [-1,1]:
				var hx:int=7*s-s*stride*3
				var hy:int=-15+s*stride*2
				if k in [4,5,6,7,8] and s==1:
					hx=side*(20 if k in [6,7] else 10)
					hy=-19+front*10
				if k in [14,15,16]:
					hx=4*s+side*3
					hy=-24+k%2
				if k in [19,23]:
					hx=9*s
					hy=-10 if k==23 else -15
				var root:=Vector2(7*s,-19)
				for j in 10:
					var q:=root.lerp(Vector2(hx,hy),j/9.0).round()
					box(q.x-2,q.y,5,4,BLACK)
					box(q.x-1,q.y+1,3,2,SHADE)
				box(hx-1,hy,3,3,SKIN)
				box(7*s-2,-20,5,4,WINE)
				box(7*s-1,-20,3,2,RED)
				if s==1:box(5,-17,5,1,TRIM)
			face_wu(d,side)
			if k in [14,15,16]:
				for s in [-1,1]:
					var x:int=side*3+s*4
					box(x-2,-24,5,5,BLACK)
					box(x-1,-23,3,3,SKIN)
	return ImageTexture.create_from_image(sheet)
