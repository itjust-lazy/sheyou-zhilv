extends Sprite2D

var profile: Resource
const Vitals := preload("res://combat/vitals.gd")
var vitals: Vitals
var talking := false
var facing := 0
var clock := 0.0

func setup(data: Resource):
	profile = data
	texture = profile.appearance
	hframes = 3
	vframes = 4
	position = Vector2(8 if profile.seat_id.begins_with("L") else 11, -15)
	sit()

func sit():
	talking = false
	facing = 3 if profile.seat_id.begins_with("L") else 2
	clock = 0
	frame = facing * 3

func talk_to(target: Vector2):
	talking = true
	var delta_pos := target - anchor()
	if absf(delta_pos.x) >= absf(delta_pos.y):
		facing = 2 if delta_pos.x > 0 else 3
	else:
		facing = 0 if delta_pos.y > 0 else 1
	frame = facing * 3

func anchor() -> Vector2:
	return global_position + Vector2(0, 9)

func _process(delta):
	clock = fmod(clock + delta, 3.2)
	var pose := 2 if clock > 3.06 else int(fmod(clock, 1.6) > 0.85)
	frame = facing * 3 + pose
