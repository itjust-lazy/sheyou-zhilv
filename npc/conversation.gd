extends "res://combat/pixel_panel.gd"

const Resident := preload("res://npc/resident.gd")
signal challenged(resident: Resident, betrayal: bool)
const Relations := preload("res://social/relations.gd")
const ACTIONS := ["chat","special","apology","peace","ally","subject"]
const LABELS := ["聊天","友好交流","道歉","和解","邀请结盟","降伏招募"]
const DIM := Color("69606b")
const PALE := Color("e4d6b9")
var social: Relations
var confirming := false
var selected := 0
var speech := ""
var note := ""
var notices: Array = []
var notice_time := 0.0
var last_second := 0
var ally_prompt := false
var busy := false
var player: CharacterBody2D
var residents: Array[Resident] = []
var nearby: Resident
var speaker: Resident
var prompt_y := 0
var seat_near := false
var show_challenge := false

func near_home() -> bool:
	var chair: StaticBody2D = player.vitals.chair
	var anchor := chair.global_position+Vector2(player.desk_x,-6)
	# At the midpoint between neighboring desks only one action may win.
	return absf(player.global_position.y-anchor.y)<=16 and player.global_position.distance_to(anchor)<=38

func closest() -> Resident:
	var result: Resident
	var best := INF
	for actor in residents:
		var distance := actor.anchor().distance_to(player.global_position)
		if distance <= actor.profile.interaction_distance and distance < best:
			result = actor
			best = distance
	return result

func _physics_process(dt):
	if speaker:
		var sec:=int(Time.get_unix_time_from_system())
		if sec!=last_second:
			last_second=sec
			queue_redraw()
		return
	if not notices.is_empty() and not busy:
		notice_time-=dt
		if notice_time<=0:
			notices.pop_front()
			notice_time=3.1
			queue_redraw()
	refresh()

func refresh():
	var seat: bool = not player.vitals.in_combat and not player.vitals.downed and (player.vitals.resting or near_home())
	var current := closest() if not seat and not busy else null
	var challenge: bool = current!=null and player.vitals.available() and current.vitals.available()
	var ally: bool = challenge and social.same(player.CHARACTER_ID,current.profile.character_id)
	var next_y := 0
	if current:
		next_y = mini(int(current.global_position.y)-70, int(player.global_position.y)-84)
	if current != nearby or next_y != prompt_y or seat_near!=seat or show_challenge!=challenge or ally_prompt!=ally:
		ally_prompt=ally
		seat_near = seat
		show_challenge = challenge
		nearby = current
		prompt_y = next_y
		queue_redraw()

func present(actor: Resident, betrayal:bool):
	speaker=actor
	confirming=betrayal
	selected=0
	player.set_physics_process(false)
	actor.talk_to(player.global_position)
	if not confirming:perform(0)
	queue_redraw()

func close_box():
	if not speaker:return
	speaker.sit()
	speaker=null
	confirming=false
	player.set_physics_process(true)
	refresh()
	queue_redraw()

func perform(index:int):
	if not speaker or busy:return
	if confirming:
		var target:=speaker
		close_box()
		if index==1:challenged.emit(target,true)
		return
	var res:=social.interact(player.CHARACTER_ID,speaker.profile.character_id,ACTIONS[index])
	if res.text!="":speech=res.text
	note=res.note
	selected=index
	queue_redraw()

func dialogue_offset() -> int:
	# Keep the two speakers visible when standing near the door.
	return -207 if not confirming and speaker and speaker.profile.seat_id.ends_with("3") else 0

func option_rect(i:int) -> Rect2:
	if confirming:return Rect2(44+i*112,211,100,24)
	return Rect2(19+89*(i%3),304+dialogue_offset()+23*(i/3),85,21)

func _input(event:InputEvent):
	if not speaker:return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not event.double_click):
		if event is InputEventMouseButton and not confirming and Rect2(197,350+dialogue_offset(),88,25).has_point(event.position):
			close_box()
		else:
			for i in (2 if confirming else 6):
				if option_rect(i).has_point(event.position):
					selected=i
					if event is InputEventMouseButton:perform(i)
					queue_redraw()
					break
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent):
	if not event is InputEventKey or not event.pressed or event.echo or player.vitals.in_combat or player.vitals.downed:return
	var key:int=event.keycode if event.keycode else event.physical_keycode
	if speaker:
		var cols:=2 if confirming else 3
		match key:
			KEY_ESCAPE,KEY_E:close_box()
			KEY_LEFT,KEY_A: selected=selected/cols*cols+posmod(selected-1,cols)
			KEY_RIGHT,KEY_D: selected=selected/cols*cols+posmod(selected+1,cols)
			KEY_UP,KEY_W,KEY_DOWN,KEY_S:
				if not confirming:selected=(selected+3)%6
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:perform(selected)
			_:
				if key>=KEY_1 and key<=KEY_6 and not confirming:perform(key-KEY_1)
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	refresh()
	if key==KEY_E and seat_near:
		if player.vitals.resting:player.stand_up()
		else:player.sit_down(player.vitals.chair)
		refresh()
	elif busy or player.vitals.resting or not nearby:return
	elif key==KEY_Q and show_challenge:
		if ally_prompt:present(nearby,true)
		else:challenged.emit(nearby,false)
		refresh()
	elif key==KEY_E:present(nearby,false)
	else:return
	get_viewport().set_input_as_handled()

func profile_for(id):
	if player.CHARACTER_ID==id:return player.profile
	for actor in residents:
		if actor.profile.character_id==id:return actor.profile

func report(bout):
	notices.clear()
	for id in bout.left:
		notices.append([profile_for(id),"脱离阵营 · 中立",social.line(id,"leave")])
	for id in [bout.first,bout.second]:
		if bout.winner==bout.DRAW:
			notices.append([profile_for(id),"平局",social.line(id,"draw")])
			continue
		var win:bool=bout.sides[id]==bout.winner
		notices.append([profile_for(id),"胜利" if win else "落败",social.line(id,"win" if win else "lose")])
	notice_time=3.1 if not bout.left.is_empty() else 2.3
	social.save()
	queue_redraw()

func _draw():
	if social.save_error:text_at(58,193,"关系存档写入失败，请检查目录",INK)
	if not notices.is_empty() and not busy and not speaker:
		var msg=notices[0]
		panel(17,15,267,50,PAPER,GOLD)
		panel(21,18,44,44,TEAL,INK)
		draw_texture(msg[0].portrait,Vector2(23,20))
		text_at(72,34,msg[0].display_name+"  ·  "+msg[1],TEAL)
		text_at(72,52,msg[2],INK)
	if speaker:
		draw_dialogue()
	elif seat_near:
		var sitting: bool = player.vitals.resting
		var x := 130 if sitting else 88
		if not player.right_desk:
			x = 301-x-(59 if sitting else 82)
		var y := 220 if player.SEAT_ID.ends_with("3") else 188
		var width := 82 if not sitting else 59
		panel(x,y,width,21,TEAL,PAPER)
		bar(x+6,y+4,15,13,GOLD)
		text_at(x+10,y+15,"E",INK)
		text_at(x+25,y+15,"起身" if sitting else "坐下休息",PAPER)
	elif nearby:
		var x := int(nearby.global_position.x)-58
		var y := prompt_y
		panel(x,y,116,21,TEAL,PAPER)
		bar(x+54,y+20,9,2,INK)
		bar(x+56,y+22,5,2,INK)
		bar(x+57,y+20,3,2,PAPER)
		text_at(x+8,y+15,"按",PAPER)
		bar(x+23,y+4,15,13,GOLD)
		text_at(x+27,y+15,"E",INK)
		text_at(x+42,y+15,"交谈",PAPER)
		if show_challenge:
			bar(x+70,y+4,15,13,Color("ff9b73"))
			text_at(x+74,y+15,"Q",INK)
			text_at(x+88,y+15,"决裂" if ally_prompt else "嘲讽",PAPER)
		else:
			var reason := "先休息"
			if nearby.vitals.resting:
				reason = "休息中"
			elif player.vitals.friendly(nearby.vitals):
				reason = "同队"
			elif not player.vitals.hostile(nearby.vitals):
				reason = "中立"
			text_at(x+72,y+15,reason,GOLD)
	if player.vitals.exhausted() and not seat_near and not busy and not speaker:
		panel(52,350,197,23,TEAL,PAPER)
		var location := "右侧" if player.right_desk else "左侧"
		location += {"1":"靠窗","2":"中间","3":"靠门"}[player.SEAT_ID.right(1)]
		text_at(61,366,"到"+location+"的椅子按 E 休息",PAPER)

func draw_dialogue():
	var data:=speaker.profile
	var a=player.CHARACTER_ID
	var b=data.character_id
	var v=speaker.vitals
	var favor:=social.favor(a,b)
	if confirming:
		panel(20,139,261,108,INK,GOLD)
		panel(31,151,46,46,TEAL,PAPER)
		draw_texture(data.portrait,Vector2(34,154))
		text_at(85,164,data.display_name+"  ·  是否与他决裂？",PAPER)
		text_at(85,181,"好感 %d   对方忠诚 %d"%[social.C.BETRAY,social.C.BETRAYED],GOLD)
		text_at(85,197,"确认后立即开战",PAPER)
	else:
		var y_self:=343 if dialogue_offset() else 9
		var own=player.vitals
		panel(19,y_self,263,32,TEAL,PAPER)
		draw_texture_rect(player.profile.portrait,Rect2(24,y_self+2,28,28),false)
		text_at(58,y_self+20,player.DISPLAY_NAME+" · "+social.TEAMS[own.current_team]+" "+social.ROLES[own.role],PAPER)
		text_at(207,y_self+20,"忠诚 %d"%own.loyalty,GOLD)
		draw_set_transform(Vector2(0,dialogue_offset()))
		panel(9,214,283,163,Color("ad6042"),GOLD)
		panel(14,219,273,153,PAPER,INK)
		panel(21,226,48,48,Color("87b8a9"),TEAL)
		draw_texture(data.portrait,Vector2(25,230))
		text_at(76,238,data.display_name+"  ·  "+social.TEAMS[v.current_team]+"  "+social.ROLES[v.role],TEAL)
		text_at(76,254,"好感 %+d %s   服从优势 %+d"%[favor,social.TIERS[social.tier(favor)],social.advantage(a,b)],INK)
		var state:="有芥蒂" if social.pair(a,b).conflict else "无纠纷"
		text_at(76,270,"忠诚 %d %s   %s"%[v.loyalty,social.loyalty_text(b),state],INK)
		bar(22,277,255,1,Color("deb98d"))
		text_at(23,295,speech,INK)
		text_at(21,364,note,TEAL)
		text_at(123,364,"1-6 / 回车   E 关闭",DIM)
		draw_set_transform(Vector2.ZERO)
	for i in (2 if confirming else 6):
		var r:=option_rect(i)
		var x:=int(r.position.x)
		var y:=int(r.position.y)
		var label:String
		var why:=""
		if confirming:label="取消" if i==0 else "确认决裂"
		else:
			why=social.reason(a,b,ACTIONS[i])
			label=LABELS[i]+(" "+why if why!="" else "")
		var on:=i==selected
		var bg:=TEAL if on else PALE
		if confirming and i==1:bg=Color("a43b37")
		panel(x,y,int(r.size.x),int(r.size.y),bg,GOLD if on else INK)
		var size:=10 if label.length()>7 else 12
		var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		text_at(x+int((r.size.x-width)/2),y+15,label,PAPER if on or (confirming and i==1) else (DIM if why!="" else INK),size)
