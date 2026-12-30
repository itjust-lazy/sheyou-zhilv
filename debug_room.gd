extends "res://challenge.gd"

class Practice extends "res://challenge_duel.gd":
	func bind(roster):
		record_path=""
		super(roster)
		change_phase(Phase.FIGHT)

	func selection_action(menu) -> int:
		return menu.DEBUG_ACTION

	func steer(npc:Fighter,enemy:Fighter,dt:float) -> Vector2:
		if not npc.ready_to_move():return Vector2.ZERO
		var gap:=enemy.body.position-npc.body.position
		npc.face(gap)
		var ai:Brain=npc.brain
		ai.guard-=dt
		ai.wait-=dt
		if gap.length()<34 and ai.wait<=0 and npc.vitals.can_guard():
			ai.guard=ai.rng.randf_range(0.33,0.54)
			ai.wait=ai.guard+ai.rng.randf_range(1.2,2.1)
		npc.enter(Fighter.State.GUARD if ai.guard>0 else Fighter.State.FREE)
		if ai.guard>0:return Vector2.ZERO
		if gap.length()>23:return gap.normalized()
		if gap.length()<14:return -gap.normalized()*0.68
		return Vector2.ZERO

	func _draw():
		super()
		if paused or finished:return
		panel(5,5,115,21,INK,GOLD)
		text_at(11,20,"HP %d / 10000"%bots[0].health,PAPER)
		panel(181,5,115,21,INK,GOLD)
		text_at(190,20,"伤害 %d  Esc"%dealt,PAPER)

func make_duel() -> Duel:
	return Practice.new()

func seat_exit(_id:StringName) -> Vector2:
	return Vector2(150,137)

func make_vitals(id,maximum,actor) -> Vitals:
	var stats:=ChallengeVitals.new(id,null,maximum,actor)
	if actor!=player:
		stats.max_health=10000
		stats.health=stats.max_health
	return stats

func _ready():
	var floor_sprite:=Sprite2D.new()
	floor_sprite.texture=preload("res://art/room.png")
	floor_sprite.centered=false
	floor_sprite.z_index=-2
	add_child(floor_sprite)
	solid(Rect2i(0,0,WIDTH,55))
	solid(Rect2i(0,347,WIDTH,37))
	solid(Rect2i(0,0,12,384))
	solid(Rect2i(0,0,12,384),true)
	player.position=Vector2(150,264)
	add_child(player)
	conversation.player=player
	var layer:=CanvasLayer.new()
	add_child(layer)
	register_status(player.CHARACTER_ID,player.DISPLAY_NAME,player,duel.rules.hero_stamina,layer)
	var actor:=Resident.new()
	actor.setup(roommates[0])
	add_child(actor)
	register_status(actor.profile.character_id,"陪练",actor,duel.rules.rival_stamina,layer)
	conversation.residents.append(actor)
	setup_mode(layer)
