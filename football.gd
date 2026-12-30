extends RefCounted

const C=preload("res://campus_rules.gd")
const Kit=preload("res://club_kit.gd")
const WuKit=preload("res://wu_kit.gd")
var portrait:Texture2D
const VolleyKit=preload("res://volley_kit.gd")
const Spike=preload("res://volley_spike.gd")
const Pin=preload("res://wu_pin.gd")
var pin=Pin.new()
var volley:=false
var venue:Dictionary={}
const RivalMove=preload("res://rival_move.gd")
const Outfit=preload("res://rival_kit.gd")
const Rivals=preload("res://campus_rivals.gd")
var rosters:={}
var team_name:="足球队"
var captain_name:=C.CAPTAIN_NAME
const Party=preload("res://campus_party.gd")
const Stats=preload("res://campus_vitals.gd")
const Bar=preload("res://combat/status_bar.gd")
const F=preload("res://combat/fighter.gd")
enum Phase {IDLE, TALK, READY, PLAY, CELEBRATE, RESULT, DEFEAT}
var searched:={}
var loot_total:=0
var last_gain:=0
var gain_time:=0.0
var phase:=Phase.IDLE
var room
var club:=[]
var fighters:Array[F]=[]
var elapsed:=0.0
var timer:=0.0
var clock:=0.0
var left:=0
var right:=0
var prize:=C.COINS
var renown:=C.FAME
var drops:=true
var coins:=0
var fame:=0
var saved:=true
var guard:=false
var running:=false
var pending:=0
var buffer:=0.0
var reward_path:=C.SAVE
var hero:F
var focus:CharacterBody2D
var shared_target:F
var assignments:={}
var sideline:=preload("res://campus_sideline.gd").new()

func _init(host):
	room=host
	read_wallet()

func read_wallet():
	var file:=ConfigFile.new()
	if file.load(reward_path)==OK:
		coins=file.get_value("campus","coins",0)
		fame=file.get_value("campus","fame",0)

func spawn(captain_only:=false):
	var custom:=not venue.is_empty()
	portrait=Outfit.new(venue).portrait() if custom else VolleyKit.new().portrait() if volley else WuKit.new().portrait()
	var size:=C.VOLLEY_HOMES.size() if volley else C.CLUB_SIZE
	if custom:size=venue.line.size()
	for i in (1 if captain_only else size):
		var body:=Party.pawn(10)
		room.add_child(body)
		var sprite:=Sprite2D.new()
		sprite.texture=Outfit.new(venue).make(i+1) if custom else VolleyKit.new().make(i+1) if volley else (WuKit.new().make(1) if i==0 else Kit.new().make(i+1))
		sprite.position.y=-12
		sprite.hframes=24
		sprite.vframes=4
		body.add_child(sprite)
		var id:=C.CAPTAIN_ID if i==0 else StringName("soccer_%d"%i)
		if volley:id=C.VOLLEY_ID if i==0 else StringName("volleyball_%d"%i)
		if custom:id=StringName("rival_%s_%02d"%[venue.key,i+1])
		var data:=Stats.new(id,null,100,body)
		room.add_child(data)
		var cfg:Dictionary=C.CAPTAIN if i==0 else C.MEMBER
		if volley:cfg=C.VOLLEY_BOSS if i==0 else C.VOLLEY_MEMBER
		if custom:cfg=Rivals.stats(venue,i+1)
		data.style.merge(cfg,true)
		data.max_health=cfg.health
		data.max_stamina=cfg.stamina
		data.current_team=2
		var bar:=Bar.new()
		bar.compact_when_idle=custom
		var title:String=captain_name if i==0 else "%02d号"%(i+1)
		if custom and i>0:title=Rivals.NAMES[venue.key][i-1]
		bar.bind(data,title)
		room.bars[0].get_parent().add_child(bar)
		var home:Vector2=C.CAPTAIN_HOME if i==0 else Vector2(240+(i-1)%5*200,250+(i-1)/5*245)
		if volley:home=C.VOLLEY_HOMES[i]
		if custom:home=venue.home if i==0 else lineup(2,i)
		club.append({"body":body,"sprite":sprite,"v":data,"bar":bar,"home":home})

func visit(on_pitch:bool):
	for npc in club:
		npc.body.hide()
		npc.bar.hide()
	club=[]
	if not on_pitch:return
	volley=room.area=="室内排球场"
	team_name="排球队" if volley else "足球队"
	captain_name=C.VOLLEY_NAME if volley else C.CAPTAIN_NAME
	pin=Spike.new(room.outdoor) if volley else Pin.new()
	if not venue.is_empty():
		team_name=venue.team
		captain_name=venue.boss
		pin=RivalMove.new(venue)
	if rosters.has(room.area):
		club=rosters[room.area].club
		portrait=rosters[room.area].portrait
	else:
		spawn()
		rosters[room.area]={"club":club,"portrait":portrait}
	for npc in club:
		npc.body.show()
		npc.bar.show()
		npc.body.position=room.ORIGIN+npc.home
		npc.sprite.frame=0
		npc.v.health=npc.v.max_health
		npc.v.stamina=npc.v.max_stamina
		npc.v.rage=0
		npc.v.changed.emit()

func near_captain()->bool:
	return not club.is_empty() and room.player.position.distance_to(club[0].body.position)<39

func wander(dt:float):
	clock+=dt
	for i in club.size():
		var npc=club[i]
		var t:=clock*0.7+i*2.5
		var offset:=Vector2(sin(t),cos(1.7*t))*(12 if i==0 else 54)
		if not venue.is_empty():offset=offset.limit_length(6 if i==0 else 10)
		var body:CharacterBody2D=npc.body
		var step:Vector2=(room.ORIGIN+npc.home+offset-body.position).limit_length(22*dt*npc.v.style.speed)
		if i==0 and near_captain():step=Vector2.ZERO
		if venue.is_empty():body.position+=step
		else:body.move_and_collide(step)
		var face:=(2 if step.x>0 else 3) if absf(step.x)>absf(step.y) else (1 if step.y<0 else 0)
		npc.sprite.frame=face*24+(2+int(clock*7)%2 if step.length()>0.01 else 0)

func requirement()->String:
	if room.party.size()+1!=C.PARTY_SIZE:return "请先集齐 %d 人再挑战"%C.PARTY_SIZE
	if room.campaign and not room.campaign.allowed():return "请先完成前一章"
	for a in room.party.keys()+[room.player]:
		if a.vitals.health<=0:return "有人倒地，请回宿舍休息"
	return ""

func input(event:InputEventKey,key:int):
	if phase==Phase.PLAY:
		if key==KEY_L:guard=event.pressed
		if pin.locked(hero):
			pending=0
			return
		if event.pressed and key in [KEY_J,KEY_K,KEY_I]:
			pending=key
			buffer=0.14
		return
	if not event.pressed:return
	match phase:
		Phase.IDLE:
			if key==KEY_E and near_captain():
				room.player.running=false
				C.stride(room.player.sprite,0,0,false)
				room.player.set_physics_process(false)
				phase=Phase.TALK
		Phase.TALK:
			if key in [KEY_ESCAPE,KEY_E]:
				phase=Phase.IDLE
				room.player.set_physics_process(true)
			elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and requirement()=="":
				start()
		Phase.DEFEAT:
			if timer<=0 and key in [KEY_ENTER,KEY_KP_ENTER]:
				room.travel("301宿舍")
		Phase.RESULT:
			if key==KEY_E:search()
			elif key in [KEY_ENTER,KEY_KP_ENTER]:
				phase=Phase.IDLE
				room.travel("校园广场")

func lineup(side:int,index:int)->Vector2:
	var point:Vector2=venue.line[index]
	if side==2:point.x=room.outdoor.bounds.x-point.x
	return point

func enlist(body:CharacterBody2D,v,view:Sprite2D,sheet:Texture2D,side:int,index:int):
	v.knockout_only=true
	v.battle_side=side
	v.set_combat(true)
	view.hide()
	body.collision_layer=2
	body.collision_mask=3
	if not venue.is_empty():
		body.position=room.ORIGIN+lineup(side,index)
	elif volley:
		body.position=room.ORIGIN+Vector2(74 if side==1 else 466,[178,262,346,496,580,664][index])
	else:
		body.position=room.ORIGIN+Vector2(230 if side==1 else 1050,440+(index-((C.PARTY_SIZE if side==1 else C.CLUB_SIZE)-1)*0.5)*54)
	# Use the existing opponent windup cue without the dorm damage handicap.
	var rules=room.duel.rules
	if not venue.is_empty() and side==2:
		# Captains match player timings. Followers telegraph a little longer.
		rules=rules.duplicate()
		rules.rival_windup_bonus=0.0 if index==0 else Rivals.MEMBER_WINDUP
		if index==0:v.rage=Rivals.OPENING_RAGE
	var f:=F.new(body,rules,side==2,v)
	f.power=1.0
	f.sprite.texture=sheet
	f.facing=2 if side==1 else 3
	f.display()
	fighters.append(f)

func start():
	if room.campaign:room.campaign.growth.begin_battle()
	phase=Phase.READY
	timer=C.COUNTDOWN
	elapsed=0
	guard=false
	pending=0
	left=C.PARTY_SIZE
	right=club.size()
	var p=room.player
	enlist(p,p.vitals,p.sprite,p.profile.combat_sheet,1,0)
	hero=fighters[0]
	focus=p
	for a in room.party:
		enlist(room.party[a],a.vitals,a,a.profile.combat_sheet,1,fighters.size())
	for i in club.size():
		var npc=club[i]
		enlist(npc.body,npc.v,npc.sprite,npc.sprite.texture,2,i)
		if i==0:pin.boss=fighters.back()
	sideline.setup(room.outdoor,fighters,room.squad if not venue.is_empty() else null)

func attackable(f:F,other:F)->bool:
	return other.team!=f.team and other.vitals.can_act() and not other.vitals.invulnerable and other.state not in [F.State.DOWN,F.State.RISE]

func nearest(f:F)->F:
	var target:F
	var best:=INF
	for other in fighters:
		if not attackable(f,other):continue
		var dist:=f.body.position.distance_squared_to(other.body.position)
		if dist<best:
			target=other
			best=dist
	return target

func rescuing(f:F)->bool:
	return venue.is_empty() and not volley and pin.stage==pin.Stage.HOLD and f.team==1 and f!=hero and f!=pin.target and attackable(f,pin.boss) and f.body.position.distance_to(pin.boss.body.position)<=C.RESCUE_RADIUS

# Pick one shared opponent before anyone moves. A small bias keeps the team
# committed when two opponents trade places or get knocked back a few pixels.
func plan_team():
	assignments.clear()
	var allies:Array[F]=[]
	for f in fighters:
		if f.team!=1 or f==hero or not f.vitals.can_act() or pin.locked(f):continue
		if rescuing(f):assignments[f]=pin.boss
		else:allies.append(f)
	var best:=INF
	var next:F
	for foe in fighters:
		if not attackable(hero,foe):continue
		if foe.health>=minf(foe.vitals.max_health,C.VOLLEY_MEMBER.health if volley else C.MEMBER.health):continue
		var closest:=INF
		var support:=0
		for ally in allies:
			var distance:=ally.body.position.distance_to(foe.body.position)
			closest=minf(closest,distance)
			if distance<=C.ASSIST_RADIUS:support+=1
		if support==0:continue
		var score:=minf(foe.health,100)*1.6+closest*0.55-support*9
		if foe==shared_target:score-=12
		if score<best:
			best=score
			next=foe
	shared_target=next
	for ally in allies:
		var local_enemy:=nearest(ally)
		if not local_enemy:continue
		var pos:=ally.body.position
		var gap:=pos.distance_to(local_enemy.body.position)
		var limit:=minf(C.ASSIST_RADIUS,gap+C.FOCUS_DETOUR)
		if gap<=ally.reach(ally.rules.kick)-1:
			limit=minf(limit,ally.reach(ally.rules.kick)-1)
		if next and pos.distance_to(next.body.position)<=limit:
			assignments[ally]=next
		else:
			# A separated teammate still finishes nearby wounded opponents.
			var pick:=local_enemy
			var cost:=INF
			for foe in fighters:
				if not attackable(ally,foe):continue
				var distance:=pos.distance_to(foe.body.position)
				if distance>limit:continue
				var score:=distance+minf(foe.health,70)*1.5
				if score<cost:
					cost=score
					pick=foe
			assignments[ally]=pick

func bot_move(f:F,enemy:F,dt:float):
	var delta:=enemy.body.position-f.body.position
	var dir:=delta.normalized()
	var drive:=Vector2.ZERO
	if f.ready_to_move():
		if not venue.is_empty() and f.team==1 and pin.stage==pin.Stage.WARN and pin.boss:
			if venue.key=="kitchen" and f.body.position.distance_to(pin.origin)<=80:
				enemy=pin.boss
				delta=pin.origin-f.body.position
				dir=delta.normalized()
			elif venue.key!="kitchen" and pin.covers(f.body.position) and pin.enemy(f) and f.stamina>4 and pin.elapsed>=.16:
				# Guard toward the caster, even if the marker is under our own feet.
				f.face(pin.origin-f.body.position)
				f.enter(F.State.GUARD)
				f.move_body(Vector2.ZERO,0,dt)
				return
		if f.team==1 and not venue.is_empty() and f.state==F.State.GUARD:f.enter(F.State.FREE)
		f.face(delta)
		if f==pin.boss:
			var guarding:=f.state==F.State.GUARD
			if f.state==F.State.GUARD:f.enter(F.State.FREE)
			if pin.begin(fighters):return
			if enemy.state in [F.State.WINDUP,F.State.ACTIVE] and delta.length()<28 and f.stamina>6 and (guarding or f.cooldown>0):
				f.enter(F.State.GUARD)
				f.move_body(Vector2.ZERO,0,dt)
				return
		var rescue:=rescuing(f)
		if not rescue and f.tech.wants(f,enemy):
			f.tech.begin(f)
		else:
			var kick:bool=not f.tech.dancing() and f.stamina>f.vitals.common.kick_cost*f.style.kick_cost and ((f==pin.boss and not volley and venue.is_empty()) or delta.length()>22 or int(f.clock*3)%2==0)
			if rescue:
				kick=delta.length()>f.reach(f.rules.punch)-1 and f.stamina>f.vitals.common.kick_cost*f.style.kick_cost
			var move=f.rules.kick if kick else f.rules.punch
			if not f.clear_path(enemy):
				drive=room.squad.detour(f.body.position,enemy.body.position)
			elif delta.length()<=f.reach(move)-1 and (f.team!=1 or absf(delta.cross(f.DIR[f.facing]))<=move.half_width):
				f.attack(move)
			else:drive=dir
			for mate in fighters:
				if mate==f or mate.team!=f.team or mate.vitals.downed:continue
				var gap:=mate.body.position-f.body.position
				if gap.length()<25:
					drive-=gap.normalized()*(25-gap.length())/18
					if dir.dot(gap)>0 and absf(dir.cross(gap))<10:
						drive+=dir.orthogonal()*(1 if dir.cross(gap)>0 else -1)
	f.move_body(drive.limit_length(),f.rules.rival_speed,dt)

func control(dt:float,enemy:F):
	var axis:=Input.get_vector("west","east","north","south")
	if hero.ready_to_move():
		hero.face(enemy.body.position-hero.body.position)
		hero.enter(F.State.GUARD if guard and hero.stamina>0 else F.State.FREE)
		if guard:pending=0
		if pending==KEY_I:
			hero.tech.begin(hero)
			pending=0
		elif pending and hero.attack(hero.rules.punch if pending==KEY_J else hero.rules.kick):pending=0
	buffer-=dt
	if buffer<=0:pending=0
	running=(room.outdoor.field or venue.get("key")=="hoops") and hero.state==F.State.FREE and axis!=Vector2.ZERO and Input.is_key_pressed(KEY_SHIFT) and hero.stamina>0
	if running:hero.face(axis)
	hero.move_body(axis,room.player.SPEED*(C.RUN if running else 1.0),dt)
	if running and hero.walking:
		hero.vitals.damage(0,hero.vitals.max_stamina*C.DRAIN*dt)
		if hero.stamina<=0:running=false

func contacts():
	var hits:=[]
	for f in fighters:
		if f.state not in [F.State.ACTIVE,F.State.SPECIAL]:continue
		var single:F
		for target in fighters:
			if target.vitals.invulnerable or target.state in [F.State.DOWN,F.State.RISE] or not f.in_range(target):continue
			if f.sweeping() or (f.state==F.State.SPECIAL and f.tech.kind in ["gold","dunk"]):
				hits.append([f,target])
			elif assignments.get(f)==target:
				single=target
				break
			elif not single or f.body.position.distance_to(target.body.position)<f.body.position.distance_to(single.body.position):
				single=target
		if single:hits.append([f,single])
	for hit in hits:
		var f:F=hit[0]
		var victim:F=hit[1]
		if not victim.vitals.can_act():continue
		if f.strike==f.tech.hit:f.tech.victims[victim.vitals.character_id]=true
		f.connected=true
		victim.take_hit(f,true)

func tick(dt:float):
	if phase==Phase.DEFEAT:
		timer=maxf(0,timer-dt)
		if timer<0.000001:timer=0
		return
	if phase==Phase.CELEBRATE:
		timer=maxf(0,timer-dt)
		if timer<0.000001:
			explore()
			return
		for i in fighters.size():
			var f:=fighters[i]
			if f.vitals.downed:continue
			var t:=C.CELEBRATION-timer+i*0.07
			var jump:=maxf(0,sin(t*TAU*1.6))
			f.sprite.offset.y=-roundf(jump*12)
			f.sprite.frame=14+int(jump>0.35)
		return
	if phase==Phase.RESULT:
		clock+=dt
		gain_time=maxf(0,gain_time-dt)
		return
	if phase==Phase.IDLE:
		if not club.is_empty():wander(dt)
		return
	if phase==Phase.READY:
		timer-=dt
		if timer<=0:phase=Phase.PLAY
		return
	if phase!=Phase.PLAY:return
	elapsed+=dt
	plan_team()
	for f in fighters:
		if pin.locked(f):
			if f==hero:
				running=false
				pending=0
			continue
		f.tick(dt)
		if not f.vitals.can_act():continue
		var enemy:F=assignments[f] if assignments.has(f) else nearest(f)
		if not enemy:continue
		if f==hero:control(dt,enemy)
		else:bot_move(f,enemy,dt)
	contacts()
	pin.advance(dt)
	left=0
	right=0
	focus=null
	for f in fighters:
		if f.health<=0 and not f.vitals.downed:
			f.tech.stop_buff(f)
			f.vitals.downed=true
			f.body.collision_layer=0
			f.enter(F.State.DOWN,0.6)
			if f.team==1 and f!=hero:sideline.retire(f)
		if not f.vitals.downed:
			if f.team==1:
				left+=1
				if not focus:focus=f.body
			else:right+=1
		C.stride(f.sprite,f.facing,f.clock,false)
		f.display()
		if not volley and f==pin.boss and f.walking and f.state==F.State.FREE:
			C.stride(f.sprite,f.facing,f.clock,true)
		if f==hero and running and f.state==F.State.FREE:C.stride(f.sprite,f.facing,f.clock,true)
	pin.pose()
	# Settle before a simultaneous return can reverse an elimination.
	if left==0 or right==0:
		finish()
		return
	left+=sideline.advance(dt)

func finish():
	sideline.clear()
	assignments.clear()
	shared_target=null
	pin.reset()
	searched.clear()
	loot_total=0
	gain_time=0
	running=false
	if room.campaign:room.campaign.settle(left>0)
	if left>0 or room.campaign:
		if left>0 and not room.campaign:
			coins+=C.COINS
			fame+=C.FAME
			save_rewards()
		phase=Phase.CELEBRATE if left>0 else Phase.DEFEAT
		timer=C.CELEBRATION if left>0 else room.campaign.D.DEFEAT_SECONDS
		for f in fighters:
			f.tech.stop_buff(f)
			f.fx.hide()
			f.body.velocity=Vector2.ZERO
			f.sprite.modulate=Color.WHITE
			f.sprite.skew=0
			f.sprite.offset=Vector2.ZERO
			f.sprite.frame=21 if f.vitals.downed else (14 if left>0 else f.facing*24)
	else:
		explore()

func save_rewards():
	if room.campaign:
		room.campaign.save()
		saved=room.campaign.saved
		return
	var file:=ConfigFile.new()
	file.set_value("campus","coins",coins)
	file.set_value("campus","fame",fame)
	saved=file.save(reward_path)==OK

func explore():
	# Restore walking controls without moving the defeated club or resetting HP.
	cleanup()
	for npc in club:
		npc.sprite.frame=21 if npc.v.health<=0 else 0
	phase=Phase.RESULT
	room.player.set_physics_process(true)

func closest_loot()->int:
	if left<=0 or not drops:return -1
	var best:=-1
	var distance:=INF
	for i in club.size():
		if searched.has(i) or club[i].v.health>0:continue
		var gap:float=room.player.position.distance_to(club[i].body.position)
		if gap<distance:
			best=i
			distance=gap
	return best

func search():
	var i:=closest_loot()
	if i<0 or room.player.position.distance_to(club[i].body.position)>C.LOOT_RADIUS:return
	searched[i]=true
	last_gain=C.CAPTAIN_LOOT if i==0 else C.MEMBER_LOOT
	loot_total+=last_gain
	coins+=last_gain
	gain_time=1.1
	save_rewards()

func cleanup():
	sideline.clear()
	assignments.clear()
	shared_target=null
	pin.reset()
	for f in fighters:
		f.tech.stop_buff(f)
		f.vitals.drawing_socks=false
		f.vitals.knockout_only=false
		f.vitals.downed=false
		f.vitals.battle_side=0
		f.vitals.combat_sprite=null
		f.vitals.set_combat(false)
		f.sprite.free()
		f.body.collision_layer=1 if f==hero else 0
		f.body.collision_mask=1
	for npc in club:npc.sprite.show()
	for a in room.party:a.show()
	room.player.sprite.show()
	fighters.clear()
	hero=null
	focus=null
	phase=Phase.IDLE

func draw(h):
	match phase:
		Phase.IDLE:
			if near_captain():
				h.panel(66,315,169,27,h.TEAL,h.GOLD)
				h.text_at(84,334,"按 E 与"+(captain_name if not venue.is_empty() else team_name+"长")+"交谈",h.PAPER,14)
		Phase.TALK:
			h.panel(13,105,275,173,h.INK,h.GOLD)
			h.panel(25,117,54,54,h.TEAL,h.GOLD)
			h.draw_texture(portrait,Vector2(28,120))
			h.text_at(90,137,captain_name+"  /  "+team_name+("长" if venue.is_empty() else ""),h.GOLD,16)
			h.text_at(90,161,"团队挑战   %d vs %d"%[C.PARTY_SIZE,club.size()],h.PAPER,14)
			var hint:String="暴力炸 · 蓄力时击中队长可打断" if volley else "霸王骑乘 · 击中队长可救下队友"
			if not venue.is_empty():hint=venue.move+" · "+venue.hint
			h.text_at(28,197,hint,h.PAPER,14)
			h.text_at(28,218,"舍友休息至 50 血返场，场上无人即负",h.PAPER,12)
			h.text_at(28,243,"回车 · 挑战"+team_name if requirement()=="" else requirement(),h.GOLD,15)
			h.text_at(28,264,"E 返回",h.PAPER)
		Phase.READY:
			h.panel(59,146,183,86,h.INK,h.GOLD)
			h.text_at(82,174,"301  VS  "+team_name,h.PAPER,17)
			h.text_at(140,215,str(ceili(timer)),h.GOLD,33)
		Phase.PLAY:
			sideline.draw(h,room.get_viewport().canvas_transform.origin)
			pin.draw(h,room.get_viewport().canvas_transform.origin)
			h.panel(45,4,211,26,h.INK,h.GOLD)
			h.text_at(57,22,"301  %d"%left,Color("ffac66"),14)
			h.text_at(130,22,"%02d:%02d"%[int(elapsed)/60,int(elapsed)%60],h.PAPER,14)
			h.text_at(185,22,"%d "%right+team_name,Color("6bdce4"),14)
			if hero.vitals.downed:
				h.panel(96,30,109,20,h.TEAL,h.INK)
				h.text_at(105,44,"已淘汰 · 观战中",h.PAPER)
		Phase.CELEBRATE:draw_victory(h)
		Phase.DEFEAT:room.campaign.ui.draw_defeat()
		Phase.RESULT:draw_exploration(h)

func draw_victory(h):
	var t:=C.CELEBRATION-timer
	var colors:=[h.GOLD,h.PAPER,Color("65e4db"),Color("ff7a52")]
	for i in 88:
		var y:=int(fmod(i*79+t*(74+i%7*12),440))-44
		var x:=int(i*67%301+sin(t*4+i)*10)
		h.bar(x,y,2+int(sin(t*10+i)>0)*2,3,colors[i%4])
	var y:=32-roundi(130*pow(maxf(0,1-t*3),3))
	h.panel(25,y,251,84,h.INK,h.GOLD)
	h.text_at(77,y+34,"301  胜利！",h.GOLD,26)
	h.text_at(67,y+54,"击倒 %d 人   用时 %.1f 秒"%[club.size()-right,elapsed],h.PAPER,14)
	h.text_at(56,y+73,"金币 +%d    校园声望 +%d"%[prize,renown],h.GOLD,14)
	for x in [48,251]:
		var r:=4+roundi(2*sin(t*9))
		h.bar(x-r,y+24,2*r+1,1,h.GOLD)
		h.bar(x,y+24-r,1,2*r+1,h.PAPER)
	h.bar(28,y+81,roundi(245*timer/C.CELEBRATION),2,h.GOLD)

func draw_exploration(h):
	var offset:Vector2=room.get_viewport().canvas_transform.origin
	var i:=closest_loot()
	if left>0 and drops:
		for j in club.size():
			if searched.has(j):continue
			var pos:Vector2=club[j].body.position+offset
			var x:=roundi(pos.x)
			var y:=roundi(pos.y)-20+roundi(2*sin(clock*5+j))
			h.panel(x-5,y-5,11,11,h.GOLD,h.PAPER)
			h.bar(x,y-2,1,5,h.INK)
	h.panel(8,5,285,41,h.INK,h.GOLD)
	h.text_at(17,21,"胜利" if left else "失败",h.GOLD,14)
	h.text_at(60,21,"击倒 %d   用时 %.1f 秒   剩余 %d : %d"%[club.size()-right,elapsed,left,right],h.PAPER)
	var info:="本轮无奖励"
	if left:
		info="金币 %d   搜刮 %d/%d (+%d)   声望 +%d"%[coins,searched.size(),club.size(),loot_total,renown]
		if not drops:info="再战奖励 +%d    金币 %d    声望 %d"%[prize,coins,fame]
	h.text_at(17,38,info if saved else "奖励存档写入失败",h.GOLD)
	var prompt:="回车返回校园广场"
	if i>=0:
		var diff:Vector2=club[i].body.position-room.player.position
		if diff.length()<=C.LOOT_RADIUS:
			prompt="E 搜刮"+("队长" if i==0 else club[i].bar.title)+"   ·   "+prompt
		else:
			var arrow:=("→" if diff.x>0 else "←") if absf(diff.x)>absf(diff.y) else ("↓" if diff.y>0 else "↑")
			prompt=arrow+" 金币 %d   ·   "%int(diff.length())+prompt
	elif left and drops:prompt="已搜刮完毕   ·   "+prompt
	h.panel(16,350,269,27,h.TEAL,h.GOLD)
	h.text_at(150-int(h.font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x/2),369,prompt,h.PAPER,13)
	if gain_time>0:
		h.panel(109,310,83,23,h.INK,h.GOLD)
		h.text_at(122,326,"金币 +%d"%last_gain,h.GOLD,14)
