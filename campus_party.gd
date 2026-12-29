extends RefCounted

const C=preload("res://campus_rules.gd")
const CELL:=5
const SLOTS:=[Vector2(-29,17),Vector2(29,17),Vector2(-44,-18),Vector2(44,-18),Vector2(0,-32)]
var room
var grid:=AStarGrid2D.new()
var origin:=Vector2.ZERO
var routes:={}
var clock:=0.0

func _init(host):
	room=host

static func pawn(width:float)->CharacterBody2D:
	var body:=CharacterBody2D.new()
	body.motion_mode=CharacterBody2D.MOTION_MODE_FLOATING
	body.collision_layer=0
	body.collision_mask=1
	var feet:=CollisionShape2D.new()
	feet.shape=RectangleShape2D.new()
	feet.shape.size=Vector2(width,6)
	feet.position.y=-3
	body.add_child(feet)
	var shadow:=Polygon2D.new()
	shadow.polygon=PackedVector2Array([Vector2(-7,-4),Vector2(7,-4),Vector2(7,0),Vector2(-7,0)])
	shadow.color=Color("54283e66")
	body.add_child(shadow)
	return body

func rebuild():
	var map=room.outdoor if room.outdoor else room
	origin=map.position
	var size:Vector2=map.bounds if room.outdoor else Vector2(301,384)
	grid.region=Rect2i(Vector2i.ZERO,Vector2i(size/CELL))
	grid.cell_size=Vector2.ONE*CELL
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for node in map.get_children():
		if not node is StaticBody2D:continue
		var shape=node.get_child(0)
		var extent:Vector2=shape.shape.size
		var wall:=Rect2(shape.global_position-origin-extent/2,extent).grow_individual(6,0,6,6)
		var first:=Vector2i((wall.position/CELL).ceil())
		var last:=Vector2i((wall.end/CELL).floor())
		grid.fill_solid_region(Rect2i(first,last-first+Vector2i.ONE).intersection(grid.region))
	routes.clear()

func cell(point:Vector2)->Vector2i:
	var c:=Vector2i(((point-origin)/CELL).round())
	for r in range(24):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var key:=c+Vector2i(x,y)
				if grid.is_in_boundsv(key) and not grid.is_point_solid(key):return key
	return c

func detour(start:Vector2,goal:Vector2)->Vector2:
	var path:=grid.get_point_path(cell(start),cell(goal))
	if path.size()<2:return start.direction_to(goal)
	return start.direction_to(origin+path[1])

func seat(actor):
	var v=actor.vitals
	var body=room.party[actor]
	if body:
		if not v.chair:
			actor.reparent(room,false)
			actor.hide()
			body.free()
			room.party[actor]=null
			routes.erase(actor)
			return
		actor.reparent(v.chair,false)
		actor.setup(actor.profile)
		actor.set_process(true)
		actor.skew=0
		actor.offset=Vector2.ZERO
		body.free()
		room.party[actor]=null
		routes.erase(actor)
	if v.chair and not v.full():v.start_rest(v.chair,actor)

func stand(actor):
	actor.vitals.stop_rest()
	var body:=pawn(actor.profile.foot_width)
	room.add_child(body)
	body.position=room.seat_exit(actor.profile.character_id) if actor.vitals.chair else room.player.position
	actor.reparent(body,false)
	actor.set_process(false)
	actor.show()
	actor.texture=actor.profile.walk_sheet if actor.vitals.chair else actor.profile.combat_sheet
	actor.hframes=6 if actor.vitals.chair else 24
	actor.vframes=4
	actor.position=Vector2(0,-14 if actor.vitals.chair else -12)
	actor.frame=0
	room.party[actor]=body

func regroup():
	rebuild()
	var i:=0
	for a in room.party:
		if not room.party[a]:stand(a)
		var slot:Vector2=SLOTS[i]
		if not room.outdoor:slot.y=-absf(slot.y)
		if room.outdoor and room.player.position.y>room.outdoor.bounds.y-80:slot.y=-absf(slot.y)
		room.party[a].position=origin+Vector2(cell(room.player.position+slot))*CELL
		i+=1

func follow(dt:float):
	clock+=dt
	var p=room.player
	var i:=0
	for a in room.party:
		if p.vitals.resting:
			seat(a)
			continue
		if not room.party[a]:stand(a)
		var body:CharacterBody2D=room.party[a]
		var goal:Vector2=p.position+SLOTS[i]
		i+=1
		if room.conversation.speaker:continue
		if not routes.has(a) or clock>=routes[a].until:
			var path:=grid.get_point_path(cell(body.position),cell(goal))
			if path.is_empty():path=grid.get_point_path(cell(body.position),cell(p.position))
			routes[a]={"path":path,"index":1 if path.size()>1 else 0,"until":clock+0.19}
		var route:Dictionary=routes[a]
		var path:PackedVector2Array=route.path
		while route.index<path.size() and body.position.distance_to(origin+path[route.index])<3:
			route.index+=1
		var axis:=Vector2.ZERO
		if route.index<path.size():
			axis=body.position.direction_to(origin+path[route.index])
		var sprint:bool=room.can_run() and body.position.distance_to(p.position)>C.CATCH_UP and not a.vitals.exhausted()
		for other in room.party.values()+[p]:
			if not other or other==body:continue
			var gap:Vector2=body.position-other.position
			if gap.length()<18:axis+=gap.normalized()*(18-gap.length())/10
		body.velocity=axis.limit_length()*p.SPEED*float(a.vitals.style.speed)*(C.RUN if sprint else 1.0)
		body.move_and_slide()
		var moving:=body.get_position_delta().length()>0.1
		if moving:
			a.facing=(2 if axis.x>0 else 3) if absf(axis.x)>absf(axis.y) else (0 if axis.y>0 else 1)
		a.frame=a.facing*a.hframes+(2+int(clock*10)%(4 if a.hframes==6 else 2) if moving else 0)
		C.stride(a,a.facing,clock,moving and sprint)
