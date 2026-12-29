extends "res://combat/vitals.gd"

var knockout_only:=false
var invulnerable:=false

func damage(hp_loss:float,stamina_loss:float)->bool:
	if downed and invulnerable:return false
	return super(hp_loss,stamina_loss)

func can_act() -> bool:
	if knockout_only:return in_combat and not resting and not downed and health>0
	return super()
