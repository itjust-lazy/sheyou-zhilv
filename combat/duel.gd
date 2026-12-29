extends "res://combat/hud.gd"

const Brain := preload("res://combat/brain.gd")
const Strike := preload("res://combat/strike.gd")
var rules := preload("res://combat/duel.tres")
var ui: Node2D
var brain: Brain
var entrance: Vector2
var participants: Array[Fighter] = []
var helpers: Array[Sprite2D] = []
var freeze := 0.0
var buffered: Strike
var buffer_left := 0.0
var held := false
var loser: Fighter
var old_layer: int
var old_mask: int
const SKILL_ACTION:=&"signature_skill"
var shake_left:=0.0
var shake_strength:=0.0

func bind(conversation):
	ui = conversation
	bind_skill()
	ui.challenged.connect(begin)

func bind_skill():
	if not InputMap.has_action(SKILL_ACTION):
		InputMap.add_action(SKILL_ACTION)
		var binding:=InputEventKey.new()
		binding.physical_keycode=OS.find_keycode_from_string(ui.player.vitals.common.key)
		InputMap.action_add_event(SKILL_ACTION,binding)

func begin(actor, betrayal:=false):
	if phase!=Phase.IDLE:
		return
	if not ui.player.vitals.available() or not actor.vitals.available() or ui.social.locked:
		return
	if betrayal!=ui.social.same(ui.player.CHARACTER_ID,actor.profile.character_id):
		return
	ui.busy = true
	ui.nearby = null
	resident = actor
	var player = ui.player
	bout=preload("res://social/bout.gd").new(ui.social)
	helpers.clear()
	bout.open(player.CHARACTER_ID,actor.profile.character_id,ui.residents,betrayal)
	for candidate in ui.residents:
		if candidate!=actor and bout.sides.has(candidate.profile.character_id):
			helpers.append(candidate)
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	player.sprite.hide()
	old_layer = player.collision_layer
	old_mask = player.collision_mask
	player.collision_layer = 2
	player.collision_mask = 3
	hero = Fighter.new(player,rules,false,player.vitals)
	hero.entrance=player.get_parent().seat_exit(player.CHARACTER_ID)
	hero.seat_offset=player.vitals.chair.global_position+Vector2(player.desk_x,1)-hero.entrance
	hero.brain=Brain.new(player.get_parent(),player.profile.foot_width)
	hero.sprite.texture = player.profile.combat_sheet
	hero.face(actor.anchor()-player.position)
	hero.display()
	actor.talk_to(player.position)
	brain = Brain.new(player.get_parent(),actor.profile.foot_width)
	entrance = player.get_parent().seat_exit(actor.profile.character_id)
	buffered = null
	held = Input.is_physical_key_pressed(KEY_L)
	freeze = 0
	spark_time = 0
	loser = null
	change_phase(Phase.TAUNT)

func change_phase(next: Phase):
	elapsed = 0.0
	phase = next
	queue_redraw()

func spawn_npc(actor: Sprite2D, controller: Brain) -> Fighter:
	var body := CharacterBody2D.new()
	body.set_meta("character_id", actor.profile.character_id)
	body.set_meta("seat_id", actor.profile.seat_id)
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	body.collision_layer = 2
	body.collision_mask = 3
	body.position = ui.player.get_parent().seat_exit(actor.profile.character_id)
	var feet := CollisionShape2D.new()
	feet.shape = RectangleShape2D.new()
	feet.shape.size = Vector2(actor.profile.foot_width,6)
	feet.position.y = -3
	body.add_child(feet)
	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([Vector2(-7,-4),Vector2(7,-4),Vector2(7,0),Vector2(-7,0)])
	shadow.color = Color("54283e66")
	body.add_child(shadow)
	hero.body.get_parent().add_child(body)
	var fighter := Fighter.new(body,rules,true,actor.vitals)
	fighter.brain = controller
	fighter.resident = actor
	fighter.entrance = body.position
	fighter.seat_offset = actor.global_position+Vector2(0,14)-body.position
	if actor.profile.combat_sheet:
		fighter.sprite.texture = actor.profile.combat_sheet
	fighter.sprite.position = Vector2(0,-12)+fighter.seat_offset
	actor.hide()
	bots.append(fighter)
	participants.append(fighter)
	return fighter

func stand():
	participants.append(hero)
	bot = spawn_npc(resident,brain)
	for helper in helpers:
		spawn_npc(helper,Brain.new(hero.body.get_parent(),helper.profile.foot_width))
	for npc in bots:
		var enemy := nearest_enemy(npc)
		if enemy:
			npc.face(enemy.body.position-npc.body.position)
		npc.display()
	change_phase(Phase.STAND)

func release_player():
	hero.vitals.set_combat(false)
	hero.vitals.combat_sprite = null
	hero.sprite.hide()
	hero.sprite.queue_free()
	var player = ui.player
	# The player can sit while the other participant is still walking home.
	for npc in bots:
		npc.body.add_collision_exception_with(player)
	hero.vitals.downed=false
	if player.vitals.resting:return
	player.collision_layer = old_layer
	player.collision_mask = old_mask
	player.sprite.show()
	player.facing = hero.facing
	player.set_physics_process(true)

func finish():
	ui.social.locked=false
	ui.report(bout)
	for npc in bots:
		var actor := npc.resident
		actor.sit()
		actor.show()
		npc.vitals.combat_sprite = null
		npc.vitals.set_combat(false)
		npc.vitals.downed=false
		if not npc.vitals.full() and not npc.vitals.resting:
			npc.vitals.start_rest(actor.get_parent(),actor)
		npc.body.queue_free()
	participants.clear()
	helpers.clear()
	bots.clear()
	ui.busy = false
	hero = null
	bot = null
	brain = null
	loser = null
	resident = null
	change_phase(Phase.IDLE)

func _unhandled_key_input(event: InputEvent):
	if phase!=Phase.FIGHT or not event is InputEventKey or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode else event.keycode
	if code==KEY_L:
		held = event.pressed
	if not event.pressed or not hero.vitals.can_act():
		return
	if event.is_action_pressed(SKILL_ACTION) and not held:
		if hero.tech.begin(hero):
			buffered=null
			hero.display()
		get_viewport().set_input_as_handled()
		return
	if code in [KEY_J,KEY_K] and not held and not hero.special():
		buffered = rules.punch if code==KEY_J else rules.kick
		buffer_left = rules.buffer_time
		get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and bout and bout.winner!=SocialBout.UNDECIDED:
		bout.settle(bout.winner)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		held = false
		buffered = null

func _physics_process(dt: float):
	if shake_left>0:
		shake_left=maxf(0,shake_left-dt)
		var wave:=Vector2(sin(shake_left*116),cos(shake_left*152))
		get_viewport().canvas_transform=Transform2D(0,(wave*shake_strength).round() if shake_left>0 else Vector2.ZERO)
	if phase==Phase.IDLE:
		return
	queue_redraw()
	if freeze>0:
		freeze -= dt
		return
	spark_time = maxf(0,spark_time-dt)
	elapsed += dt
	match phase:
		Phase.TAUNT:
			# Step clear of the chair before the resident stands.
			var side := 1 if entrance.x<150 else -1
			var gap: float = side*(hero.body.position.x-entrance.x)
			var step := Vector2(side,0) if gap<22 and elapsed>rules.line_duration else Vector2.ZERO
			hero.clock += dt
			hero.move_body(step,ui.player.SPEED,dt)
			hero.face(resident.anchor()-hero.body.position)
			hero.display()
			if elapsed>=rules.line_duration*2:
				stand()
			return
		Phase.STAND, Phase.SIT:
			var t := clampf(elapsed/rules.leave_seat_time,0,1)
			var leaving := phase==Phase.STAND
			for npc in bots:
				if npc.vitals.resting:continue
				npc.sprite.position = Vector2(0,-12)+npc.seat_offset*(1-t if leaving else t)
				npc.sprite.frame = npc.facing*24+(23 if (t<0.35 if leaving else t>0.65) else 2+int(t*4)%2)
			if t>=1:
				if leaving:
					held = Input.is_physical_key_pressed(KEY_L)
					change_phase(Phase.FIGHT)
				else:
					finish()
			return
		Phase.FIGHT:
			fight(dt)
		Phase.FALL, Phase.RISE:
			for fighter in participants:
				if fighter.vitals.resting:continue
				fighter.tick(dt)
				fighter.move_body(Vector2.ZERO,0,dt)
			if phase==Phase.FALL and elapsed>=rules.down_time:
				for fighter in participants:
					if fighter.state==Fighter.State.DOWN:
						fighter.enter(Fighter.State.RISE,rules.rise_time)
				change_phase(Phase.RISE)
			elif phase==Phase.RISE and elapsed>=rules.rise_time:
				for fighter in participants:
					fighter.enter(Fighter.State.FREE)
					fighter.body.collision_mask=1
					fighter.brain.routes.repath=0.0
				bout.settle(bout.winner)
				if not hero.vitals.downed or hero.vitals.resting:release_player()
				change_phase(Phase.RETURN)
		Phase.RETURN:
			var arrived:=true
			if hero.vitals.downed:
				hero.tick(dt)
				if hero.step_home(dt):
					seat_fighter(hero)
					release_player()
				else:
					hero.display()
					arrived=false
			for npc in bots:
				if npc.vitals.resting:continue
				npc.tick(dt)
				if not npc.step_home(dt):arrived=false
			if arrived:change_phase(Phase.SIT)
	if phase!=Phase.RETURN and phase!=Phase.SIT and not hero.vitals.resting:
		hero.display()
	for npc in bots:
		if not npc.vitals.resting:npc.display()

# A downed fighter keeps the same roster slot and side through every return.
func seat_fighter(f:Fighter):
	var v:=f.vitals
	f.body.velocity=Vector2.ZERO
	f.sprite.hide()
	v.combat_sprite=null
	v.set_combat(false)
	if f==hero:
		var player=ui.player
		player.collision_layer=old_layer
		player.collision_mask=old_mask
		player.set_physics_process(true)
		player.sit_down(v.chair)
	else:
		f.body.hide()
		f.resident.sit()
		f.resident.show()
		v.start_rest(v.chair,f.resident)

func rejoin(f:Fighter):
	var v:=f.vitals
	if f==hero:
		var player=ui.player
		player.stand_up()
		player.set_physics_process(false)
		player.sprite.hide()
		buffered=null
		held=Input.is_physical_key_pressed(KEY_L)
	else:
		v.stop_rest()
		f.resident.hide()
		f.body.show()
	v.downed=false
	v.combat_sprite=f.sprite
	v.set_combat(true)
	f.body.collision_layer=2
	f.body.collision_mask=3
	f.brain.routes.repath=0.0
	f.knock=Vector2.ZERO
	f.connected=false
	f.enter(Fighter.State.FREE)
	f.sprite.show()
	var enemy:=nearest_enemy(f)
	if enemy:f.face(enemy.body.position-f.body.position)

func recover(f:Fighter,dt:float):
	if f.vitals.resting:
		if f.health>=rules.rejoin_health and not f.vitals.exhausted():rejoin(f)
	elif f.state==Fighter.State.DOWN:
		f.move_body(Vector2.ZERO,0,dt)
		if f.remaining<=0:f.enter(Fighter.State.RISE,rules.rise_time)
	elif f.state==Fighter.State.FREE and f.step_home(dt):
		seat_fighter(f)

func nearest_enemy(source: Fighter) -> Fighter:
	var best: Fighter
	var distance := INF
	for other in participants:
		if not other.vitals.can_act() or not source.vitals.hostile(other.vitals):
			continue
		var gap := source.body.position.distance_squared_to(other.body.position)
		if gap<distance:
			distance = gap
			best = other
	return best

func resolve_bout():
	if phase!=Phase.FIGHT:return
	var winner:=SocialBout.DRAW
	for fighter in participants:
		if not fighter.vitals.can_act():continue
		var side:=fighter.vitals.battle_side
		if winner!=SocialBout.DRAW and winner!=side:return
		winner=side
	for fighter in participants:
		fighter.tech.stop_buff(fighter)
		if not fighter.vitals.downed:fighter.enter(Fighter.State.FREE)
	bout.winner=winner
	change_phase(Phase.FALL)

func steer(npc: Fighter, enemy: Fighter, dt: float) -> Vector2:
	var drive: Vector2 = npc.brain.decide(npc,enemy,dt)
	if drive.length_squared()<0.1 or not npc.ready_to_move():
		return drive
	# Walk around a teammate who stands between this NPC and its target.
	for partner in participants:
		if partner==npc or not partner.vitals.can_act() or not partner.vitals.friendly(npc.vitals):
			continue
		var gap := partner.body.position-npc.body.position
		if gap.length()<22 and drive.dot(gap)>0 and absf(drive.cross(gap))<13:
			var flank := drive.orthogonal().normalized()
			if not npc.brain.routes.clear(npc.body.position,npc.body.position+flank*16):
				flank = -flank
			return (drive*0.3+flank).normalized()
	return drive

func fight(dt: float):
	# Check elimination before allowing a seated fighter to rejoin.
	resolve_bout()
	if phase!=Phase.FIGHT:return
	for fighter in participants:
		fighter.tick(dt)
		if fighter.vitals.downed:recover(fighter,dt)
		if fighter.tech.landing:
			fighter.tech.landing=false
			shake_left=fighter.tech.cfg.shake_time
			shake_strength=fighter.tech.cfg.shake
	if hero.vitals.can_act():
		var enemy := nearest_enemy(hero)
		var axis := Input.get_vector("west","east","north","south")
		if hero.ready_to_move() and enemy:
			hero.face(enemy.body.position-hero.body.position)
			hero.enter(Fighter.State.GUARD if held else Fighter.State.FREE)
			if held:
				buffered = null
			if buffered and hero.attack(buffered):
				buffered = null
		if buffered:
			buffer_left -= dt
			if buffer_left<=0:
				buffered = null
		hero.move_body(axis,ui.player.SPEED,dt)
	for npc in bots:
		if not npc.vitals.can_act():continue
		var target := nearest_enemy(npc)
		var drive := Vector2.ZERO
		if npc.vitals.can_act() and target:
			drive = steer(npc,target,dt)
		npc.move_body(drive,rules.rival_speed,dt)
	# Snapshot valid targets first so both hits of a simultaneous knockout land.
	var hits:=[]
	for attacker in participants:
		if attacker.state not in [Fighter.State.ACTIVE,Fighter.State.SPECIAL]:
			continue
		var chosen: Fighter
		for target in participants:
			if not attacker.in_range(target):continue
			if attacker.sweeping() or (attacker.state==Fighter.State.SPECIAL and attacker.tech.kind in ["gold","dunk"]):
				hits.append([attacker,target])
			elif not chosen or attacker.body.position.distance_to(target.body.position)<attacker.body.position.distance_to(chosen.body.position):
				chosen=target
		if chosen:hits.append([attacker,chosen])
	for hit in hits:apply_hit(hit[0],hit[1])
	if not hits.is_empty():resolve_bout()

func impact(attacker:Fighter,target:Fighter):
	if phase!=Phase.FIGHT or not attacker.vitals.can_act():return
	apply_hit(attacker,target)
	resolve_bout()

func apply_hit(attacker:Fighter,target:Fighter):
	if not target.vitals.can_act() or not attacker.vitals.hostile(target.vitals):return
	if attacker.strike==attacker.tech.hit:
		var id:=target.vitals.character_id
		if attacker.tech.victims.has(id):return
		attacker.tech.victims[id]=true
	attacker.connected = true
	blocked = target.take_hit(attacker,true)
	if bout:bout.contact(attacker.vitals.character_id,target.vitals.character_id,blocked)
	freeze = maxf(freeze,attacker.strike.hitstop * (0.75 if blocked else 1.0))
	spark_time = 0.17
	spark = target.body.position.lerp(attacker.body.position,0.30)-Vector2(0,14)
	if blocked:
		attacker.knock = attacker.body.position.direction_to(target.body.position)*-48
	if target.vitals.exhausted():
		loser = target
		target.vitals.downed = true
		target.tech.stop_buff(target)
		target.brain.routes.repath=0.0
		target.body.collision_layer = 4
		target.body.collision_mask = 1
		# Pick a fall direction with room for both ends of the prone sprite.
		for offset in [0, 2, 3, 1]:
			var direction: int = target.facing ^ offset
			var axis: Vector2 = Fighter.DIR[direction]
			if not target.body.test_move(target.body.global_transform,-axis*14) and not target.body.test_move(target.body.global_transform,axis*10):
				target.facing = direction
				break
		target.enter(Fighter.State.DOWN,rules.down_time)
