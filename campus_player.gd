extends "res://player.gd"

const C=preload("res://campus_rules.gd")
var running:=false

func travel_speed() -> float:
	running=Input.is_key_pressed(KEY_SHIFT) and get_parent().can_run() and not vitals.exhausted()
	return super()*(C.RUN if running else 1.0)

func _physics_process(dt):
	super(dt)
	running=running and walking
	C.stride(sprite,facing,elapsed,running)
