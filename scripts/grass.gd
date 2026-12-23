@tool
class_name Grass
extends Node2D
## Blades that bend with wind, blooms and passing feet. Each blade is a small spring.

@export var width := 200.0
@export var per_pixel := 0.16
@export var tall := 15.0
@export var random_seed := 1

var _x: PackedFloat32Array = []
var _h: PackedFloat32Array = []
var _bend: PackedFloat32Array = []
var _vel: PackedFloat32Array = []
var _tone: PackedInt32Array = []
var _time := 0.0

const TONES: Array[Color] = [Color("#2c4c46"), Color("#46664c"), Color("#7b8450"), Color("#b79c56"), Color("#dcbc70")]


func _ready() -> void:
	add_to_group("airy")
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	for i in int(width * per_pixel):
		_x.append(r.randf() * width)
		_h.append(tall * r.randf_range(0.35, 1.0) * (1.5 if r.randf() < 0.07 else 1.0))
		_bend.append(0.0)
		_vel.append(0.0)
		_tone.append(clampi(int(r.randfn(2.1, 1.1)), 0, 4))


func on_burst(center: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var c := to_local(center)
	for i in _x.size():
		var d := Vector2(_x[i], -_h[i] * 0.5) - c
		var l := d.length()
		if l < radius:
			_vel[i] += (signf(d.x) * 0.8 + dir.x) * power * 17.0 * (1.0 - l / radius)


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	dt = minf(dt, 0.05)
	_time += dt
	var duck: Vector2 = to_local(Game.player.global_position) if Game.player else Vector2.INF
	var push: float = Game.player.velocity.x if Game.player else 0.0
	var wind := 0.0
	var alive := 1.0 - (Game.fx.hush() if Game.fx else 0.0)
	for i in _x.size():
		if i % 6 == 0:
			var here := to_global(Vector2(_x[i], -8))
			wind = (Game.wind_at(here).x + (Game.fx.breeze(here).x if Game.fx else 0.0)) * 0.011
		var goal := sin(_time * 1.5 + _x[i] * 0.045) * 0.16 * alive + 0.1 + wind * (1.0 + 0.25 * sin(_time * 31.0 + i))
		if absf(_x[i] - duck.x) < 8.0 and absf(duck.y) < 8.0:
			goal += push * 0.011
		_vel[i] += ((goal - _bend[i]) * 150.0 - _vel[i] * 7.0) * dt
		_bend[i] = clampf(_bend[i] + _vel[i] * dt, -1.5, 1.5)
	queue_redraw()


func _draw() -> void:
	for i in _x.size():
		var h := _h[i]
		var b := _bend[i]
		var a := Vector2(_x[i], 1)
		var m := a + Vector2(sin(b * 0.45), -cos(b * 0.45)) * h * 0.55
		var e := m + Vector2(sin(b), -cos(b)) * h * 0.45
		draw_line(a, m, TONES[maxi(0, _tone[i] - 1)], 1.0)
		draw_line(m, e, TONES[_tone[i]], 1.0)
