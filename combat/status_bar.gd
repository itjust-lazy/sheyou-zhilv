extends "res://combat/pixel_panel.gd"

const Vitals := preload("res://combat/vitals.gd")
const MINT := Color("65dbaf")
const SIZE := Vector2(42,21)
const PALETTE := [Color("b6b3c6"),Color("ffac66"),Color("6bdce4")]
var stats: Vitals
var title: String
var leader := Line2D.new()

func bind(data: Vitals, actor_name: String):
	stats = data
	title = actor_name
	leader.z_index = -1
	leader.width = 1
	add_child(leader)
	stats.changed.connect(queue_redraw)
	queue_redraw()

# Reserve character silhouettes first. Short leaders keep offset tags identifiable.
static func arrange(views: Array):
	var taken: Array[Rect2] = []
	for view in views:
		var feet: Vector2 = view.stats.feet().round()
		taken.append(Rect2(feet-Vector2(10,29),Vector2(20,30)))
	for view in views:
		var head: Vector2 = view.stats.feet().round()-Vector2(0,30)
		var home := head-Vector2(21,23)
		var rect := Rect2(home,SIZE)
		var best := INF
		# Prefer shifting left or right by just the overlap rather than stacking.
		for y in [0,-12,-24,-36,-48,60]:
			for dx in range(0,73,3):
				var score: float = dx+absf(y)*1.6
				if score>=best:
					break
				for side in [-1,1]:
					var candidate := Rect2(home+Vector2(side*dx,y),SIZE)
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
		view.leader.points = PackedVector2Array([Vector2(clampf(pointer.x,3,39),20 if pointer.y>0 else 0),pointer])

func gauge(y: int, value: float, limit: float, color: Color):
	bar(3,y,36,3,Color("584657"))
	if value>0:
		var pixels := maxi(1,floori(36*value/limit))
		bar(3,y,pixels,3,color)
		bar(3,y,pixels,1,color.lightened(0.28))

func _draw():
	if not stats:
		return
	var tint: Color = PALETTE[stats.display_team]
	leader.default_color = tint.darkened(0.25)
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


