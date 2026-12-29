extends SceneTree

var p
var errors := 0
var cases := 0

func _initialize():
	run.call_deferred()

func check(ok, label):
	cases += 1
	if not ok:
		print("FAIL ", label, " ", p.position)
		errors += 1

func key(code, pressed):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func walk(action, frames):
	Input.action_press(action)
	for j in frames:
		await physics_frame
	Input.action_release(action)
	# Contact recovery may move the body a fraction of a pixel on release.
	await physics_frame
	await physics_frame

func run():
	var room = load("res://room.tscn").instantiate()
	root.add_child(room)
	p = room.player
	await physics_frame
	var spawn: Vector2 = p.position
	for i in range(4):
		for code in p.KEYS[i]:
			p.position = spawn
			key(code,true)
			for j in 12:
				await physics_frame
			check(p.walking and p.facing == [3,2,1,0][i] and p.position.distance_to(spawn)>14,code)
			key(code,false)
			await physics_frame
			check(not p.walking,"idle")
	Input.action_press("east")
	Input.action_press("south")
	await physics_frame
	check(abs(p.velocity.length()-82.0*p.vitals.style.speed)<0.01,"diagonal")
	Input.action_release("east")
	Input.action_release("south")
	await physics_frame

	# Measure the narrowest section from the actual chair collision surfaces.
	var space = room.get_world_2d().direct_space_state
	for y in [165,197,229]:
		var left = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(150,y),Vector2(0,y)))
		var right = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(150,y),Vector2(301,y)))
		var width = right.position.x - left.position.x
		print("Aisle at y=",y,": ",width," px")
		check(is_equal_approx(width,60.0 * 1.75),"chair clearance")
	# Allow one pixel beyond the 5px half width of the player's foot collider.
	for x in [104,150,197]:
		p.position = Vector2(x,346)
		await walk("north",230)
		check(p.position.distance_to(Vector2(x,61)) < 0.2, "north wall from door")
		await walk("south",230)
		check(p.position.distance_to(Vector2(x,347)) < 0.2, "door from window")

	# Approach the central-facing edges, including the spaces between seats.
	for t in [[75,52],[97,52],[102,68],[138,68],[155,79],[166,98],
			[185,79],[198,98],[217,79],[230,98],[249,79],
			[270,63],[302,63],[334,63]]:
		for side in range(2):
			p.position = Vector2(150,t[0])
			await walk("west" if side==0 else "east",85)
			var expected: int = t[1]+5 if side==0 else 296-t[1]
			check(abs(p.position.x-expected)<0.2 and not p.walking,[side,t,p.walking,expected,p.velocity,p.get_position_delta()])

	for side in range(2):
		# Approach the projecting rung from above and walk past its edge.
		p.position = Vector2(60 if side==0 else 241,70)
		await walk("south",40)
		check(abs(p.position.y-98)<0.2,"ladder end")
		p.position = Vector2(88 if side==0 else 213,70)
		await walk("south",80)
		check(abs(p.position.y-157)<0.2,"pass ladder up to chair")
		# Try walking through the foot of the loft bed from the lockers.
		p.position = Vector2(73 if side==0 else 228,290)
		await walk("north",40)
		check(abs(p.position.y-259)<0.2,"loft foot")
	# Side walls are behind the furniture. Query the wall shapes separately.
	for x in [12,289]:
		var ray := PhysicsRayQueryParameters2D.create(Vector2(13 if x==12 else 288,270),Vector2(0 if x==12 else 301,270))
		var result = room.get_world_2d().direct_space_state.intersect_ray(ray)
		check(not result.is_empty() and abs(result.position.x-x)<0.2,"side wall")
	print(cases," checks, errors = ",errors)
	quit(errors)
