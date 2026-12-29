extends "res://tools/test_npc.gd"

const A := &"lazy"
const B := &"su"
const X := &"boss"

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["write","read"] or not args[1].is_valid_int():
		printerr("Expected -- write|read <unique number>")
		quit(1)
		return
	var writing:=args[0]=="write"
	var menu=load("res://menu.tscn").instantiate()
	var path:="user://test-social-"+args[1]+".json"
	if writing and FileAccess.file_exists(path):
		printerr("Use a fresh test id")
		quit(1)
		return
	menu.save_path=path
	root.add_child(menu)
	await process_frame
	if not writing:
		check(menu.saved_members.get(B,{}).get("team")==2,"team on selection screen")
	menu.selection=3 if writing else 2
	menu.launch()
	await physics_frame
	var r=current_scene.social
	var v=current_scene.vitals
	if writing:
		r.add(A,B,60)
		check(r.interact(A,B,"ally").ok and not r.save_error,"write ally")
		for i in 3:r.triumph(A,X)
		check(r.interact(A,X,"subject").ok and not r.save_error,"write subject")
		r.loyal(B,-5)
		check(r.interact(A,B,"chat").ok and not r.save_error,"write chat")
		check(r.interact(A,B,"special").ok and not r.save_error,"write special")
		r.pair(A,X).conflict=true
		check(r.interact(A,B,"apology").ok and not r.save_error,"write apology")
		check(FileAccess.file_exists(path+".bak") and not FileAccess.file_exists(path+".tmp"),"rotated backup")
	else:
		check(current_scene.player.CHARACTER_ID==B and v.su.seat_id=="L3","switched character")
		check(r.pairs.size()==15 and r.favor(B,A)==77 and r.pair(X,A).conflict,"saved affection and conflict")
		check(r.advantage(X,A)==-30 and r.advantage(A,X)==30,"orientation")
		check(v.boss.current_team==2 and v.boss.role=="subject" and v.boss.recruiter==A and v.boss.loyalty==40,"subject")
		check(v.su.current_team==2 and v.su.role=="ally" and v.su.recruiter==A and v.su.loyalty==75,"ally")
		for action in ["chat","special","apology"]:
			check(r.remaining(B,A,action)>0 and r.remaining(B,A,action)<=r.C.COOLDOWN[action],"shared cooldown "+action)
		check(not r.interact(B,A,"apology").ok and r.favor(B,A)==77,"relaunch cannot farm")
		var file:=FileAccess.open(path,FileAccess.WRITE)
		file.store_string("{")
		file.close()
		check(r.read_save(path).get("pairs",{}).get(r.key(A,B),{}).get("favor")==67,"fallback")
		for name in [path,path+".bak"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
	print("SAVE ",args[0],": %d checks, %d failures"%[cases,failures])
	quit(int(failures>0))
