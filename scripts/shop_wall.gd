@tool
class_name ShopWall
extends Node2D
## The back wall of the supermarket with its windows, the bent shutter, and the roof with a hole in
## it. Nothing is painted behind the openings, so you see the real evening through them.
##
## Its position is the left end of the floor.

const WALL := preload("res://art/shop_wall.png")
const FRAME := preload("res://art/shop_window.png")
const SHUTTER := preload("res://art/shop_shutter.png")
const CEILING := preload("res://art/shop_ceiling.png")
const ROOF := preload("res://art/roof_edge.png")
const FILL := preload("res://art/shop_fill.png")
const IVY := preload("res://art/ivy.png")
const DUSK := Color("#ffc9a4")
const GLASS := Rect2(8, 8, 156, 130)  ## The opening in a window frame.
const LOW := 142.0  ## Height of the bent shutter that is cut out of the wall.

@export var size := Vector2(2700, 600)
## Top left corners of the windows, seen from here.
@export var windows: PackedVector2Array = []
@export var shutter := Vector2(20, -164)  ## Top left corner of the way in.
@export var hole := Vector2(1960, 2130)  ## Where the roof is open: from, to.

var _light := Node2D.new()
var _time := 0.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -12
	if Engine.is_editor_hint():
		return
	add_to_group("lights")
	_light.z_as_relative = false
	_light.z_index = 11
	_light.draw.connect(_draw_light)
	add_child(_light)
	var body := StaticBody2D.new()
	add_child(body)
	for r: Rect2 in [Rect2(0, -size.y - 20, hole.x, 20), Rect2(hole.y, -size.y - 20, size.x - hole.y, 20), Rect2(hole.x, -size.y - 60, hole.y - hole.x, 12)]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = r.size
		shape.shape = box
		shape.position = r.get_center()
		body.add_child(shape)


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += dt
	_light.queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	var o := global_position
	for w in windows:
		var g := Rect2(o + w + GLASS.position, GLASS.size)
		if not seen.grow(260.0).intersects(g):
			continue
		on.draw_rect(g, Color(0.2, 0.18, 0.18))
		Dark.glow(on, g.get_center(), 190.0, DUSK, 0.44)
		Dark.beam(on, g.get_center() + Vector2(10, 0), Vector2(g.get_center().x + 70.0, o.y + _lands(w) + 12.0), 150.0, 210.0, DUSK, 0.16, 0.7)  # And a long patch of it on the floor.
	var s := o + shutter
	if seen.grow(200.0).has_point(s):
		on.draw_colored_polygon(PackedVector2Array([s + Vector2(70, 164), s + Vector2(164, 98), s + Vector2(164, 164)]), Color(0.24, 0.2, 0.17))
		Dark.glow(on, s + Vector2(130, 140), 150.0, DUSK, 0.6)
		Dark.beam(on, s + Vector2(130, 128), s + Vector2(236, 176), 50.0, 70.0, DUSK, 0.7, 0.2)
	var mid := o + Vector2((hole.x + hole.y) * 0.5, -size.y)
	if absf(mid.x - seen.get_center().x) < 640.0:
		var sway := 0.92 + 0.08 * sin(_time * 0.5)
		on.draw_rect(Rect2(o.x + hole.x, mid.y - 24.0, hole.y - hole.x, 30.0), Color(0.5, 0.5, 0.5))
		Dark.beam(on, mid, Vector2(mid.x - 60.0, o.y + 6.0), hole.y - hole.x, 300.0, DUSK, 1.15 * sway, 0.85 * sway)
		Dark.glow(on, Vector2(mid.x - 60.0, o.y - 20.0), 250.0, DUSK, 0.5)


## Height of the floor that a window throws its light on: the shop's, or the gallery's.
func _lands(w: Vector2) -> float:
	return 0.0 if w.y > -240.0 else w.y + 180.0


## The openings, from left to right.
func _cuts() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(shutter + Vector2(12, 22), Vector2(152, LOW))]
	for w in windows:
		out.append(Rect2(w + GLASS.position, GLASS.size))
	out.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	return out


func _paper(r: Rect2) -> void:
	if r.size.x > 0.0 and r.size.y > 0.0:
		draw_texture_rect_region(WALL, r, Rect2(r.position.x, r.position.y + 620.0, r.size.x, r.size.y))


func _draw() -> void:
	var x := 0.0
	draw_texture_rect_region(FILL, Rect2(0, 0, size.x, 300), Rect2(0, 0, size.x, 300))
	draw_rect(Rect2(0, 0, size.x, 300), Color(0.02, 0.05, 0.1, 0.42))
	for i in 9:  # Below the floor it gets darker, step by step.
		draw_rect(Rect2(0, i * 24.0, size.x, 300.0 - i * 24.0), Color(0.01, 0.02, 0.05, 0.07))
	for c in _cuts():
		_paper(Rect2(x, -size.y, c.position.x - x, size.y))
		_paper(Rect2(c.position.x, -size.y, c.size.x, size.y + c.position.y))
		_paper(Rect2(c.position.x, c.end.y, c.size.x, -c.end.y))
		x = c.end.x
	_paper(Rect2(x, -size.y, size.x - x, size.y))
	for w in windows:
		draw_rect(Rect2(w + GLASS.position, GLASS.size), Color("#24364d", 0.16))
		draw_texture(FRAME, w)
	draw_texture(SHUTTER, shutter)
	for part: Vector2 in [Vector2(-80, hole.x), Vector2(hole.y, size.x + 80)]:  # The roof.
		var wide := part.y - part.x
		draw_texture_rect_region(FILL, Rect2(part.x, -size.y - 20, wide, 22), Rect2(part.x, 0, wide, 22))
		draw_texture_rect_region(ROOF, Rect2(part.x, -size.y - 24, wide, 18), Rect2(part.x, 0, wide, 18))
		draw_texture_rect_region(CEILING, Rect2(part.x, -size.y + 2, wide, 26), Rect2(part.x, 0, wide, 26))
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for e: Array in [[hole.x, 1.0], [hole.y, -1.0]]:  # Broken edges: iron, boards and a lot of ivy.
		for i in 7:
			var from := Vector2(e[0], -size.y - 18 + i * 5.0)
			draw_line(from, from + Vector2(e[1] * r.randf_range(8, 34), r.randf_range(2, 22)), Color("#6e5040") if i % 3 else Color("#495968"), 2.0)
		for i in 4:
			var long := r.randf_range(0.8, 1.6)
			var at := Vector2(e[0] + (-6.0 if e[1] > 0.0 else -40.0) + e[1] * i * 9.0, -size.y + 2.0 + i * 5.0)
			draw_texture_rect_region(IVY, Rect2(at, Vector2(46, 40 * long)), Rect2(r.randi_range(0, 80), 0, 46, 40))


func _draw_light() -> void:
	var a := hole.x
	var b := hole.y
	var pulse := 1.0 + 0.12 * sin(_time * 0.4)
	for i in 4:
		var e := i * 13.0
		_light.draw_colored_polygon(PackedVector2Array([Vector2(a + e, -size.y), Vector2(b - e, -size.y), Vector2(b + 26 - e * 1.4, 0), Vector2(a - 120 + e * 1.4, 0)]),
				Color(1.0, 0.8, 0.62, 0.03 * pulse))
	for w in windows:
		var g := Rect2(w + GLASS.position, GLASS.size)
		var low := _lands(w)
		for i in 3:
			var e := i * 9.0
			_light.draw_colored_polygon(PackedVector2Array([Vector2(g.position.x + e, g.position.y + e), Vector2(g.end.x - e, g.position.y + e),
					Vector2(g.end.x + 80 - e, low), Vector2(g.position.x + 30 + e, low)]), Color(1.0, 0.78, 0.62, 0.028))
