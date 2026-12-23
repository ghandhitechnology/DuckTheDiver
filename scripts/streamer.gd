class_name Streamer
extends RefCounted
## A thin line of light that follows a moving point and fades out behind it.

var life := 0.22
var _at: Array[Vector2] = []
var _left: Array[float] = []


func add(at: Vector2) -> void:
	_at.append(at)
	_left.append(life)


func tick(dt: float) -> void:
	for i in _left.size():
		_left[i] -= dt
	while not _left.is_empty() and _left[0] <= 0.0:
		_left.pop_front()
		_at.pop_front()


func draw(on: CanvasItem, width: float, color: Color) -> void:
	for i in _at.size() - 1:
		var f := _left[i] / life
		on.draw_line(_at[i], _at[i + 1], Color(color, color.a * f), maxf(1.0, width * f))
