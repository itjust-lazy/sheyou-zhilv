extends RefCounted

const Sfx=preload("res://combat/sfx.gd")
const F=preload("res://combat/fighter.gd")
const CFG=preload("res://campus_rules.gd").PIN
enum Stage {FREE, WINDUP, HOLD, RECOVER}
var stage:=Stage.FREE
var boss:F
var target:F
var time:=0.0
var hits:=0
var cast_health:=0.0

func legal(other:F)->bool:
	return other!=null and boss.vitals.hostile(other.vitals) and other.vitals.can_act() and not other.vitals.invulnerable and other.state not in [F.State.DOWN,F.State.RISE] and boss.body.position.distance_to(other.body.position)<=CFG.range and boss.clear_path(other)

func begin(roster:Array)->bool:
	if not boss or stage!=Stage.FREE or boss.state!=F.State.FREE or not boss.vitals.can_act() or not boss.vitals.charged():return false
	var best:=INF
	for other in roster:
		if not legal(other):continue
		var dist:=boss.body.position.distance_squared_to(other.body.position)
		if dist<best:
			target=other
			best=dist
	if not target:return false
	boss.face(target.body.position-boss.body.position)
	freeze(boss)
	cast_health=boss.health
	stage=Stage.WINDUP
	time=0
	hits=0
	return true

func freeze(f:F):
	f.knock=Vector2.ZERO
	f.body.velocity=Vector2.ZERO
	f.walking=false
	f.enter(F.State.HIT)

func locked(f:F)->bool:
	return (f==boss and stage!=Stage.FREE) or (f==target and stage==Stage.HOLD)

func release():
	Sfx.stop_skill(boss.sprite)
	if target and stage==Stage.HOLD:
		target.sprite.offset=Vector2.ZERO
		target.sprite.rotation=0
		target.knock=Vector2.ZERO
		if not target.vitals.downed:target.enter(F.State.FREE)
	target=null
	boss.sprite.z_index=0
	boss.sprite.offset=Vector2.ZERO
	boss.vitals.rage=0
	time=0
	if boss.health>0 and not boss.vitals.downed:
		freeze(boss)
		stage=Stage.RECOVER
	else:stage=Stage.FREE

func reset():
	if stage!=Stage.FREE:
		release()
		if not boss.vitals.downed:boss.enter(F.State.FREE)
	stage=Stage.FREE
	boss=null
	target=null

# Resolve damage to the captain first, including on a scheduled damage frame.
func advance(dt:float):
	if stage==Stage.FREE:return
	time+=dt
	if stage==Stage.RECOVER:
		if time+0.000001>=CFG.recovery or boss.health<=0:
			if boss.health>0:boss.enter(F.State.FREE)
			stage=Stage.FREE
		return
	if not boss.vitals.can_act() or boss.health<cast_health or not legal(target):
		release()
		return
	if stage==Stage.WINDUP:
		if time+0.000001<CFG.windup:return
		time=maxf(0,time-CFG.windup)
		stage=Stage.HOLD
		Sfx.skill(boss.sprite,"pin",true)
		freeze(target)
		boss.sprite.z_index=2
		boss.face(target.body.position-boss.body.position)
	while hits<CFG.ticks and time+0.000001>=(hits+1)*CFG.interval:
		var damage:float=CFG.damage*pow(CFG.growth,hits)
		target.vitals.damage(damage,0)
		Sfx.skill(boss.sprite,"pound",false,0.56+0.11*hits)
		hits+=1
		if target.health<=0 or hits==CFG.ticks:
			release()
			return

func pose():
	if stage==Stage.FREE:return
	if stage==Stage.RECOVER:
		boss.sprite.frame=boss.facing*24+18
		return
	if stage==Stage.WINDUP:
		boss.sprite.frame=boss.facing*24+4+int(time*14)%2
		return
	var t:=clampf(time/0.32,0,1)
	var delta:=target.body.position-boss.body.position
	var beat:=fmod(time,CFG.interval)/CFG.interval
	# Only the sprites leave their feet. The captain stays hittable at his anchor.
	target.sprite.frame=2*24+21
	target.sprite.rotation=(1.0-t)*1.4
	target.sprite.offset=Vector2(0,-roundf(sin(PI*t)*17))
	boss.sprite.offset=(delta*t*0.68+Vector2(0,-sin(PI*t)*10+4*t)).round()
	boss.sprite.frame=boss.facing*24+(23 if beat>0.78 or beat<0.13 else 19)

func draw(h,offset:Vector2):
	if stage not in [Stage.WINDUP,Stage.HOLD]:return
	var center:Vector2=boss.body.position+offset+boss.sprite.offset
	var x:=clampi(roundi(center.x)-61,2,177)
	var y:=clampi(roundi(center.y)-83,31,345)
	var label:String=CFG.name+"  "+("蓄力" if stage==Stage.WINDUP else "%d秒"%ceili((CFG.ticks-hits)*CFG.interval))
	h.panel(x,y,122,25,Color("872639"),h.GOLD)
	h.text_at(x+11,y+17,label,h.PAPER,14)
	var fraction:float=time/CFG.windup if stage==Stage.WINDUP else 1-time/(CFG.ticks*CFG.interval)
	h.bar(x+3,y+22,roundi(116*fraction),2,h.GOLD)
	if stage==Stage.HOLD and fmod(time,CFG.interval)<0.17:
		var p:Vector2=target.body.position+offset-Vector2(0,5)
		for j in 10:
			var ray:=Vector2.RIGHT.rotated(j*TAU/10)
			var q:=p+ray*(12+fmod(time,CFG.interval)*70)
			h.bar(q.x,q.y,3,3,h.PAPER if j%2 else h.GOLD)
