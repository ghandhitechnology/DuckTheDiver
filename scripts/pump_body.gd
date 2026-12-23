@tool
class_name PumpBody
extends Node2D
## One of the three big pumps. Its foot, its flanges and its round back are ledges.
## Its position is the lower left corner.

const PICTURES := {1: preload("res://art/pump_one.png"), 2: preload("res://art/pump_two.png"), 3: preload("res://art/pump_three.png")}
const LEDGES: Array[Rect2] = [Rect2(4, -16, 142, 6), Rect2(6, -58, 62, 6), Rect2(6, -98, 62, 6), Rect2(80, -95, 40, 6)]

@export_range(1, 3) var number := 1:
	set(v):
		number = v
		queue_redraw()


func _ready() -> void:
	z_index = -5
	if Engine.is_editor_hint():
		return
	for r in LEDGES:
		add_child(YardThing.ledge(r))


func _draw() -> void:
	draw_texture(PICTURES[number], Vector2(0, -150))
