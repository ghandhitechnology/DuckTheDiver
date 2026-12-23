@tool
class_name Solid
extends StaticBody2D
## A block of ground. Drag it around in the editor and change its size there.

@export var size := Vector2(64, 32):
	set(v):
		size = v
		_build()
@export_enum("mud", "concrete", "pipe", "iron", "road") var look := "mud":
	set(v):
		look = v
		queue_redraw()
## Seen from below: the lit edge and everything that hangs from it are drawn underneath.
@export var ceiling := false:
	set(v):
		ceiling = v
		queue_redraw()
@export var one_way := false:
	set(v):
		one_way = v
		_build()

# Preloaded, because a texture that nothing holds on to disappears after it is drawn.
const FILL := {"mud": preload("res://art/fill_mud.png"), "concrete": preload("res://art/fill_concrete.png"),
	"pipe": preload("res://art/fill_pipe.png"), "road": preload("res://art/fill_road.png")}
const TOP := {"mud": preload("res://art/top_mud.png"), "concrete": preload("res://art/top_concrete.png"),
	"pipe": preload("res://art/top_pipe.png"), "road": preload("res://art/top_road.png")}
const UNDER := preload("res://art/under_pipe.png")
const IRON := preload("res://art/walk_iron.png")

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
	if look == "iron":
		draw_texture_rect_region(IRON, Rect2(0, 0, size.x, 14), Rect2(global_position.x, 0, size.x, 14))
		return
	var fill: Texture2D = FILL[look]
	var top: Texture2D = TOP[look]
	draw_texture_rect_region(fill, Rect2(Vector2.ZERO, size), Rect2(global_position, size))
	# Ground gets darker the deeper it goes.
	var y := 18.0
	var dark := 0.0
	while y < size.y:
		dark = minf(0.72, dark + 0.12)
		var tall := minf(14.0, size.y - y)
		draw_rect(Rect2(0, size.y - y - tall if ceiling else y, size.x, tall), Color(0.02, 0.07, 0.1, dark))
		y += 14.0
	for part in _bare(-1.0):
		draw_rect(Rect2(0, part.x, 1, part.y - part.x), Color("#6f8b7e", 0.55))
	for part in _bare(size.x + 1.0):
		draw_rect(Rect2(size.x - 2, part.x, 2, part.y - part.x), Color("#e0b87a", 0.4))
	if ceiling:
		draw_texture_rect_region(UNDER, Rect2(0, size.y - 1, size.x, 26), Rect2(global_position.x, 0, size.x, 26))
		return
	draw_rect(Rect2(0, size.y - 2, size.x, 2), Color("#0a1a22", 0.8))
	draw_texture_rect_region(top, Rect2(0, 0, size.x, minf(16.0, size.y)), Rect2(global_position.x, 0, size.x, minf(16.0, size.y)))


## The parts of a side that stand free, as pairs of top and bottom. Where another block touches it, there is no edge to see.
func _bare(x: float) -> Array[Vector2]:
	var parts: Array[Vector2] = [Vector2(0.0, size.y)]
	for other in get_parent().get_children():
		if other == self or not other is Solid or not other.visible or other.one_way or other.look == "iron":
			continue
		var there := Rect2(other.position - position, other.size)
		if x < there.position.x or x > there.end.x:
			continue
		var left: Array[Vector2] = []
		for part in parts:
			if there.end.y <= part.x or there.position.y >= part.y:
				left.append(part)
				continue
			if there.position.y > part.x:
				left.append(Vector2(part.x, minf(part.y, there.position.y)))
			if there.end.y < part.y:
				left.append(Vector2(maxf(part.x, there.end.y), part.y))
		parts = left
	return parts
