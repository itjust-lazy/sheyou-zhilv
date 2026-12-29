extends Resource

const Strike := preload("res://combat/strike.gd")
@export_group("招式")
@export var punch: Strike
@export var kick: Strike
@export var buffer_time := 0.115
@export var guard_push_ratio := 0.32
@export var guard_stun := 0.105
@export_group("主角")
@export var hero_stamina := 100
@export var hero_sheet: Texture2D
@export_group("舍友")
@export var rejoin_health := 50.0
@export var rival_stamina := 100
@export var rival_sheet: Texture2D
@export var rival_speed := 63.0
@export var rival_windup_bonus := 0.135
@export var rival_power := 0.78
@export var decision_min := 0.32
@export var decision_max := 0.68
@export_group("阶段")
@export var line_duration := 1.18
@export var leave_seat_time := 0.33
@export var down_time := 1.18
@export var rise_time := 0.45
