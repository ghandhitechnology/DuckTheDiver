class_name HeronInk
extends RefCounted
## Soft shapes for the heron: tapering ribbons, round spots and feathers. Feathers are collected and drawn
## together in the order they were added, so a whole wing is one thing to draw.

## Half a feather: how far along, and how wide there. The tip is round.
const EDGE: Array[Vector2] = [Vector2(0.0, 0.5), Vector2(0.14, 0.78), Vector2(0.36, 0.98), Vector2(0.6, 1.0), Vector2(0.78, 0.9), Vector2(0.9, 0.68), Vector2(0.97, 0.4)]
const EACH := 15  ## Points in a feather.
const SPOT := 14

static var _shape := PackedVector2Array()
static var _order := PackedInt32Array()  ## Triangles for a long row of feathers.
static var _paint := {}  ## Colours for one feather.
static var _strips := {}  ## Triangles for ribbons of each length.
static var _ring := PackedVector2Array()
static var _fan := PackedInt32Array()

var _plumes := PackedVector2Array()
var _plume_colors := PackedColorArray()


static func _prepare() -> void:
	for e in EDGE:
		var bow := 0.55 * e.x * e.x  # It curves a little.
		_shape.append(Vector2(e.x, bow - e.y))
		_shape.append(Vector2(e.x, bow + e.y))
	_shape.append(Vector2(1.0, 0.55))
	for n in 96:
		var b := n * EACH
		for i in EDGE.size() - 1:
			var k := b + i * 2
			_order.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
		_order.append_array([b + EACH - 3, b + EACH - 2, b + EACH - 1])


static func _painted(root: Color, tip: Color) -> PackedColorArray:
	var key := root.to_rgba32() << 32 | tip.to_rgba32()
	if not _paint.has(key):
		var row := PackedColorArray()
		for e in EDGE:
			row.append(root.lerp(tip, e.x))
			row.append(root.lerp(tip, e.x))
		row.append(tip)
		_paint[key] = row
	return _paint[key]


## A feather from at, pointing along angle. wide below 0 lets it curve the other way.
func feather(at: Vector2, angle: float, long: float, wide: float, root: Color, tip: Color) -> void:
	if _shape.is_empty():
		_prepare()
	var x := Vector2.from_angle(angle)
	_plumes.append_array(Transform2D(x * long, x.orthogonal() * -wide, at) * _shape)
	_plume_colors.append_array(_painted(root, tip))


## All feathers since the last time, onto this.
func put(on: Node2D) -> void:
	if _plumes.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _order.slice(0, _plumes.size() / EACH * (EACH - 2) * 3), _plumes, _plume_colors)
	_plumes.clear()
	_plume_colors.clear()


## A line of points as thick as radii says, with round ends. shift moves it, thin makes all of it narrower.
static func ribbon(on: Node2D, line: PackedVector2Array, radii: PackedFloat32Array, color: Color, shift := Vector2.ZERO, thin := 1.0) -> void:
	var n := line.size()
	var v := PackedVector2Array()
	v.resize(n * 2 + 8)
	var side := Vector2.ZERO
	var k := 4
	for i in n:
		var r := radii[i] * thin
		side = (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).orthogonal().normalized() * r
		var p := line[i] + shift
		v[k] = p + side
		v[k + 1] = p - side
		k += 2
		if i == 0 or i == n - 1:  # Two more steps round each end.
			var out := side.orthogonal() if i == 0 else -side.orthogonal()
			var at := 2 if i == 0 else k
			var last := 0 if i == 0 else k + 2
			v[at] = p + side * 0.78 + out * 0.62
			v[at + 1] = p - side * 0.78 + out * 0.62
			v[last] = p + side * 0.34 + out * 0.94
			v[last + 1] = p - side * 0.34 + out * 0.94
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _strip(n + 4), v, PackedColorArray([color]))


static func _strip(steps: int) -> PackedInt32Array:
	if not _strips.has(steps):
		var row := PackedInt32Array()
		for i in steps - 1:
			var b := i * 2
			row.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
		_strips[steps] = row
	return _strips[steps]


static func spot(on: Node2D, at: Vector2, size: Vector2, color: Color) -> void:
	if _ring.is_empty():
		for i in SPOT:
			_ring.append(Vector2.from_angle(i * TAU / SPOT))
			if i > 1:
				_fan.append_array([0, i - 1, i])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _fan, Transform2D(Vector2(size.x, 0), Vector2(0, size.y), at) * _ring, PackedColorArray([color]))


## A smooth line through a few points, and how thick it is on the way.
static func curve(through: Array[Vector2], marks: Array[float], per := 4) -> Array:
	var line := PackedVector2Array()
	var radii := PackedFloat32Array()
	var n := through.size()
	for i in n - 1:
		var a := through[maxi(0, i - 1)]
		var d := through[mini(n - 1, i + 2)]
		for k in per + int(i == n - 2):
			var f := float(k) / per
			line.append(through[i].cubic_interpolate(through[i + 1], a, d, f))
			radii.append(lerpf(marks[i], marks[i + 1], f))
	return [line, radii]
