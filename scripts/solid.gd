@tool
class_name Solid
extends StaticBody2D
## A block of ground. Drag it around in the editor and change its size there.

@export var size := Vector2(64, 32):
	set(v):
		size = v
		_build()
@export_enum("mud", "concrete") var look := "mud":
	set(v):
		look = v
		queue_redraw()
@export var one_way := false:
	set(v):
		one_way = v
		_build()

# Preloaded, because a texture that nothing holds on to disappears after it is drawn.
const FILL := {"mud": preload("res://art/fill_mud.png"), "concrete": preload("res://art/fill_concrete.png")}
const TOP := {"mud": preload("res://art/top_mud.png"), "concrete": preload("res://art/top_concrete.png")}

var _shape: CollisionShape2D


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = size / 2.0
	_shape.one_way_collision = one_way
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	queue_redraw()


func _draw() -> void:
	var fill: Texture2D = FILL[look]
	var top: Texture2D = TOP[look]
	draw_texture_rect_region(fill, Rect2(Vector2.ZERO, size), Rect2(global_position, size))
	# Ground gets darker the deeper it goes.
	var y := 18.0
	var dark := 0.0
	while y < size.y:
		dark = minf(0.72, dark + 0.12)
		draw_rect(Rect2(0, y, size.x, minf(14.0, size.y - y)), Color(0.02, 0.07, 0.1, dark))
		y += 14.0
	draw_rect(Rect2(0, 0, 1, size.y), Color("#6f8b7e", 0.55))
	draw_rect(Rect2(size.x - 2, 0, 2, size.y), Color("#e0b87a", 0.4))
	draw_rect(Rect2(0, size.y - 2, size.x, 2), Color("#0a1a22", 0.8))
	draw_texture_rect_region(top, Rect2(0, 0, size.x, minf(16.0, size.y)), Rect2(global_position.x, 0, size.x, minf(16.0, size.y)))
