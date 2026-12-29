extends "res://combat/pixel_panel.gd"

const Fighter := preload("res://combat/fighter.gd")
enum Phase { IDLE, TAUNT, STAND, FIGHT, FALL, RISE, RETURN, SIT }
var elapsed := 0.0
var phase := Phase.IDLE
var hero: Fighter
var bot: Fighter
var bots: Array[Fighter] = []
var resident: Sprite2D
var spark := Vector2.ZERO
var spark_time := 0.0
var blocked := false
const SocialBout := preload("res://social/bout.gd")
var bout: SocialBout

func line_box(title: String, line: String, y: int):
	panel(19,y,263,47,PAPER,GOLD)
	panel(23,y+1,45,45,TEAL,INK)
	draw_texture_rect(hero.body.profile.portrait,Rect2(25,y+3,40,40),false)
	text_at(69,y+17,title,TEAL)
	text_at(69,y+35,line,INK)

func burst():
	var x := roundi(spark.x)
	var y := roundi(spark.y)
	var t := 1-spark_time/0.17
	var color := Color("67f4ff") if blocked else Color("ffb52f")
	var rim := Color("2376b7") if blocked else Color("dc6233")
	if blocked:
		text_at(x-12,y-21-roundi(6*t),"格挡",TEAL)
	if t<0.46:
		for i in range(-8,9):
			var a := 1+roundi(6.0/(1+abs(i)))
			bar(x-a-1,y+i,2*a+3,1,rim)
			bar(x-a,y+i,2*a+1,1,color)
		bar(x-4,y-1,9,3,Color.WHITE)
		bar(x-1,y-4,3,9,Color.WHITE)
	for i in 8:
		var dir := Vector2.RIGHT.rotated(i*PI/4+0.12)
		for j in range(5-int(4*t)):
			var point := dir*(8+12*t+j+(i%3)*2)
			bar(x+roundi(point.x),y+roundi(point.y),2,2,rim if j==0 else color)

func _draw():
	if phase==Phase.IDLE:
		return
	if phase==Phase.TAUNT:
		line_box(hero.body.DISPLAY_NAME,bout.taunt,274)
		if elapsed>=hero.rules.line_duration:
			panel(19,325,263,47,PAPER,GOLD)
			panel(23,326,45,45,TEAL,INK)
			if resident.profile.portrait:
				draw_texture_rect(resident.profile.portrait,Rect2(25,328,40,40),false)
			else:
				draw_texture_rect_region(resident.texture,Rect2(29,333,32,32),Rect2(2,1,16,16))
			text_at(69,342,resident.profile.display_name,TEAL)
			text_at(69,360,bout.reply,INK)
		return
	if phase in [Phase.RETURN,Phase.SIT]:
		return
	var left := int(hero.vitals.can_act())
	var right := 0
	for npc in bots:
		if npc.vitals.can_act():
			if hero.vitals.friendly(npc.vitals):
				left += 1
			else:
				right += 1
	panel(125,6,51,19,TEAL,PAPER)
	text_at(133,20,"%d VS %d"%[left,right],GOLD)
	if phase in [Phase.FALL,Phase.RISE]:
		var y := 66 if maxf(hero.body.position.y,bot.body.position.y)>305 else 312
		panel(70,y,161,26,TEAL,GOLD)
		var result:="平局" if bout.winner==SocialBout.DRAW else ("我方胜利" if bout.winner==hero.team else "我方落败")
		text_at(90,y+18,result+" · 休息一下",PAPER)
	else:
		var y := 354
		panel(42,y,217,23,INK,GOLD)
		if hero.vitals.downed:
			var target:=int(hero.rules.rejoin_health)
			var message:="回座中 · %d 血归队"%target
			if hero.vitals.resting:message="休息中  %d/%d 血归队"%[int(hero.health),target]
			text_at(77,y+16,message,GOLD)
		else:
			var binding:=InputMap.action_get_events("signature_skill")[0] as InputEventKey
			var hotkey:=OS.get_keycode_string(binding.physical_keycode if binding.physical_keycode else binding.keycode)
			var hint:=hotkey+" "+str(hero.tech.cfg.name)
			text_at(49,y+16,"J 拳  K 腿  L 防御",PAPER)
			text_at(166,y+16,hint,GOLD if hero.vitals.charged() or hero.special() else Color("c5b6ba"))
		for npc in bots:
			if npc.state==Fighter.State.WINDUP:
				var x := roundi(npc.body.position.x)+11
				var top := roundi(npc.body.position.y)-27
				bar(x-2,top,5,11,INK)
				bar(x-1,top+1,3,5,GOLD)
				bar(x-1,top+7,3,3,GOLD)
	if spark_time>0:
		burst()
