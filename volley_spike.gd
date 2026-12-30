extends RefCounted

const Sfx=preload("res://combat/sfx.gd")
const F=preload("res://combat/fighter.gd")
const CFG=preload("res://campus_rules.gd").SPIKE
enum Stage {FREE, WINDUP, AIR, FLIGHT, RECOVER}
var stage:=Stage.FREE
var boss:F
var target:F
var arena:Node2D
var time:=0.0
var hp_at_start:=0.0
var flight:=Vector2.ZERO
var remaining:=0.0
var initial_distance:=0.0
var direction:=Vector2.ZERO
var shake:=0.0
var dust:=0.0
var impact:=Vector2.ZERO
var burst:=Vector2.ZERO
var wave:=0.0
var target_mask:=0
var target_layer:=0
var boss_lock:=0.0
var target_lock:=0.0
var trail:Array[Vector2]=[]

func _init(place:Node2D):
	arena=place

func legal(f:F)->bool:
	return f!=null and boss.vitals.hostile(f.vitals) and f.vitals.can_act() and not f.vitals.invulnerable and f.state not in [F.State.DOWN,F.State.RISE] and boss.body.position.distance_to(f.body.position)<=CFG.range and boss.clear_path(f)

func lock_body(f:F):
	f.knock=Vector2.ZERO
	f.body.velocity=Vector2.ZERO
	f.walking=false
	f.enter(F.State.HIT)

func begin(roster:Array)->bool:
	if not boss or stage!=Stage.FREE or not boss.vitals.can_act() or not boss.vitals.charged() or boss.state!=F.State.FREE:return false
	var best:=INF
	for f in roster:
		if not legal(f):continue
		var gap:=boss.body.position.distance_to(f.body.position)
		if gap<best:
			best=gap
			target=f
	if not target:return false
	stage=Stage.WINDUP
	time=0
	hp_at_start=boss.health
	boss.face(target.body.position-boss.body.position)
	lock_body(boss)
	return true

func locked(f:F)->bool:
	if f==boss:return stage in [Stage.WINDUP,Stage.AIR] or boss_lock>0
	return f==target and (stage in [Stage.AIR,Stage.FLIGHT] or target_lock>0)

func restore_view(f:F):
	f.sprite.offset=Vector2.ZERO
	f.sprite.rotation=0
	f.sprite.z_index=0
	f.knock=Vector2.ZERO
	if not f.vitals.downed and f.health>0:f.enter(F.State.FREE)

func release_target():
	if target and stage in [Stage.AIR,Stage.FLIGHT]:
		target.body.collision_mask=target_mask
		target.body.collision_layer=target_layer
		target.vitals.invulnerable=false
		restore_view(target)
	target=null

func reset():
	if boss and stage!=Stage.FREE:
		Sfx.stop_skill(boss.sprite)
		if locked(boss):restore_view(boss)
		if target and target_lock>0:restore_view(target)
		release_target()
		boss.vitals.rage=0
	stage=Stage.FREE
	boss=null
	target=null
	boss_lock=0
	target_lock=0
	shake=0
	dust=0
	wave=0
	trail.clear()

func grab():
	stage=Stage.AIR
	Sfx.skill(boss.sprite,"grab",true)
	Sfx.skill(boss.sprite,"rise",true)
	time=0
	target_mask=target.body.collision_mask
	target_layer=target.body.collision_layer
	target.body.collision_mask=1
	target.body.collision_layer=0
	target.vitals.invulnerable=true
	lock_body(target)
	boss.sprite.z_index=2
	target.sprite.z_index=3

# Compare the four legal outer edges using the actual foot collider. Casting
# the whole path against layer 1 rejects an earlier contact with the net.
func aim():
	var foot:CollisionShape2D=target.body.get_child(0)
	var half:Vector2=foot.shape.size/2
	var center:Vector2=foot.global_position-arena.global_position
	var bounds:Rect2=arena.playable
	var distances:=[center.x-bounds.position.x-half.x,bounds.end.x-center.x-half.x,
		center.y-bounds.position.y-half.y,bounds.end.y-center.y-half.y]
	remaining=INF
	direction=Vector2.ZERO
	for i in 4:
		var axis:Vector2=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][i]
		# Stop half a pixel inside the floor, beyond the physics recovery margin.
		var length:=maxf(0,distances[i]-0.5)
		if length>=remaining:continue
		if target.body.test_move(target.body.global_transform,axis*length):continue
		direction=axis
		remaining=length
	if direction==Vector2.ZERO:remaining=0
	initial_distance=remaining

func strike():
	aim()
	stage=Stage.FLIGHT
	Sfx.stop_skill(boss.sprite)
	Sfx.skill(boss.sprite,"spike")
	time=0
	boss.vitals.rage=0
	boss_lock=CFG.fall+CFG.recovery
	boss.face(direction)
	flight=target.sprite.offset
	burst=target.body.position+flight-Vector2(0,13)
	wave=0.29
	shake=0.16
	# Exactly one damage event, including the <=20 knockout branch.
	target.vitals.damage(CFG.damage,0)
	if target.health<=0:land()

func land():
	Sfx.skill(boss.sprite,"finish" if target.health<=0 else "wall")
	impact=target.body.position
	dust=0.34
	shake=0.12
	var caught:=target
	release_target()
	stage=Stage.RECOVER
	trail.clear()
	if caught.health>0 and not caught.vitals.downed:
		target=caught
		target_lock=CFG.stun
		lock_body(target)

func advance(dt:float):
	shake=maxf(0,shake-dt)
	dust=maxf(0,dust-dt)
	wave=maxf(0,wave-dt)
	if stage==Stage.FREE:return
	time+=dt
	if stage==Stage.WINDUP:
		if not boss.vitals.can_act() or boss.health<hp_at_start or not legal(target):
			boss.vitals.rage=0
			if boss.remaining<=0:restore_view(boss)
			target=null
			stage=Stage.FREE
		elif time+0.000001>=CFG.windup:grab()
		return
	if stage==Stage.AIR:
		if not boss.vitals.can_act() or not target.vitals.can_act():
			Sfx.stop_skill(boss.sprite)
			release_target()
			restore_view(boss)
			boss.vitals.rage=0
			stage=Stage.FREE
		elif time+0.000001>=CFG.air:strike()
		return
	if boss_lock>0:
		boss_lock-=dt
		if boss_lock<=0.000001 or boss.health<=0:
			boss_lock=0
			restore_view(boss)
	if target_lock>0:
		target_lock-=dt
		if target_lock<=0.000001 or target.health<=0:
			target_lock=0
			restore_view(target)
			target=null
	if stage==Stage.FLIGHT:
		trail.push_front(target.body.position+target.sprite.offset-Vector2(0,13))
		if trail.size()>5:trail.pop_back()
		var step:=minf(remaining,CFG.speed*dt)
		var collision:=target.body.move_and_collide(direction*step)
		remaining-=step
		if collision or remaining<0.001 or target.health<=0:land()
	if stage==Stage.RECOVER and boss_lock==0 and target_lock==0:stage=Stage.FREE

func pose():
	if stage==Stage.FREE:return
	if stage==Stage.WINDUP:
		boss.sprite.frame=boss.facing*24+4+int(time*15)%2
		return
	if stage==Stage.AIR:
		var t:=clampf(time/CFG.air,0,1)
		var rise:=sin(minf(1,t*1.45)*PI/2)
		boss.sprite.frame=boss.facing*24+19
		boss.sprite.offset=Vector2(0,-roundf(CFG.height*rise))
		var carry:Vector2=boss.body.position-target.body.position+boss.sprite.offset+F.DIR[boss.facing]*4-Vector2(0,39)
		target.sprite.offset=(carry*minf(1,t*4)).round()
		target.sprite.frame=2*24+21
		return
	if boss_lock>0:
		var height:=clampf(1-time/CFG.fall,0,1)
		boss.sprite.frame=boss.facing*24+(23 if height>0 else 18)
		boss.sprite.offset=Vector2(0,-roundf(CFG.height*height))
	if stage==Stage.FLIGHT:
		target.sprite.offset=(flight*(remaining/maxf(1,initial_distance))).round()
		target.sprite.frame=2*24+21

func hide_tag(stats)->bool:
	return (target and target.vitals==stats and stage in [Stage.AIR,Stage.FLIGHT]) or (boss and boss.vitals==stats and (stage==Stage.AIR or boss_lock>CFG.recovery))

func shake_offset()->Vector2:
	return (Vector2(sin(time*145),cos(time*110))*shake*22).round()

func draw(h,offset:Vector2):
	var ice:=Color("82ebff")
	if stage in [Stage.WINDUP,Stage.AIR]:
		var p:=boss.body.position+offset+boss.sprite.offset
		var x:=clampi(int(p.x)-57,3,184)
		var y:=clampi(int(p.y)-104,31,346)
		h.panel(x,y,114,24,h.TEAL,ice)
		h.text_at(x+9,y+17,CFG.name+(" · 蓄力" if stage==Stage.WINDUP else " · 扣杀"),h.PAPER,14)
		if stage==Stage.AIR:
			var c:=target.body.position+offset+target.sprite.offset-Vector2(0,9)
			h.draw_circle(c,20,Color("49cfff32"))
			h.draw_circle(c,20,ice,false,2)
			for j in 3:
				var angle:=j*TAU/3+time*8
				h.draw_arc(c,23,angle,angle+1.5,12,h.PAPER,2)
				h.draw_arc(c+Vector2.RIGHT.rotated(angle)*14,14,angle+PI/2,angle+PI,12,ice,2)
	for i in trail.size():
		var at:=trail[i]+offset
		h.draw_circle(at,10-i,Color(0.42,0.86,1,0.46-0.08*i))
		h.draw_line(at,at-direction*15,ice,2)
	if wave>0:
		var radius:=8+(0.29-wave)*145
		h.draw_circle(burst+offset,radius,ice,false,2)
		for i in 10:
			var ray:=Vector2.RIGHT.rotated(TAU*i/10)
			h.draw_line(burst+offset+ray*radius,burst+offset+ray*(radius+9),h.PAPER,2)
	if dust>0:
		var age:=1-dust/0.34
		for i in 14:
			var point:=impact+offset+Vector2((i-6.5)*5*age,-sin(age*PI)*(7+i%4*4))
			h.bar(point.x,point.y,4,3,h.PAPER if i%2 else Color("d4ae85"))
