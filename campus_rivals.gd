extends RefCounted

# Fields are in local map coordinates. Mirror the left-hand lineup for visitors.
const MEMBERS := [[2,0],[3,0],[4,0],[5,0],[6,1]]
const OPENING_RAGE := 70
const BREAK_DAMAGE := 115
const HEAL_BREAK_DAMAGE := 62
const MEMBER_WINDUP := 0.05
const NAMES := {
	"hoops":["阿左","铁塔","小钩","飞鱼","江北"],
	"iron":["阿彪","大吨","老段","小翟","何劲"],
	"kitchen":["阿葱","饭团","小酥","年糕","汤圆"],
	"pages":["书签","大本","阿简","小满","林砚"],
	"relay":["小飞","大熊","陆驰","林梢","秦越"],
	"chalk":["小数","方正","阿圆","小黎","高斯"],
	"finals":["周老师","牛老师","陈老师","徐老师","严老师"]
}
const ROLES := ["快拳","肉盾","长腿","游击","副队"]
const TRAITS := ["出招更快","生命更高，格挡省力","踢腿更远","移速更快，受击省力","精英，擅长本队打法"]
const TIPS := {
	"football":["霸王骑乘","抓住最近的对手，连续压制五秒。","队友命中吴启轩，就能把人救下来。"],
	"volley":["暴力炸","抓人起跳扣杀，剩余20血时直接出局。","看见起跳准备动作，马上出手打断。"],
	"hoops":["压哨重扣","雷跃起跳时，橙圈就已锁定落点。","往圈外跑，等他落地再反击。"],
	"iron":["震地硬拉","杠铃落地时，震波扫过周围一圈。","贴近石峥！圆心附近反而安全。"],
	"kitchen":["全员加餐","绿圈内的队员回复36生命和18体力。","蓄力期间合力打出62伤害，打断加餐。"],
	"pages":["全馆静音","正面扇形内中招的对手会损失55怒气。","绕到侧后方，来不及就面朝他防御。"],
	"relay":["铃响冲刺","直线冲刺，沿途的对手都会被撞开。","横向让开跑道，等他停下再追。"],
	"chalk":["十字点名","粉笔横竖划线，交点锁定最近的人。","斜着离开十字，别沿着粉笔线跑。"],
	"finals":["期末联考","同时标记三人，印章重叠只算一次。","先分散站位，看到印章就向外闪。"]
}
const CLUBS := [
	{"key":"hoops","area":"篮球场","team":"篮球队","prefix":"篮","boss":"雷跃","need":30,"fame":15,"coins":160,
	"goal":"到篮球场挑战雷跃","members":MEMBERS,"color":"e96432","trim":"ffe299","hair":"432535",
	"boss_stats":{"health":420,"stamina":150,"speed":1.15,"tempo":1.12,"punch_power":1.24},
	"member":{"health":90,"stamina":105,"speed":1.07},"elite":{"health":125,"stamina":120,"speed":1.10,"punch_power":1.18},
	"move":"压哨重扣","hint":"离开橙圈，避开落点","wind":0.70,"damage":34,"reach":98,"radius":43,
	"home":Vector2(320,688),"line":[Vector2(160,480),Vector2(112,416),Vector2(112,544),Vector2(168,350),Vector2(168,610),Vector2(90,480)],
	"intro":[["captain","听说你们接住了排球队的扣杀？\n那来接个带篮筐的！"],["pc","上回我当球，这回轮到我抢板。\n你们盯着地上的橙圈！"]],
	"win":[["captain","我跳这么高，还是被你们抢了板。\n这张健身房次卡，送你们了。"],["huoshan","上面写着一天练八次。\n好家伙，这是次卡还是日程表？"]],
	"loss":[["pc","我光顾着仰头看球，\n忘了自己站在落点上。"],["hero","看见圈就散，等他落地再围。\n先坐下，把气喘匀了。"]]},
	{"key":"iron","area":"健身房","team":"力量社","prefix":"铁","boss":"石峥","need":45,"fame":15,"coins":170,
	"goal":"健身房找石峥切磋","members":MEMBERS,"color":"48466c","trim":"bdec56","hair":"211d36",
	"boss_stats":{"health":520,"stamina":170,"speed":0.94,"punch_power":1.4,"block_cost":0.65},
	"member":{"health":105,"stamina":110,"punch_power":1.12},"elite":{"health":145,"stamina":130,"punch_power":1.22,"block_cost":0.74},
	"move":"震地硬拉","hint":"贴身躲过外环冲击","wind":0.74,"damage":38,"reach":92,"radius":86,
	"home":Vector2(292,279),"line":[Vector2(226,258),Vector2(182,197),Vector2(182,309),Vector2(249,195),Vector2(249,312),Vector2(164,254)],
	"intro":[["captain","还有最后一组，做完就陪你们打。"],["huoshan","他说最后一组的时候，\n我还在上早八。现在该吃晚饭了。"],["captain","杠铃落地，外圈可站不稳。\n敢不敢往前一步？"]],
	"win":[["captain","你们真往前走啊！\n走，食堂加餐，我请。"],["waic","你刚说的，六个人都听见了！"]],
	"loss":[["huoshan","站太远让震波掀翻了。\n下回贴近点，往圈心走。"],["hero","先练一组坐姿休息，全员就位！"]]},
	{"key":"kitchen","area":"食堂","team":"掌勺队","prefix":"厨","boss":"齐大勺","need":60,"fame":20,"coins":180,
	"goal":"食堂会一会齐大勺","members":MEMBERS,"color":"cf4143","trim":"fff4d2","hair":"713922",
	"boss_stats":{"health":410,"stamina":145,"tempo":1.13,"kick_power":1.15},
	"member":{"health":98,"stamina":110,"hurt_stamina":0.8},"elite":{"health":136,"stamina":135,"punch_power":1.16,"hurt_stamina":0.65},
	"move":"全员加餐","hint":"蓄力时集火阻止回血","wind":0.92,"heal":36,"reach":106,"radius":105,
	"home":Vector2(304,354),"line":[Vector2(225,252),Vector2(155,144),Vector2(157,358),Vector2(156,461),Vector2(94,252),Vector2(226,355)],
	"intro":[["captain","石峥说请客，他拿的是我的饭卡。\n赢了这场，我给你们加俩蛋。"],["waic","他要开锅了！别让他给队友加餐，\n给我留一份就行。"]],
	"win":[["captain","你们这配合，我都来不及抖勺。\n去图书馆找沈墨，他在记战绩。"],["hero","全体注意，进馆先把鞋底擦干净。"]],
	"loss":[["waic","他那锅汤一开，全队都精神了。\n我看饿了，真没忍住。"],["hero","这次先盯锅，趁蓄力打断他。\n坐下吃完再出发。"]]},
	{"key":"pages","area":"图书馆","team":"夜读社","prefix":"阅","boss":"沈墨","need":80,"fame":20,"coins":190,
	"goal":"图书馆挑战沈墨","members":MEMBERS,"color":"18675f","trim":"f4d47d","hair":"232039",
	"boss_stats":{"health":430,"stamina":150,"speed":1.08,"tempo":1.18,"punch_reach":1.15},
	"member":{"health":96,"stamina":120,"tempo":1.07},"elite":{"health":124,"stamina":135,"tempo":1.16,"punch_reach":1.12},
	"move":"全馆静音","hint":"绕后避开扇形消怒","wind":0.62,"damage":22,"reach":110,"radius":110,
	"home":Vector2(315,393),"line":[Vector2(237,279),Vector2(158,165),Vector2(160,277),Vector2(156,390),Vector2(231,391),Vector2(90,279)],
	"intro":[["captain","嘘。战绩已经更新了。\n你们在食堂喊得整栋楼都听见了。"],["boss","我把鞋脱了，保证安静。"],["captain","……请马上穿回去。"]],
	"win":[["captain","赢了也不能欢呼。\n下一位在教学楼走廊，叫程风。"],["hero","收到。兄弟们，用眼神庆祝。"]],
	"loss":[["boss","他一抬手，我攒的怒气就没了。"],["hero","正面太吃亏，绕到他背后。\n先坐下，给脑子也充会儿电。"]]},
	{"key":"relay","area":"教学楼及教室","team":"接力队","prefix":"跑","boss":"程风","need":100,"fame":20,"coins":200,
	"goal":"教学楼走廊追上程风","members":MEMBERS,"color":"2585bb","trim":"b8f7f9","hair":"894728",
	"boss_stats":{"health":440,"stamina":165,"speed":1.24,"tempo":1.17,"kick_reach":1.13},
	"member":{"health":94,"stamina":120,"speed":1.13},"elite":{"health":130,"stamina":130,"speed":1.22,"kick_power":1.18},
	"move":"铃响冲刺","hint":"侧移躲开直线突进","wind":0.52,"damage":31,"reach":134,"radius":14,
	"home":Vector2(336,225),"line":[Vector2(225,220),Vector2(155,168),Vector2(153,278),Vector2(83,222),Vector2(82,166),Vector2(224,293)],
	"intro":[["captain","从门口到教室，我只要三秒。\n你们从宿舍过来要多久？"],["lazy","闹钟响到第三遍的时候，\n我已经跑完了。在梦里。"]],
	"win":[["captain","你们卡位比早八的电梯还准。\n左边教室，余弦在等你。"],["su","这回终于能堂堂正正走进教室了。"]],
	"loss":[["lazy","铃一响，我就看见一条蓝线。\n然后我就到这儿了。"],["hero","下次往旁边闪，别跟他比直线。\n坐下，全员重整！"]]},
	{"key":"chalk","area":"教室","team":"竞赛班","prefix":"研","boss":"余弦","need":120,"fame":25,"coins":220,
	"goal":"走廊左门进教室找余弦","members":MEMBERS,"color":"7447a8","trim":"ffc7e4","hair":"4d284f",
	"boss_stats":{"health":460,"stamina":160,"speed":1.12,"tempo":1.16,"kick_power":1.18},
	"member":{"health":101,"stamina":120,"kick_reach":1.07},"elite":{"health":131,"stamina":135,"kick_power":1.17,"kick_reach":1.16},
	"move":"十字点名","hint":"沿斜线离开十字区域","wind":0.72,"damage":35,"reach":108,"radius":68,
	"home":Vector2(224,275),"line":[Vector2(112,235),Vector2(70,155),Vector2(147,151),Vector2(106,306),Vector2(77,392),Vector2(152,398)],
	"intro":[["captain","第一题，已知两条直线垂直相交，\n求你们的安全位置。"],["su","我选斜着跑。答对能提前交卷吗？"]],
	"win":[["captain","全体满分！最后一关在教师办公室。\n顾主任会亲自验收。"],["pc","我头一次听见去办公室还这么高兴。"]],
	"loss":[["su","刚才有道送分题，我站在原点了。"],["hero","横竖都是粉笔线。下次斜着走！\n先坐下，把错题记好。"]]},
	{"key":"finals","area":"教师办公室","team":"教研组","prefix":"教","boss":"顾主任","need":145,"fame":35,"coins":300,
	"goal":"教师办公室迎战顾主任","members":MEMBERS,"color":"344967","trim":"ffbf57","hair":"68738b",
	"boss_stats":{"health":560,"stamina":180,"tempo":1.14,"punch_power":1.22,"kick_power":1.18,"block_cost":0.8},
	"member":{"health":108,"stamina":125,"punch_power":1.1},"elite":{"health":148,"stamina":145,"punch_power":1.2,"block_cost":0.82},
	"move":"期末联考","hint":"分散躲开三处落印","wind":0.82,"damage":39,"reach":126,"radius":29,
	"home":Vector2(220,202),"line":[Vector2(175,238),Vector2(95,148),Vector2(100,240),Vector2(109,340),Vector2(176,166),Vector2(177,318)],
	"intro":[["captain","301，全员到齐。\n你们从楼下打到楼上，我都看见了。"],["hero","主任，我们来交最后一份答卷。"],["captain","好。最后一题考配合，\n别让一枚印章盖住三个人！"]],
	"win":[["captain","从没人记得的门牌号，\n到九支队伍都记住了你们。"],["captain","我宣布，本届校园擂台第一名，\n301宿舍！"],["hero","队旗挂窗边，奖杯放中间。\n谁去把歪C叫回来？"],["waic","我在楼下！售货机吐钱了！\n五块，一分不少！"]],
	"loss":[["pc","顾主任盖章真快，\n一眨眼咱们仨全得补考。"],["hero","补考也是机会，站开点就行。\n咱们六个人一起去，一起回来。"]]}
]

static func stats(club:Dictionary,number:int)->Dictionary:
	if number==1:return club.boss_stats
	if number%10==6:return club.elite
	var stats:Dictionary=club.member.duplicate()
	match number%10:
		2:stats.tempo=stats.get("tempo",1.0)*1.08
		3:
			stats.health+=16
			stats.block_cost=0.75
			stats.speed=stats.get("speed",1.0)*0.95
		4:stats.kick_reach=stats.get("kick_reach",1.0)*1.1
		5:
			stats.speed=stats.get("speed",1.0)*1.08
			stats.hurt_stamina=stats.get("hurt_stamina",1.0)*0.75
	return stats
