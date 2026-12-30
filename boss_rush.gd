extends "res://football.gd"

const Records=preload("res://challenge_records.gd")
const CLASSIC:=[C.VOLLEY_NAME,C.CAPTAIN_NAME]
var rounds:=CLASSIC.duplicate()
var portraits:Array[Texture2D]=[]
const HEAL:=50.0
const INTERVAL:=2.2
var rules:=preload("res://combat/duel.tres")
var round_index:=0
var defeated:=0
var total:=0.0
var record_note:=""
var rival:F

func _init(host):
	# A standalone challenge has no campus wallet.
	room=host

func begin_round():
	if room.nine and round_index==0:
		portraits.append(VolleyKit.new().portrait())
		portraits.append(WuKit.new().portrait())
		for data in Rivals.CLUBS:
			rounds.append(data.boss)
			portraits.append(Outfit.new(data).portrait())
	volley=round_index==0
	captain_name=rounds[round_index]
	venue=Rivals.CLUBS[round_index-CLASSIC.size()] if round_index>=CLASSIC.size() else {}
	pin=RivalMove.new(venue) if not venue.is_empty() else Spike.new(room.outdoor) if volley else Pin.new()
	spawn(true)
	var npc=club[0]
	var multiplier:float=Records.SCALE[room.difficulty]
	npc.v.max_health*=multiplier
	npc.v.health=npc.v.max_health
	npc.v.stamina=npc.v.max_stamina
	npc.v.changed.emit()
	var p=room.player
	enlist(p,p.vitals,p.sprite,p.profile.combat_sheet,1,0)
	enlist(npc.body,npc.v,npc.sprite,npc.sprite.texture,2,0)
	hero=fighters[0]
	rival=fighters[1]
	# Solo fights need more warning than a full squad. Keep hard mode faster.
	if not venue.is_empty():rival.rules.rival_windup_bonus=rules.rival_windup_bonus*[1.0,.85,.5][room.difficulty]
	rival.power=multiplier
	pin.boss=rival
	hero.body.position=Vector2(548,440)
	rival.body.position=Vector2(732,440)
	hero.body.velocity=Vector2.ZERO
	focus=hero.body
	phase=Phase.READY
	timer=C.COUNTDOWN
	elapsed=0
	guard=false
	pending=0
	buffer=0
	running=false
	left=1
	right=1

func tick(dt:float):
	if phase==Phase.RESULT:return
	if phase==Phase.CELEBRATE:
		timer-=dt
		if timer<=0:
			cleanup()
			for npc in club:
				npc.bar.free()
				npc.body.free()
				npc.v.free()
			club.clear()
			round_index+=1
			var v=room.player.vitals
			v.health=minf(v.max_health,v.health+HEAL)
			v.stamina=v.max_stamina
			v.changed.emit()
			begin_round()
		return
	super(dt)

func finish():
	# Keep both poses on the field through the intermission or final score.
	total+=elapsed
	pin.reset()
	guard=false
	pending=0
	for f in fighters:
		f.tech.stop_buff(f)
		f.fx.hide()
		f.sprite.skew=0
		f.sprite.offset=Vector2.ZERO
		f.sprite.modulate=Color.WHITE
		f.sprite.frame=f.facing*24+(21 if f.health<=0 else 0)
		f.body.velocity=Vector2.ZERO
	if left>0:
		defeated+=1
		if defeated<rounds.size():
			timer=INTERVAL
			phase=Phase.CELEBRATE
			return
		record_note=Records.record(hero.vitals.character_id,room.difficulty,total,room.record_path)
	phase=Phase.RESULT

func draw_course(h,y:int):
	for i in portraits.size():
		var x:=17+30*i
		var active:=i==defeated
		var won:=i<defeated
		h.panel(x,y,27,27,h.INK,h.GOLD if active else h.TEAL)
		h.draw_texture_rect(portraits[i],Rect2(x+2,y+2,23,23),false,Color.WHITE if active else Color("998e9b"))
		if won:
			h.bar(x+2,y+2,23,23,Color("14183488"))
			for k in 4:h.bar(x+6+k,y+13+k,2,3,Color("81edcb"))
			for k in 10:h.bar(x+10+k,y+17-k,2,3,Color("81edcb"))
		if active:h.bar(x+2,y+29,23,2,h.GOLD)

func draw(h):
	var offset:Vector2=room.get_viewport().canvas_transform.origin
	h.panel(7,6,287,26,h.INK,h.GOLD)
	h.text_at(16,24,"连战 %d/%d"%[round_index+1,rounds.size()],h.GOLD,14)
	h.text_at(102,24,captain_name,h.PAPER,14)
	var seconds:=total+(elapsed if phase in [Phase.READY,Phase.PLAY] else 0.0)
	h.text_at(232,24,"%02d:%02d"%[int(seconds)/60,int(seconds)%60],h.PAPER,14)
	match phase:
		Phase.READY:
			h.panel(35,45,231,61,h.INK,h.GOLD)
			h.draw_texture(portrait,Vector2(42,51))
			h.text_at(100,69,captain_name,h.PAPER,16)
			h.text_at(100,91,venue.move if not venue.is_empty() else "暴力炸" if volley else "霸王骑乘",h.GOLD,14)
			if room.nine:
				draw_course(h,231)
				var key:String=venue.key if not venue.is_empty() else "volley" if volley else "football"
				var hint:String=Rivals.TIPS[key][2] if key!="football" else "单挑无人救援，保持距离避开抓取。"
				if key=="kitchen":hint="蓄力时打出62伤害，就能打断加餐。"
				if key=="finals":hint="单挑只有一枚印章，看到落点就冲出去。"
				h.panel(16,279,269,31,h.INK,h.GOLD)
				h.text_at(25,299,hint,h.PAPER,13)
			h.text_at(229,86,str(maxi(1,ceili(timer))),h.GOLD,29)
			h.panel(21,318,259,46,h.INK,h.TEAL)
			h.text_at(33,336,"J 出拳   K 踢腿   L 防御   I 技能",h.PAPER)
			h.text_at(33,354,"Shift 奔跑   Esc 暂停  ·  "+Records.LEVELS[room.difficulty],h.GOLD)
		Phase.PLAY:
			pin.draw(h,offset)
			var pos:=rival.body.position+offset
			if not Rect2(8,52,285,331).has_point(pos):
				var diff:=rival.body.position-hero.body.position
				var arrow:=("→" if diff.x>0 else "←") if absf(diff.x)>absf(diff.y) else ("↓" if diff.y>0 else "↑")
				h.panel(99,337,103,24,h.INK,h.GOLD)
				h.text_at(110,354,arrow+" "+captain_name,h.PAPER,14)
		Phase.CELEBRATE:
			h.panel(29,121,243,110,h.INK,h.GOLD)
			h.text_at(95,151,"第%d战胜利"%(round_index+1),h.GOLD,22)
			h.text_at(43,181,"生命 +50  ·  体力回满  ·  保留怒气",h.PAPER)
			h.text_at(90,211,"下一战   "+rounds[round_index+1],h.GOLD,16)
			if room.nine:draw_course(h,248)
