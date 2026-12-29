extends RefCounted

# Build a walkable grid from the same static rectangles used by move_and_slide.
# Inflate each obstacle by the actor's foot shape, using the ankle as origin.
var grid := AStarGrid2D.new()
var walls: Array[Rect2] = []
var waypoint := Vector2.ZERO
var repath := 0.0
const CELL := 2

func _init(room: Node2D, foot_width := 10):
	var half_width := foot_width*0.5
	grid.region = Rect2i(0,0,152,193)
	grid.cell_size = Vector2(CELL,CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for item in room.get_children():
		if item is StaticBody2D:
			var hit: CollisionShape2D = item.get_child(0)
			var size: Vector2 = hit.shape.size
			var rect := Rect2(hit.global_position-size/2,size).grow_individual(half_width,0,half_width,6)
			walls.append(rect)
			var first := Vector2i((rect.position/CELL).ceil())
			var last := Vector2i((rect.end/CELL).floor())
			grid.fill_solid_region(Rect2i(first,last-first+Vector2i.ONE).intersection(grid.region))

func cell(point: Vector2) -> Vector2i:
	var center := Vector2i((point/CELL).round())
	var best := center
	var dist := INF
	for i in range(-1,2):
		for j in range(-1,2):
			var test := center+Vector2i(i,j)
			if not grid.is_in_boundsv(test) or grid.is_point_solid(test):
				continue
			var dd := point.distance_squared_to(Vector2(test)*CELL)
			if dd < dist:
				best = test
				dist = dd
	return best

func clear(start: Vector2, end: Vector2) -> bool:
	var segment := end-start
	for rect in walls:
		# Clip the line against both slabs of the inflated obstacle.
		var lo := 0.0
		var hi := 1.0
		for i in 2:
			if absf(segment[i]) < 0.0001:
				if start[i]<rect.position[i] or start[i]>rect.end[i]:
					hi = -1.0
				continue
			var a := (rect.position[i]-start[i])/segment[i]
			var b := (rect.end[i]-start[i])/segment[i]
			lo = maxf(lo,minf(a,b))
			hi = minf(hi,maxf(a,b))
		if lo<=hi:
			return false
	return true

func heading(start: Vector2, goal: Vector2, dt: float) -> Vector2:
	repath -= dt
	if clear(start,goal):
		repath = 0
		return start.direction_to(goal)
	if repath<=0 or start.distance_to(waypoint)<1.6:
		repath = 0.16
		var route := grid.get_point_path(cell(start),cell(goal))
		waypoint = goal
		for i in range(route.size()-1,0,-1):
			if clear(start,route[i]) or i==1:
				waypoint = route[i]
				break
	return start.direction_to(waypoint)
