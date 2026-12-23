class_name Shelter
extends Node2D
## A dry place: under a roof, inside a hut, in a pipe. The rain that comes with the siren doesn't reach it,
## and neither does the smog. `size` spreads out from the top left corner. You can't see it, so make sure
## that something over it looks like a roof.

@export var size := Vector2(120, 80)


func _ready() -> void:
	add_to_group("shelter")


func covers(p: Vector2) -> bool:
	return Rect2(global_position, size).has_point(p)
