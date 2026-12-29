extends Node2D

const INK := Color("392f40")
const TEAL := Color("245660")
const GOLD := Color("f3b65e")
const PAPER := Color("fff3d4")
var font := SystemFont.new()


func _ready():
	font.font_names = PackedStringArray(["SimSun", "Microsoft YaHei", "Noto Sans CJK SC"])
	font.hinting = TextServer.HINTING_NORMAL
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

func bar(x: int, y: int, w: int, h: int, color: Color):
	draw_rect(Rect2(x,y,w,h),color)

func panel(x: int, y: int, w: int, h: int, fill: Color, rim: Color):
	bar(x+2,y+3,w-2,h,Color("36293d55"))
	bar(x+2,y,w-4,h,INK)
	bar(x,y+2,w,h-4,INK)
	bar(x+1,y+2,w-2,h-4,rim)
	bar(x+2,y+1,w-4,h-2,rim)
	bar(x+2,y+2,w-4,h-4,fill)

func text_at(x: int, y: int, value: String, color: Color, size := 12):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
