class_name Rope
extends RefCounted
## A hanging cord made of points that keep their distance. Used by loose cables, and by the thing
## that looks like one.

var points: PackedVector2Array = []
var gap := 6.0
var _was: PackedVector2Array = []


func _init(anchor: Vector2, length: float, count: int) -> void:
	gap = length / (count - 1)
	for i in count:
		points.append(anchor + Vector2(0, i * gap))
	_was = points.duplicate()


func tick(dt: float, anchor: Vector2, weight := 700.0, drag := 1.6, hold_tip := Vector2.INF) -> void:
	for i in range(1, points.size()):
		var v := (points[i] - _was[i]) * exp(-drag * dt)
		_was[i] = points[i]
		points[i] += v + Vector2(0, weight) * dt * dt
	for pass_no in 9:
		points[0] = anchor
		if hold_tip != Vector2.INF:
			points[-1] = hold_tip
		for i in points.size() - 1:
			var d := points[i + 1] - points[i]
			var l := maxf(0.001, d.length())
			var fix := d * ((l - gap) / l) * 0.5
			if i > 0:
				points[i] += fix
				points[i + 1] -= fix
			else:
				points[i + 1] -= fix * 2.0
	points[0] = anchor


func push(i: int, by: Vector2) -> void:
	points[i] += by


func tip() -> Vector2:
	return points[-1]


## A dark rubber cable with one lit side.
static func paint(on: CanvasItem, p: PackedVector2Array, wide: float, color: Color) -> void:
	for i in p.size() - 1:
		on.draw_line(p[i], p[i + 1], color.darkened(0.55), wide + 1.0)
	for i in p.size() - 1:
		on.draw_line(p[i] + Vector2(0.5, 0), p[i + 1] + Vector2(0.5, 0), color, maxf(1.0, wide - 1.0))
