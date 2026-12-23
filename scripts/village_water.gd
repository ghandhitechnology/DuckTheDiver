class_name VillageWater
extends Sewer
## The water that came when nobody looked after the dam any more. It is clean and deep, it lies still
## between the houses, and when the wind comes you see it run across.

const REACH := 380.0  ## Further away from the middle of the picture than this, nothing moves.
const SUN := 452.0  ## Where the sun stands on the screen, see bg_sky.

var wind := 0.0  ## Pixels a second, with a sign. The room sets it.
var _blown := 0.0
var _lap := 2.0


func _ready() -> void:
	super()
	add_to_group("village_water")
	_mesh_mat.shader = preload("res://shaders/village_water.gdshader")
	_mesh_mat.set_shader_parameter("noise", preload("res://art/noise.png"))
	_mesh_mat.set_shader_parameter("depth", depth)


func _process(dt: float) -> void:
	dt = minf(dt, 0.033)
	_time += dt
	_clock += dt
	_feel_duck(dt)
	var left := get_global_transform_with_canvas().origin.x
	var middle := 320.0 - left
	var a := clampi(int((middle - REACH) / STEP), 0, _y.size() - 1)
	var b := clampi(int((middle + REACH) / STEP), 0, _y.size() - 1)
	var chop := clampf(absf(wind) / 120.0, 0.0, 1.0) * 1.5 + _rough * 1.7
	var way := signf(wind) * 3.4
	for i in range(a, b + 1):
		var l := _y[maxi(0, i - 1)]
		var r := _y[mini(_y.size() - 1, i + 1)]
		var goal := 0.35 * sin(_clock * 1.1 + i * 0.13)
		if chop > 0.02:
			goal += chop * (sin(_clock * way - i * 0.27) + 0.5 * sin(_clock * way * 1.7 - i * 0.61))
		_v[i] += ((l + r - 2.0 * _y[i]) * 420.0 - (_y[i] - goal) * 36.0 - _v[i] * 1.9) * dt
	for i in range(a, b + 1):
		_y[i] = clampf(_y[i] + _v[i] * dt, -9.0, 9.0)
	_blown += wind * 0.7 * dt
	_mesh_mat.set_shader_parameter("wind", wind)
	_mesh_mat.set_shader_parameter("blown", _blown)
	_mesh_mat.set_shader_parameter("rough", _rough)
	_lap -= dt * (1.0 + absf(wind) * 0.02)
	if _lap < 0.0 and Game.player:
		_lap = randf_range(1.6, 4.5)
		poke(global_position.x + clampf(middle + randf_range(-300, 300), 0.0, width), randf_range(-8, 8))
		Game.sfx_at("village_lap", Vector2(Game.player.global_position.x + randf_range(-260, 260), global_position.y), -15.0, 0.2)
	queue_redraw()
	_foam.queue_redraw()


## The duck wades, falls in and swims.
func _feel_duck(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	var x := duck.global_position.x
	var inside := duck.global_position.y > global_position.y - 1.0 and contains(x)
	if inside != _was_in:
		splash(x, clampf(absf(duck._fall_speed) / 330.0, 0.25, 1.4))
	_was_in = inside
	_wade -= dt
	if inside and absf(duck.velocity.x) > 30.0 and _wade < 0.0:
		_wade = 0.12
		poke(x + signf(duck.velocity.x) * 6.0, -absf(duck.velocity.x) * 0.14)
		Game.fx.drops(Vector2(x, global_position.y), 1, 0.4)


func _draw_foam() -> void:
	var middle := 320.0 - get_global_transform_with_canvas().origin.x
	var c := Color("#fbe6b4", minf(0.9, 0.4 + _rough))
	for i in range(clampi(int((middle - 330.0) / STEP), 1, _y.size() - 1), clampi(int((middle + 330.0) / STEP), 1, _y.size() - 1)):
		if _y[i] < -2.6 and _y[i] < _y[i - 1] - 0.05 and _y[i] <= _y[i + 1]:
			var wide := minf(14.0, -_y[i] * 2.2)
			_foam.draw_rect(Rect2(roundf(i * STEP - wide * 0.5), roundf(_y[i]), roundf(wide), 1), c)
