extends RefCounted

const PATH := "user://challenge-1v5.cfg"
const RUSH_PATH := "user://challenge-boss-rush.cfg"
const NINE_PATH := "user://challenge-nine-rush.cfg"
const LEVELS := ["简单","普通","困难"]
const SCALE := [0.75,1.0,1.2]

static func label(file:ConfigFile,id:StringName,level:int) -> String:
	var best:float=file.get_value(String(id),str(level),0.0)
	return "%.2fs"%best if best>0 else "未通关"

static func record(id:StringName,level:int,seconds:float,path:=PATH) -> String:
	var file:=ConfigFile.new()
	var err:=file.load(path)
	if err!=OK and err!=ERR_FILE_NOT_FOUND:return "纪录读取失败"
	var best:float=file.get_value(String(id),str(level),INF)
	if seconds>=best:return "最佳  %.2f 秒"%best
	file.set_value(String(id),str(level),seconds)
	return "刷新最佳纪录" if file.save(path)==OK else "纪录保存失败"
