@tool
class_name Shutter
extends StaticBody2D
## A closed way that slides up out of the ground for good once Game.done has its flag.

const METAL := [Color("#1d2733"), Color("#2f3c4a"), Color("#495968"), Color("#687a88")]

@export var size := Vector2(16, 190):
	set(v):
		size = v
		queue_redraw()
@export var flag := ""
@export_enum("metal", "wood") var look := "metal"

var open := 0.0  ## 0 is shut, 1 is all the way up.
var _shape := CollisionShape2D.new()


func _ready() -> void:
	z_index = 4
	if Engine.is_editor_hint():
		return
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = size * 0.5
	add_child(_shape)
	if Game.done.has(flag):
		open = 1.0
		_shape.disabled = true


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or open >= 1.0 or not Game.done.has(flag):
		return
	if open == 0.0:
		Game.sfx_at("groan", global_position + size * 0.5, 0.0, 0.05, 1.5)
		Game.shake(0.25)
	open = minf(1.0, open + dt * 0.8)
	_shape.position.y = size.y * (0.5 - open)
	_shape.disabled = open > 0.85
	if randf() < dt * 30.0:
		Game.fx.dust(global_position + Vector2(size.x * 0.5, size.y), 1)
	queue_redraw()


func _draw() -> void:
	var tall := size.y * (1.0 - open * 0.94)
	var y := tall
	while y > 0.0:  # Slats, rolled up from below.
		var h := minf(9.0, y)
		draw_rect(Rect2(0, y - h, size.x, h), Color("#4d3730") if look == "wood" else METAL[1])
		draw_rect(Rect2(0, y - h, size.x, 1), Color("#936f54") if look == "wood" else METAL[3])
		draw_rect(Rect2(0, y - 2, size.x, 2), Color("#1d1518") if look == "wood" else METAL[0])
		y -= 9.0
