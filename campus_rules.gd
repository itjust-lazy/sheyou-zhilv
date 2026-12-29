extends RefCounted

const PARTY_SIZE := 6
const RETURN_HP := 50.0
const SIDELINE_RATE := 100.0 / 30.0
const RETREAT_SPEED := 110.0
const CLUB_SIZE := 11
const VOLLEY_ID := &"volleyball_goubage"
const VOLLEY_NAME := "勾巴哥"
const VOLLEY_BOSS := {"health":500,"stamina":150,"speed":1.1,"tempo":1.15,
	"punch_power":1.3,"kick_power":1.1,"block_cost":1.0/1.1}
const VOLLEY_MEMBER := {"health":100,"stamina":100}
const VOLLEY_HOMES := [Vector2(270,640),Vector2(105,520),Vector2(426,543),
	Vector2(120,227),Vector2(270,320),Vector2(415,211)]
const SPIKE := {"name":"暴力炸","range":36.0,"windup":0.4,"air":0.66,"fall":0.22,
	"height":62.0,"damage":20.0,"speed":950.0,"stun":0.8,"recovery":0.8}
const CAPTAIN_ID := &"football_wu_qixuan"
const CAPTAIN_NAME := "吴启轩"
const CAPTAIN := {"health":500,"stamina":150,"speed":1.1,"tempo":1.1,
	"punch_power":1.2,"kick_power":1.4,"kick_reach":1.2,"block_cost":1.0/1.15}
const PIN := {"name":"霸王骑乘","range":34.0,"windup":0.5,"ticks":5,
	"interval":1.0,"damage":10.0,"growth":1.5,"recovery":1.0}
const MEMBER := {"health":70,"stamina":100,"kick_power":1.1}
const RESCUE_RADIUS := 180.0
const ASSIST_RADIUS := 140.0
const FOCUS_DETOUR := 90.0
const RUN := 1.6
const DRAIN := 0.05
const CATCH_UP := 70
const COUNTDOWN := 3.0
const COINS := 40
const FAME := 10
const CELEBRATION := 5.0
const LOOT_RADIUS := 34.0
const CAPTAIN_LOOT := 5
const MEMBER_LOOT := 2
const CAPTAIN_HOME := Vector2(640,715)
const SAVE := "user://campus-rewards.cfg"

static func stride(sprite:Sprite2D, facing:int, clock:float, running:bool):
	sprite.offset=Vector2.ZERO
	sprite.skew=0
	if not running:return
	var step:=int(clock*17)%4
	var direction:Vector2=[Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT][facing]
	sprite.offset=direction*2+Vector2(0,-2 if step%2==0 else 0)
	sprite.skew=direction.x*0.14
	if sprite.hframes==6:
		sprite.frame=facing*6+2+step
	else:
		sprite.frame=facing*24+2+step%2
