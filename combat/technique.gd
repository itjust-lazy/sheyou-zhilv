extends RefCounted
# Per-fighter state. Attacks still go through the common geometry and hit resolver.
const Strike:=preload("res://combat/strike.gd")
var cfg:Dictionary
var kind:String
var hit:=Strike.new()
var victims:={}
var buff:=0.0
var counter_id:StringName
var evade_from:Vector2
var heading:=Vector2.ZERO
var distance:=0.0
var landing:=false
var flash:=0.0
var strike_damage:=0.0

func _init(f):
	cfg=f.style.skill
	kind=cfg.get("kind","")
	if not cfg.has("active"):return
	var base:Strike=f.rules.punch if kind=="counter" else f.rules.kick
	strike_damage=f.base_damage(base)*cfg.damage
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
		"counter":
			if target.state not in [f.State.WINDUP,f.State.CAST,f.State.ACTIVE,f.State.SPECIAL]:return false
			if target.state in [f.State.WINDUP,f.State.CAST] and target.remaining>cfg.ai_lead:return false
			if target.state==f.State.CAST and target.tech.kind!="gold":return false
			return target.strike!=null and not target.connected and target.covers(-gap)
		"gold":return length>=cfg.ai_min and length<=hit.reach and gap.normalized().dot(f.DIR[f.facing])>=cos(deg_to_rad(cfg.angle))
		_:return length>=cfg.ai_min and length<=cfg.ai_max

func begin(f) -> bool:
	if not ready(f):return false
	f.vitals.rage=0
	victims.clear()
	counter_id=&""
	f.connected=false
	f.strike=hit
	f.knock=Vector2.ZERO
	heading=f.DIR[f.facing]
	if kind=="counter":
		evade_from=f.body.position
		f.enter(f.State.EVADE,cfg.evade)
	else:f.enter(f.State.CAST,cfg.windup)
	return true

func dodge(f,attacker):
	counter_id=attacker.vitals.character_id
	var delta:Vector2=attacker.body.position-f.body.position
	f.face(delta)
	heading=delta.normalized()
	distance=minf(cfg.distance,maxf(0,delta.length()-14))
	f.enter(f.State.DASH,cfg.dash)

func velocity(f,dt:float) -> Vector2:
	var rate:=minf(1.0,maxf(0,f.remaining)/dt)
	if f.state==f.State.EVADE:return -heading*float(cfg.retreat)/float(cfg.evade)*rate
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
					flash=0.32
					f.enter(f.State.FREE)
				"train":
					buff=cfg.duration
					flash=0.25
					f.enter(f.State.FREE)
				"smash","dunk":
					distance=cfg.distance if kind=="smash" else f.rules.kick.reach*cfg.distance_scale
					f.enter(f.State.DASH,cfg.dash)
				"gold":f.enter(f.State.SPECIAL,cfg.active)
		f.State.EVADE:f.enter(f.State.ENDLAG,cfg.miss_recovery)
		f.State.DASH:
			landing=kind=="dunk"
			f.enter(f.State.SPECIAL,cfg.active)
		f.State.SPECIAL:f.enter(f.State.ENDLAG,cfg.recovery)
		f.State.ENDLAG:f.enter(f.State.FREE)

func pose(f,t:float) -> int:
	match f.state:
		f.State.EVADE:return 15 if t<0.45 else 3
		f.State.DASH:
			if kind=="dunk":return 2+int(t*6)%2 if t<0.50 else 5
			return 5 if kind=="smash" else 4
		f.State.CAST:
			match kind:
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
