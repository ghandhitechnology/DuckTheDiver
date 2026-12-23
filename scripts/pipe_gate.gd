class_name PipeGate
extends StaticBody2D
## Bars across the pipe. Its position is on the ground, in the middle of the bars.

@export var width := 48.0
@export var height := 200.0

const BARS := preload("res://art/pipe_bars.png")


func _ready() -> void:
	z_index = 2
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, height + 200.0)
	shape.shape = box
	shape.position = Vector2(0, -height * 0.5 - 100.0)
	add_child(shape)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	draw_texture_rect_region(BARS, Rect2(-width * 0.5, -height, width, height), Rect2(0, 0, width, height))
