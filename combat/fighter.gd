extends RefCounted

const Strike := preload("res://combat/strike.gd")
const Rules := preload("res://combat/rules.gd")
const Vitals := preload("res://combat/vitals.gd")
const DIR := [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]
enum State { FREE, GUARD, WINDUP, ACTIVE, RECOVERY, HIT, BLOCKED, DOWN, RISE, CAST, DASH, SPECIAL, ENDLAG }
var body: CharacterBody2D
var sprite := Sprite2D.new()
var state := State.FREE
var facing := 0
var remaining := 0.0
var duration := 0.0
var cooldown := 0.0
var clock := 0.0
var knock := Vector2.ZERO
var vitals: Vitals
var stamina: float:
	get: return vitals.stamina
var health: float:
	get: return vitals.health
var team: int:
	get: return vitals.display_team
var rival: bool
var resident: Sprite2D
var entrance: Vector2
var seat_offset: Vector2
var brain: RefCounted
var rules: Rules
var strike: Strike
var connected := false
var walking := false
var power := 1.0
var sock_stun_lock:=0.0
var style:Dictionary
const Technique:=preload("res://combat/technique.gd")
var tech:Technique
var fx:=preload("res://combat/skill_art.gd").new()

func _init(node: CharacterBody2D, config: Rules, is_rival: bool, data: Vitals):
	body = node
	rules = config
	rival = is_rival
	vitals = data
	vitals.combat_sprite = sprite
	power = rules.rival_power if rival else 1.0
	sprite.texture = rules.rival_sheet if rival else rules.hero_sheet
	sprite.hframes = 24
	sprite.vframes = 4
	sprite.position.y = -12
	body.add_child(sprite)
	style=data.style
	tech=Technique.new(self)
	vitals.glow(sprite)
	sprite.add_child(fx)
	fx.position=Vector2(0,12)

func reach(move:Strike) -> float:
	if move==rules.punch:return move.reach*style.punch_reach
	if move==rules.kick:return move.reach*style.kick_reach
	return move.reach

func base_damage(move:Strike,ordinary:=true) -> float:
	var scale:float=style.get("basic_power",1.0) if ordinary else 1.0
	if move==rules.punch:return move.damage*style.punch_power*scale*(tech.cfg.punch_power if tech and tech.kind=="train" and tech.buff>0 else 1.0)
	if move==rules.kick:return move.damage*style.kick_power*scale
	return tech.strike_damage

func push() -> float:
	if strike!=rules.punch:return strike.push
	return strike.push*style.punch_push*(tech.cfg.punch_push if tech.kind=="train" and tech.buff>0 else 1.0)

func sweeping() -> bool:
	return tech.dancing() and strike==tech.hit

func tempo() -> float:
	return style.tempo*(tech.cfg.tempo if sweeping() else 1.0)

func special() -> bool:
	return state in [State.CAST,State.DASH,State.SPECIAL,State.ENDLAG]

func face(direction: Vector2):
	if absf(direction.x) > absf(direction.y):
		facing = 2 if direction.x>0 else 3
	elif direction.y != 0:
		facing = 0 if direction.y>0 else 1

const Sfx=preload("res://combat/sfx.gd")

func enter(next: State, seconds := 0.0):
	if next in [State.HIT,State.DOWN] or (special() and next==State.FREE):
		Sfx.stop_skill(sprite)
	if next==State.ACTIVE and state==State.WINDUP:
		if sweeping():Sfx.skill(sprite,"slice0" if tech.hand>0 else "slice1",true)
		if strike==rules.punch:Sfx.emit_sound(body,"punch_air")
		elif strike==rules.kick:Sfx.emit_sound(body,"kick_air")
	elif next==State.DOWN and state!=State.DOWN:
		Sfx.emit_sound(body,"fall")
	state = State.FREE if next==State.GUARD and not vitals.can_guard() else next
	if tech.kind=="socks":vitals.drawing_socks=next==State.CAST
	duration = seconds
	remaining = seconds

func ready_to_move() -> bool:
	return state == State.FREE or state == State.GUARD

func attack(move: Strike) -> bool:
	if not vitals.can_act() or state != State.FREE or cooldown > 0:
		return false
	if move==rules.punch and tech.dancing():
		var price:=tech.cost()
		if stamina<=price:return false
		vitals.damage(0,price)
		tech.hand=1 if tech.hand<=0 else -1
		tech.victims.clear()
		tech.heading=DIR[facing]
		move=tech.hit
	elif move==rules.kick:
		var fee:float=vitals.common.kick_cost*style.kick_cost
		if stamina<=fee:return false
		vitals.damage(0,fee)
	strike = move
	connected = false
	enter(State.WINDUP,(move.windup + (rules.rival_windup_bonus if rival else 0.0))/tempo())
	return true

func tick(dt: float):
	clock += dt
	tech.tick_buff(self,dt)
	sock_stun_lock=maxf(0,sock_stun_lock-dt)
	tech.flash=maxf(0,tech.flash-dt)
	cooldown = maxf(0, cooldown-dt)
	if remaining<=0:
		return
	tech.audio_progress(self,dt)
	remaining -= dt
	if remaining>0 and not (state==State.CAST and tech.kind=="socks" and remaining<0.000001):
		return
	if special():
		tech.advance(self)
		return
	match state:
		State.WINDUP: enter(State.ACTIVE, strike.active/tempo())
		State.ACTIVE: enter(State.RECOVERY,strike.recovery*(style.kick_recovery if strike==rules.kick else 1.0)/tempo())
		State.RECOVERY:
			cooldown = strike.cooldown/tempo()
			enter(State.FREE)
		State.HIT, State.BLOCKED, State.RISE: enter(State.FREE)

func move_body(axis: Vector2, speed: float, dt: float):
	if vitals.resting:
		return
	var motion := Vector2.ZERO
	if ready_to_move():
		motion = axis * speed * (0.36 if state == State.GUARD else 1.0) * (float(style.speed) if vitals.can_act() else 1.0)
		if tech.dancing():motion*=float(tech.cfg.speed)
	elif special():motion=tech.velocity(self,dt)
	elif state == State.ACTIVE and not connected:
		motion = DIR[facing] * strike.step_speed
	body.velocity = motion + knock
	body.move_and_slide()
	walking = motion.length_squared()>1 and body.get_position_delta().length_squared()>0.001
	knock = knock.move_toward(Vector2.ZERO,dt*740)

func step_home(dt:float) -> bool:
	var distance:=body.position.distance_to(entrance)
	if distance<1.5:
		face(seat_offset)
		walking=false
		return true
	var route:Vector2=brain.routes.heading(body.position,entrance,dt)
	face(route)
	move_body(route,minf(88,distance/dt),dt)
	return false

func covers(diff:Vector2) -> bool:
	if diff.length()>reach(strike):return false
	if strike==tech.hit:
		if tech.kind=="dunk":return true
		return tech.heading.dot(diff.normalized())>=cos(deg_to_rad(tech.cfg.angle))
	var forward:Vector2=DIR[facing]
	return diff.dot(forward)>0 and absf(diff.cross(forward))<=strike.half_width

func clear_path(other) -> bool:
	var feet:=body.global_position-Vector2(0,3)
	var end:Vector2=other.body.global_position-Vector2(0,3)
	var ray:=PhysicsRayQueryParameters2D.create(feet,end,1)
	return body.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func in_range(other) -> bool:
	if not vitals.can_act() or not other.vitals.can_act() or not vitals.hostile(other.vitals):return false
	var id=other.vitals.character_id
	if state==State.SPECIAL or (state==State.ACTIVE and sweeping()):
		if tech.victims.has(id):return false
		if tech.kind=="smash" and connected:return false
	elif state!=State.ACTIVE or connected:return false
	return covers(other.body.position-body.position) and clear_path(other)

func take_hit(source, simultaneous:=false) -> bool:
	if not vitals.can_act() or (not simultaneous and not source.vitals.can_act()) or not vitals.hostile(source.vitals):
		return false
	var incoming: Vector2 = source.body.position-body.position
	var guarded := state in [State.GUARD, State.BLOCKED] and incoming.dot(DIR[facing])>0
	knock = -incoming.normalized() * source.push()*(tech.cfg.received_push if tech.kind=="train" and tech.buff>0 else 1.0)
	if guarded:
		Sfx.emit_sound(body,"block")
		vitals.gain(vitals.common.rage_on_block)
		vitals.damage(0,vitals.common.guard_cost*style.block_cost)
		knock *= rules.guard_push_ratio
		enter(State.BLOCKED, rules.guard_stun)
	else:
		if source.strike==source.tech.hit:
			match source.tech.kind:
				"gold":Sfx.skill(source.sprite,"goal")
				"smash":Sfx.skill(source.sprite,"shuttle")
				"socks":Sfx.skill(source.sprite,"slap")
		elif source.strike==source.rules.punch:
			if source.tech.kind=="train" and source.tech.buff>0:Sfx.skill(source.sprite,"power")
			else:Sfx.emit_sound(body,"punch")
		elif source.strike==source.rules.kick:Sfx.emit_sound(body,"kick")
		var loss:=roundi(source.base_damage(source.strike)*source.power)
		vitals.gain(vitals.common.rage_on_hurt)
		source.vitals.gain(vitals.common.rage_on_hit)
		vitals.damage(loss,loss*style.hurt_stamina)
		if source.sweeping():
			if sock_stun_lock<=0:
				sock_stun_lock=source.tech.cfg.stun_interval
				enter(State.HIT,source.strike.stun)
		else:
			enter(State.HIT,source.strike.stun)
	return guarded

func pose() -> int:
	var t := 1.0-remaining/duration if duration>0 else 0.0
	if special():return tech.pose(self,t)
	if sweeping():
		match state:
			State.WINDUP:return 4 if t<0.5 else 5
			State.ACTIVE:return 14 if tech.hand==1 else 15
			State.RECOVERY:return 8 if t<0.5 else 1
	var base := 9 if strike == rules.kick else 4
	match state:
		State.WINDUP: return base + int(t>0.48)
		State.ACTIVE: return base+2+int(t>0.65)
		State.RECOVERY: return base+4 if t<0.68 else 0
		State.GUARD: return 14+int(fmod(clock,0.65)>0.34)
		State.BLOCKED: return 16
		State.HIT: return 17+int(t>0.42)
		State.DOWN: return 19 if t<0.09 else (20 if t<0.19 else 21)
		State.RISE: return 22+int(t>0.54)
	return 2+int(fmod(clock,0.24)>0.12) if walking else int(fmod(clock,0.78)>0.39)

func display():
	sprite.frame = facing*24 + pose()
	fx.animate(self)
	sprite.modulate = Color.WHITE
	if tech.flash>0.15:sprite.modulate=Color(2,1.75,1.45)
	elif state==State.HIT and remaining>duration*0.6:
		sprite.modulate = Color(1.8,1.35,1.25)
	elif state==State.BLOCKED:
		sprite.modulate = Color(1.1,1.8,2.0)
	elif rival and state==State.WINDUP and remaining<0.11:
		sprite.modulate = Color(1.4,1.18,0.85)
