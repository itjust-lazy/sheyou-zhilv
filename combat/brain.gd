extends RefCounted

const Fighter := preload("res://combat/fighter.gd")
const Footwork := preload("res://combat/footwork.gd")
var routes: Footwork
var wait := 0.48
var retreat := 0.0
var guard := 0.0
var actions := 0
var rng := RandomNumberGenerator.new()

func _init(room: Node2D, foot_width := 10):
	routes = Footwork.new(room,foot_width)

func decide(bot: Fighter, hero: Fighter, dt: float) -> Vector2:
	var diff := hero.body.position-bot.body.position
	var distance := diff.length()
	var rules := bot.rules
	if not bot.ready_to_move():
		return Vector2.ZERO
	bot.face(diff)
	if bot.tech.wants(bot,hero) and bot.tech.begin(bot):
		guard=0
		retreat=0
		return Vector2.ZERO
	wait -= dt
	guard -= dt
	retreat -= dt
	if guard>0:
		bot.enter(Fighter.State.GUARD)
		return Vector2.ZERO
	bot.enter(Fighter.State.FREE)
	if retreat>0 and distance<43:
		return -diff.normalized()*0.82
	if distance<14 and wait>0:
		return -diff.normalized()*0.68
	var swing:bool=bot.tech.dancing() and bot.stamina>bot.tech.cost()
	var attack_reach:=bot.tech.hit.reach if swing else bot.reach(rules.kick)
	if distance>attack_reach-4 or not routes.clear(bot.body.position,hero.body.position):
		return routes.heading(bot.body.position, hero.body.position,dt)
	if wait<=0 and bot.cooldown<=0:
		actions += 1
		wait = rng.randf_range(rules.decision_min,rules.decision_max)
		if swing:wait/=bot.tech.cfg.tempo
		if actions%4==3 or (actions>1 and hero.state==Fighter.State.WINDUP and rng.randf()<0.45):
			guard = rng.randf_range(0.33,0.54)
			wait += guard
			bot.enter(Fighter.State.GUARD)
		else:
			var kick:bool = not swing and (distance>bot.reach(rules.punch)-3 or rng.randf()<0.35) and bot.stamina>bot.vitals.common.kick_cost*bot.style.kick_cost
			bot.attack(rules.kick if kick else rules.punch)
			if actions%2==0:
				retreat = rng.randf_range(0.18,0.31)
		return Vector2.ZERO
	if distance>19:
		return diff.normalized()*0.74
	return Vector2.ZERO
