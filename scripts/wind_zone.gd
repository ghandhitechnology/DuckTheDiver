@tool
class_name WindZone
extends Node2D
## A column of moving air. `size` spreads out from the top left corner.

@export var size := Vector2(80, 200):
	set(v):
		size = v
		queue_redraw()
@export var wind := Vector2(0, -230)
@export var fade_at_end := 0.3  ## How much of the column fades out at the far end.

var _motes: Array[Vector3] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("wind")
	for i in int(size.x * size.y / 900.0):
		_motes.append(Vector3(randf() * size.x, randf() * size.y, randf_range(0.6, 1.3)))


func wind_at(point: Vector2) -> Vector2:
	var p := to_local(point)
	if p.x < 0.0 or p.x > size.x or p.y < 0.0 or p.y > size.y:
		return Vector2.ZERO
	var side := minf(p.x, size.x - p.x) / 10.0
	var end := 1.0
	if wind.y < 0.0 and fade_at_end > 0.0:
		end = p.y / (size.y * fade_at_end)
	return wind * clampf(side, 0.0, 1.0) * clampf(end, 0.0, 1.0)


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	for i in _motes.size():
		var m := _motes[i]
		m.x += wind.x * m.z * dt
		m.y += wind.y * m.z * dt
		if m.y < 0.0 or m.y > size.y or m.x < 0.0 or m.x > size.x:
			m = Vector3(randf() * size.x, size.y if wind.y < 0.0 else randf() * size.y, m.z)
		_motes[i] = m
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 1, 1, 0.12))
	for m in _motes:
		var f := clampf(m.y / (size.y * maxf(fade_at_end, 0.01)), 0.0, 1.0) * clampf((size.y - m.y) / 20.0, 0.0, 1.0)
		var p := Vector2(m.x, m.y).round()
		draw_line(p, p - wind.normalized() * (5.0 + 5.0 * m.z), Color(1.0, 0.95, 0.78, 0.34 * f), 1.0)
