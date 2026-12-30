extends RefCounted
# Per-fighter state. Attacks still go through the common geometry and hit resolver.
const Sfx:=preload("res://combat/sfx.gd")
const Strike:=preload("res://combat/strike.gd")
var cfg:Dictionary
var kind:String
var hit:=Strike.new()
var victims:={}
var buff:=0.0
var hand:=0
var heading:=Vector2.ZERO
var distance:=0.0
var landing:=false
var flash:=0.0
var strike_damage:=0.0

func _init(f):
	cfg=f.style.skill
	kind=cfg.get("kind","")
	if kind=="socks":
		# Keep the shared punch resource immutable, including the BOSS reach bonus.
		var punch:Strike=f.rules.punch
		hit=punch.duplicate()
		strike_damage=f.base_damage(punch,false)*cfg.damage
		hit.damage=roundi(strike_damage)
		hit.reach=f.reach(punch)*cfg.reach_scale
		hit.stun=cfg.stun
		return
	if not cfg.has("active"):return
	var base:Strike=f.rules.kick
	strike_damage=f.base_damage(base,false)*cfg.damage
	hit.damage=roundi(strike_damage)
	hit.push=cfg.push if cfg.has("push") else base.push*cfg.push_scale
	hit.reach=cfg.reach if cfg.has("reach") else f.reach(base)*cfg.reach_scale
	hit.active=cfg.active
	hit.stun=cfg.stun
	hit.hitstop=cfg.hitstop
	hit.recovery=cfg.recovery
	hit.step_speed=0

func ready(f) -> bool:
	return not kind.is_empty() and f.vitals.can_act() and f.vitals.charged() and buff<=0 and f.state==f.State.FREE and f.cooldown<=0

func wants(f,target) -> bool:
	if not ready(f) or not target.vitals.can_act() or not f.vitals.hostile(target.vitals):return false
	var gap:Vector2=target.body.position-f.body.position
	var length:=gap.length()
	if not f.clear_path(target):return false
	match kind:
		"snack":
			return (f.health<=f.vitals.max_health*cfg.ai_need or f.stamina<=f.vitals.max_stamina*cfg.ai_need) and (length>=cfg.ai_min or target.state==f.State.ENDLAG)
		"train":
			return length>=cfg.ai_min or (target.state in [f.State.RECOVERY,f.State.ENDLAG,f.State.HIT] and target.remaining>=cfg.ai_safe_gap)
		"socks":return length>=cfg.ai_min and length<=cfg.ai_max and f.stamina>cost()
		"gold":return length>=cfg.ai_min and length<=hit.reach and gap.normalized().dot(f.DIR[f.facing])>=cos(deg_to_rad(cfg.angle))
		_:return length>=cfg.ai_min and length<=cfg.ai_max

func begin(f) -> bool:
	if not ready(f):return false
	f.vitals.rage=0
	victims.clear()
	hand=0
	f.connected=false
	f.strike=hit
	f.knock=Vector2.ZERO
	heading=f.DIR[f.facing]
	f.enter(f.State.CAST,cfg.windup)
	match kind:
		"gold":Sfx.skill(f.sprite,"charge",true)
		"train":Sfx.skill(f.sprite,"packet",true)
		"snack":Sfx.skill(f.sprite,"lid",true)
		"dunk":Sfx.skill(f.sprite,"bounce",true)
	return true

# Use the same normalized animation time as skill_art; no delayed callbacks.
func audio_progress(f,dt:float):
	if f.state not in [f.State.CAST,f.State.DASH] or f.duration<=0:return
	var a:float=1.0-f.remaining/f.duration
	var b:float=1.0-(f.remaining-dt)/f.duration
	if f.state==f.State.DASH:
		if kind=="dunk" and a<0.32 and b>=0.32:Sfx.skill(f.sprite,"leap",true)
		return
	match kind:
		"train":
			if a<0.34 and b>=0.34:Sfx.skill(f.sprite,"crunch",true)
			if a<0.48 and b>=0.48:Sfx.skill(f.sprite,"flex",true)
		"snack":
			for i in 3:
				var bite:=(i+0.5)/3.0
				if a<bite and b>=bite:Sfx.skill(f.sprite,"bite"+str(i),true)
		"socks":
			for i in 2:
				var draw:=0.075+0.16*i
				if a<draw and b>=draw:Sfx.skill(f.sprite,"draw"+str(i),true)
		"dunk":
			if a<0.5 and b>=0.5:Sfx.skill(f.sprite,"bounce",true)

func dancing() -> bool:
	return kind=="socks" and buff>0

func cost() -> float:
	return cfg.base_cost*cfg.cost_scale

func tick_buff(f,dt:float):
	if buff<=0:return
	buff=maxf(0,buff-dt)
	if kind=="socks":
		if buff<=0.000001:
			Sfx.skill(f.sprite,"sheathe")
			stop_buff(f)
		else:f.vitals.dance_left=buff

func stop_buff(f):
	Sfx.stop_skill(f.sprite)
	buff=0.0
	if kind!="socks":return
	f.vitals.dance_left=0
	hand=0
	victims.clear()
	if f.strike==hit:
		f.strike=f.rules.punch
		if f.state in [f.State.ACTIVE,f.State.WINDUP]:
			f.enter(f.State.RECOVERY,f.rules.punch.recovery/f.style.tempo)

func velocity(f,dt:float) -> Vector2:
	var rate:=minf(1.0,maxf(0,f.remaining)/dt)
	if f.state==f.State.DASH:return heading*distance/float(cfg.dash)*rate
	return Vector2.ZERO

func advance(f):
	match f.state:
		f.State.CAST:
			match kind:
				"snack":
					var v=f.vitals
					v.health=minf(v.max_health,v.health+cfg.heal)
					v.stamina=minf(v.max_stamina,v.stamina+cfg.restore)
					v.changed.emit()
					Sfx.skill(f.sprite,"heal")
					flash=0.32
					f.enter(f.State.FREE)
				"socks":
					buff=cfg.duration
					f.vitals.dance_left=buff
					f.strike=null
					f.enter(f.State.FREE)
				"train":
					buff=cfg.duration
					flash=0.25
					f.enter(f.State.FREE)
				"smash","dunk":
					distance=cfg.distance if kind=="smash" else f.rules.kick.reach*cfg.distance_scale
					f.enter(f.State.DASH,cfg.dash)
					Sfx.skill(f.sprite,"rush" if kind=="smash" else "bounce",true)
				"gold":
					Sfx.stop_skill(f.sprite)
					Sfx.skill(f.sprite,"boot",true)
					f.enter(f.State.SPECIAL,cfg.active)
		f.State.DASH:
			landing=kind=="dunk"
			Sfx.stop_skill(f.sprite)
			Sfx.skill(f.sprite,"dunk" if landing else "racket")
			f.enter(f.State.SPECIAL,cfg.active)
		f.State.SPECIAL:f.enter(f.State.ENDLAG,cfg.recovery)
		f.State.ENDLAG:f.enter(f.State.FREE)

func pose(f,t:float) -> int:
	match f.state:
		f.State.DASH:
			if kind=="dunk":return 2+int(t*6)%2 if t<0.50 else 5
			return 5
		f.State.CAST:
			match kind:
				"socks":return 1 if t<0.4 else 14
				"gold":return 9+int(t>0.5)
				"smash":return 4+int(t>0.38)
				"dunk":return 2+int(t*6)%2
				_:return 14+int(t*6)%2
		f.State.SPECIAL:return (11 if kind=="gold" else 6)+int(t>0.7)
		f.State.ENDLAG:
			if kind=="gold":return 12 if t<0.24 else (13 if t<0.65 else 1)
			if kind=="dunk":return 16 if t<0.5 else 1
			return 8 if t<0.55 else 1
	return 0
