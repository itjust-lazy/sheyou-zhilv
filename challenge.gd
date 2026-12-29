extends "res://room.gd"

class ChallengeVitals extends "res://combat/vitals.gd":
	func exhausted() -> bool:
		return health<=0

	func can_guard() -> bool:
		return stamina>=common.guard_cost*style.block_cost

	func start_rest(_at:StaticBody2D,_actor:Node2D) -> bool:
		return false

class Roster extends Node2D:
	var player
	var residents:=[]

var difficulty:=1

func _init():
	y_sort_enabled=true

func make_duel() -> Duel:
	return preload("res://challenge_duel.gd").new()

func make_conversation():
	return Roster.new()

func make_vitals(id,maximum,actor) -> Vitals:
	var data:=ChallengeVitals.new(id,seat_for(id),maximum,actor)
	if actor!=player:
		data.max_health*=preload("res://challenge_records.gd").SCALE[difficulty]
		data.health=data.max_health
	return data

func setup_mode(overlay:CanvasLayer):
	overlay.add_child(conversation)
	overlay.add_child(duel)
	duel.bind(conversation)
	for view in bars:
		view.stats.auto_rest=false
		view.stats.changed.connect(func():view.visible=not view.stats.downed)

func _process(_delta):
	StatusBar.arrange(bars.filter(func(view):return view.visible))
