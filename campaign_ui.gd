extends Node

const D=preload("res://campaign_data.gd")
const Growth=preload("res://campus_growth.gd")
const Audio=preload("res://combat/sfx.gd")
const C=preload("res://campus_rules.gd")
const MINT:=Color("77edcf")
const DIM:=Color("bbb1c4")
const ALERT:=Color("ff9074")
const NAVY:=Color("211f38")
const RED:=Color("993f54")
var book
var room
var page:=""
var lines:Array
var index:=0
var resume:=""
var speaker
var notice:=""
var countdown:=0.0
var confirm:=false
var profiles:={}
var leaders:={}
var speaker_club:={}
var boss_tex:Texture2D
var h
var show_report:=false
var fanfare:=0.0
var detail:=false

func _init(campaign):
	book=campaign
	room=book.room
	h=room.hud

func profile(item):
	if not profiles.has(item.id):profiles[item.id]=book.build_profile(item)
	return profiles[item.id]

func notify(message:String):
	notice=message
	countdown=2.4

func _process(dt):
	countdown=maxf(0,countdown-dt)
	if fanfare>0:
		fanfare-=dt
		if fanfare<=0:Audio.skill(self,"level_up")

func earned(report:Dictionary):
	show_report=false
	if not report.is_empty() and report.up:fanfare=.3

func open(name_:String):
	page=name_
	detail=false
	index=clampi(book.data.chapter-1,0,D.FACTIONS.size()-2) if page=="tasks" else 0
	confirm=false
	countdown=0
	room.player.set_physics_process(false)
	room.player.running=false
	room.player.velocity=Vector2.ZERO
	C.stride(room.player.sprite,0,0,false)

func start(script_lines:Array,after:String,actor):
	open("story")
	lines=script_lines
	resume=after
	speaker=actor

func return_home():
	get_tree().change_scene_to_file("res://menu.tscn")

func close():
	var dialogue:=page=="story"
	page=""
	countdown=0
	if dialogue and resume=="chat":
		room.conversation.present(speaker,false)
	elif dialogue and resume=="captain":
		room.game.phase=room.Match.Phase.TALK
	elif dialogue and resume=="recover":
		book.recover_at_home()
	else:
		room.player.set_physics_process(not room.player.vitals.resting)
	resume=""
	speaker=null

func roster()->Array:
	return book.actors.values() if page=="party" else book.offers

func action():
	if page=="party":
		var actor=roster()[index]
		if actor==room.player:
			notify("队长固定出战")
			return
		if actor.vitals.chair and String(actor.profile.character_id) not in book.data.met:
			notify("先在宿舍与这位舍友交谈")
		elif not room.party.has(actor) and room.party.size()>=C.PARTY_SIZE-1:
			notify("队伍已满，先选一人转为替补")
		else:
			room.toggle_member(actor)
			notify("已出战" if room.party.has(actor) else "已转为替补")
		return
	var item=book.offers[index]
	if not book.unlocked(item):notify("先战胜"+item.team)
	elif item.id in book.data.hired:notify("已经加入301")
	elif room.game.coins<item.price:notify("还差 %d 金币"%(item.price-room.game.coins))
	elif not confirm:
		countdown=0
		confirm=true
	elif book.hire(item):
		confirm=false
		page="party"
		index=roster().size()-1
		notify("招募成功！可安排出战")

func handle(key:int)->bool:
	if page=="":
		if room.game.phase==room.Match.Phase.RESULT and key==KEY_TAB:
			show_report=not show_report
			return true
		if room.game.phase!=room.Match.Phase.IDLE or room.conversation.speaker or room.conversation.busy or room.player.vitals.in_combat:return false
		if key not in [KEY_T,KEY_M,KEY_ESCAPE]:return false
		open("party" if key==KEY_T else "tasks")
		return true
	if page=="story":
		if key in [KEY_ESCAPE,KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			index+=1
			if key==KEY_ESCAPE or index==lines.size():close()
	elif page=="tasks":
		match key:
			KEY_TAB:
				var selected:=index
				open("guide")
				index=book.data.chapter-1 if book.data.chapter==D.FACTIONS.size() and selected==D.FACTIONS.size()-2 else selected
			KEY_UP,KEY_W:index=maxi(0,index-1)
			KEY_DOWN,KEY_S:index=mini(D.FACTIONS.size()-2,index+1)
			KEY_M,KEY_ESCAPE:close()
			KEY_T:open("party")
			KEY_R:
				book.save()
				if book.saved and not room.social.save_error:
					page="leaving"
					return_home.call_deferred()
				else:notify("存档失败，请重试")
	elif page=="guide":
		match key:
			KEY_A,KEY_LEFT,KEY_UP,KEY_W:index=posmod(index-1,D.FACTIONS.size())
			KEY_D,KEY_RIGHT,KEY_DOWN,KEY_S:index=posmod(index+1,D.FACTIONS.size())
			KEY_ESCAPE,KEY_M,KEY_TAB:
				var selected:=index
				open("tasks")
				index=mini(selected,D.FACTIONS.size()-2)
			KEY_T:
				var id:String=D.FACTIONS[index].key
				open("hire")
				index=book.offers.find_custom(func(o):return o.club==id)
	elif page in ["party","hire"]:
		match key:
			KEY_G:
				if page=="party":detail=not detail
			KEY_PAGEUP:index=maxi(0,index-5);confirm=false
			KEY_PAGEDOWN:index=mini(roster().size()-1,index+5);confirm=false
			KEY_ESCAPE,KEY_T:
				if detail:detail=false
				elif confirm:confirm=false
				else:close()
			KEY_M:open("tasks")
			KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D:open("hire" if page=="party" else "party")
			KEY_W,KEY_UP,KEY_S,KEY_DOWN:
				index=posmod(index+(-1 if key in [KEY_W,KEY_UP] else 1),roster().size())
				confirm=false
				countdown=0
			KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:action()
	return true

func middle(y:int,msg:String,color:Color,size:=13):
	h.text_at(150-roundi(h.font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2),y,msg,color,size)

func portrait(tex,x:int,y:int,w:int):
	h.panel(x,y,w+4,w+4,h.TEAL,MINT)
	h.draw_texture_rect(tex,Rect2(x+2,y+2,w,w),false)

func draw_defeat():
	var g=room.game
	var t:float=D.DEFEAT_SECONDS-g.timer
	var fade:=minf(t*1.8,1)
	h.bar(0,0,301,384,Color(0.07,0.07,0.17,0.57*fade))
	# Staggered pixel streaks and sliding letterbox bars settle at five seconds.
	for i in 54:
		var y:=int(fmod(59*i+t*(69+17*(i%4)),404))-15
		var x:=posmod(i*83-y/4,301)
		h.bar(x,y,1,4+i%6,Color(0.64,0.74,0.91,0.4*fade))
	var inset:=roundi(32*fade)
	h.bar(0,0,301,inset,NAVY)
	h.bar(0,384-inset,301,inset,NAVY)
	var top:=55-roundi(184*pow(1.0-minf(t/0.65,1.0),3))
	h.panel(24,top,253,100,NAVY,ALERT)
	h.bar(28,top+4,245,21,RED)
	middle(top+19,"301  /  "+g.team_name+"挑战",h.PAPER)
	middle(top+59,"挑战失败",ALERT,26)
	middle(top+83,"击倒 %d 人    用时 %.1f 秒"%[g.club.size()-g.right,g.elapsed],h.PAPER,14)
	h.bar(28,top+93,roundi(245*t/D.DEFEAT_SECONDS),3,ALERT)
	if g.timer>0:
		middle(372,"本轮无奖励    %d 秒"%ceili(g.timer),DIM)
	else:
		h.panel(51,285,199,36,h.TEAL,h.GOLD)
		middle(309,"按回车返回 301 宿舍",h.PAPER,16)

func dialogue():
	var line=lines[index]
	var id:String=book.data.hero if line[0]=="hero" else line[0]
	var captain:=id=="captain"
	var tex
	var title:String
	if captain:
		title=speaker_club.boss
		tex=boss_tex
	else:
		var p=book.actors[id].profile
		title=p.display_name
		tex=p.portrait
	h.bar(0,0,301,384,Color("16132977"))
	h.panel(8,230,285,144,NAVY,h.GOLD)
	h.bar(13,235,275,23,RED)
	var heading:String="301宿舍  ·  赛后感言" if resume=="recover" else D.TITLES[book.data.chapter]
	h.text_at(21,252,heading,h.PAPER,14)
	h.text_at(248,252,"%d / %d"%[index+1,lines.size()],h.PAPER)
	portrait(tex,19,270,46)
	h.text_at(80,280,title,h.GOLD,15)
	var y:=300
	for part in line[1].split("\n"):
		h.text_at(80,y,part,h.PAPER,12)
		y+=18
	h.bar(18,335,265,1,h.TEAL)
	middle(358,"E / 回车 继续      Esc 跳过本段",MINT)

func header():
	h.bar(0,0,301,384,Color("15132daa"))
	h.panel(7,7,287,370,NAVY,h.GOLD)
	h.text_at(18,31,"301  /  "+("主线" if page=="tasks" else "阵容"),h.GOLD,16)
	h.text_at(133,30,"金币 %d   声望 %d"%[room.game.coins,room.game.fame],h.PAPER,13)
	h.bar(16,40,269,2,h.TEAL)

func tasks():
	header()
	h.text_at(19,64,D.TITLES[book.data.chapter],MINT,16)
	h.text_at(19,86,book.goal(),h.PAPER,13)
	h.text_at(19,106,"目的地  /  "+book.destination(),h.GOLD,13)
	for i in 2:
		var club=D.FACTIONS[index+i]
		var rec=book.data.records.get(club.key,{"wins":0,"losses":0,"best":0})
		var y:=118+62*i
		h.panel(16,y,269,58,h.INK,MINT if rec.wins else h.TEAL)
		h.text_at(24,y+19,club.team+"  ·  "+club.boss,h.PAPER,14)
		h.text_at(198,y+19,"%d 胜 %d 负"%[rec.wins,rec.losses],MINT)
		var line:="首胜  +%d 金币  +%d 声望"%[club.coins,club.fame]
		if rec.wins:line="招募开放   最快 %.1f 秒"%rec.best
		elif index+i>=book.data.chapter and index+i>0:line="先胜%s · 需要 %d 声望"%[D.FACTIONS[index+i-1].team,club.need]
		h.text_at(24,y+42,line,h.GOLD)
	h.text_at(19,260,"↑↓ 翻看战绩   已胜 %d / %d"%[maxi(0,book.data.chapter-1),D.FACTIONS.size()],MINT)
	h.text_at(19,280,"Tab  势力图鉴    首领招式与招募名单",h.GOLD)
	h.panel(18,296,265,33,h.TEAL,MINT)
	middle(318,"R  保存并返回首页",h.PAPER,14)
	middle(354,"T  阵容与招募     Esc  返回",h.GOLD)

func guide():
	var club:Dictionary=D.FACTIONS[index]
	var tips:Array=D.Rivals.TIPS[club.key]
	var won:bool=book.data.records.get(club.key,{}).get("wins",0)>0
	var color:=Color(club.get("color","26799d" if index==0 else "435eac"))
	var trim:=Color(club.get("trim","ffda86"))
	var stats:Dictionary=club.boss_stats if club.has("move") else C.CAPTAIN if index==0 else C.VOLLEY_BOSS
	if not leaders.has(club.key):
		var kit=book.Outfit.new(club) if club.has("move") else room.game.WuKit.new() if index==0 else room.game.VolleyKit.new()
		leaders[club.key]=kit.portrait()
	h.bar(0,0,301,384,Color("15132daa"))
	h.panel(7,7,287,370,NAVY,trim)
	h.text_at(18,30,"301  /  势力图鉴",h.PAPER,15)
	h.text_at(196,29,"◀  %02d / %02d  ▶"%[index+1,D.FACTIONS.size()],trim,12)
	for j in D.FACTIONS.size():
		h.bar(16+j*30,37,26,4,trim if j==index else MINT if book.data.records.get(D.FACTIONS[j].key,{}).get("wins",0) else h.INK)
	h.panel(16,49,269,88,color.darkened(.6),color)
	for j in 5:h.bar(266+j*3,52,2,81,color.darkened(.42))
	h.draw_texture_rect(leaders[club.key],Rect2(24,57,72,72),false)
	h.text_at(107,74,club.boss,h.PAPER,19)
	h.text_at(202,73,"已战胜" if won else "可挑战" if book.data.chapter>index else "未解锁",MINT if won else trim,13)
	h.text_at(107,99,club.team+" · "+("教学楼走廊" if club.key=="relay" else club.area),trim,13)
	h.text_at(107,121,"生命 %d    体力 %d"%[stats.health,stats.stamina],h.PAPER,12)
	h.bar(19,148,4,15,trim)
	h.text_at(29,161,tips[0],trim,15)
	if club.has("wind"):h.text_at(196,161,"蓄力 %.2f 秒"%club.wind,DIM)
	h.text_at(19,183,tips[1],h.PAPER,13)
	h.text_at(19,203,tips[2],MINT,13)
	h.bar(17,214,267,1,h.TEAL)
	h.text_at(19,234,"招募名单" if won else "首胜解锁招募",h.GOLD,13)
	h.text_at(151,234,"首胜 %d 币  %d 声望"%[club.coins,club.fame],DIM)
	var lineup=book.offers.filter(func(o):return o.club==club.key)
	for j in lineup.size():
		var item=lineup[j]
		var x:int=150-lineup.size()*26+52*j
		var hired:bool=item.id in book.data.hired
		var tint:Color=MINT if hired else h.GOLD if item.grade else DIM
		h.panel(x+7,245,38,38,h.INK,tint)
		h.draw_texture_rect(profile(item).portrait,Rect2(x+9,247,34,34),false)
		h.text_at(x+26-item.name.length()*6,298,item.name,h.PAPER)
		var label:String="已招" if hired else D.Rivals.ROLES[j] if club.has("move") else "精英" if item.grade else "普通"
		h.text_at(x+14,316,label,tint)
	h.bar(17,326,267,1,h.TEAL)
	middle(346,"← →  切换队伍      T  查看招募",trim)
	middle(365,"Tab / Esc  返回主线",DIM,12)

func team():
	header()
	var own:=page=="party"
	var list:=roster()
	if own and detail:
		var actor=list[index]
		portrait(actor.profile.portrait,117,59,62)
		middle(151,actor.profile.display_name,h.PAPER,17)
		stats_card(actor,168)
		var state:Dictionary=book.data.growth[actor.vitals.character_id]
		var kind:String=actor.vitals.style.skill.get("kind","")
		if kind!="" and state.tier>0:middle(306,"当前强化  "+Growth.effect(kind,state.tier),h.GOLD)
		middle(331,"↑ ↓ 切换成员",MINT)
		middle(355,"G / Esc  返回阵容",h.GOLD)
		return
	for i in 2:
		var active:=own==(i==0)
		h.panel(17+137*i,49,130,27,h.TEAL if active else h.INK,h.GOLD if active else h.TEAL)
		h.text_at(31+137*i,68,("出战  %d / %d"%[room.party.size()+1,C.PARTY_SIZE]) if i==0 else "成员招募",h.PAPER,14)
	var top:=clampi(index-2,0,maxi(0,list.size()-5))
	for i in range(top,mini(top+5,list.size())):
		var item=list[i]
		var y:=82+38*(i-top)
		var p=item.profile if own else profile(item)
		var color:Color=h.GOLD if i==index else h.TEAL
		h.panel(17,y,260,36,h.INK if i!=index else RED,color)
		portrait(p.portrait,21,y+2,28)
		h.text_at(59,y+(15 if own else 22),p.display_name,h.PAPER,14)
		if own:
			var v=item.vitals
			h.text_at(59,y+29,"Lv.%d"%book.data.growth[v.character_id].level,h.GOLD,11)
			for k in 2:
				var value:float=v.health if k==0 else v.stamina
				var limit:float=v.max_health if k==0 else v.max_stamina
				h.bar(108,y+10+k*10,81,6,NAVY)
				h.bar(108,y+10+k*10,int(81*value/limit),6,ALERT if k==0 else MINT)
			h.text_at(210,y+22,"队长" if item==room.player else "出战" if room.party.has(item) else "替补",MINT if item==room.player or room.party.has(item) else DIM,13)
		else:
			h.text_at(111,y+22,("精英" if item.grade else "普通")+" %d 币"%item.price,h.PAPER)
			h.text_at(212,y+22,"已招" if item.id in book.data.hired else "可招" if book.unlocked(item) else "锁定",MINT if book.unlocked(item) else DIM)
	h.bar(281,83,3,185,h.INK)
	h.bar(281,83+185*top/list.size(),3,185*mini(list.size(),5)/list.size(),h.GOLD)
	var selected=list[index]
	if own:
		var v=selected.vitals
		h.text_at(20,290,"生命 %d/%d    体力 %d/%d"%[v.health,v.max_health,v.stamina,v.max_stamina],h.PAPER,13)
		var skill:String=v.style.skill.get("name","无")
		h.text_at(20,310,skill+"   G 成长",h.GOLD,12)
		var state:Dictionary=book.data.growth[v.character_id]
		h.text_at(181,309,exp_label(state),MINT,11)
		exp_bar(state,181,312,91)
	else:
		if selected.faction.has("move"):
			var stats=D.Rivals.stats(selected.faction,selected.number)
			var role:int=selected.number-2
			h.text_at(20,290,"%s · %s  生命%d 体力%d"%[selected.team,D.Rivals.ROLES[role],stats.health,stats.stamina],h.PAPER,13)
			h.text_at(20,310,D.Rivals.TRAITS[role]+"  ·  PgUp/Dn 翻页",h.GOLD,12)
		else:
			h.text_at(20,290,"%s  ·  %02d 号"%[selected.team,selected.number],h.PAPER,13)
			h.text_at(20,310,"击败后可招募 · PgUp / PgDn 翻页",h.GOLD,13)
	h.bar(17,318,267,1,h.TEAL)
	middle(339,"再按 E 确认支付 %d 金币"%selected.price if confirm else "↑↓ 选择   E "+("出战 / 替补" if own else "招募"),h.PAPER)
	middle(361,"Tab 切页    M 任务    Esc 返回",MINT,12)

func exp_label(state:Dictionary)->String:
	return "EXP  MAX" if state.level==Growth.CAP else "EXP %d/%d"%[state.xp,Growth.need(state.level)]

func exp_bar(state:Dictionary,x:int,y:int,width:int):
	var ratio:=1.0 if state.level==Growth.CAP else float(state.xp)/Growth.need(state.level)
	h.bar(x,y,width,4,h.TEAL)
	h.bar(x,y,roundi(width*ratio),4,h.GOLD)

func stats_card(actor,y:int):
	var v=actor.vitals
	var state:Dictionary=book.data.growth[v.character_id]
	var rules=room.duel.rules
	h.panel(17,y,267,115,NAVY,h.GOLD)
	h.text_at(26,y+17,actor.profile.display_name+"  Lv.%d"%state.level,h.GOLD,13)
	h.text_at(179,y+17,exp_label(state),MINT)
	exp_bar(state,26,y+23,249)
	h.text_at(26,y+43,"生命 %d/%d     体力 %d/%d"%[v.health,v.max_health,v.stamina,v.max_stamina],h.PAPER)
	var punch:=roundi(rules.punch.damage*v.style.punch_power*v.style.basic_power)
	var kick:=roundi(rules.kick.damage*v.style.kick_power*v.style.basic_power)
	h.text_at(26,y+59,"拳 %d   腿 %d   格挡省力 %d%%"%[punch,kick,roundi(Growth.defense(state.level)*100)],h.PAPER)
	h.bar(26,y+66,249,1,h.TEAL)
	h.text_at(26,y+82,v.style.skill.get("name","普通队员")+"   "+("强化 %d/3"%state.tier if v.style.skill else ""),MINT)
	h.text_at(26,y+102,Growth.next_upgrade(v,state),h.GOLD)

func experience_report(t:float):
	var report:Dictionary=book.growth.report
	if report.is_empty():return
	var top:=210 if room.game.phase==room.Match.Phase.CELEBRATE else 108
	h.panel(10,top,281,161,NAVY,h.GOLD)
	h.bar(14,top+4,273,23,RED)
	h.text_at(21,top+21,"参战奖励 +%d EXP"%report.total,h.PAPER,14)
	h.text_at(181,top+21,"LEVEL UP!" if report.up else "战斗经验",h.GOLD,15)
	h.text_at(20,top+42,"击倒 +%d   首领 +%d   任务 +%d"%[report.normal,report.boss,report.task],DIM)
	for i in report.rows.size():
		var row=report.rows[i]
		var y:int=top+60+i*18
		if i%2==0:h.bar(15,y-12,270,17,h.INK)
		h.text_at(20,y,row.name,h.PAPER)
		var change:="Lv.%d"%row.before
		if row.level>row.before:change+=" → %d"%row.level
		h.text_at(65,y,change,h.GOLD if row.level>row.before else DIM)
		h.text_at(141,y,"已满级  +0 EXP" if row.before==Growth.CAP else row.unlock if row.unlock!="" else exp_label(row),MINT,11)
	if report.up and t<2.1:
		for i in 32:
			var a:=i*TAU/32
			var u:=fmod(t*1.4+i*.27,1.0)
			var at:=Vector2(224,top+15)+Vector2(cos(a)*59,sin(a)*23)*(.8+.4*u)
			h.bar(roundi(at.x),roundi(at.y),2,2,Color(h.GOLD,1-u))

func draw():
	match page:
		"story":dialogue()
		"tasks":tasks()
		"guide":guide()
		"party","hire":team()
		"":
			if room.game.phase==room.Match.Phase.CELEBRATE:
				experience_report(C.CELEBRATION-room.game.timer)
			elif room.game.phase==room.Match.Phase.RESULT:
				h.panel(185,49,108,20,NAVY,h.GOLD)
				h.text_at(194,63,"Tab  经验明细",h.GOLD)
				if show_report:experience_report(3)
			elif room.conversation.speaker and not room.conversation.confirming:
				stats_card(room.conversation.speaker,190 if room.conversation.dialogue_offset() else 79)
	if page=="story" and book.data.chapter==1 and room.area=="校园广场" and book.growth.report.get("task",0)>0:
		h.panel(60,192,181,26,NAVY,h.GOLD)
		middle(210,"集结完成 · 全队 +%d EXP"%book.growth.report.task,h.GOLD)
	if countdown>0 or not book.saved or room.social.save_error:
		h.panel(10,321,281,26,RED,h.GOLD)
		middle(340,notice if countdown>0 else "存档失败，请检查磁盘并重试",h.PAPER)

func tracker():
	if not book.tracking:return
	h.panel(4,30,293,21,NAVY,h.TEAL)
	h.text_at(10,45,"M 主线",MINT)
	h.text_at(55,45,book.goal(),h.PAPER)
	h.text_at(248,45,"T 队伍",h.GOLD)
