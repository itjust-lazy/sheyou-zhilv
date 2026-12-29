extends CharacterBody2D

var profile: Resource = preload("res://npc/lazy.tres")
var CHARACTER_ID: StringName:
	get: return profile.character_id
var DISPLAY_NAME: String:
	get: return profile.display_name
var SEAT_ID: String:
	get: return profile.seat_id
var right_desk: bool:
	get: return SEAT_ID.begins_with("R")
var desk_x: int:
	get: return 11 if right_desk else 8
const Vitals := preload("res://combat/vitals.gd")
var vitals: Vitals
var seated := Sprite2D.new()
var rest_clock := 0.0
var _layer: int
var _mask: int

const SPEED := 82.0
const KEYS := [[KEY_A,KEY_LEFT],[KEY_D,KEY_RIGHT],[KEY_W,KEY_UP],[KEY_S,KEY_DOWN]]
const ACTIONS := ["west","east","north","south"]
var sprite := Sprite2D.new()
var facing := 0
var elapsed := 0.0
var walking := false

func _ready():
	for i in range(4):
		if InputMap.has_action(ACTIONS[i]):
			continue
		InputMap.add_action(ACTIONS[i])
		for code in KEYS[i]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(ACTIONS[i],event)
	motion_mode = MOTION_MODE_FLOATING
	var hit := CollisionShape2D.new()
	hit.shape = RectangleShape2D.new()
	hit.shape.size = Vector2(profile.foot_width,6)
	hit.position.y = -3
	add_child(hit)
	sprite.texture = profile.walk_sheet
	sprite.hframes = 6
	sprite.vframes = 4
	sprite.position.y = -14
	add_child(sprite)
	var desk := AtlasTexture.new()
	desk.atlas = profile.appearance
	desk.region = Rect2(0,64 if right_desk else 96,60,32)
	seated.texture = desk
	seated.hframes = 3
	seated.position.y = -16
	seated.hide()
	add_child(seated)
	set_process(false)

func sit_down(chair: StaticBody2D) -> bool:
	if vitals.resting or vitals.in_combat or not is_physics_processing() or chair != vitals.chair:
		return false
	var center := chair.global_position + Vector2(desk_x,-6)
	if global_position.distance_to(center)>38:
		return false
	var previous := global_position
	global_position = chair.global_position + Vector2(desk_x,1)
	if not vitals.start_rest(chair,self):
		global_position = previous
		return false
	velocity = Vector2.ZERO
	_layer = collision_layer
	_mask = collision_mask
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	sprite.hide()
	rest_clock = 0
	seated.frame = 0
	seated.show()
	set_process(true)
	return true

func stand_up():
	if not seated.visible:
		return
	vitals.stop_rest()
	global_position = get_parent().seat_exit(CHARACTER_ID)
	collision_layer = _layer
	collision_mask = _mask
	seated.hide()
	sprite.show()
	facing = 3 if right_desk else 2
	walking = false
	elapsed = 0
	sprite.frame = facing*6
	set_process(false)
	set_physics_process(true)

func _process(delta):
	if not vitals.resting:
		stand_up()
		return
	rest_clock = fmod(rest_clock+delta,3.2)
	seated.frame = 2 if rest_clock>3.05 else int(fmod(rest_clock,1.6)>0.82)

func _draw():
	draw_rect(Rect2(-7,-4,14,4),Color("54283e66"))

func travel_speed() -> float:
	return SPEED*float(vitals.style.speed)

func _physics_process(delta):
	var axis := Input.get_vector("west","east","north","south")
	if axis.x != 0:
		facing = 2 if axis.x > 0 else 3
	elif axis.y != 0:
		facing = 0 if axis.y > 0 else 1
	velocity = axis*travel_speed()
	move_and_slide()
	var moving := get_position_delta().length() > 0.01
	if moving != walking:
		elapsed = 0
		walking = moving
	elapsed += delta
	sprite.frame = facing*6 + (2+int(elapsed*10)%4 if walking else int(elapsed*2)%2)
