class_name PumpCoat
extends Node2D
## A coat on its hook. It has hung there for thirty years, and it still has the shape of a shoulder.
## Row by row it follows the row above, so it sways like cloth. Its position is the hook.

@export_range(0, 2) var kind := 0

const PICTURES: Array[Texture2D] = [preload("res://art/pump_coat_0.png"), preload("res://art/pump_coat_1.png"), preload("res://art/pump_coat_2.png")]
const ROW := 6

var _bend := 0.0
var _vel := 0.0
var _late := 0.0  ## The hem comes after the collar.
var _time := randf() * 9.0


func _ready() -> void:
	z_index = -4
	add_to_group("airy")


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(0, 44) - at
	if d.length() < radius + 40.0:
		_vel += (signf(d.x) * 0.7 + dir.x) * power * 3.4 * (1.0 - d.length() / (radius + 40.0))


func _process(dt: float) -> void:
	dt = minf(dt, 0.04)
	_time += dt
	var duck := Game.player
	if duck:
		var d := duck.center() - (global_position + Vector2(0, 58))
		if absf(d.x) < 17.0 and absf(d.y) < 30.0:
			_vel += duck.velocity.x * 0.05 * dt
	var room := get_tree().current_scene as PumpRoom
	var shake := sin(_time * 33.0 + kind) * 1.6 * room.trembling if room else 0.0
	_vel += ((-_bend + 0.018 * sin(_time * 0.8 + kind * 2.0)) * 26.0 - _vel * 1.7 + shake) * dt
	_bend = clampf(_bend + _vel * dt, -0.5, 0.5)
	_late = lerpf(_late, _bend, 1.0 - pow(0.01, dt))
	queue_redraw()


func _draw() -> void:
	var tex := PICTURES[kind]
	var h := tex.get_height()
	var x := 0.0
	var y := 0
	while y < h:
		var f := float(y) / h
		var tall := mini(ROW, h - y)
		x += lerpf(_bend, _late * 1.3, f) * ROW * f * 1.6
		draw_texture_rect_region(tex, Rect2(roundf(x - tex.get_width() * 0.5), y - 2, tex.get_width(), tall), Rect2(0, y, tex.get_width(), tall))
		y += ROW
