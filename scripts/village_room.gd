class_name VillageRoom
extends SwampRoom
## The drowned village. The picture is always framed so that you see the water and what it mirrors.

const WATER := 312.0
const SEEN := 112.0  ## The middle of the picture is this far above the water,
const HEAD := 50.0  ## unless you climb so high that this would no longer fit above you.


func _ready() -> void:
	super()
	_fore = preload("res://art/vl_fore.png")
	music.volume_db = -22.0


func _wanted() -> Vector2:
	var goal := super()
	goal.y = minf(WATER - SEEN, duck.global_position.y + HEAD)
	return Vector2(goal.x, clampf(goal.y, bounds.position.y + 180, bounds.end.y - 180))
