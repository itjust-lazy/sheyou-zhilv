extends RefCounted

# Owned only by an active campus story. No global current level or shared profile edits.
const CAP:=10
const FIRST:=80
const STEP:=40
const HP:=0.05
const SP:=0.03
const ATTACK:=0.03
const BLOCK:=0.02
const BLOCK_CAP:=0.18
const ENEMY:=10
const FIRST_WIN:=150
const REMATCH:=30
const QUESTS:={"plaza":40,"football":50,"volley":60,"hoops":30,"iron":40,"kitchen":40,"pages":50,"relay":60,"chalk":70,"finals":80}
const BREAKS:=[3,6,10]
const BONUS:=[0,10,20,30]
const EXTRA_TIME:=[0,1,2,3]
const RANGE_PERCENT:=15

var growth:Dictionary
var claimed:Dictionary
var bases:={}
var roster:={}
var report:={}
var fighting:=false

func _init(data:Dictionary):
	if not data.has("growth"):data.growth={}
	if not data.has("exp_tasks"):data.exp_tasks={}
	growth=data.growth
	claimed=data.exp_tasks

static func need(level:int)->int:
	return 0 if level>=CAP else FIRST+STEP*(level-1)

static func tier(level:int)->int:
	var t:=0
	for gate in BREAKS:
		if level>=gate:t+=1
	return t

static func defense(level:int)->float:
	return minf(BLOCK_CAP,BLOCK*(level-1))

static func effect(kind:String,t:int)->String:
	if t==0:return ""
	var pct:="+%d%%"%BONUS[t]
	var extra:=" 范围+%d%%"%RANGE_PERCENT if t==BREAKS.size() else ""
	match kind:
		"gold","dunk":return "伤害"+pct+extra
		"smash":return "伤害"+pct+(" 突进+%d%%"%RANGE_PERCENT if t==BREAKS.size() else "")
		"train":return "持续时间+%d秒"%EXTRA_TIME[t]
		"snack":return "生命和体力恢复"+pct
		"socks":return "乱舞攻速"+pct
	return ""

static func next_upgrade(v,state:Dictionary)->String:
	var skill:Dictionary=v.style.skill
	if skill.is_empty():return "基础属性随等级提升"
	if state.tier==BREAKS.size():return "强化已满 · "+effect(skill.kind,state.tier)
	return "Lv.%d  "%BREAKS[state.tier]+effect(skill.kind,state.tier+1)

func register_actor(actor,bar):
	var v=actor.vitals
	var id:=String(v.character_id)
	if roster.has(id):return
	roster[id]=actor
	bases[id]=v.style.duplicate(true)
	bases[id].health=v.max_health
	bases[id].stamina=v.max_stamina
	var state:Dictionary=growth.get(id,{})
	state.level=clampi(int(state.get("level",1)),1,CAP)
	state.xp=maxi(0,int(state.get("xp",0)))
	growth[id]=state
	bar.progress=state
	grant(id,0)

func grant(id:String,amount:int):
	if not roster.has(id) or amount<0:return
	var state:Dictionary=growth[id]
	state.xp+=amount
	while state.level<CAP and state.xp>=need(state.level):
		state.xp-=need(state.level)
		state.level+=1
	if state.level==CAP:state.xp=0
	state.tier=tier(state.level)
	apply_stats(id)

func apply_stats(id:String):
	var v=roster[id].vitals
	var state:Dictionary=growth[id]
	var level:int=state.level
	var n:=level-1
	var style:Dictionary=bases[id].duplicate(true)
	style.health=roundi(style.health*(1+HP*n))
	style.stamina=roundi(style.stamina*(1+SP*n))
	style.block_cost*=1-defense(level)
	style.basic_power=1+ATTACK*n
	var s:Dictionary=style.skill
	var t:int=state.tier
	var factor:float=1+BONUS[t]/100.0
	match s.get("kind",""):
		"gold","smash","dunk":
			s.damage*=factor
			if t==BREAKS.size():
				if s.kind=="smash":s.distance*=1+RANGE_PERCENT/100.0
				else:s.reach_scale*=1+RANGE_PERCENT/100.0
		"train":s.duration+=EXTRA_TIME[t]
		"snack":
			s.heal*=factor
			s.restore*=factor
		"socks":s.tempo*=factor
	v.style=style
	v.max_health=style.health
	v.max_stamina=style.stamina
	# No change to current HP, stamina, rage, resting or knocked-out flags.
	v.changed.emit()

func quest(key:String)->int:
	if claimed.has(key) or not QUESTS.has(key):return 0
	claimed[key]=true
	return QUESTS[key]

func distribute(members:Array,normal:int,boss:int,task:int):
	var total:=normal+boss+task
	report={"total":total,"normal":normal,"boss":boss,"task":task,"rows":[],"up":false}
	var seen:={}
	for actor in members:
		var id:=String(actor.vitals.character_id)
		if seen.has(id) or roster.get(id)!=actor:continue
		seen[id]=true
		var state:Dictionary=growth[id]
		var before:int=state.level
		var prior:int=state.tier
		grant(id,total)
		var unlock:=""
		if state.tier>prior:unlock=effect(actor.vitals.style.skill.get("kind",""),state.tier)
		if state.level>before:report.up=true
		report.rows.append({"id":id,"name":actor.profile.display_name,"before":before,"level":state.level,"xp":state.xp,"unlock":unlock})

func gather(members:Array):
	var reward:=quest("plaza")
	if reward>0:distribute(members,0,0,reward)

func begin_battle():
	report={}
	fighting=true

func finish_battle(game,won:bool,key:String,first:bool):
	if not fighting:return
	fighting=false
	if not won:return
	var members:=[]
	var defeated:={}
	for f in game.fighters:
		if f.team==1:
			members.append(f.vitals._occupant)
		elif f.team==2 and f.vitals!=game.club[0].v and f.health<=0:
			defeated[f.vitals.character_id]=true
	distribute(members,defeated.size()*ENEMY,FIRST_WIN if first else REMATCH,quest(key) if first else 0)
