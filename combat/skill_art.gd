extends Node2D
# Local origin at the fighter's feet. Only the art goes airborne.
const INK:=Color("392537")
const GOLD:=Color("ffb318")
const LEMON:=Color("ffef80")
const MILK:=Color("fff8dd")
const ORANGE:=Color("ff6b20")
const RED:=Color("f3404e")
const SKIN:=Color("ffc491")
const ICE:=Color("98f5fe")
var kind:String
var stage:String
var t:=0.0
var clock:=0.0
var dir:Vector2
var lift:=0.0
var reach:=0.0
var flash:=0.0
var buff:=0.0
var hand:=0
var sweeping:=false
var face:=0
var frame_id:=0
var cfg:Dictionary
var active:=false

func animate(f):
	var visible_now:bool=f.special() or f.tech.buff>0 or f.tech.flash>0
	if not visible_now and not active:return
	active=visible_now
	visible=active
	f.sprite.offset=Vector2.ZERO
	if not active:return
	kind=f.tech.kind
	cfg=f.tech.cfg
	stage=f.State.keys()[f.state]
	t=clampf(1.0-f.remaining/f.duration,0,1) if f.duration>0 else 0
	clock=f.clock
	face=f.facing
	dir=f.DIR[face]
	frame_id=f.sprite.frame%24
	hand=f.tech.hand
	sweeping=f.sweeping()
	reach=f.tech.hit.reach
	flash=f.tech.flash
	buff=f.tech.buff
	lift=0
	if kind=="dunk" and stage=="DASH":
		lift=roundf(cfg.jump_height*sin(PI*clampf((t-0.32)/0.68,0,1)))
		f.sprite.offset.y=-lift
	if kind=="gold" and stage=="CAST":
		f.sprite.offset=-dir*roundf(3*t)
	queue_redraw()

func box(p:Vector2,w:int,h:int,color:Color):
	draw_rect(Rect2(p.round(),Vector2(w,h)),color)

func spot(p:Vector2,r:int,color:Color):
	for y in range(-r,r+1):
		var half:=floori(sqrt(maxf(0,r*r-y*y)))
		box(p+Vector2(-half,y),2*half+1,1,color)

func bar(a:Vector2,b:Vector2,width:int,color:Color):
	var steps:=maxi(1,ceili(a.distance_to(b)))
	for i in steps+1:
		box(a.lerp(b,float(i)/steps)-Vector2.ONE*floorf(width/2.0),width,width,color)

func arc(p:Vector2,radius:float,start:float,end:float,color:Color,size:=1):
	var n:=maxi(2,ceili(absf(end-start)*radius))
	for i in n+1:
		box(p+Vector2.from_angle(lerpf(start,end,float(i)/n))*radius,size,size,color)

func glint(p:Vector2,color:Color):
	box(p-Vector2(3,0),7,1,color)
	box(p-Vector2(0,3),1,7,color)
	box(p,1,1,MILK)

func ball(p:Vector2,golden:bool):
	spot(p,6,INK if not golden else GOLD)
	spot(p,5,ORANGE if not golden else LEMON)
	if golden:
		spot(p,2,GOLD)
		for i in 5:
			var d:=Vector2.from_angle(float(i)*TAU/5+clock*12)
			bar(p+d*2,p+d*4,1,GOLD)
			spot(p+d*5,1,GOLD)
	else:
		var d:=Vector2.from_angle(clock*12)
		for axis in [d,d.orthogonal()]:
			bar(p-axis*5,p+axis*5,1,INK)
		for i in [-1,1]:
			var c:Vector2=p+d*i*9
			arc(c,6,d.angle()+PI*(1 if i>0 else 0)-0.75,d.angle()+PI*(1 if i>0 else 0)+0.75,INK)
	box(p+Vector2(-3,-3),3,1,MILK)

func meal():
	var p:=Vector2(dir.x*9,-13+dir.y*2)
	if stage=="CAST":
		var bite:=sin(PI*fmod(t*3,1.0))
		var bowl:=p+Vector2(-6,1)
		box(bowl,13,5,INK)
		box(bowl+Vector2(2,4),9,3,INK)
		box(bowl+Vector2(1,1),11,2,MILK)
		box(bowl+Vector2(2,3),9,2,Color("62bfd1"))
		box(bowl+Vector2(4,5),5,1,MILK)
		for i in 3:
			spot(p+Vector2(-3+i*3,0),2,GOLD)
			box(p+Vector2(-4+i*3,-1),3,1,MILK)
		var food:=p+Vector2(2,-1).lerp(Vector2(-dir.x*4,-6),bite)
		for i in [0,2]:bar(food,food+Vector2(9,-6+i),1,Color("923b22"))
		spot(food,2,MILK)
		box(food+Vector2(0,-1),2,1,ORANGE)
		spot(food+Vector2(7,-3),2,SKIN)
		for i in 3:box(p+Vector2(-5+i*4+sin(20*t+i),-4-fmod(clock*15+i*2,5)),1,2,Color("fffdecaa"))
	if flash>0:
		for s in [-1,1]:glint(Vector2(10*s,-29+flash*32),Color("70ffd4"))

func jerky(p:Vector2,s:int,bitten:bool):
	# Small toasted cartoon mouse snack with pink ears and a curled tail.
	arc(p+Vector2(s*6,1),3,0,4.8,Color("9c4629"))
	spot(p,4,INK)
	spot(p,3,Color("b85a2f"))
	spot(p+Vector2(s,-3),2,INK)
	spot(p+Vector2(s,-3),1,Color("ffb77b"))
	box(p+Vector2(-s*2,-2),1,2,MILK)
	if not bitten:
		box(p+Vector2(-s*4,0),2,2,INK)
	else:
		box(p+Vector2(-s*3,0),2,2,LEMON)
		box(p+Vector2(-s*5,3),1,1,GOLD)

func training():
	var eating:=stage=="CAST"
	var flex:=clampf((t-0.48)*2.4,0,1) if eating else 1.0
	for s in [-1,1]:
		var shoulder:=Vector2(5*s,-12)
		var hand:=Vector2(s*(7+3*flex),-15)
		if not eating:
			var extension:=14 if frame_id in [6,7] and s==1 else 0
			hand=Vector2(s*7,-13)+dir*extension
		var elbow:=shoulder.lerp(hand,0.5)+Vector2(s*2,2)
		var red:=SKIN.lerp(RED,flex*0.82)
		bar(shoulder,elbow,6,INK)
		bar(elbow,hand,5,INK)
		spot(elbow,3+roundi(flex),INK)
		spot(elbow,2+roundi(flex),red)
		bar(elbow,hand,3,red)
		box(elbow+Vector2(-2,-2),3,1,Color("ffbf87"))
		spot(hand,2,SKIN)
		if eating and t<0.70:
			var bite:=clampf(sin(t*PI/0.65),0,1)
			jerky(Vector2(s*(13-8*bite)+dir.x*4,-16-4*bite),s,t>0.34)
		if flex>0.6 and sin(clock*18+s)>0:box(elbow+Vector2(4*s,-5),1,3,ORANGE)
	if flash>0:
		arc(Vector2(0,-13),22-flash*45,0,TAU,MILK,2)
		glint(Vector2(11,-24),LEMON)

func racket():
	var start:=dir.angle()-1.85
	var angle:=start
	if stage=="CAST":angle+=0.8*(1-t)
	if stage=="DASH":angle+=0.52*t
	if stage=="SPECIAL":angle=lerpf(start+0.52,dir.angle()+1.12,t)
	if stage=="ENDLAG":angle=dir.angle()+1.12+t
	if stage=="ENDLAG" and t>0.5:return
	var axis:=Vector2.from_angle(angle)
	var across:=axis.orthogonal()
	var hand:=Vector2(0,-16)+axis*7
	var head:=hand+axis*16
	bar(hand,head,3,INK)
	bar(hand,head,1,MILK)
	bar(hand,hand+axis*5,2,Color("39c5c9"))
	spot(hand,2,SKIN)
	for i in range(-3,4,2):
		bar(head+across*i-axis*4,head+across*i+axis*4,1,Color("d6ffff"))
		bar(head+axis*i-across*3,head+axis*i+across*3,1,Color("60cbe3"))
	for j in 40:
		var a:=TAU*j/40.0
		var p:=head+axis*6*cos(a)+across*4*sin(a)
		box(p,2,2,INK)
		box(p,1,1,ICE)
	if stage=="SPECIAL":
		arc(Vector2(0,-16),26,angle-1.9,angle,Color("32b4dd"),2)
		arc(Vector2(0,-16),28,angle-1.4,angle,MILK,1)
		glint(head+axis*4,MILK)

# The cuff sits in the fist. The contrasting heel and folded toe turn with the swing.
func sock(grip:Vector2,axis:Vector2,side:int,scale_factor:float):
	var across:=-axis.orthogonal()*side
	var heel:=grip+axis*scale_factor*13
	var toe:=heel+across*8+axis
	var cuff:=grip+axis*2
	var outline:=Color("364366")
	var fold:=Color("a8bfd9")
	var toe_color:=Color("96badd")
	bar(grip,heel,7,outline)
	bar(heel,toe,7,outline)
	bar(grip,heel,5,fold)
	bar(grip-across,heel-across,3,Color.WHITE)
	bar(heel,toe,5,Color.WHITE)
	spot(heel-across,2,Color("93b4dc"))
	bar(heel+axis+across,heel+axis+across*5,2,Color.WHITE)
	spot(toe,2,toe_color)
	box(toe+axis,2,1,MILK)
	bar(cuff-across*3,cuff+across*3,3,outline)
	bar(cuff-across*3,cuff+across*3,1,ICE)
	bar(cuff+axis*2-across*2,cuff+axis*2+across*2,1,Color("5679a5"))
	spot(grip-axis,2,INK)
	spot(grip-axis,1,SKIN)

func dual_socks():
	var slash:=sweeping and stage in ["WINDUP","ACTIVE","RECOVERY"]
	var pivot:=Vector2(0,-13)
	for i in 2:
		var s:=1 if i==0 else -1
		if slash:s=hand if i==1 else -hand
		var dist:=1.0
		if stage=="CAST":
			dist=clampf((t-0.16*i)*1.6,0,1)
			if dist<0.12:continue
		var grip:=pivot+Vector2(s*(4+5*dist),2-3*dist)
		var angle:float=-PI/2+s*(0.31+sin(clock*6+s)*0.07+(1-dist)*1.8)
		if slash and s==hand:
			var origin:=dir.angle()
			var u:=0.0
			if stage=="WINDUP":u=0.14*t
			elif stage=="ACTIVE":u=0.14+0.67*t
			else:u=0.81+0.19*t
			angle=origin+s*lerpf(-1.55,1.62,u)
			var ray:=Vector2.from_angle(angle)
			grip=pivot+ray*12
			if stage=="ACTIVE" or (stage=="RECOVERY" and t<0.6):
				var fade:=1-t if stage=="RECOVERY" else 1.0
				for band in 3:
					var radius:=34.0-3*band
					var sweep:float=1.85-0.35*band
					arc(pivot,radius,angle-s*sweep,angle,Color(0.51,0.76,0.97,0.56*fade),3)
					arc(pivot,radius+1,angle-s*sweep,angle,Color(1,1,1,fade),2)
				glint(pivot+ray*34,Color.WHITE)
		var shoulder:=pivot+Vector2(s*4,0)
		bar(shoulder,grip,5,INK)
		bar(shoulder,grip,3,Color("eaf0f9"))
		sock(grip,Vector2.from_angle(angle),s,dist)
		if stage=="CAST" and t>0.72:glint(grip+Vector2(s*7,-15),ICE)

func golden():
	var p:=Vector2(0,-11)
	var axis:=dir.angle()
	if stage=="CAST":
		var foot:=Vector2(3,-4)+dir*5
		spot(foot,4+roundi(3*t),Color("ffb11780"))
		arc(foot,4+4*t,clock*16,clock*16+4.4,LEMON,2)
		glint(foot,GOLD)
		return
	var travel:=t if stage=="SPECIAL" else 1+t*1.5
	if travel>1.5:return
	var tip:=p+dir*24+Vector2(3*absf(dir.y),-2)
	bar(p+dir*6,tip,7,Color("ff9f1544"))
	arc(tip,5,0,TAU,GOLD,2)
	glint(tip,LEMON)
	var radius:=minf(reach,15+travel*(reach-15))
	arc(p,radius,axis-0.84,axis+0.84,GOLD,2)
	arc(p,radius-3,axis-0.65,axis+0.65,MILK)
	for i in [-1,1]:bar(tip+dir.orthogonal()*i*4,p+dir*radius+dir.orthogonal()*i*4,1,LEMON)
	ball(p+dir*radius,true)

func basketball():
	if stage=="CAST" or stage=="DASH":
		var p:=Vector2(0,-6-absf(sin(t*TAU))*10)+dir*9+Vector2(absf(dir.y)*9,0)
		if stage=="DASH" and t>0.32:
			p=Vector2(0,-33-lift)+dir*6
			for s in [-1,1]:
				var elbow:=Vector2(7*s,-16-lift)
				bar(elbow,p+Vector2(s*3,1),5,INK)
				bar(elbow,p+Vector2(s*3,1),3,SKIN)
			for i in 3:box(Vector2(i*6-8,-lift+5),1,6,LEMON)
		ball(p,false)
	else:
		var travel:=t if stage=="SPECIAL" else 1+t*2
		if travel>1.55:return
		var radius:=minf(reach,7+travel*(reach-7))
		arc(Vector2.ZERO,radius,0,TAU,ORANGE,3)
		arc(Vector2.ZERO,radius-2,0,TAU,LEMON)
		for i in 12:
			var d:=Vector2.from_angle(i*TAU/12)
			bar(d*(radius-7),d*radius,2,MILK if i%2 else GOLD)
		ball(dir*9+Vector2(0,-5),false)

func _draw():
	match kind:
		"snack":meal()
		"train":training()
		"smash":racket()
		"socks":dual_socks()
		"gold":golden()
		"dunk":basketball()
