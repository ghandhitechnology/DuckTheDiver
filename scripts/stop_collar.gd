class_name StopCollar
extends Node2D
## The broken collar, after it came off. It is much too small to have been his.

const IRON := Color("#b98f63")
const DARK := Color("#17202c")

var velocity := Vector2.ZERO
var floor_y := 300.0
var _turn := 0.0
var _still := false


func _ready() -> void:
	z_index = 4
	add_to_group("airy")


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	if d.length() < radius and power > 0.5:
		_still = false
		velocity += (d.normalized() + dir + Vector2(0, -0.8)) * power * 40.0
		Game.sfx_at("stop_clink", global_position, -16.0, 0.1, 1.5)


func _physics_process(dt: float) -> void:
	if _still:
		return
	velocity.y += 700.0 * dt
	global_position += velocity * dt
	_turn += velocity.x * 0.03 * dt
	if global_position.y > floor_y:
		global_position.y = floor_y
		if velocity.y > 60.0:
			Game.sfx_at("stop_clink", global_position, -10.0, 0.1, 0.9)
			Game.fx.dust(global_position, 3)
		velocity = Vector2(velocity.x * 0.5, -velocity.y * 0.3 if velocity.y > 60.0 else 0.0)
		_still = velocity.length() < 12.0
		if _still:
			_turn = 0.0
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, -5), _turn)
	var band := PackedVector2Array()
	for i in 13:  # Still bent into the shape of his neck.
		var a := lerpf(-0.5, 3.9, i / 12.0)
		band.append(Vector2(cos(a) * 15.0, sin(a) * 4.6))
	draw_polyline(band, DARK, 7.0)
	draw_polyline(band, Color("#315a68"), 5.0)
	for i in 12:
		if i > 1 and i < 11:
			draw_line(band[i] + Vector2(0, -1), band[i + 1] + Vector2(0, -1), Color("#62949b"), 1.0)
	draw_rect(Rect2(-20, -7, 11, 9), DARK)
	draw_rect(Rect2(-19, -6, 9, 7), IRON)
	draw_rect(Rect2(-17, -4, 5, 3), DARK)
	draw_line(Vector2(-14, -6), Vector2(-10, -11), Color("#d9bd94"), 1.0)
