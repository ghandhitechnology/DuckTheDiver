class_name PipeBackdrop
extends Node2D
## The inside of the waste pipe: a brick wall with side mouths, and a second tunnel seen through
## them. Both are painted bright. The room's light decides how much of them you see.

const DEEP := preload("res://art/pipe_deep.png")
const WALL := preload("res://art/pipe_wall.png")
const DEEP_SPEED := Vector2(0.4, 0.4)
const WALL_SPEED := Vector2(0.78, 0.78)

## How far up or down the wall is painted, so its middle sits in the middle of the pipe.
@export var wall_y := -152.0

var _corner := Vector2.ZERO


func _ready() -> void:
	z_index = -100


func follow(corner: Vector2, _dt: float) -> void:
	_corner = corner
	global_position = corner
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("#0a1114"))
	_layer(DEEP, DEEP_SPEED, -40.0)
	_layer(WALL, WALL_SPEED, wall_y)


func _layer(tex: Texture2D, speed: Vector2, y: float) -> void:
	var x := -fposmod(_corner.x * speed.x, float(tex.get_width()))
	while x < 640.0:
		draw_texture(tex, Vector2(x, y - _corner.y * speed.y).round())
		x += tex.get_width()
