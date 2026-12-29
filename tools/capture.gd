extends SceneTree

func _initialize():
	show_room.call_deferred()

func show_room():
	root.add_child(load("res://room.tscn").instantiate())
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.resize(frame.get_width() * 3, frame.get_height() * 3, Image.INTERPOLATE_NEAREST)
	quit(frame.save_png("res://tools/preview.png"))
