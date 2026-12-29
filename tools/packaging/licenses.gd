extends SceneTree

func _initialize():
	var dst:=FileAccess.open("res://tools/packaging/.build/Notices.txt",FileAccess.WRITE)
	if not dst:
		quit(1)
		return
	dst.store_line("Godot Engine 4.4.1 — https://godotengine.org/")
	dst.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		dst.store_line("\n"+component.name)
		for part in component.parts:
			for notice in part.copyright:
				dst.store_line("Copyright "+notice)
			dst.store_line(part.license)
	var licenses=Engine.get_license_info()
	for id in licenses:
		dst.store_line("\n"+id+"\n"+licenses[id])
	dst.close()
	quit()
