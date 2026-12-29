extends Node2D

const WIDTH := 301 # 98 px on either side + 105 px of clear aisle
const BUNKS := [preload("res://art/bunk_l.png"), preload("res://art/bunk_r.png")]
const LOFTS := [preload("res://art/loft_l.png"), preload("res://art/loft_r.png")]
const LOCKERS := [preload("res://art/lock_l.png"), preload("res://art/lock_r.png")]
const CHAIR := preload("res://art/chair.png")
const Resident := preload("res://npc/resident.gd")
const Conversation := preload("res://npc/conversation.gd")
const Vitals := preload("res://combat/vitals.gd")
const StatusBar := preload("res://combat/status_bar.gd")
var vitals := {}
var social := preload("res://social/relations.gd").new()
var save_path := ""
@export var roommates: Array[Resource] = [
	preload("res://npc/huoshan.tres"),
	preload("res://npc/su.tres"),
	preload("res://npc/waic.tres"),
	preload("res://npc/pc.tres"),
	preload("res://npc/boss.tres"),
]
var bars: Array[StatusBar] = []
var chairs := {}
var assigned_seats := {}

func reserve_seat(character_id: StringName, seat_id: String) -> bool:
	if character_id == &"" or assigned_seats.has(character_id) or not chairs.has(seat_id):
		return false
	var chair: StaticBody2D = chairs[seat_id]
	if chair.has_meta("character_id"):
		return false
	chair.set_meta("character_id", character_id)
	assigned_seats[character_id] = seat_id
	return true

func seat_for(character_id: StringName) -> StaticBody2D:
	return chairs.get(assigned_seats.get(character_id))

func seat_exit(character_id: StringName) -> Vector2:
	var chair := seat_for(character_id)
	var right: bool = assigned_seats[character_id].begins_with("R")
	var clearance := 1.0 + float(chair.get_meta("foot_width",10))*0.5
	return chair.global_position + Vector2(-clearance if right else 19+clearance, -4)

var conversation = make_conversation()
const Duel := preload("res://combat/duel.gd")
var duel := make_duel()

func make_duel() -> Duel:
	return Duel.new()

var player = make_player()

func make_player():
	return preload("res://player.gd").new()

func make_conversation():
	return Conversation.new()

# Swap roles before entering the tree. Identities and home chairs stay together.
func choose_player(id: StringName) -> bool:
	if is_inside_tree():
		return false
	if player.CHARACTER_ID == id:
		return true
	for i in roommates.size():
		if roommates[i].character_id == id and roommates[i].walk_sheet:
			roommates = roommates.duplicate()
			var chosen := roommates[i]
			roommates[i] = player.profile
			player.profile = chosen
			return true
	return false

func make_vitals(id,maximum,actor) -> Vitals:
	return Vitals.new(id,seat_for(id),maximum,actor)

func register_status(id: StringName, title: String, actor: Node2D, maximum: float, overlay: CanvasLayer):
	var data := make_vitals(id,maximum,actor)
	data.name = "Vitals_" + String(id)
	vitals[id] = data
	add_child(data)
	actor.vitals = data
	var view := StatusBar.new()
	view.name = "Status_" + String(id)
	view.bind(data,title)
	bars.append(view)
	overlay.add_child(view)

func _ready():
	var floor_sprite := Sprite2D.new()
	floor_sprite.texture = preload("res://art/room.png")
	floor_sprite.centered = false
	floor_sprite.z_index = -2
	add_child(floor_sprite)
	solid(Rect2i(0, 0, WIDTH, 55))
	solid(Rect2i(0, 347, WIDTH, 37))
	solid(Rect2i(0, 0, 12, 384))
	solid(Rect2i(0, 0, 12, 384), true)
	# Coordinates describe left-hand footprints. Reflect the other row across the room.
	for side in range(2):
		var right := side == 1
		solid(Rect2i(12, 55, 40, 90), right, BUNKS[side])
		# Only the part outside the bed frame needs an extra collider.
		solid(Rect2i(52, 98, 16, 47), right)
		solid(Rect2i(14, 145, 65, 108), right, LOFTS[side])
		for slot in range(3):
			var seat_id := ("R" if right else "L") + str(slot+1)
			var chair := solid(Rect2i(79,157+32*slot,19,16), right, CHAIR)
			chair.name = "Seat_" + seat_id
			chair.set_meta("seat_id",seat_id)
			chair.set_meta("initial_team",Vitals.Team.RIGHT if right else Vitals.Team.LEFT)
			chairs[seat_id] = chair
		solid(Rect2i(14, 254, 49, 91), right, LOCKERS[side])
	player.position = Vector2(floorf(WIDTH * 0.5), 308)
	add_child(player)
	# Each resident rides on the existing chair; no extra physics body in the aisle.
	conversation.player = player
	if not reserve_seat(player.CHARACTER_ID,player.SEAT_ID):
		push_error("玩家座位配置无效")
	seat_for(player.CHARACTER_ID).set_meta("foot_width",player.profile.foot_width)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	register_status(player.CHARACTER_ID,player.DISPLAY_NAME,player,duel.rules.hero_stamina,overlay)
	for data in roommates:
		if not data or not data.get("appearance") or not reserve_seat(data.character_id,data.seat_id):
			push_warning("舍友配置无效或座位重复")
			continue
		var resident := Resident.new()
		resident.setup(data)
		seat_for(data.character_id).set_meta("foot_width",data.foot_width)
		seat_for(data.character_id).add_child(resident)
		register_status(data.character_id,data.display_name,resident,duel.rules.rival_stamina,overlay)
		resident.vitals.auto_rest = true
		conversation.residents.append(resident)
	setup_mode(overlay)

func setup_mode(overlay: CanvasLayer):
	social.bind(vitals,save_path)
	conversation.social=social
	overlay.add_child(conversation)
	overlay.add_child(duel)
	duel.bind(conversation)

func _process(_delta):
	StatusBar.arrange(bars)

func solid(rect: Rect2i, right := false, art: Texture2D = null) -> StaticBody2D:
	if right:
		rect.position.x = WIDTH - rect.end.x
	var body := StaticBody2D.new()
	body.position = Vector2(rect.position.x, rect.end.y)
	var hit := CollisionShape2D.new()
	hit.shape = RectangleShape2D.new()
	hit.shape.size = rect.size
	hit.position = Vector2(rect.size.x, -rect.size.y) * 0.5
	body.add_child(hit)
	if art:
		# Align the lower edge to the floor contact for Y sorting.
		var sprite := Sprite2D.new()
		sprite.texture = art
		sprite.centered = false
		sprite.flip_h = right
		sprite.position = Vector2(rect.size.x - art.get_width() if right else 0, -art.get_height())
		body.add_child(sprite)
		var shade := ColorRect.new()
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.position = Vector2(-3 if right else 0, 3 - rect.size.y)
		shade.size = Vector2(rect.size.x + 3, rect.size.y)
		shade.color = Color("66314450")
		shade.z_index = -1
		body.add_child(shade)
	add_child(body)
	return body
