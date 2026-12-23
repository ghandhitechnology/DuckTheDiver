@tool
class_name YardThing
extends Node2D
## Something that stands in the playground or in the school. Works like Furniture: its position is the
## middle of its feet, and its flat parts are ledges.

## Picture, how far in front it is drawn, and the flat parts: from, to, and how far below the top.
const KINDS := {
	"heap": [preload("res://art/y_heap.png"), 1, [[36, 118, 22], [350, 394, 176], [294, 338, 134], [236, 280, 92], [180, 224, 52]]],
	"swings": [preload("res://art/y_swings.png"), -4, [[18, 250, 9]]],
	"slide": [preload("res://art/y_slide.png"), -3, [[44, 98, 52], [28, 58, 95], [22, 58, 138]]],
	"slide_edge": [preload("res://art/y_slide_edge.png"), 9, []],
	"climb": [preload("res://art/y_climb.png"), -3, [[44, 96, 8], [2, 140, 52], [2, 94, 96], [112, 140, 96]]],
	"tree": [preload("res://art/y_tree.png"), -4, [[144, 230, 295], [246, 304, 253], [96, 226, 207]]],
	"table": [preload("res://art/y_table.png"), -3, [[0, 120, 6]]],
	"low_bench": [preload("res://art/y_bench.png"), -3, [[0, 112, 0]]],
	"hut": [preload("res://art/y_hut.png"), -5, []],
	"balcony": [preload("res://art/y_balcony.png"), -6, [[0, 150, 112]]],
	"rail": [preload("res://art/y_rail.png"), 9, []],
	"fence": [preload("res://art/y_fence.png"), -6, []],
	"gate": [preload("res://art/y_gate.png"), -5, []],
	"school": [preload("res://art/y_school.png"), -9, []],
	"doors": [preload("res://art/sc_doors.png"), -6, []],
	"hooks": [preload("res://art/sc_hooks.png"), -6, []],
	"shoes": [preload("res://art/sc_shoes.png"), -5, [[0, 150, 14]]],
	"pile": [preload("res://art/sc_pile.png"), 5, []],
	"lockers": [preload("res://art/sc_lockers.png"), -5, [[0, 104, 0]]],
	"desk": [preload("res://art/sc_desk.png"), -4, [[0, 56, 10]]],
	"small_chair": [preload("res://art/sc_chair.png"), -5, [[0, 22, 22]]],
	"teacher": [preload("res://art/sc_teacher.png"), -4, [[0, 124, 12]]],
	"long_shelf": [preload("res://art/sc_shelf.png"), -5, [[0, 120, 46], [0, 120, 88]]],
	"brown_duck": [preload("res://art/sc_duck.png"), -4, []],
	"globe_stand": [preload("res://art/sc_globe_stand.png"), -3, []],
}

@export var kind := "swings":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()
@export var repeat := 1  ## Copies side by side, for a fence.


func _ready() -> void:
	z_index = KINDS[kind][1]
	if Engine.is_editor_hint():
		return
	var size: Vector2 = KINDS[kind][0].get_size()
	for l: Array in KINDS[kind][2]:
		var a: float = size.x - l[1] if flip else l[0]
		add_child(ledge(Rect2(a - roundf(size.x * 0.5), l[2] - size.y, l[1] - l[0], 4)))


## A flat top that you can jump up through.
static func ledge(r: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.add_to_group("one_way")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	shape.one_way_collision = true
	shape.position = r.get_center()
	body.add_child(shape)
	return body


## Takes the duck along. Its body has weight and would trail behind, so most of it comes too.
static func carry(duck: Duckling, by: Vector2, grip := 0.9) -> void:
	duck.global_position += by
	for i in duck.body._p.size():
		duck.body._p[i] += by * grip


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	for i in repeat:
		draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5) + i * tex.get_width(), -tex.get_height()))
