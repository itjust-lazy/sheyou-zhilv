extends "res://combat/duel.gd"

const Records:=preload("res://challenge_records.gd")
var record_path:=Records.PATH
var difficulty:=1
var seconds:=0.0
var dealt:=0.0
var received:=0.0
var knocked:=0
var paused:=false
var finished:=false
const CELEBRATION_TIME:=5.0
var celebrating:=false
var winners:Array[Fighter]=[]
var leaving:=false
var result_note:=""
var hover:=-1

func bind(roster):
	ui=roster
	bind_skill()
	var player=ui.player
	var room=player.get_parent()
	difficulty=room.difficulty
	player.set_physics_process(false)
	player.sprite.hide()
	player.collision_layer=2
	player.collision_mask=3
	hero=Fighter.new(player,rules,false,player.vitals)
	hero.sprite.texture=player.profile.combat_sheet
	hero.brain=Brain.new(room,player.profile.foot_width)
	participants.append(hero)
	for actor in ui.residents:
		var npc:=spawn_npc(actor,Brain.new(room,actor.profile.foot_width))
		npc.sprite.position=Vector2(0,-12)
		npc.power=Records.SCALE[difficulty]
		npc.face(player.position-npc.body.position)
	hero.face(Vector2.UP)
	for f in participants:
		f.vitals.battle_side=2 if f==hero else 1
		f.vitals.set_combat(true)
		f.display()
	change_phase(Phase.STAND)

func _physics_process(dt:float):
	if paused or leaving:return
	if celebrating:
		celebrate(dt)
		return
	if finished:return
	if phase==Phase.STAND:
		elapsed+=dt
		queue_redraw()
		if elapsed>=3.0-0.000001:
			held=Input.is_physical_key_pressed(KEY_L)
			change_phase(Phase.FIGHT)
		return
	seconds+=dt
	super(dt)

func recover(_fighter:Fighter,_dt:float):
	# The shared tick advances the fall pose. No rise or walk home.
	pass

func steer(npc:Fighter,enemy:Fighter,dt:float) -> Vector2:
	var controller:Brain=npc.brain
	var role:=npc.vitals.character_id
	if difficulty==2 and npc.ready_to_move():controller.wait-=dt*0.65
	if role in [&"huoshan",&"waic"]:controller.retreat=0
	if not npc.vitals.can_guard():controller.guard=0
	var drive:=super(npc,enemy,dt)
	if not npc.ready_to_move() or npc.state==Fighter.State.GUARD:return drive
	var diff:=enemy.body.position-npc.body.position
	var gap:=diff.length()
	if gap>85 or not controller.routes.clear(npc.body.position,enemy.body.position):return drive
	var toward:=diff.normalized()
	if role==&"su" and gap<48 and controller.wait>0:
		drive=(drive*0.55+toward.orthogonal()*signf(sin(seconds*3))).normalized()
	elif role in [&"waic",&"huoshan"] and gap>15 and gap<30:
		drive=toward
	elif role==&"lazy" and gap<22 and controller.wait>0:
		drive=-toward
	var spread:=Vector2.ZERO
	for ally in bots:
		if ally==npc or ally.vitals.downed:continue
		var offset:=npc.body.position-ally.body.position
		if offset.length()<21:
			spread+=offset.normalized()*(21-offset.length())/12.0
	var step:=(drive+spread).limit_length()
	if controller.routes.clear(npc.body.position,npc.body.position+step*8):return step
	return drive

func apply_hit(attacker:Fighter,target:Fighter):
	if finished:return
	var before:=target.health
	super(attacker,target)
	if target==hero:received+=before-target.health
	else:dealt+=before-target.health
	if before>0 and target.health<=0:
		target.vitals.changed.emit()
		if target!=hero:knocked+=1

func resolve_bout():
	if finished or (hero.health>0 and knocked<bots.size()):return
	finished=true
	celebrating=true
	buffered=null
	held=false
	shake_left=0
	get_viewport().canvas_transform=Transform2D.IDENTITY
	for view in ui.player.get_parent().bars:view.hide()
	for f in participants:
		f.body.velocity=Vector2.ZERO
		f.tech.stop_buff(f)
		f.tech.flash=0
		f.walking=false
		if f.vitals.downed:
			f.remaining=0
		else:
			f.enter(Fighter.State.FREE)
			f.facing=0
			winners.append(f)
		f.display()
	if hero.health>0 and not record_path.is_empty():
		result_note=Records.record(hero.vitals.character_id,difficulty,seconds,record_path)
	change_phase(Phase.IDLE)

func celebrate(dt:float):
	elapsed+=dt
	queue_redraw()
	for i in winners.size():
		var sprite:=winners[i].sprite
		# Two hops and a spin. Keep the feet collider and shadow on the ground.
		var beat:=fmod(elapsed+i*0.11,1.6)
		var jump:=clampf(fmod(beat,0.8)/0.56,0,1)
		var height:=4*jump*(1-jump)
		sprite.offset.y=-roundf(height*(12 if beat<0.8 else 18))
		var turn:int=[0,2,1,3,0][int(jump*4)] if beat>=0.8 else 0
		sprite.frame=turn*24+(3 if height>0.55 else 2 if height>0 else 1)
	if elapsed+0.000001>=CELEBRATION_TIME:
		celebrating=false
		for f in winners:
			f.sprite.offset=Vector2.ZERO
			f.display()
		set_physics_process(false)

func _unhandled_key_input(event:InputEvent):
	if not paused and not finished and not leaving:super(event)

func option_at(point:Vector2) -> int:
	for i in 3:
		if Rect2(60,226+i*37,181,31).has_point(point):return i
	return -1

func _input(event:InputEvent):
	if leaving or celebrating:return
	if finished and event is InputEventKey and event.pressed and not event.echo:
		var code:int=event.keycode if event.keycode else event.physical_keycode
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_R]:
			choose(0 if code==KEY_R else 2)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and KEY_ESCAPE in [event.keycode,event.physical_keycode] and not finished:
		paused=not paused
		held=false
		buffered=null
		hover=-1
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif paused or finished:
		if event is InputEventMouseMotion:
			hover=option_at(event.position)
			queue_redraw()
		elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			choose(option_at(event.position))
			get_viewport().set_input_as_handled()

func choose(index:int):
	if index<0 or leaving or celebrating:return
	if index==0 and paused:
		paused=false
		queue_redraw()
		return
	leaving=true
	navigate.call_deferred(index)

func navigate(index:int):
	var tree:=get_tree()
	var room=ui.player.get_parent()
	var next
	if index==0:
		next=room.get_script().new()
		next.difficulty=difficulty
		next.choose_player(hero.vitals.character_id)
	else:
		next=load("res://menu.tscn").instantiate()
		if index==1:
			next.difficulty=difficulty
			next.selection=next.ROSTER.find(ui.player.profile)
	tree.root.add_child(next)
	tree.current_scene=next
	if index==1:next.activate(selection_action(next))
	room.queue_free()

func selection_action(menu) -> int:
	return menu.CHALLENGE_ACTION

func _exit_tree():
	get_viewport().canvas_transform=Transform2D.IDENTITY

func centered(y:int,value:String,color:Color,size:=14):
	var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	text_at(roundi(150-width/2),y,value,color,size)

func _draw():
	if celebrating:
		for i in 56:
			var x:=roundi(i*97+12*sin(elapsed*4+i))%301
			var y:=int(i*43+elapsed*(54+i%5*12))%406-22
			bar(x,y,2,3,[GOLD,PAPER,Color("63e6ff"),Color("ff8267")][i%4])
		panel(55,10,191,34,TEAL,GOLD)
		centered(33,hero.body.DISPLAY_NAME+" 获胜！" if hero.health>0 else "舍友队获胜！",GOLD,18)
		return
	if not finished and not paused:
		if phase==Phase.STAND:
			panel(95,34,111,68,TEAL,GOLD)
			centered(54,"1V5 · "+Records.LEVELS[difficulty],PAPER)
			centered(90,str(3-int(elapsed)),GOLD,32)
		else:
			super()
			panel(7,6,90,19,INK,GOLD)
			text_at(13,20,"%s %.1fs"%[Records.LEVELS[difficulty],seconds],PAPER)
			panel(209,6,85,19,INK,GOLD)
			text_at(221,20,"Esc 暂停",PAPER)
		return
	bar(0,0,301,384,Color("191932ac"))
	panel(29,37,243,313,INK,GOLD)
	centered(76,"已暂停" if paused else ("挑战成功" if hero.health>0 else "挑战失败"),GOLD,23)
	centered(103,hero.body.DISPLAY_NAME+"   /   "+Records.LEVELS[difficulty],PAPER,16)
	centered(131,"用时 %.2f 秒     击倒 %d/%d"%[seconds,knocked,bots.size()],PAPER)
	centered(157,"造成伤害 %s     承受伤害 %s"%[dealt,received],PAPER,13)
	if paused:
		centered(184,"WASD 移动    J 拳击    K 踢腿",GOLD,12)
		centered(204,"L 防御    I 专属技能",GOLD,12)
	else:
		centered(194,result_note,GOLD,12)
	var labels:=["继续战斗" if paused else "重新挑战 [R]","重新选择角色","返回主菜单" if paused else "返回主菜单 [回车]"]
	for i in 3:
		panel(60,226+i*37,181,31,TEAL,GOLD if hover==i else PAPER)
		centered(247+i*37,labels[i],GOLD if hover==i else PAPER)
