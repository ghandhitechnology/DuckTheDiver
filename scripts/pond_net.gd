class_name PondNet
extends Node2D
## A fishing net, hung up to dry thirty years ago. A real net of knots and strings: wind, wings and umbrellas move it.
## Its position is the top of the left pole. The pole tops carry a thin bar that wasps like to sit on.

const MESH := 9.0
const NET := Color("#9aa183")
const NET_LIT := Color("#dccf9c")
const POLE := preload("res://art/pond_bridge_post.png")

@export var size := Vector2(100, 46)
@export var foot := 68.0  ## How long the poles are.
@export var torn := 0.12
@export var random_seed := 3

var _cols := 0
var _rows := 0
var _p: PackedVector2Array = []
var _was: PackedVector2Array = []
var _gone: Dictionary = {}
var _time := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = -2
	_cols = roundi(size.x / MESH) + 1
	_rows = roundi(size.y / MESH) + 1
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	_time = r.randf() * 20.0
	for y in _rows:
		for x in _cols:
			_p.append(global_position + _peg(x) + Vector2(0, y * MESH))
			if y > 0 and r.randf() < torn * y / _rows * 2.0:
				_gone[y * _cols + x] = true
	_was = _p.duplicate()
	add_child(YardThing.ledge(Rect2(0, -1, size.x, 4)))


## Where column x is tied to the bar. It hangs in three loose bays.
func _peg(x: int) -> Vector2:
	var f := float(x) / (_cols - 1)
	return Vector2(f * size.x, 2.0 + absf(sin(f * PI * 3.0)) * 5.0)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in range(_cols, _p.size()):
		var d := _p[i] - at
		if d.length() < radius * 1.5:
			_p[i] += (d.normalized() + dir) * power * 1.7 * (1.0 - d.length() / (radius * 1.5))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 460.0 + size.x:
		return
	_time += dt
	var air := Game.wind_at(global_position + size * 0.5) * 0.9
	var gust := 0.5 + 0.5 * sin(_time * 0.41) * sin(_time * 0.9 + 1.0)
	for i in range(_cols, _p.size()):
		var v := (_p[i] - _was[i]) * exp(-2.4 * dt)
		_was[i] = _p[i]
		var push := Vector2(26.0 + 90.0 * gust * sin(_time * 2.3 + i * 0.23), 330.0) + air
		var d := _p[i] - duck.center()
		if d.length() < 13.0:
			push += Vector2(duck.velocity.x * 6.0 + signf(d.x) * 260.0, 0)
		_p[i] += v + push * dt * dt
	for n in 3:
		for i in range(_cols, _p.size()):
			_tie(i, i - _cols, MESH)
			if i % _cols > 0:
				_tie(i, i - 1, MESH * 1.02)
	for x in _cols:
		_p[x] = global_position + _peg(x)
	queue_redraw()


func _tie(a: int, b: int, long: float) -> void:
	var d := _p[a] - _p[b]
	var l := maxf(0.01, d.length())
	if l <= long:
		return
	var fix := d * ((l - long) / l)
	if b < _cols:
		_p[a] -= fix
	else:
		_p[a] -= fix * 0.5
		_p[b] += fix * 0.5


func _draw() -> void:
	for x: float in [0.0, size.x]:
		draw_rect(Rect2(x - 2, -4, 4, foot + 4), Color("#433b32"))
		draw_rect(Rect2(x + 1, -4, 1, foot + 4), Color("#b99457"))
	draw_rect(Rect2(-5, -1, size.x + 10, 3), Color("#66533c"))
	draw_rect(Rect2(-5, -1, size.x + 10, 1), Color("#e8c67e"))
	draw_set_transform(-global_position)
	for i in _p.size():
		if _gone.has(i):
			continue
		var c := NET_LIT if (i * 7) % 5 == 0 else NET
		if i % _cols > 0 and not _gone.has(i - 1):
			draw_line(_p[i], _p[i - 1], c.darkened(0.12), 1.0)
		if i >= _cols and not _gone.has(i - _cols):
			draw_line(_p[i], _p[i - _cols], c, 1.0)
	for x in range(1, _cols, 2):  # Corks along the lower edge.
		var i := (_rows - 1) * _cols + x
		if not _gone.has(i):
			draw_circle(_p[i], 2.0, Color("#9a6847"))
			draw_rect(Rect2((_p[i] - Vector2(1, 2)).round(), Vector2(2, 1)), Color("#e6bd7a"))
	draw_set_transform(Vector2.ZERO)
