extends Node

signal played(kind:String, variant:int)
const LIMIT:=5
static var volume:=read_volume()
var voices:Array[AudioStreamPlayer]=[]
var last:={}
var rng:=RandomNumberGenerator.new()
var bank:={}
# The headless dummy driver has no device clock. Track clip lifetimes by
# physics frames there so fast simulations release voices deterministically.
var silent:=AudioServer.get_driver_name()=="Dummy"
var busy_until:={}


static func read_volume()->int:
	var cfg:=ConfigFile.new()
	cfg.load("user://301-settings.cfg")
	return clampi(cfg.get_value("settings","sfx",80),0,100)

static func stop_skill(actor:Node,all_sounds:=false):
	if not is_instance_valid(actor) or not actor.is_inside_tree():return
	var mixer=actor.get_tree().root.get_node_or_null("CombatAudio")
	if mixer:mixer.cancel(actor.get_instance_id(),all_sounds)

func cancel(id:int,all_sounds:bool):
	for v in voices:
		if v.get_meta("owner_id",0)==id and (all_sounds or v.get_meta("sustain",false)):
			v.stop()
			busy_until.erase(v)

static func skill(actor:Node,kind:String,sustain:=false,gain:=1.0):
	if not is_instance_valid(actor) or not actor.is_inside_tree():return
	emit_sound(actor,"skill_"+kind,sustain,gain)

static func emit_sound(actor:Node,kind:String,sustain:=false,gain:=1.0):
	if not actor.is_inside_tree():return
	var root:=actor.get_tree().root
	var mixer=root.get_node_or_null("CombatAudio")
	if not mixer:
		mixer=new()
		mixer.name="CombatAudio"
		root.add_child(mixer)
	var id:=actor.get_instance_id()
	var cleanup:Callable=mixer.cancel.bind(id,true)
	if not actor.tree_exiting.is_connected(cleanup):
		actor.tree_exiting.connect(cleanup,CONNECT_ONE_SHOT)
	mixer.trigger(kind,id,sustain,gain)

func _ready():
	for i in LIMIT:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	for kind in ["punch_air","kick_air","punch","kick","block","fall"]:
		bank[kind]=[]
		for i in 3:
			bank[kind].append(load("res://combat/%s%d.tres"%[kind,i]))

var skills:={}

func trigger(kind:String,id:=0,sustain:=false,gain:=1.0):
	var special:=kind.begins_with("skill_")
	var priority:=2 if special else (0 if kind.ends_with("_air") else 1)
	if kind in ["skill_finish","skill_wall","skill_spike","skill_goal","skill_dunk","fall"]:priority=3
	# A team can level up while all five voices still play knockout sounds.
	if kind=="skill_level_up":priority=4
	for v in voices:
		if volume==0:v.stop()
		else:v.volume_db=linear_to_db(volume*0.00165*float(v.get_meta("gain",1.0)))
	if volume==0:
		busy_until.clear()
		return
	var voice:AudioStreamPlayer
	for v in voices:
		if not v.playing and busy_until.get(v,0)<=Engine.get_physics_frames():
			voice=v
			break
	if not voice:
		var lowest:=priority
		for v in voices:
			if v.get_meta("priority",0)<lowest:
				lowest=v.get_meta("priority",0)
				voice=v
	if not voice:return
	var i:=0
	voice.stop()
	voice.set_meta("priority",priority)
	voice.set_meta("owner_id",id)
	voice.set_meta("sustain",sustain)
	var level:=gain*(1.25 if special else 1.0)
	voice.set_meta("gain",level)
	voice.volume_db=linear_to_db(volume*0.00165*level)
	if special:
		if not skills.has(kind):skills[kind]=load("res://combat/"+kind+".tres")
		voice.stream=skills[kind]
	else:
		i=rng.randi_range(0,2) if not last.has(kind) else (int(last[kind])+rng.randi_range(1,2))%3
		last[kind]=i
		voice.stream=bank[kind][i]
	if silent:
		busy_until[voice]=Engine.get_physics_frames()+ceili(voice.stream.get_length()*Engine.physics_ticks_per_second)
	else:
		voice.play()
	played.emit(kind,i)
