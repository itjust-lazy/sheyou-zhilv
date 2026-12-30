extends RefCounted

const D=preload("res://campaign_data.gd")
const C=preload("res://campus_rules.gd")
const Profile=preload("res://npc/profile.gd")
const Stats=preload("res://campus_vitals.gd")
const Interface=preload("res://campaign_ui.gd")
var room
var path:String
var data:Dictionary
var ui
var actors:={}
var offers:=D.offers()
var saved:=true
var rest_clock:=0.0
var was_resting:=false
var recovered:=false
var tracking:=true

static func load_slot(file:String)->Dictionary:
	for candidate in [file,file+".bak"]:
		var cfg:=ConfigFile.new()
		if not FileAccess.file_exists(candidate) or cfg.load(candidate)!=OK:continue
		var state=cfg.get_value("301","story",null)
		if state is Dictionary and state.get("version")==1 and state.get("hero") in ["waic","lazy","huoshan","pc","su","boss"] and state.get("chapter",-1) in [0,1,2,3]:
			var valid:=true
			for key in ["active","hired","seen","met","areas"]:
				if not state.get(key) is Array:valid=false
			for key in ["stats","records"]:
				if not state.get(key) is Dictionary:valid=false
			if valid and state.get("coins") is int and state.get("fame") is int:return state
	return {}

func _init(host,file:String,state:Dictionary):
	room=host
	path=file
	data=state
	ui=Interface.new(self)

func begin():
	var g=room.game
	if data.is_empty():
		var coins:int=g.coins if FileAccess.file_exists(g.reward_path) else D.START_COINS
		data={"version":1,"hero":String(room.player.CHARACTER_ID),"chapter":0,"coins":coins,"fame":g.fame,
			"active":[],"hired":[],"stats":{},"records":{},"seen":[],"met":[],"areas":["301宿舍"],"pending":""}
	g.coins=data.coins
	g.fame=data.fame
	actors[data.hero]=room.player
	for a in room.conversation.residents:actors[String(a.profile.character_id)]=a
	for item in offers:
		if item.id in data.hired:create_guest(item)
	for id in actors:
		if not data.stats.has(id):continue
		var v=actors[id].vitals
		var values=data.stats[id]
		v.health=clampf(values[0],0,v.max_health)
		v.stamina=clampf(values[1],0,v.max_stamina)
		v.rage=values[2]
		v.changed.emit()
	for id in data.active:
		if id!=data.hero and actors.has(id) and room.party.size()<C.PARTY_SIZE-1:
			room.party[actors[id]]=null
	room.squad.regroup()
	room.conversation.refresh()
	if start_debrief():return
	if not scene("intro") and data.get("pending","")!="":scene(data.pending)

func save():
	if data.is_empty():return
	data.coins=room.game.coins
	data.fame=room.game.fame
	data.active=[]
	for a in room.party:data.active.append(String(a.profile.character_id))
	for id in actors:
		var v=actors[id].vitals
		data.stats[id]=[v.health,v.stamina,v.rage]
	var cfg:=ConfigFile.new()
	cfg.set_value("301","story",data)
	saved=false
	if cfg.save(path+".tmp")!=OK:return
	var dir:=DirAccess.open(path.get_base_dir())
	if not dir:return
	if FileAccess.file_exists(path) and dir.rename(path,path+".bak")!=OK:return
	saved=dir.rename(path+".tmp",path)==OK
	if saved:room.social.save()

func scene(id:String,after:="",actor=null)->bool:
	if id in data.seen:return false
	data.seen.append(id)
	if data.get("pending","")==id:data.pending=""
	var lines:Array=D.SCENES[id] if D.SCENES.has(id) else [[id,D.JOIN[id]]]
	for club in D.FACTIONS:
		if id==club.key or id==club.key+"_win":
			ui.speaker_club=club
			ui.boss_tex=room.game.portrait
			if not ui.boss_tex:
				ui.boss_tex=room.game.VolleyKit.new().portrait() if club.key=="volley" else room.game.WuKit.new().portrait()
	ui.start(lines,after,actor)
	save()
	return true

func meet(actor)->bool:
	var id:=String(actor.profile.character_id)
	if id in data.met:return false
	data.met.append(id)
	return scene(id,"chat",actor)

func door(dest:String)->bool:
	if data.chapter==0 and dest=="校园广场" and (data.met.size()<5 or room.party.size()<C.PARTY_SIZE-1):
		ui.notify("先和五名舍友交谈，邀请全员入队")
		return false
	if dest not in data.areas and dest!="校园广场":
		ui.notify("先击败足球队，获得 %d 点声望"%D.FACTIONS[1].need)
		return false
	return true

func arrived():
	if start_debrief():return
	if data.chapter==0 and room.area=="校园广场" and data.met.size()==5 and room.party.size()==C.PARTY_SIZE-1:
		data.chapter=1
		data.areas=room.OPEN.duplicate()
		data.areas.erase(D.FACTIONS[1].area)
		if scene("plaza"):return
	save()

func faction()->Dictionary:
	return D.FACTIONS[int(room.game.volley)]

func allowed()->bool:
	var club:=faction()
	return club.area in data.areas and room.game.fame>=club.need and data.chapter>=1+int(room.game.volley)

func captain()->bool:
	if not allowed():
		ui.notify("先完成前一章，提升校园声望")
		return true
	return scene(faction().key,"captain")

func settle(won:bool):
	var g=room.game
	var club:=faction()
	var record:Dictionary=data.records.get(club.key,{"wins":0,"losses":0,"best":0.0})
	data.records[club.key]=record
	g.prize=0
	g.renown=0
	g.drops=false
	if won:
		record.wins+=1
		if record.best==0 or g.elapsed<record.best:record.best=g.elapsed
		if record.wins==1:
			g.prize=club.coins
			g.renown=club.fame
			data.pending=club.key+"_win"
			if data.chapter==1+int(g.volley):data.chapter+=1
		elif record.wins<=1+D.REPEATS.size():
			g.prize=D.REPEATS[record.wins-2]
		g.drops=record.wins==1
		g.coins+=g.prize
		g.fame+=g.renown
		if data.chapter>=2 and g.fame>=D.FACTIONS[1].need and not D.FACTIONS[1].area in data.areas:
			data.areas.append(D.FACTIONS[1].area)
	else:
		record.losses+=1
		data.debrief=club.key
	save()
	g.saved=saved

# Repeat after every loss. A reload before the conversation ends resumes it
# at the dorm, without settling the match or paying out a second time.
func start_debrief()->bool:
	var id:String=data.get("debrief","")
	if room.area!="301宿舍" or not D.DEBRIEFS.has(id):return false
	# Gather in the center aisle, above the dialogue panel, before sitting down.
	var p=room.player
	p.position=Vector2(150,185)
	p.sprite.frame=6
	var slots:=[Vector2(118,159),Vector2(182,159),Vector2(118,119),Vector2(182,119),Vector2(150,99)]
	var i:=0
	for actor in room.party:
		var pos:Vector2=slots[i]
		room.party[actor].position=pos
		actor.facing=2 if pos.x<150 else 3 if pos.x>150 else 0
		actor.frame=actor.facing*actor.hframes
		C.stride(actor,actor.facing,0,false)
		i+=1
	room.conversation.refresh()
	ui.start(D.DEBRIEFS[id],"recover",null)
	room.conversation.queue_redraw()
	return true

func recover_at_home():
	var p=room.player
	p.position=room.seat_exit(p.CHARACTER_ID)
	p.set_physics_process(true)
	if not p.sit_down(p.vitals.chair):
		ui.notify("请回自己的座位休息")
		return
	# Keep the active roster intact. Hired players use the existing bench.
	for actor in room.party:room.squad.seat(actor)
	for actor in actors.values():
		var v=actor.vitals
		v.health=v.max_health
		v.stamina=v.max_stamina
		v.changed.emit()
	data.erase("debrief")
	recovered=true
	room.conversation.refresh()
	room.conversation.queue_redraw()
	save()

func needs_rest()->bool:
	for actor in room.party.keys()+[room.player]:
		if actor.vitals.health<=0:return true
	return false

func goal()->String:
	if data.chapter==0:
		if data.met.size()<5:return D.GATHER%data.met.size()
		if room.party.size()<C.PARTY_SIZE-1:return D.REGROUP
		return D.DEPART
	if data.chapter==3:return D.COMPLETE
	if needs_rest():return D.REST
	return D.FACTIONS[data.chapter-1].goal

func destination()->String:
	if data.chapter==0:return "301宿舍" if room.party.size()<5 else "校园广场"
	if data.chapter==3:return "自由探索"
	if needs_rest():return "301宿舍"
	return D.FACTIONS[data.chapter-1].area

func unlocked(item)->bool:
	return data.records.get(item.club,{}).get("wins",0)>0

func build_profile(item):
	var p=Profile.new()
	p.character_id=StringName(item.id)
	p.display_name=item.name
	var kit=room.game.VolleyKit.new() if item.club=="volley" else room.game.Kit.new()
	p.combat_sheet=kit.make(item.number)
	var icon:=AtlasTexture.new()
	icon.atlas=p.combat_sheet
	icon.region=Rect2(22,11,20,20)
	p.portrait=icon
	return p

func create_guest(item):
	var a=room.Resident.new()
	a.profile=ui.profile(item)
	room.add_child(a)
	a.set_process(false)
	a.hide()
	var v=Stats.new(a.profile.character_id,null,100,a)
	room.add_child(v)
	var stats:Dictionary=C.VOLLEY_MEMBER if item.club=="volley" else C.MEMBER
	v.style.merge(stats,true)
	v.max_health=stats.health
	v.health=v.max_health
	v.current_team=room.player.vitals.current_team
	a.vitals=v
	actors[item.id]=a
	var bar=room.StatusBar.new()
	bar.bind(v,item.name)
	room.bars[0].get_parent().add_child(bar)
	room.bars.append(bar)
	bar.hide()

func hire(item)->bool:
	if not unlocked(item) or actors.has(item.id) or room.game.coins<item.price:return false
	room.game.coins-=item.price
	data.hired.append(item.id)
	create_guest(item)
	if room.area==faction().area:fill_reserves()
	save()
	return true

# A signed athlete cannot appear on both sides of a rematch.
func fill_reserves():
	var g=room.game
	for item in offers:
		if item.club!=faction().key or item.id not in data.hired:continue
		var npc=g.club[item.number-1]
		if npc.has("reserve"):continue
		npc.reserve=item.number+10
		var kit=g.VolleyKit.new() if g.volley else g.Kit.new()
		npc.sprite.texture=kit.make(npc.reserve)
		npc.bar.title="%02d号"%npc.reserve
		npc.bar.queue_redraw()

func tick(dt):
	var resting:bool=room.player.vitals.resting
	if recovered and not resting:
		recovered=false
		room.conversation.queue_redraw()
	if resting:
		for id in data.hired:
			var v=actors[id].vitals
			if v.full():continue
			v.health=minf(v.max_health,v.health+dt*v.max_health/v.FULL_RECOVERY_SECONDS)
			v.stamina=minf(v.max_stamina,v.stamina+dt*v.max_stamina/v.FULL_RECOVERY_SECONDS)
			v.changed.emit()
		rest_clock+=dt
	if rest_clock>=2 or (was_resting and not resting):
		rest_clock=0
		save()
	was_resting=resting
