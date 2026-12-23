@tool
class_name WarmThing
extends Node2D
## Something that stands in the greenhouse or among the reeds and doesn't move. Works like Furniture: its
## position is the middle of its feet, and its flat parts are ledges.

## Picture, how far in front it is drawn, and the flat parts: from, to, and how far below the top.
const KINDS := {
	"house": [preload("res://art/warm_house.png"), -6, []],
	"table_a": [preload("res://art/warm_table_a.png"), -3, [[2, 158, 40]]],
	"table_b": [preload("res://art/warm_table_b.png"), -3, [[2, 158, 76]]],
	"table_c": [preload("res://art/warm_table_c.png"), -3, [[0, 30, 40], [30, 58, 50], [58, 86, 59], [86, 114, 68], [114, 145, 78]]],
	"crate": [preload("res://art/warm_crate.png"), -2, [[0, 46, 0]]],
	"sack": [preload("res://art/warm_sack.png"), -2, []],
	"butt": [preload("res://art/warm_butt.png"), -3, [[3, 41, 2]]],
	"barrow": [preload("res://art/warm_barrow.png"), 1, [[18, 74, 22]]],
	"door": [preload("res://art/warm_door.png"), -3, []],
	"pumpkin": [preload("res://art/warm_pumpkin.png"), 1, []],
}

@export var kind := "table_a":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()
@export var before := false  ## In front of the duck.


func _ready() -> void:
	z_index = 10 if before else KINDS[kind][1]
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


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height()))
