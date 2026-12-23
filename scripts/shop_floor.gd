@tool
class_name ShopFloor
extends StaticBody2D
## A block of the supermarket: the tiled floor, the gallery upstairs, or bare concrete.

const FILL := preload("res://art/shop_fill.png")
const TOP := preload("res://art/shop_top.png")
const DECK := preload("res://art/shop_deck.png")
const IVY := preload("res://art/ivy.png")

@export var size := Vector2(64, 32):
	set(v):
		size = v
		queue_redraw()
@export_enum("tiles", "deck", "bare") var look := "tiles":
	set(v):
		look = v
		queue_redraw()
@export var one_way := false
@export_flags("left", "right") var edges := 3  ## Which sides are open to the air.
@export var hangs := 0  ## How much ivy grows over its edges.


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -6
	if Engine.is_editor_hint():
		return
	if one_way:
		add_to_group("one_way")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	shape.position = size * 0.5
	shape.one_way_collision = one_way
	add_child(shape)


func _draw() -> void:
	if look == "deck":
		draw_texture_rect_region(DECK, Rect2(0, 0, size.x, minf(18.0, size.y)), Rect2(global_position.x, 0, size.x, minf(18.0, size.y)))
	else:
		draw_texture_rect_region(FILL, Rect2(Vector2.ZERO, size), Rect2(global_position, size))
		var y := 20.0
		var dark := 0.0
		while y < size.y:  # Darker the deeper it goes.
			dark = minf(0.6, dark + 0.1)
			var tall := minf(16.0, size.y - y)
			draw_rect(Rect2(0, y, size.x, tall), Color(0.01, 0.03, 0.06, dark))
			y += 16.0
		if look == "tiles":
			draw_texture_rect_region(TOP, Rect2(0, 0, size.x, minf(16.0, size.y)), Rect2(global_position.x, 0, size.x, minf(16.0, size.y)))
		else:
			draw_rect(Rect2(0, 0, size.x, 2), Color("#66798a"))
			draw_rect(Rect2(0, 2, size.x, 1), Color("#334353"))
		draw_rect(Rect2(0, size.y - 1, size.x, 1), Color("#070b12", 0.8))
	if edges & 1:
		draw_rect(Rect2(0, 0, 1, size.y), Color("#66798a", 0.6))
	if edges & 2:
		draw_rect(Rect2(size.x - 1, 0, 1, size.y), Color("#b9a08a", 0.4))
	var r := RandomNumberGenerator.new()
	r.seed = int(global_position.x) + int(size.x)
	for i in hangs:
		var x := r.randf() * maxf(1.0, size.x - 34.0)
		draw_texture_rect_region(IVY, Rect2(x, size.y - 1.0, 34, 40), Rect2(r.randi_range(0, 90), 0, 34, 40))
