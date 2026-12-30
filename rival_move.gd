extends RefCounted

const F=preload("res://combat/fighter.gd")
const Audio=preload("res://combat/sfx.gd")
const Rivals=preload("res://campus_rivals.gd")
enum Stage {FREE, WARN, IMPACT, RECOVER}
var boss:F
var cfg:Dictionary
var roster:Array=[]
var stage:=Stage.FREE
var elapsed:=0.0
var start_hp:=0.0
var origin:=Vector2.ZERO
var heading:=Vector2.RIGHT
var marks:Array[Vector2]=[]
var trail:Array[Vector2]=[]
var struck:={}
var distance:=0.0
var interrupted:=false

func _init(data:Dictionary):
	cfg=data

func locked(f:F)->bool:
	return boss==f and stage!=Stage.FREE

func enemy(f:F)->bool:
	return f.team!=boss.team and f.vitals.can_act() and not f.vitals.invulnerable and f.state not in [F.State.DOWN,F.State.RISE] and boss.clear_path(f)

func begin(group:Array)->bool:
	if not boss or stage!=Stage.FREE or not boss.vitals.can_act() or not boss.vitals.charged() or boss.state!=F.State.FREE:return false
	origin=boss.body.position
	var candidates:Array[F]=[]
	for f in group:
		if enemy(f) and origin.distance_to(f.body.position)<=cfg.reach:candidates.append(f)
	if candidates.is_empty():return false
	candidates.sort_custom(func(a,b):return origin.distance_squared_to(a.body.position)<origin.distance_squared_to(b.body.position))
	roster=group
	marks.clear()
	trail.clear()
	struck.clear()
	for i in mini(candidates.size(),3 if cfg.key=="finals" else 1):marks.append(candidates[i].body.position)
	heading=origin.direction_to(marks[0])
	if heading.is_zero_approx():heading=F.DIR[boss.facing]
	distance=cfg.reach
	if cfg.key=="relay":
		var scan:=PhysicsTestMotionResult2D.new()
		var params:=PhysicsTestMotionParameters2D.new()
		params.from=boss.body.global_transform
		params.motion=heading*distance
		# Only walls and furniture shorten a lane. Bodies are valid dash targets.
		var ignored:Array[RID]=[]
		for f in group:
			if f!=boss:ignored.append(f.body.get_rid())
		params.exclude_bodies=ignored
		if PhysicsServer2D.body_test_motion(boss.body.get_rid(),params,scan):
			distance=scan.get_travel().length()
	boss.face(heading)
	boss.walking=false
	boss.body.velocity=Vector2.ZERO
	boss.knock=Vector2.ZERO
	boss.enter(F.State.HIT)
	start_hp=boss.health
	interrupted=false
	stage=Stage.WARN
	elapsed=0
	return true

func covers(point:Vector2)->bool:
	var diff:=point-origin
	match cfg.key:
		"iron":return diff.length()>=25 and diff.length()<=cfg.radius
		"pages":return diff.length()<=cfg.radius and diff.normalized().dot(heading)>=0.5
		"relay":return Geometry2D.get_closest_point_to_segment(point,origin,origin+heading*maxf(distance,0.1)).distance_to(point)<=cfg.radius
		"chalk":
			var v:Vector2=(point-marks[0]).abs()
			return minf(v.x,v.y)<=11 and maxf(v.x,v.y)<=cfg.radius
		"kitchen":return diff.length()<=cfg.radius
		_:
			for mark in marks:
				if point.distance_to(mark)<=cfg.radius:return true
	return false

func resolve():
	for f in roster:
		if not f.vitals.can_act() or f.vitals.invulnerable or struck.has(f):continue
		if not covers(f.body.position):continue
		if cfg.key=="kitchen":
			if f.team!=boss.team or (f!=boss and not boss.clear_path(f)):continue
			f.vitals.health=minf(f.vitals.max_health,f.health+cfg.heal)
			f.vitals.stamina=minf(f.vitals.max_stamina,f.stamina+18)
			f.vitals.changed.emit()
		else:
			if not enemy(f):continue
			# Feed the original block, damage, stun, knockback and rage resolver.
			var previous=boss.strike
			boss.strike=boss.tech.hit
			boss.tech.strike_damage=cfg.damage
			boss.strike.push=196 if cfg.key in ["iron","hoops","relay"] else 84
			boss.strike.stun=.32
			var blocked:bool=f.take_hit(boss)
			boss.strike=previous
			if not blocked and cfg.key=="pages":f.vitals.rage=maxf(0,f.vitals.rage-55)
		struck[f]=true
	boss.vitals.rage=0

func advance(dt:float):
	if stage==Stage.FREE:return
	if not boss.vitals.can_act():
		reset()
		return
	elapsed+=dt
	match stage:
		Stage.WARN:
			if start_hp-boss.health>=(Rivals.HEAL_BREAK_DAMAGE if cfg.key=="kitchen" else Rivals.BREAK_DAMAGE):
				interrupted=true
				boss.vitals.rage=0
				stage=Stage.RECOVER
				elapsed=0
			elif elapsed>=cfg.wind:
				resolve()
				stage=Stage.IMPACT
				elapsed=0
				Audio.skill(boss.sprite,"dunk" if cfg.key in ["iron","hoops","finals"] else "shuttle")
		Stage.IMPACT:
			if cfg.key=="relay":
				trail.append(boss.body.position)
				if trail.size()>6:trail.pop_front()
				var mask:=boss.body.collision_mask
				boss.body.collision_mask=1
				boss.body.move_and_collide(heading*minf(distance*dt/.22,maxf(0,distance-origin.distance_to(boss.body.position))))
				boss.body.collision_mask=mask
			if elapsed>=.22:
				stage=Stage.RECOVER
				elapsed=0
		Stage.RECOVER:
			if elapsed>=.65:release()

func release():
	if boss and stage!=Stage.FREE:
		boss.sprite.offset=Vector2.ZERO
		boss.sprite.modulate=Color.WHITE
		boss.knock=Vector2.ZERO
		if boss.vitals.can_act():boss.enter(F.State.FREE)
	stage=Stage.FREE
	roster=[]
	struck.clear()
	trail.clear()

func reset():
	release()
	boss=null

func pose():
	if stage==Stage.FREE:return
	var pose_id:=17
	boss.sprite.offset=Vector2.ZERO
	boss.sprite.modulate=Color.WHITE
	if stage==Stage.WARN:
		var t:float=elapsed/cfg.wind
		pose_id=14+int(t>.5)
		if cfg.key=="hoops":boss.sprite.offset.y=-roundf(30*sin(t*PI))
		else:boss.sprite.offset.x=roundf(sin(t*30)*1.5)
		boss.sprite.modulate=Color(1.3,1.1,1.1)
	elif stage==Stage.IMPACT:
		pose_id=11 if cfg.key in ["iron","relay"] else 6
	elif not interrupted:pose_id=8
	boss.sprite.frame=boss.facing*24+pose_id

func draw(h,offset:Vector2):
	if stage==Stage.FREE:return
	var center:=origin+offset
	var color:=Color(cfg.color).lightened(.22)
	if cfg.key=="kitchen":color=Color("66f3a3")
	var warn:=stage==Stage.WARN
	var fill:=Color(color,.18 if warn else .42)
	var edge:=Color(cfg.trim) if warn else Color.WHITE
	var radius:float=cfg.radius
	if stage!=Stage.RECOVER:
		match cfg.key:
			"iron":
				h.draw_arc(center,(radius+25)/2,0,TAU,48,fill,radius-25)
				for r in [radius,25]:h.draw_arc(center,r,0,TAU,48,edge,1.5)
			"pages":
				var pts:=PackedVector2Array([center])
				for i in 25:pts.append(center+heading.rotated((i-12)*PI/36)*radius)
				h.draw_colored_polygon(pts,fill)
				pts.append(center)
				h.draw_polyline(pts,edge,1.5)
			"relay":
				var end:=center+heading*distance
				h.draw_line(center,end,fill,2*radius)
				for side in [-1,1]:
					var shift:Vector2=heading.orthogonal()*radius*side
					h.draw_line(center+shift,end+shift,edge,1.5)
					h.draw_line(end,end-heading*10+shift*.65,edge,2)
				for point in trail:h.draw_circle(point+offset-Vector2(0,12),8,fill)
			"chalk":
				for size in [Vector2(22,radius*2),Vector2(radius*2,22)]:
					var rect:=Rect2(marks[0]+offset-size/2,size)
					h.draw_rect(rect,fill)
					h.draw_rect(rect,edge,false,1.5)
			_:
				var points:Array=[origin] if cfg.key=="kitchen" else marks
				for point in points:
					var p:Vector2=point+offset
					h.draw_circle(p,radius,fill)
					h.draw_arc(p,radius,0,TAU,40,edge,2)
					if cfg.key=="finals":h.text_at(p.x-8,p.y+6,"考",edge,16)
					if cfg.key=="kitchen":
						h.draw_line(p-Vector2(9,0),p+Vector2(9,0),edge,5)
						h.draw_line(p-Vector2(0,9),p+Vector2(0,9),edge,5)
					if cfg.key=="hoops":
						var ball:=center.lerp(p,elapsed/cfg.wind)-Vector2(0,32+36*sin(elapsed/cfg.wind*PI)) if warn else p
						h.draw_circle(ball,8,h.INK)
						h.draw_circle(ball,7,Color("ff893a"))
						h.draw_line(ball-Vector2(7,0),ball+Vector2(7,0),h.INK,2)
						h.draw_arc(ball-Vector2(6,0),7,-1,1,10,h.INK,1.5)
		if not warn:
			for i in 14:
				var dir:=Vector2.RIGHT.rotated(i*TAU/14)
				var hit:Vector2=marks[0]+offset+dir*elapsed*185
				h.draw_line(hit,hit+dir*8,edge,2)
	var at:=boss.body.position+offset
	var x:=clampi(int(at.x)-50,4,197)
	var y:=clampi(int(at.y)-88,32,345)
	h.panel(x,y,100,24,h.INK,color)
	h.text_at(x+10,y+16,"已打断" if interrupted else "收招中" if stage==Stage.RECOVER else cfg.move,h.PAPER,13)
	if warn:h.bar(x+3,y+19,int(94*elapsed/cfg.wind),3,color)
