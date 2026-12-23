class_name WarmShell
extends RefCounted
## Your own eggshell. It is drawn in flat steps of light and not from a picture, because the hatching
## shows it from very close. The halves that lie beside the nest for the rest of the game are the same shapes.
##
## Everything is measured from the middle of the egg.

const HALF := Vector2(6.3, 7.9)
const SKIN := Color("#efe6cf")
const LIGHT := Color("#fffaec")
const SHADE := Color("#b9ab8e")
const DEEP := Color("#8d7f6b")
const INSIDE := Color("#d3bd96")
const INSIDE_DARK := Color("#94805f")
## Where it breaks in two, from left to right.
const SEAM: Array[Vector2] = [Vector2(-6.4, -1.2), Vector2(-4.9, -3.4), Vector2(-3.4, -1.1), Vector2(-1.7, -3.9), Vector2(0.1, -1.5),
	Vector2(1.7, -3.8), Vector2(3.2, -1.2), Vector2(4.8, -3.0), Vector2(6.4, -1.6)]
## The first pieces that fall out, from left to right. They leave the hole that the beak finds.
const CHIPS: Array[PackedVector2Array] = [
	[Vector2(0.1, -1.5), Vector2(1.7, -3.8), Vector2(3.2, -1.2), Vector2(1.5, 0.4)],
	[Vector2(3.2, -1.2), Vector2(4.8, -3.0), Vector2(5.5, -0.4), Vector2(3.9, 1.0), Vector2(1.5, 0.4)],
	[Vector2(1.7, -3.8), Vector2(2.7, -5.2), Vector2(4.6, -4.7), Vector2(4.8, -3.0), Vector2(3.2, -1.2)],
]
## Cracks that branch off the seam: points along the way, and how far the big one must be for them to start.
const BRANCHES := [
	[0.2, Vector2(0.1, -1.5), Vector2(-0.6, 0.6), Vector2(0.4, 1.9), Vector2(-0.3, 3.6)],
	[0.34, Vector2(1.7, -3.8), Vector2(2.2, -5.3), Vector2(1.4, -6.5)],
	[0.5, Vector2(-3.4, -1.1), Vector2(-4.2, 0.9), Vector2(-3.3, 2.2)],
	[0.62, Vector2(3.2, -1.2), Vector2(3.9, 1.0), Vector2(3.1, 2.4), Vector2(3.7, 3.9)],
	[0.74, Vector2(-1.7, -3.9), Vector2(-2.6, -5.0), Vector2(-2.1, -6.3)],
	[0.85, Vector2(-0.3, 3.6), Vector2(-1.8, 4.6), Vector2(-1.5, 6.0)],
]


## The outline of a whole egg, from the top round to the right. Narrower at the top.
static func outline(grow := 1.0, count := 34) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in count:
		var a := TAU * i / count
		out.append(Vector2(HALF.x * sin(a) * (1.0 - 0.15 * cos(a)), -HALF.y * cos(a)) * grow)
	return out


static func _fill(on: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if pts.size() > 2:
		on.draw_colored_polygon(pts, color)


## The part of `shape` above the seam (top) or below it.
static func _cut(shape: PackedVector2Array, top: bool) -> Array[PackedVector2Array]:
	var knife := PackedVector2Array(SEAM)
	var far := -30.0 if top else 30.0
	knife.append(Vector2(30.0, SEAM[-1].y))
	knife.append(Vector2(30.0, far))
	knife.append(Vector2(-30.0, far))
	knife.append(Vector2(-30.0, SEAM[0].y))
	return Geometry2D.intersect_polygons(shape, knife)


static func _moved(shape: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in shape:
		out.append(p + by)
	return out


## Flat steps of light on some part of the egg. `sun` is where the light comes from, seen from the egg itself.
static func _paint(on: CanvasItem, parts: Callable, sun: Vector2, warm: float) -> void:
	var tones: Array[Color] = [SHADE, SKIN, LIGHT]
	var glow: Array[Color] = [Color("#c9622b"), Color("#f39a45"), Color("#ffd08a")]
	for k in 3:
		var shape := _moved(outline([1.0, 0.9, 0.6][k]), sun * [0.0, 0.8, 2.5][k])
		if k > 0:
			var inside := Geometry2D.intersect_polygons(shape, outline())
			if inside.is_empty():
				continue
			shape = inside[0]
		for part: PackedVector2Array in parts.call(shape):
			_fill(on, part, tones[k].lerp(glow[k], warm))


## The whole egg. crack: 0 to 1. warm: how much light shines through it from behind.
static func whole(on: CanvasItem, sun: Vector2, crack: float, warm: float) -> void:
	_paint(on, func(s: PackedVector2Array) -> Array: return [s], sun, warm)
	for i in 9:  # A few pale freckles.
		var p := Vector2.from_angle(i * 2.4) * Vector2(1.6 + fmod(i * 1.7, 3.2), 2.4 + fmod(i * 2.3, 4.0))
		on.draw_rect(Rect2(p, Vector2(0.67, 0.67)), Color(DEEP, 0.4 * (1.0 - warm * 0.6)))


## Dark hairlines that run out from the middle of the seam. `light` is what shines out of them.
static func cracks(on: CanvasItem, crack: float, light: float, wide := 0.4) -> void:
	if crack <= 0.0:
		return
	var from := 6.4 * 0.16
	var reach := 7.0 * crack
	for i in SEAM.size() - 1:
		_crack(on, SEAM[i], SEAM[i + 1], from, reach, light, wide)
	for b: Array in BRANCHES:
		var f := clampf((crack - b[0]) / 0.22, 0.0, 1.0)
		var left := f * (b.size() - 2)
		for i in range(1, b.size() - 1):
			if left <= 0.0:
				break
			var a: Vector2 = b[i]
			var z: Vector2 = a.lerp(b[i + 1], minf(1.0, left))
			_line(on, a, z, light, wide * 0.8)
			left -= 1.0


static func _crack(on: CanvasItem, a: Vector2, b: Vector2, from: float, reach: float, light: float, wide: float) -> void:
	var x0 := maxf(a.x, from - reach)
	var x1 := minf(b.x, from + reach)
	if x1 > x0:
		_line(on, a.lerp(b, (x0 - a.x) / (b.x - a.x)), a.lerp(b, (x1 - a.x) / (b.x - a.x)), light, wide)


static func _line(on: CanvasItem, a: Vector2, b: Vector2, light: float, wide: float) -> void:
	on.draw_line(a, b, Color("#4d3b30"), wide * (1.0 + 0.7 * light))
	if light > 0.0:
		on.draw_line(a, b, Color("#ffe9ac", light), wide * (0.4 + 0.8 * light))


## One half after it broke, standing or lying at the middle of the egg it came from. Turn it with a transform.
static func half(on: CanvasItem, top: bool, sun: Vector2) -> void:
	# The hollow side first: you look into it over the broken edge.
	var y := -2.4
	var rim := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		rim.append(Vector2(6.3 * cos(a), y + 1.9 * sin(a)))
	_fill(on, rim, INSIDE_DARK)
	var lit := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		lit.append(Vector2(0.8 + 5.0 * cos(a), y + (0.5 if top else -0.4) + 1.3 * sin(a)))
	_fill(on, lit, INSIDE)
	_paint(on, func(s: PackedVector2Array) -> Array: return _cut(s, top), sun, 0.0)
