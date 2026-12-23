@tool
class_name StairsThing
extends Node2D
## Something people left behind in the stairwell's flats. Works like furniture.gd: its position is the
## middle of its feet, and its flat parts are ledges.

## Picture, and the parts you can stand on: from, to, and how far below the top of the picture.
const KINDS := {
	"table": [preload("res://art/stairs_table.png"), [[4, 136, 3]]],
	"shelf": [preload("res://art/stairs_shelf.png"), [[1, 61, 16]]],
	"tv": [preload("res://art/stairs_tv.png"), [[8, 62, 15]]],
	"piano": [preload("res://art/stairs_piano.png"), [[6, 106, 6], [0, 112, 42]]],
	"tub": [preload("res://art/stairs_tub.png"), [[2, 116, 8]]],
	"basin": [preload("res://art/stairs_basin.png"), [[2, 46, 57]]],
	"toilet": [preload("res://art/stairs_toilet.png"), [[2, 20, 4], [16, 40, 30]]],
	"bed": [preload("res://art/stairs_bed.png"), [[10, 126, 27]]],
	"dollhouse": [preload("res://art/stairs_dollhouse.png"), []],
	"chest": [preload("res://art/stairs_chest.png"), [[2, 54, 5]]],
	"bookcase": [preload("res://art/stairs_bookcase.png"), [[48, 84, 112], [34, 70, 74], [20, 56, 38], [6, 42, 8]]],
	"bike": [preload("res://art/stairs_bike.png"), []],
	"bench": [preload("res://art/stairs_bench.png"), [[2, 118, 20]]],
	"machine": [preload("res://art/stairs_machine.png"), [[1, 53, 1]]],
	"linen": [preload("res://art/stairs_linen.png"), []],
	"pram": [preload("res://art/stairs_pram.png"), []],
	"pots": [preload("res://art/stairs_pots.png"), []],
	"milk": [preload("res://art/stairs_milk.png"), []],
	"bowl": [preload("res://art/stairs_bowl.png"), []],
	"plant": [preload("res://art/stairs_plant.png"), []],
	"crown": [preload("res://art/stairs_crown.png"), []],
	"hatch": [preload("res://art/stairs_hatch.png"), []],
}

@export var kind := "table":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()


func _ready() -> void:
	z_index = {"plant": -6, "crown": 9, "linen": 9, "tv": -4, "hatch": 9}.get(kind, -5)
	if Engine.is_editor_hint() or not KINDS.has(kind):
		return
	var size: Vector2 = KINDS[kind][0].get_size()
	for t: Array in KINDS[kind][1]:
		var a: float = size.x - t[1] if flip else t[0]
		_ledge(Rect2(a - roundf(size.x * 0.5), t[2] - size.y, t[1] - t[0], 4))


func _ledge(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.add_to_group("one_way")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	shape.one_way_collision = true
	shape.position = r.get_center()
	body.add_child(shape)
	add_child(body)


func _draw() -> void:
	if not KINDS.has(kind):
		return
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height()))
