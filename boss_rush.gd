extends "res://football.gd"

const Records=preload("res://challenge_records.gd")
const ROUNDS:=[C.VOLLEY_NAME,C.CAPTAIN_NAME]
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
	volley=round_index==0
	captain_name=ROUNDS[round_index]
	pin=Spike.new(room.outdoor) if volley else Pin.new()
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
		if defeated<ROUNDS.size():
			timer=INTERVAL
			phase=Phase.CELEBRATE
			return
		record_note=Records.record(hero.vitals.character_id,room.difficulty,total,room.record_path)
	phase=Phase.RESULT

func draw(h):
	var offset:Vector2=room.get_viewport().canvas_transform.origin
	h.panel(7,6,287,26,h.INK,h.GOLD)
	h.text_at(16,24,"连战 %d/%d"%[round_index+1,ROUNDS.size()],h.GOLD,14)
	h.text_at(102,24,captain_name,h.PAPER,14)
	var seconds:=total+(elapsed if phase in [Phase.READY,Phase.PLAY] else 0.0)
	h.text_at(232,24,"%02d:%02d"%[int(seconds)/60,int(seconds)%60],h.PAPER,14)
	match phase:
		Phase.READY:
			h.panel(35,45,231,61,h.INK,h.GOLD)
			h.draw_texture(portrait,Vector2(42,51))
			h.text_at(100,69,captain_name,h.PAPER,16)
			h.text_at(100,91,"暴力炸" if volley else "霸王骑乘",h.GOLD,14)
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
			h.text_at(95,151,"第一战胜利",h.GOLD,22)
			h.text_at(43,181,"生命 +50  ·  体力回满  ·  保留怒气",h.PAPER)
			h.text_at(90,211,"下一战   "+ROUNDS[round_index+1],h.GOLD,16)
