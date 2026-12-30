extends "res://combat/pixel_panel.gd"

const Vitals := preload("res://combat/vitals.gd")
const MINT := Color("65dbaf")
const SIZE := Vector2(42,21)
const PALETTE := [Color("b6b3c6"),Color("ffac66"),Color("6bdce4")]
var stats: Vitals
var title: String
var leader := Line2D.new()
var compact_when_idle := false
var progress:Dictionary={}

func name_only() -> bool:
	return compact_when_idle and not stats.in_combat

func tag_size() -> Vector2:
	if not progress.is_empty():
		return Vector2(80,37) if stats.dance_left>0 else Vector2(66,14 if name_only() else 21)
	if name_only():
		var width:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		return Vector2(ceilf(width/2)*2+6,14)
	return Vector2(80,37) if stats.dance_left>0 else SIZE

func bind(data: Vitals, actor_name: String):
	stats = data
	title = actor_name
	leader.z_index = -1
	leader.width = 1
	add_child(leader)
	stats.changed.connect(queue_redraw)
	queue_redraw()

# Reserve character silhouettes first. Short leaders keep offset tags identifiable.
static func arrange(views: Array, offset:=Vector2.ZERO, avoid:=Rect2()):
	var taken: Array[Rect2] = []
	if avoid.has_area():taken.append(avoid)
	for view in views:
		var feet: Vector2 = view.stats.feet().round()+offset
		taken.append(Rect2(feet-Vector2(10,29),Vector2(20,30)))
	for view in views:
		var head: Vector2 = view.stats.feet().round()+offset-Vector2(0,30)
		var size:Vector2=view.tag_size()
		var home:=head-Vector2(size.x*0.5,size.y+(7 if view.stats.dance_left>0 else 2))
		var rect:=Rect2(home,size)
		var best := INF
		# Prefer shifting left or right by just the overlap rather than stacking.
		var shifts:=[0,-12,-24,-36,-48,60]
		if not view.progress.is_empty():shifts.append_array([-64,-80,79])
		for y in shifts:
			if absf(y)*1.6>=best:continue
			for dx in range(0,73,3):
				var score: float = dx+absf(y)*1.6
				if score>=best:
					break
				for side in [-1,1]:
					var candidate:=Rect2(home+Vector2(side*dx,y),size)
					if candidate.position.y<1 or candidate.end.y>382 or candidate.position.x<2 or candidate.end.x>299:
						continue
					var clear := true
					for other in taken:
						if other.intersects(candidate.grow(2)):
							clear = false
							break
					if clear:
						rect = candidate
						best = score
						break
		taken.append(rect)
		view.position = rect.position
		var pointer: Vector2 = head-rect.position
		if not view.progress.is_empty() and pointer.y < -30:
			pointer.y+=31
		view.leader.points = PackedVector2Array([Vector2(clampf(pointer.x,3,size.x-3),size.y-1 if pointer.y>0 else 0),pointer])

func gauge(y: int, value: float, limit: float, color: Color):
	var width:=36 if progress.is_empty() else 60
	bar(3,y,width,3,Color("584657"))
	if value>0:
		var pixels := maxi(1,floori(width*value/limit))
		bar(3,y,pixels,3,color)
		bar(3,y,pixels,1,color.lightened(0.28))

func _draw():
	if not stats:
		return
	var tint: Color = PALETTE[stats.display_team]
	leader.default_color = tint.darkened(0.25)
	if not progress.is_empty():
		if stats.dance_left>0:
			panel(0,0,80,16,Color("283958"),Color("94e7f4"))
			text_at(4,12,stats.style.skill.name,PAPER,10)
			text_at(48,12,"%.1f秒"%(ceili(stats.dance_left*10)*0.1),GOLD,10)
			draw_set_transform(Vector2(7,16))
		var height:=14 if name_only() else 21
		bar(1,0,64,height,INK)
		bar(0,1,66,height-2,INK)
		text_at(3,11,title,tint,11)
		text_at(39,11,"Lv.%d"%progress.level,GOLD,10)
		if not name_only():
			gauge(13,stats.health,stats.max_health,Color("ff8077"))
			gauge(17,stats.stamina,stats.max_stamina,MINT)
		return
	if name_only():
		var width:=int(tag_size().x)
		bar(1,0,width-2,14,INK)
		bar(0,1,width,12,INK)
		text_at(3,11,title,tint,12)
		return
	if stats.dance_left>0:
		panel(0,0,80,16,Color("283958"),Color("94e7f4"))
		text_at(4,12,stats.style.skill.name,PAPER,10)
		text_at(48,12,"%.1f秒"%(ceili(stats.dance_left*10)*0.1),GOLD,10)
		draw_set_transform(Vector2(19,16))
	bar(1,0,40,21,INK)
	bar(0,1,42,19,INK)
	bar(1,1,2,10,tint)
	text_at(5,11,title,tint,12)
	if stats.resting:
		bar(33,4,2,7,MINT)
		bar(31,6,6,2,MINT)
	elif stats.exhausted():
		bar(32,4,2,4,GOLD)
		bar(32,9,2,2,GOLD)
	gauge(13,stats.health,stats.max_health,Color("ff8077"))
	gauge(17,stats.stamina,stats.max_stamina,MINT)


