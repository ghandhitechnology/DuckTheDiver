@tool
class_name Furniture
extends Node2D
## Something people left behind. To a duckling a table is a roof and a bookcase is a cliff.
##
## Its position is the middle of its feet.

## Picture, and the flat parts you can stand on: from, to, and how far below the top of the picture.
const KINDS := {
	"table": [preload("res://art/f_table.png"), [[4, 136, 24]]],
	"chair": [preload("res://art/f_chair.png"), [[5, 40, 43]]],
	"stove": [preload("res://art/f_stove.png"), [[0, 64, 13]]],
	"fridge": [preload("res://art/f_fridge.png"), [[2, 58, 2]]],
	"sofa": [preload("res://art/f_sofa.png"), [[16, 158, 38], [14, 160, 5]]],
	"shelf": [preload("res://art/f_shelf.png"), [[0, 100, 0], [0, 100, 48], [0, 100, 96]]],
	"tv": [preload("res://art/f_tv.png"), [[6, 66, 8]]],
	"bed": [preload("res://art/f_bed.png"), [[10, 176, 37]]],
	"wardrobe": [preload("res://art/f_wardrobe.png"), [[0, 96, 0]]],
	"cases": [preload("res://art/f_cases.png"), [[2, 56, 22]]],
	"boxes": [preload("res://art/f_boxes.png"), [[8, 48, 0], [0, 88, 50]]],
	"post": [preload("res://art/f_post.png"), []],
	"radiator": [preload("res://art/f_radiator.png"), [[0, 80, 4]]],
	"clock": [preload("res://art/f_clock.png"), []],
	"picture": [preload("res://art/f_picture.png"), []],
	"lamp": [preload("res://art/f_lamp.png"), []],
	"car": [preload("res://art/s_car.png"), [[74, 202, 8], [10, 70, 49], [206, 254, 49]]],
	"bus": [preload("res://art/s_bus.png"), [[2, 458, 6]]],
	"bench": [preload("res://art/s_bench.png"), [[0, 92, 22]]],
	"street_lamp": [preload("res://art/s_lamp.png"), [[54, 90, 3]]],
	"town_sign": [preload("res://art/s_sign_town.png"), [[0, 130, 0]]],
	"bus_sign": [preload("res://art/s_sign_bus.png"), [[0, 130, 0]]],
	"rubble": [preload("res://art/s_rubble.png"), [[116, 214, 14], [62, 116, 62], [20, 70, 100]]],
	"barrier": [preload("res://art/s_barrier.png"), [[6, 164, 26]]],
	"hut": [preload("res://art/s_hut.png"), [[0, 128, 6], [6, 66, 92]]],
	"grate": [preload("res://art/s_grate.png"), []],
	"car_tree": [preload("res://art/t_car.png"), []],
	"house_tree": [preload("res://art/t_house.png"), []],
}
## The limbs of the tree in the house: height, and which side of the trunk. A living staircase.
const LIMBS := [[38, 1], [76, -1], [114, 1], [152, -1], [228, -1], [266, 1], [304, -1], [342, 1], [418, 1], [456, -1], [494, -1], [532, 1]]

@export var kind := "table":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()


func _ready() -> void:
	z_index = {"bus": -4, "car": -4, "grate": 2, "car_tree": -5, "house_tree": -6, "rubble": 1}.get(kind, -5)
	if Engine.is_editor_hint() or not KINDS.has(kind):
		return
	var tex: Texture2D = KINDS[kind][0]
	var size := tex.get_size()
	var tops: Array = KINDS[kind][1].duplicate()
	if kind == "house_tree":
		for l: Array in LIMBS:
			tops.append([338 if l[1] > 0 else 222, 418 if l[1] > 0 else 302, 900 - l[0]])
	for t: Array in tops:
		var a: float = size.x - t[1] if flip else t[0]
		_ledge(Rect2(a - size.x * 0.5, t[2] - size.y, t[1] - t[0], 4))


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
