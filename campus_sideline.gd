extends RefCounted

const C=preload("res://campus_rules.gd")
const F=preload("res://combat/fighter.gd")
const MINT:=Color("79efbe")
var recovering:={}
var pads:Pads
var roster:Array=[]
var routes

# Local coordinates on the running track or outside the volleyball sidelines.
# These markers have no physics bodies and are removed when the bout ends.
class Pads extends Node2D:
	var points:Array[Vector2]=[]

	func _draw():
		for p in points:
			draw_rect(Rect2(p-Vector2(16,14),Vector2(32,17)),Color("154541bb"))
			draw_rect(Rect2(p-Vector2(16,14),Vector2(32,17)),Color("86e6bf"),false,1)
			draw_rect(Rect2(p-Vector2(5,7),Vector2(11,3)),Color("efffd9"))
			draw_rect(Rect2(p-Vector2(1,11),Vector2(3,11)),Color("efffd9"))

func setup(arena,fighters:Array,navigation=null):
	clear()
	routes=navigation
	roster=fighters
	pads=Pads.new()
	arena.add_child(pads)
	if routes:
		for x in [30,int(arena.bounds.x)-30]:
			for y in range(105,int(arena.bounds.y)-45,55):
				add_pad(arena,Vector2(x,y))
		for x in range(95,int(arena.bounds.x)-70,58):
			add_pad(arena,Vector2(x,arena.bounds.y-54))
	elif arena.gym:
		for x in [57,483]:
			for y in [158,257,356,493,592,691]:pads.points.append(Vector2(x,y))
	else:
		for x in [62,1218]:
			for y in range(140,781,120):pads.points.append(Vector2(x,y))
		for y in [99,802]:
			for x in range(200,1081,146):pads.points.append(Vector2(x,y))

func add_pad(arena,point:Vector2):
	for fixture in arena.fixtures:
		if fixture[1].grow(17).has_point(point):return
	for exit in arena.gates.values():
		if point.distance_to(exit)<42:return
	pads.points.append(point)

func select_pad(f:F)->Vector2:
	var best:=INF
	var result:=Vector2.ZERO
	for point in pads.points:
		var goal:=pads.to_global(point)
		var occupied:=false
		for slot in recovering.values():
			if slot.goal==goal:
				occupied=true
				break
		if occupied:continue
		var motion:=goal-f.body.position
		var cost:=motion.length()
		if cost>=best:continue
		# Prefer vacant sidelines, even if the nearer marker has a fight on it.
		for other in roster:
			if other!=f and other.body.position.distance_to(goal)<40:
				cost+=2000
				break
		if cost>=best:continue
		# Sweep the feet, not just the center ray, past net posts and goals.
		if not routes and f.body.test_move(f.body.global_transform,motion):continue
		best=cost
		result=goal
	return result

func retire(f:F):
	f.vitals.invulnerable=true
	f.body.collision_layer=0
	f.body.collision_mask=1
	f.body.velocity=Vector2.ZERO
	f.knock=Vector2.ZERO
	f.walking=false
	f.cooldown=0
	f.connected=false
	f.sprite.offset=Vector2.ZERO
	f.sprite.skew=0
	recovering[f]={"goal":select_pad(f),"seconds":0.0}

func retreat(f:F,slot:Dictionary,dt:float):
	if f.state==F.State.DOWN and f.remaining>0:return
	if slot.goal==Vector2.ZERO:
		slot.goal=select_pad(f)
		if slot.goal==Vector2.ZERO:return
	var delta:Vector2=slot.goal-f.body.position
	if delta.length()>0.01:
		if routes and f.body.test_move(f.body.global_transform,delta):
			if not slot.has("path"):
				slot.path=routes.grid.get_point_path(routes.cell(f.body.position),routes.cell(slot.goal))
				slot.step=0
			while slot.step<slot.path.size() and f.body.position.distance_to(routes.origin+slot.path[slot.step])<1:
				slot.step+=1
			if slot.step<slot.path.size():delta=routes.origin+slot.path[slot.step]-f.body.position
		f.enter(F.State.FREE)
		f.face(delta)
		f.walking=true
		if f.body.move_and_collide(delta.limit_length(C.RETREAT_SPEED*dt)):
			slot.goal=Vector2.ZERO
			slot.erase("path")
		return
	f.walking=false
	f.facing=0
	f.enter(F.State.FREE)
	f.vitals.resting=true
	# The combat clock owns these ticks, never the dorm chair's wall clock.
	f.vitals.set_process(false)
	f.vitals.changed.emit()

func advance(dt:float)->int:
	var returned:=0
	for f in recovering.keys():
		var slot:Dictionary=recovering[f]
		if not f.vitals.resting:
			retreat(f,slot,dt)
			continue
		slot.seconds+=dt
		var hp:float=slot.seconds*C.SIDELINE_RATE
		if hp+0.000001<C.RETURN_HP:
			f.vitals.health=hp
			f.vitals.changed.emit()
			continue
		f.vitals.health=C.RETURN_HP
		f.vitals.invulnerable=false
		f.vitals.downed=false
		f.vitals.stop_rest()
		f.body.collision_layer=2
		f.body.collision_mask=3
		f.enter(F.State.FREE)
		recovering.erase(f)
		returned+=1
	return returned

func clear():
	for f in recovering:
		f.vitals.invulnerable=false
		f.vitals.stop_rest()
		f.body.velocity=Vector2.ZERO
		f.walking=false
	recovering.clear()
	routes=null
	roster=[]
	if is_instance_valid(pads):pads.free()
	pads=null

func draw(h,offset:Vector2):
	for f in recovering:
		if not f.vitals.resting:continue
		var p:Vector2=(f.body.position+offset).round()
		if not Rect2(0,0,301,403).has_point(p):continue
		var x:=clampi(int(p.x)-42,2,215)
		var y:=maxi(32,int(p.y)-61)
		h.panel(x,y,84,27,h.INK,MINT)
		h.text_at(x+5,y+15,"休息中 %d/%d"%[floori(f.health+0.000001),int(C.RETURN_HP)],MINT,12)
		h.bar(x+5,y+19,74,4,h.TEAL)
		h.bar(x+5,y+19,floori(74*f.health/C.RETURN_HP),4,MINT)
