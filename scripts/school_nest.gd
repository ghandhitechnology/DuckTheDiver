class_name SchoolNest
extends Nest
## A bed of forgotten coats. You sink in up to the wing.

const PILE := preload("res://art/sc_pile.png")

var _fold := Node2D.new()


func _ready() -> void:
	super()
	_fold.z_as_relative = false
	_fold.z_index = 9
	add_child(_fold)
	_fold.draw.connect(func(): _fold.draw_texture_rect_region(PILE, Rect2(-75, -8, 150, 9), Rect2(0, 31, 150, 9)))


func _draw() -> void:
	draw_texture_rect(_glow, Rect2(-92, -62, 184, 88), false, Color(1.0, 0.76, 0.48, 0.3 + 0.03 * sin(_time * 0.9)))
	draw_texture(PILE, Vector2(-75, -39))
