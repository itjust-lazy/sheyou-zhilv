extends "res://npc/conversation.gd"

func _draw():
	var campaign=player.get_parent().campaign
	if campaign and campaign.ui.resume=="recover":return
	if campaign and campaign.recovered and player.vitals.resting:
		panel(18,300,265,30,TEAL,GOLD)
		text_at(35,320,"全员生命、体力已回满  ·  E 起身",PAPER,14)
		return
	super()

func present(actor:Resident,betrayal:bool):
	var book=player.get_parent().campaign
	if book and not betrayal and book.meet(actor):return
	super(actor,betrayal)

func refresh():
	super()
	if player.get_parent().party.size()>0:
		show_challenge=false
		ally_prompt=false

func closest() -> Resident:
	var best:=INF
	var found:Resident
	for actor in residents:
		var d:=actor.anchor().distance_to(player.position)
		if d>actor.profile.interaction_distance:continue
		# Prefer the seated person at a desk over a passing follower.
		if player.get_parent().party.has(actor):d+=18
		if d<best:
			found=actor
			best=d
	return found

func party_button()->Rect2:
	return Rect2(166,47 if not dialogue_offset() else 311,116,26)

func draw_dialogue():
	super()
	if confirming:return
	var rect:=party_button()
	var label:="离开队伍" if player.get_parent().party.has(speaker) else "邀请入队"
	panel(rect.position.x,rect.position.y,116,26,TEAL,GOLD)
	text_at(rect.position.x+12,rect.position.y+18,"[7] "+label,PAPER,14)

func _input(event):
	if speaker and not confirming:
		var hotkey:bool=event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_7 or event.physical_keycode==KEY_7)
		var click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and party_button().has_point(event.position)
		if hotkey or click:
			var actor:=speaker
			close_box()
			player.get_parent().toggle_member(actor)
			get_viewport().set_input_as_handled()
			return
	super(event)
