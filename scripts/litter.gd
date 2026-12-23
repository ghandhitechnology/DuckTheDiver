class_name Litter
extends Node2D
## Fallen leaves. They lie still until something moves the air, then they all get up at once.

@export var width := 200.0
@export var count := 40
@export var random_seed := 1

const TONES: Array[Color] = [Color("#77784a"), Color("#9a9258"), Color("#b59a56"), Color("#8a6a42"), Color("#5f6d48")]

var _p: PackedVector2Array = []
var _v: PackedVector2Array = []
var _a: PackedFloat32Array = []  ## Turn.
var _still: PackedByteArray = []


func _ready() -> void:
	add_to_group("airy")
	z_index = 7
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	for i in count:
		_p.append(Vector2(r.randf() * width, 0))
		_v.append(Vector2.ZERO)
		_a.append(r.randf() * TAU)
		_still.append(1)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var c := to_local(at)
	for i in _p.size():
		var d := _p[i] - c
		var l := d.length()
		if l < radius * 1.5:
			_wake(i, (d.normalized() + dir + Vector2(0, -0.9)) * power * 130.0 * (1.0 - l / (radius * 1.5)))


func _wake(i: int, push: Vector2) -> void:
	_v[i] += push + Vector2(randf_range(-14, 14), randf_range(-24, 0))
	_still[i] = 0


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(global_position.x + width * 0.5 - duck.global_position.x) > width * 0.5 + 380.0:
		return
	var here := to_local(duck.global_position)
	var fast := absf(duck.velocity.x) > 70.0
	var moved := false
	for i in _p.size():
		if fast and _still[i] and absf(_p[i].x - here.x) < 8.0 and absf(here.y) < 8.0 and randf() < dt * 22.0:
			_wake(i, Vector2(duck.velocity.x * randf_range(0.2, 0.6), randf_range(-70, -20)))
		if _still[i]:
			continue
		moved = true
		var air := Game.wind_at(to_global(_p[i]))
		_v[i] += (Vector2(sin(_a[i]) * 40.0, 70.0) + (air - _v[i]) * 1.6 * float(air != Vector2.ZERO) - _v[i] * 1.5) * dt
		_a[i] += (3.0 + absf(_v[i].x) * 0.08) * dt
		_p[i] += _v[i] * dt
		if _p[i].y >= 0.0 and _v[i].y > 0.0:
			_p[i].y = 0.0
			_v[i] = Vector2.ZERO
			_still[i] = 1
		if _p[i].y < -420.0:  # Blown away over the roofs. Another one falls some day.
			_p[i] = Vector2(randf() * width, 0)
			_v[i] = Vector2.ZERO
			_still[i] = 1
	if moved:
		queue_redraw()


func _draw() -> void:
	for i in _p.size():
		var d := Vector2.from_angle(_a[i]) * Vector2(2.4, 0.9 if _still[i] else 2.2)
		draw_line(_p[i] - d + Vector2(0, -1), _p[i] + d + Vector2(0, -1), TONES[i % TONES.size()], 2.0 if i % 3 else 1.0)
