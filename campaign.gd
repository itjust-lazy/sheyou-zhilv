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
	if not scene("intro") and data.pending!="":scene(data.pending)
	save()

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
	if data.pending==id:data.pending=""
	var lines:Array=D.SCENES[id] if D.SCENES.has(id) else [[id,D.JOIN[id]]]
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
		ui.notify("先击败足球队，获得 10 点声望")
		return false
	return true

func arrived():
	if data.chapter==0 and room.area=="校园广场" and data.met.size()==5 and room.party.size()==C.PARTY_SIZE-1:
		data.chapter=1
		data.areas=room.OPEN.duplicate()
		data.areas.erase(D.FACTIONS[1].area)
		scene("plaza")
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
	else:record.losses+=1
	save()
	g.saved=saved

func goal()->String:
	if data.chapter==0:
		if data.met.size()<5:return D.GATHER%data.met.size()
		if room.party.size()<5:return "按 T 补齐五名舍友"
		return D.DEPART
	if data.chapter==3:return D.COMPLETE
	return D.FACTIONS[data.chapter-1].goal

func destination()->String:
	if data.chapter==0:return "301宿舍" if room.party.size()<5 else "校园广场"
	if data.chapter==3:return "自由探索"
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
	save()
	return true

func tick(dt):
	var resting:bool=room.player.vitals.resting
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
