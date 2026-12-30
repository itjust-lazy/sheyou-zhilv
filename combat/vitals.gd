extends Node
## One instance per character, owned by the room rather than a short-lived duel.
signal changed
const TRAITS:=preload("res://combat/traits.json")
const GLOW:=preload("res://combat/rage.gdshader")
var common:Dictionary=TRAITS.data.common
var style:Dictionary
var drawing_socks:=false
var dance_left:=0.0:
	set(value):
		var redraw:=ceili(value*10)!=ceili(dance_left*10)
		dance_left=value
		if redraw:changed.emit()
var rage:=0.0:
	set(value):
		var was_ready:=charged()
		rage=0.0 if dance_left>0 or drawing_socks else clampf(value,0,common.rage_limit)
		if not was_ready and charged() and in_combat and (not style.skill.is_empty() or character_id in [&"football_wu_qixuan",&"volleyball_goubage"]):
			preload("res://combat/sfx.gd").skill(self,"ready",false,0.74)
		if _occupant:
			if _occupant is Sprite2D:glow(_occupant)
			else:
				if _occupant.get("sprite") is Sprite2D:glow(_occupant.sprite)
				if _occupant.get("seated") is Sprite2D:glow(_occupant.seated)
		glow(combat_sprite)

func charged() -> bool:
	return rage>=common.rage_limit

func glow(view:Sprite2D):
	if not is_instance_valid(view):return
	if not charged():
		view.material=null
		return
	if view.material:return
	var mat:=ShaderMaterial.new()
	mat.shader=GLOW
	mat.set_shader_parameter("frames",Vector2(view.hframes,view.vframes))
	mat.set_shader_parameter("pulse_hz",common.pulse_hz)
	view.material=mat

func gain(amount:float):
	if can_act() and dance_left<=0 and not drawing_socks:rage+=amount

const FULL_RECOVERY_SECONDS := 30.0
enum Team { NEUTRAL, LEFT, RIGHT }
var seat_id: String
var initial_team: Team
var loyalty := 0
var role := "original"
var recruiter: StringName
var battle_side := 0:
	set(value):
		battle_side=value
		changed.emit()
var spectating:=false:
	set(value):
		spectating=value
		changed.emit()
var display_team: int:
	get:
		if spectating:return Team.NEUTRAL
		return battle_side if battle_side else current_team
var current_team: Team:
	set(value):
		current_team = value
		changed.emit()
var combat_sprite: Sprite2D
var downed := false
var auto_rest := false
var character_id: StringName
var chair: StaticBody2D
var max_health := 100.0
var max_stamina: float
var health := 100.0
var stamina: float
var resting := false
var in_combat := false
var _occupant: Node2D
var _last_usec := 0

func _init(id: StringName, home: StaticBody2D, limit: float, actor: Node2D):
	character_id = id
	_occupant = actor
	chair = home
	if home:
		seat_id = home.get_meta("seat_id")
		initial_team = home.get_meta("initial_team")
		current_team = initial_team
	style=TRAITS.data.standard.duplicate(true)
	style.merge(TRAITS.data.get(String(id),{}),true)
	max_health=style.health
	max_stamina=style.stamina if TRAITS.data.has(String(id)) else limit
	health=max_health
	stamina=max_stamina
	set_process(false)

func exhausted() -> bool:
	return health <= 0.0 or stamina <= 0.0

func available() -> bool:
	return not (resting or in_combat or downed or exhausted())

func friendly(other) -> bool:
	if battle_side or other.battle_side:return battle_side!=0 and battle_side==other.battle_side
	return current_team!=Team.NEUTRAL and current_team==other.current_team

func hostile(other) -> bool:
	if battle_side or other.battle_side:return battle_side!=0 and other.battle_side!=0 and battle_side!=other.battle_side
	return current_team!=Team.NEUTRAL and other.current_team!=Team.NEUTRAL and current_team!=other.current_team

func feet() -> Vector2:
	if is_instance_valid(combat_sprite):
		return combat_sprite.global_position+Vector2(0,12)
	if _occupant is Sprite2D:
		return _occupant.global_position+Vector2(0,14)
	return _occupant.global_position

func full() -> bool:
	return health >= max_health and stamina >= max_stamina

func _aligned(actor: Node2D) -> bool:
	if not is_instance_valid(actor) or not actor.is_visible_in_tree():
		return false
	if chair.get_meta("character_id", &"") != character_id:
		return false
	var center := chair.global_position + Vector2(9.5, -7)
	return absf(actor.global_position.x-center.x)<=3 and absf(actor.global_position.y-center.y)<=9

func start_rest(at: StaticBody2D, actor: Node2D) -> bool:
	if resting or in_combat or at != chair or actor != _occupant or not _aligned(actor):
		return false
	_last_usec = Time.get_ticks_usec()
	resting = true
	set_process(true)
	changed.emit()
	return true

func _process(_delta):
	if not resting:
		return
	if in_combat or not _aligned(_occupant):
		stop_rest()
		return
	_accrue()
	if full() and auto_rest and not downed:
		stop_rest()

func _accrue():
	var now := Time.get_ticks_usec()
	var fraction := (now-_last_usec) / (1000000.0 * FULL_RECOVERY_SECONDS)
	_last_usec = now
	if full() or fraction<=0:
		return
	health = minf(max_health,health+fraction*max_health)
	stamina = minf(max_stamina,stamina+fraction*max_stamina)
	changed.emit()

func stop_rest():
	if not resting:
		return
	# Include the last partial frame, never time spent walking or entering the chair.
	if not in_combat and _aligned(_occupant):
		_accrue()
	resting = false
	set_process(false)
	changed.emit()

func set_combat(active: bool):
	if active:
		stop_rest()
	in_combat = active
	changed.emit()

func can_guard() -> bool:
	return true

func can_act() -> bool:
	return in_combat and not resting and not downed and not exhausted()

func damage(hp_loss: float, stamina_loss: float) -> bool:
	if resting:
		return false
	health = maxf(0,health-maxf(0,hp_loss))
	stamina = maxf(0,stamina-maxf(0,stamina_loss))
	changed.emit()
	return true
