class_name SchoolBoard
extends Note
## The blackboard. Its position is on the floor under its middle.

const BOARD := preload("res://art/sc_board.png")

@export var high := 54.0  ## Height of the chalk tray above the floor.


func _ready() -> void:
	super()
	z_index = -6
	remove_from_group("lights")


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < 70.0 and p.y < global_position.y + 4.0 and p.y > global_position.y - 60.0


func _draw() -> void:
	draw_texture(BOARD, Vector2(-103, -high - 90))
	if not read:  # Chalk catches the light.
		var a := 0.05 + 0.04 * sin(_time * 2.0)
		draw_rect(Rect2(-98, -high - 85, 196, 75), Color(1.0, 0.95, 0.8, a))
