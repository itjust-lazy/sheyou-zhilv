extends RefCounted

const C := preload("res://social/balance.gd")
const SAVE := "user://relationships-v1.json"
const TIERS := ["敌对","警惕","中立","友好","盟友"]
const TEAMS := ["中立","左队","右队"]
const ROLES := {"original":"原始队员","ally":"盟友","subject":"降伏成员","free":"自由人"}
const VOICES := preload("res://social/lines.json")
var people := {}
var pairs := {}
var path := ""
var recent := {}
var rng := RandomNumberGenerator.new()
var save_error := false
var locked := false

func bind(vitals: Dictionary, file: String):
	people=vitals
	path=file
	var saved:=read_save(path)
	recent=saved.get("recent",{})
	for a in people:
		var v=people[a]
		var rec: Dictionary=saved.get("people",{}).get(a,{})
		v.current_team=clampi(int(rec.get("team",v.initial_team)),0,2)
		v.role=rec.get("role","original")
		if not ROLES.has(v.role):v.role="original"
		v.loyalty=clampi(int(rec.get("loyalty",C.START[v.role])),0,C.LOYALTY_MAX)
		v.recruiter=StringName(rec.get("recruiter",""))
		for b in people:
			if String(a)>=String(b):continue
			var start:=C.SAME_TEAM if v.initial_team==people[b].initial_team else C.OTHER_TEAM
			var k:=key(a,b)
			var data:Dictionary=saved.get("pairs",{}).get(k,{})
			pairs[k]={"favor":clampi(int(data.get("favor",start)),-C.FAVOR_MAX,C.FAVOR_MAX),
				"adv":clampi(int(data.get("adv",0)),-C.ADV_MAX,C.ADV_MAX),
				"conflict":bool(data.get("conflict",false)), "refusals":int(data.get("refusals",0)),
				"until":data.get("until",{})}

static func read_save(file: String) -> Dictionary:
	if file.is_empty():return {}
	for candidate in [file,file+".bak"]:
		if not FileAccess.file_exists(candidate):continue
		var doc:=JSON.new()
		if doc.parse(FileAccess.get_file_as_string(candidate))==OK and doc.data is Dictionary:
			var data:Dictionary=doc.data
			if data.get("version")==1 and data.get("people") is Dictionary and data.get("pairs") is Dictionary:
				return data
	return {}

func save():
	if path.is_empty():return
	var members:Dictionary={}
	for id in people:
		var v=people[id]
		members[id]={"team":v.current_team,"loyalty":v.loyalty,"role":v.role,"recruiter":v.recruiter}
	var state:={"version":1,"people":members,"pairs":pairs,"recent":recent}
	var dir:=DirAccess.open(path.get_base_dir())
	var temp:=path+".tmp"
	save_error=true
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if not f or not dir:return
	f.store_string(JSON.stringify(state,"\t"))
	f.flush()
	var result:=f.get_error()
	f.close()
	if result!=OK:return
	if FileAccess.file_exists(path):
		if dir.rename(path,path+".bak")!=OK:return
	save_error=dir.rename(temp,path)!=OK

func key(a,b) -> String:
	return str(a,"|",b) if String(a)<String(b) else str(b,"|",a)

func pair(a,b) -> Dictionary:
	return pairs[key(a,b)]

func favor(a,b) -> int:
	return pair(a,b).favor

func add(a,b,n:int):
	var p:=pair(a,b)
	p.favor=clampi(p.favor+n,-C.FAVOR_MAX,C.FAVOR_MAX)

func advantage(a,b) -> int:
	return pair(a,b).adv*direction(a,b)

func direction(a,b) -> int:
	return 1 if String(a)<String(b) else -1

func triumph(a,b):
	var p:=pair(a,b)
	p.adv=clampi(p.adv+C.VICTORY*direction(a,b),-C.ADV_MAX,C.ADV_MAX)

func tier(n:int) -> int:
	if n>=C.ALLY:return 4
	if n>=C.FRIENDLY:return 3
	if n>=C.NEUTRAL:return 2
	return 1 if n>=C.WARY else 0

func loyalty_text(id) -> String:
	var v=people[id]
	if not v.current_team:return "中立"
	if v.loyalty>=C.STABLE:return "稳定"
	return "动摇" if v.loyalty>C.LEAVE else "可脱离"

func loyal(id,n:int):
	var v=people[id]
	if v.current_team:v.loyalty=clampi(v.loyalty+n,0,C.LOYALTY_MAX)

func same(a,b) -> bool:
	return people[a].current_team!=0 and people[a].current_team==people[b].current_team

func remaining(a,b,action:String) -> int:
	return maxi(0,ceili(float(pair(a,b).until.get(action,0))-Time.get_unix_time_from_system()))

func line(id,event:String) -> String:
	var pool:Array=VOICES.data[String(id)][event]
	var k:=str(id,":",event)
	var i:=rng.randi_range(0,pool.size()-1)
	if pool.size()>1 and recent.get(k,"")==pool[i]:i=(i+1)%pool.size()
	recent[k]=pool[i]
	return pool[i]

func topic(id,other) -> String:
	var events:=["chat","mood"+str(tier(favor(id,other)))]
	if same(id,other):events.append("team")
	if people[id].current_team and people[id].loyalty<C.STABLE:events.append("wavering")
	if advantage(other,id)>=C.SUBMIT:events.append("outmatched")
	var k:=str(id,":topic")
	var idx:=int(recent.get(k,0))%events.size()
	recent[k]=(idx+1)%events.size()
	return line(id,events[idx])

func reason(a,b,action:String) -> String:
	if locked:return "战斗中"
	var t:=remaining(a,b,action)
	if t>0:return str(t,"秒")
	if action=="peace":
		if not pair(a,b).conflict:return "无纠纷"
		if favor(a,b)<C.NEUTRAL:return "需中立"
	if action in ["ally","subject"]:
		if not people[a].current_team and (action=="subject" or not people[b].current_team):return "无阵营"
		if same(a,b) and people[b].role==action and not pair(a,b).conflict:return "已招募"
		if action=="ally" and favor(a,b)<C.ALLY:return "需"+str(C.ALLY)
		if action=="subject" and advantage(a,b)<C.SUBMIT:return "需"+str(C.SUBMIT)
	return ""

func interact(a,b,action:String) -> Dictionary:
	var p:=pair(a,b)
	var why:=reason(a,b,action)
	var event:=action
	var note:=""
	var accepted:=why.is_empty()
	if locked:return {"text":"","note":why,"ok":false}
	if not accepted:
		note=why
		if action=="chat":event="chat"
		elif remaining(a,b,action)>0:return {"text":"","note":"冷却中 · "+why,"ok":false}
		else:event+="_no"
	elif C.CHANGE.has(action):
		p.until[action]=Time.get_unix_time_from_system()+C.COOLDOWN[action]
		if action=="apology" and p.refusals<C.GUARANTEE_AFTER and rng.randf()>=C.ACCEPT[tier(favor(a,b))]:
			p.refusals+=1
			event="apology_no"
			note="未接受道歉"
			accepted=false
		else:
			var old:=favor(a,b)
			add(a,b,C.CHANGE[action])
			note="好感 %+d"%(favor(a,b)-old)
			if action=="apology":p.refusals=0
	elif action=="peace":
		p.conflict=false
		note="已和解"
	elif action in ["ally","subject"]:
		# A neutral player can ask to join an existing team via friendship.
		var target=b if people[a].current_team else a
		var leader=a if target==b else b
		var v=people[target]
		v.role=action
		v.recruiter=leader
		v.loyalty=C.START[action]
		v.current_team=people[leader].current_team
		p.conflict=false
		note=TEAMS[v.current_team]+" · "+ROLES[action]
	else:return {"text":"","note":"无效选项","ok":false}
	var speech:=topic(b,a) if action=="chat" else line(b,event)
	save()
	return {"text":speech,"note":note,"ok":accepted}

func departures() -> Array:
	var result:=[]
	for id in people:
		var v=people[id]
		if not v.current_team:continue
		var released:bool=v.role=="subject" and v.loyalty<C.SUBJECT_LEAVE and people.has(v.recruiter) and advantage(v.recruiter,id)<C.RELEASE
		if v.loyalty<=C.LEAVE or released:
			v.role="free"
			v.recruiter=&""
			v.current_team=0
			result.append(id)
	return result
