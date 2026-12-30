extends RefCounted

const SAVE := "user://campus-story.cfg"
const SOCIAL := "user://campus-v1.json"
const START_COINS := 100
const DEFEAT_SECONDS := 5.0
const DEBRIEFS := {
	"football":[
		["waic","咱们六个倒得这么整齐，\n早知道拍张宿舍合照了。"],
		["lazy","下回吴启轩一按倒人，\n离得近的就上去补一脚！"],
		["hero","刚才我也急了。下次互相盯着点。\n都坐下歇歇，咱们再去一趟！"]
	],
	"volley":[
		["pc","我以为勾巴哥要来个扣篮。\n起飞了才发现，球是我。"],
		["su","他起跳前会先蹲一下。\n就趁那会儿，出拳打断他！"],
		["hero","这次没接住，下次一起接。\n回座位喘口气，301一个都不少！"]
	]
}
const PRICE := [50,100]
const Rivals=preload("res://campus_rivals.gd")
const TITLES := ["序章  301集结","第一章  绿茵之战","第二章  暴力扣杀","第三章  压哨一球","第四章  最后一组","第五章  加餐时间","第六章  无声较量","第七章  铃响之前","第八章  斜线解题","第九章  期末联考","终章  校园第一"]
static var FACTIONS:Array = [
	{"key":"football","team":"足球队","area":"足球场","boss":"吴启轩","need":0,
	"coins":100,"fame":10,"members":[[2,0],[5,0],[9,1]],"goal":"找吴启轩，挑战足球队"},
	{"key":"volley","team":"排球队","area":"室内排球场","boss":"勾巴哥","need":10,
	"coins":150,"fame":20,"members":[[2,0],[3,0],[4,0],[5,0],[6,1]],"goal":"找勾巴哥，挑战排球队"}
] + Rivals.CLUBS
# Starting with the second victory. No more gold or drops after the final rematch.
const REPEATS := [10,5]
const INTRO := [
	["lazy","谁把咱们写进校园实力榜了？\n怎么排在自动售货机后面？"],
	["waic","人家吃了我五块钱，\n我踹三脚都没让它吐出来。"],
	["hero","那就从今天开始，六个人一起练。\n让全校记住咱们的门牌号！"],
	["hero","去桌边按 E，挨个问问大家。\n对话里按 7 邀请入队。"]
]
const JOIN := {
	"lazy":"黄金左脚，随叫随到。\n先等我把右脚的拖鞋换了。",
	"waic":"打完吃沙县？我去！\n先说好，拌面算训练餐。",
	"boss":"油条乱舞练好了。\n谁把我晾的袜子当队旗了？",
	"pc":"篮球我带了。什么，踢足球？\n都是球，先扣一个再说！",
	"su":"后场交给我。\n他们往天上跑我也能扣下来！",
	"huoshan":"南平加练，第一组！\n先把你们五个从椅子上拔起来。"
}
const SCENES := {
	"intro":INTRO,
	"plaza":[["hero","301第一次全员出门，居然没人\n忘带钥匙。先去广场南边！"],["lazy","足球场在正南。见到吴启轩，\n让我跟他比比脚法。"]],
	"football":[["captain","六个人来踢十一人制？\n你们门将呢？"],["hero","我们六个都是前锋。\n今天替301来打榜！"],["captain","有意思！看好我的霸王骑乘，\n有人被压住就来救他。"]],
	"football_win":[["captain","我服了，六个人跑出了十二条腿。\n这话好像哪里不对。"],["captain","我把几位队员介绍给你们。\n回广场按 T，再按 Tab 招募。"],["pc","排球馆那边来消息了。\n勾巴哥说，天花板刚修好。"]],
	"volley":[["captain","看见屋顶那个补丁没？\n上回有人说我跳得不够高。"],["su","这次我站后排。你尽管扣，\n别把我们队长当球就行。"],["captain","那得看你们能不能打断蓄力了。\n来，接我一记暴力炸！"]],
	"volley_win":[["captain","好球！这回屋顶保住了。\n我的队员也愿意跟你们练。"],["hero","快看，校园实力榜更新了！\n301，连胜两队！"],["waic","咱们终于排在售货机前面了！\n走，找它要回我的五块钱。"],["captain","先别走，雷跃在篮球场等你们。\n他说他也想试试扣杀。"]]
}
const GATHER := "与舍友交流 %d/5 · 按7邀请"
const REGROUP := "按 T 补齐五名舍友"
const REST := "回宿舍坐下，让全队恢复"
const DEPART := "六人集结，从南门出发"
const COMPLETE := "校园第一 · 可招募或再战"

static func at_area(area:String)->Dictionary:
	for club in FACTIONS:
		if club.area==area:return club
	return {}

static func offers()->Array:
	var result:=[]
	for club in FACTIONS:
		for entry in club.members:
			result.append({"id":"%s_%02d"%[club.key,entry[0]],"club":club.key,"team":club.team,
				"number":entry[0],"grade":entry[1],"price":PRICE[entry[1]],"faction":club,
				"name":Rivals.NAMES[club.key][entry[0]-2] if Rivals.NAMES.has(club.key) else ("足" if club.key=="football" else "排")+"%02d"%entry[0]})
	return result
