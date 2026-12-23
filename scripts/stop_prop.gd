@tool
class_name StopProp
extends Node2D
## What people left at the last stop. Its position is the middle of its feet.

## Picture, and the flat parts you can stand on: from, to, and how far below the top of the picture.
const KINDS := {
	"shelter": [preload("res://art/stop_shelter.png"), [[0, 168, 2]]],
	"sign": [preload("res://art/stop_sign.png"), []],
	"cases": [preload("res://art/stop_cases.png"), [[2, 42, 16], [47, 77, 8], [82, 126, 20], [131, 155, 12], [190, 228, 22]]],
	"pile": [preload("res://art/stop_pile.png"), [[6, 50, 14], [0, 62, 40]]],
	"gate": [preload("res://art/stop_gate.png"), []],
	"bridge": [preload("res://art/stop_bridge.png"), []],
	"far_side": [preload("res://art/stop_far_side.png"), []],
	"spot": [null, []],
}

@export var kind := "cases":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()

var _time := 0.0


func _ready() -> void:
	z_index = {"far_side": -12, "bridge": -9, "gate": -5, "shelter": -5, "spot": -3}.get(kind, -3)
	if Engine.is_editor_hint() or not KINDS.has(kind) or KINDS[kind][0] == null:
		set_process(false)
		return
	set_process(kind == "far_side")
	var size: Vector2 = KINDS[kind][0].get_size()
	for t: Array in KINDS[kind][1]:
		var a: float = size.x - t[1] if flip else t[0]
		var body := StaticBody2D.new()
		body.add_to_group("one_way")
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(t[1] - t[0], 4)
		shape.shape = box
		shape.one_way_collision = true
		shape.position = Vector2(a - size.x * 0.5 + (t[1] - t[0]) * 0.5, t[2] - size.y + 2.0)
		body.add_child(shape)
		add_child(body)


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _draw() -> void:
	if kind == "spot":
		_draw_spot()
		return
	if not KINDS.has(kind):
		return
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height()))
	if kind == "far_side" and fmod(_time, 2.6) < 1.3:  # Somebody left the warning lights on.
		for p: Vector2 in [Vector2(0, -252), Vector2(-183, -196), Vector2(100, -207)]:
			draw_rect(Rect2(p, Vector2(2, 2)), Color("#ff6a4c"))


## Thirty years of sitting in the same place. The road is worn smooth and pale, and dust lies all round it.
func _draw_spot() -> void:
	for i in 5:
		var w := 62.0 - i * 9.0
		draw_rect(Rect2(-w - 4.0, i, w * 2.0, 1), Color(0.72, 0.66, 0.6, 0.1 + i * 0.05))
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var x := side * (58.0 + i * 5.0) - 4.0
			draw_rect(Rect2(x, -1.0 - float(i % 3 == 1), 5, 2), Color("#8b7a68", 0.75 - i * 0.07))
	for i in 7:  # Where his claws were when a car came by, or something that sounded like one.
		draw_line(Vector2(20 + i * 5, 2), Vector2(25 + i * 5, 3), Color(0.05, 0.07, 0.1, 0.55), 1.0)
