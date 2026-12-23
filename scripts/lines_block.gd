@tool
class_name LinesBlock
extends Node2D
## A block of flats seen from the courtyard. You climb about in front of it: every window sill holds a
## duck. Its position is the bottom left corner, on the ground. Storeys are as high as in every house.

const FRONTS := [preload("res://art/facade_0.png"), preload("res://art/facade_1.png"), preload("res://art/facade_2.png")]
const BARE := [preload("res://art/w_bare_0.png"), preload("res://art/w_bare_1.png"), preload("res://art/w_bare_2.png")]
const ROOF := preload("res://art/roof_edge.png")
const CORNER := preload("res://art/w_corner.png")
const IVY := preload("res://art/ivy.png")
const TILE := Vector2(110, 190)
const SILL := 135.0  ## Below the top of its storey.

@export var across := 4  ## Windows side by side.
@export var storeys := 6
@export_range(0, 2) var look := 0
## Walls without a window: how many from the left, and which storey. For doors and anything else that hangs there.
@export var bare: PackedVector2Array = []
@export var corner := 1  ## Which side faces the courtyard: -1 is left, 1 is right.
@export var random_seed := 1


func _ready() -> void:
	z_index = -7
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if Engine.is_editor_hint():
		return
	for k in range(1, storeys):
		for i in across:
			if not Vector2(i, k) in bare:
				_ledge(Rect2(i * TILE.x + 15.0, -(k + 1) * TILE.y + SILL, 80, 4))
	_ledge(Rect2(-4, -storeys * TILE.y, across * TILE.x + 8.0, 4))  # The roof.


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
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	var wide := across * TILE.x
	var high := storeys * TILE.y
	for k in storeys:
		for i in across:
			var at := Vector2(i * TILE.x, -(k + 1) * TILE.y)
			var pick: int = r.randi_range(0, 2) if k > 0 else [6, 5, 4, 6][(i + random_seed) % 4]
			if Vector2(i, k) in bare:
				draw_texture(BARE[look], at)
			else:
				draw_texture_rect_region(FRONTS[look], Rect2(at, TILE), Rect2(pick * TILE.x, 0, TILE.x, TILE.y))
				if k > 0 and r.randf() < 0.4:
					draw_texture_rect_region(IVY, Rect2(at + Vector2(20, SILL + 5), Vector2(34, 40)), Rect2(r.randi_range(0, 90), 0, 34, 40))
	for k in storeys:  # Its side, round the corner.
		draw_texture(CORNER, Vector2(wide if corner > 0 else -30.0, -(k + 1) * TILE.y))
	var a := -30.0 if corner < 0 else 0.0
	draw_texture_rect_region(ROOF, Rect2(a - 4, -high - 3, wide + 38, 20), Rect2(0, 0, wide + 38, 20))
	for i in 9:  # The deeper down, the less of the evening gets here.
		var f := i / 9.0
		draw_rect(Rect2(a, -high * (1.0 - f) * 0.62, wide + 30, high * 0.62 / 9.0), Color(0.05, 0.07, 0.17, 0.05 + 0.36 * f))
	var x := 40.0
	while x < wide - 30.0:  # Aerials.
		var tall := r.randf_range(30.0, 58.0)
		draw_line(Vector2(x, -high), Vector2(x, -high - tall), Color("#333b5b"), 2.0)
		for i in 4:
			draw_line(Vector2(x - 13 + i * 2, -high - tall + 3 + i * 5), Vector2(x + 13 - i * 2, -high - tall + 1 + i * 5), Color("#333b5b"), 1.0)
		x += r.randf_range(90.0, 190.0)
