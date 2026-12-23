class_name PondRows
extends Node2D
## The rows of basins behind the ones you walk between. They slide a little slower than the ground, so the farm
## seems to go on for a long way.

const ROWS := preload("res://art/pond_rows.png")
## The dark reeds close to the camera are lower here than elsewhere, so that you can see the water.
const FORE := preload("res://art/pond_fore.png")
const SLOW := 0.35  ## 0 moves with the ground, 1 stays where it is on the screen.


func _ready() -> void:
	z_index = -14
	if get_parent() is Room:
		get_parent()._fore = FORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var corner := camera.global_position - Vector2(320, 180)
	var x := -fposmod(corner.x * (1.0 - SLOW), 1280.0)
	var y := global_position.y - ROWS.get_height() + (corner.y - 60.0) * SLOW * 0.4
	draw_set_transform(-global_position)
	while x < 640.0:
		draw_texture(ROWS, Vector2(corner.x + x, y).round())
		x += 1280.0
	draw_rect(Rect2(corner.x, y + ROWS.get_height(), 640, 200), Color("#24464c"))
