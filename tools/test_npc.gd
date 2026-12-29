extends SceneTree

var cases := 0
var failures := 0

func _initialize():
	run.call_deferred()

func check(condition: bool, label: String):
	cases += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func key(code: Key, pressed: bool, echo := false):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func hold(code: Key, frames := 1):
	key(code,true)
	for step in frames:
		await physics_frame
	key(code,false)
	await physics_frame

func capture(label: String):
	if not OS.get_cmdline_user_args().has("capture"):
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(image.get_width()*3,image.get_height()*3,Image.INTERPOLATE_NEAREST)
	check(image.save_png("res://tools/"+label+".png")==OK,"save "+label)

func run():
	var room = load("res://room.tscn").instantiate()
	root.add_child(room)
	await physics_frame
	var p = room.player
	var ui = room.conversation
	var actor = ui.residents[0]
	check(actor.facing==2 and not ui.nearby,"seated, no prompt at door")
	check(actor.profile.display_name=="火山" and actor.profile.portrait.get_size()==Vector2(40,40),"Huoshan portrait")
	check(room.seat_for(&"huoshan")==actor.get_parent() and actor.get_parent()==room.chairs.R1,"R1 assigned to resident")
	check(room.seat_for(p.CHARACTER_ID)==room.chairs.R2 and p.DISPLAY_NAME=="Lazy","R2 assigned to Lazy")
	check(room.chairs.R1.position==Vector2(203,173) and room.chairs.R2.position==Vector2(203,205),"first two right chairs")
	check(room.chairs.size()==6 and room.assigned_seats.size()==6,"all six assigned")
	check(room.seat_for(&"su")==room.chairs.L3,"SU nearest the door")
	check(room.seat_for(&"waic")==room.chairs.L1,"WaiC nearest the window")
	check(room.seat_for(&"pc")==room.chairs.R3,"PC at right door")
	check(room.seat_for(&"boss")==room.chairs.L2,"BOSS in left middle")
	check(not room.reserve_seat(&"other","R2") and not room.reserve_seat(&"other","R1"),"exclusive seats")
	check(room.seat_exit(&"lazy")==Vector2(197,201) and room.seat_exit(&"huoshan")==Vector2(197,169),"unique exits")
	await capture("dorm-npc")
	await hold(KEY_E)
	check(not ui.speaker,"E at a distance")
	var poses := {}
	for i in 200:
		poses[actor.frame] = true
		await physics_frame
	check(poses.size()==3,"idle breath and blink")
	await hold(KEY_W,100)
	check(not ui.nearby,"outside radius")
	await hold(KEY_D,27)
	check(ui.nearby==actor and p.position.x<197,"approach and prompt")
	await capture("approach")
	await hold(KEY_E)
	check(ui.speaker==actor and actor.talking and actor.facing==3,"talk and turn")
	await capture("dialogue")
	var pos: Vector2 = p.position
	key(KEY_E,true,true)
	await physics_frame
	key(KEY_E,false)
	check(ui.speaker==actor,"repeat ignored")
	await hold(KEY_D,15)
	check(p.position==pos,"stay during conversation")
	await hold(KEY_E)
	check(not ui.speaker and not actor.talking and actor.facing==2 and ui.nearby==actor,"E close")
	await hold(KEY_E)
	check(ui.speaker==actor,"reopen")
	await hold(KEY_ESCAPE)
	check(not ui.speaker and actor.facing==2 and p.is_physics_processing(),"Esc close")
	await hold(KEY_A,25)
	check(not ui.nearby and p.position.x<pos.x-30,"resume and walk away")
	await hold(KEY_E)
	check(not ui.speaker,"cannot talk after leaving")
	await hold(KEY_D,25)
	check(ui.nearby==actor,"re-enter")
	p.position=actor.anchor()+Vector2(-12,15)
	await physics_frame
	await hold(KEY_E)
	check(actor.facing==0 and ui.speaker==actor,"look down toward player")
	await hold(KEY_ESCAPE)
	print("NPC: ",cases," checks, ",failures," failures")
	quit(failures)
