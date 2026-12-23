@tool
class_name House
extends Node2D
## A house seen from the side. From the street you see its front. Fly in through a side window and
## the front melts away, so you can see the rooms.
##
## Its position is the bottom left corner, on the pavement. Every list starts at the ground floor.

const STOREY := 190.0
const WALL := 14.0
const SLAB := 14.0
const SILL := 40.0  ## Height of a window sill above the floor.
const LINTEL := 134.0
const DOORWAY := 112.0

const FRONTS := [preload("res://art/facade_0.png"), preload("res://art/facade_1.png"), preload("res://art/facade_2.png")]
const WALLS := preload("res://art/city_walls.png")
const PLASTER := preload("res://art/fill_plaster.png")
const BOARDS := preload("res://art/floor_boards.png")
const ROOF := preload("res://art/roof_edge.png")
const IVY := preload("res://art/ivy.png")
const PAPER := {"kitchen": 0, "living": 1, "bedroom": 2, "hall": 3}

@export var width := 430.0:
	set(v):
		width = v
		queue_redraw()
@export_range(0, 2) var look := 0
## One for every floor: kitchen, living, bedroom, hall, or shut. A shut floor never opens.
@export var rooms: PackedStringArray = ["shut", "kitchen", "bedroom"]
## 0 is a wall, 1 a window you can fly through, 2 an open door.
@export var left: PackedInt32Array = [0, 1, 0]
@export var right: PackedInt32Array = [0, 1, 1]
## Holes in floors: which floor (3 is the roof of a house with three floors), and from where to where.
@export var holes: PackedVector3Array = []
## Windows in the back wall: which floor, and how far from the left.
@export var views: PackedVector2Array = []
@export var only_front := false  ## Scenery behind the street. You can't touch it or go in.
@export var random_seed := 1

var shown := 1.0  ## How much of the front you see.
var _front := Node2D.new()
var _shut := Node2D.new()
var _light := Node2D.new()
var _cut := ShaderMaterial.new()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -8 if only_front else -7
	_cut.shader = preload("res://shaders/dissolve.gdshader")
	for n: Node2D in [_front, _shut, _light]:
		n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		n.z_as_relative = false
		add_child(n)
	_front.z_index = -8 if only_front else 18
	_shut.z_index = _front.z_index
	_light.z_index = 11
	_front.material = _cut
	_front.draw.connect(_draw_front)
	_shut.draw.connect(_draw_shut)
	_light.draw.connect(_draw_light)
	if not only_front:
		_build()


func height() -> float:
	return rooms.size() * STOREY


func inside(p: Vector2) -> bool:
	var q := p - global_position
	return q.x > 2.0 and q.x < width - 2.0 and q.y < 0.0 and q.y > -height()


# --------------------------------------------------------------------------- walls and floors

func _build() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	for r in _side(0.0, left) + _side(width - WALL, right):
		_block(body, r)
	for k in range(1, rooms.size() + 1):
		for r in _slab(k):
			_block(body, r)
	for k in rooms.size():  # Sills to land on.
		for s: Array in [[left, -10.0], [right, width - WALL]]:
			if s[0][k] == 1:
				_block(body, Rect2(s[1], -k * STOREY - SILL, WALL + 10.0, 5.0))


func _block(body: StaticBody2D, r: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	shape.position = r.get_center()
	body.add_child(shape)


func _side(x: float, open: PackedInt32Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for k in rooms.size():
		var y := -k * STOREY
		if open[k] == 0:
			out.append(Rect2(x, y - STOREY, WALL, STOREY))
			continue
		var top := LINTEL if open[k] == 1 else DOORWAY
		out.append(Rect2(x, y - STOREY, WALL, STOREY - top))
		if open[k] == 1:
			out.append(Rect2(x, y - SILL, WALL, SILL))
	return out


func _slab(k: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var x := WALL
	for h in holes:
		if int(h.x) == k:
			out.append(Rect2(x, -k * STOREY, h.y - x, SLAB))
			x = h.z
	out.append(Rect2(x, -k * STOREY, width - WALL - x, SLAB))
	return out


# --------------------------------------------------------------------------- looks

func _process(dt: float) -> void:
	if Engine.is_editor_hint() or only_front:
		return
	var duck := Game.player
	var goal := 0.0 if duck and inside(duck.center()) else 1.0
	if goal != shown:
		shown = move_toward(shown, goal, dt * (3.4 if goal < shown else 2.2))
		_cut.set_shader_parameter("show", shown)
		_front.visible = shown > 0.0


## Wallpaper for part of a room. The picture repeats every 64 pixels.
func _paper(which: int, from: float, y: float, part: Rect2) -> void:
	var x := part.position.x
	while x < part.end.x:
		var u := fposmod(x - from, 64.0)
		var w := minf(64.0 - u, part.end.x - x)
		draw_texture_rect_region(WALLS, Rect2(x, y + part.position.y, w, part.size.y), Rect2(which * 64 + u, part.position.y, w, part.size.y))
		x += w


func _draw() -> void:
	if only_front:
		return
	for k in rooms.size():
		if rooms[k] == "shut":
			continue
		var y := -(k + 1) * STOREY + SLAB  # The ceiling of this room.
		var tall := STOREY - SLAB
		var which: int = PAPER[rooms[k]]
		var x := WALL
		for v in views:
			if int(v.x) != k:
				continue
			_paper(which, WALL, y, Rect2(x, 0, v.y - x, tall))
			_paper(which, WALL, y, Rect2(v.y, 0, 84, 36))
			_paper(which, WALL, y, Rect2(v.y, 120, 84, tall - 120))
			x = v.y + 84.0
		_paper(which, WALL, y, Rect2(x, 0, width - WALL - x, tall))
		for i in 6:  # Dusk collects in the corners.
			var f := i / 6.0
			draw_rect(Rect2(WALL, y + tall * f, width - WALL * 2.0, tall / 6.0 + 1.0), Color(0.05, 0.06, 0.14, 0.3 + 0.16 * absf(f - 0.45)))
		for v in views:
			if int(v.x) == k:
				_view(Vector2(v.y, y + 36.0))
	for r in _side(0.0, left) + _side(width - WALL, right):
		draw_texture_rect_region(PLASTER, r, Rect2(global_position + r.position, r.size))
		draw_rect(Rect2(r.position, Vector2(1, r.size.y)), Color("#8d93a4", 0.5))
		draw_rect(Rect2(r.end.x - 2, r.position.y, 2, r.size.y), Color("#e0bfa4", 0.45))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(r.size.x, 2)), Color("#0d1220", 0.6))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = random_seed
	for k in range(1, rooms.size() + 1):
		for r in _slab(k):
			if k < rooms.size():
				draw_texture_rect_region(BOARDS, r, Rect2(global_position.x + r.position.x, 0, r.size.x, SLAB))
			else:
				draw_texture_rect_region(ROOF, Rect2(r.position - Vector2(0, 2), Vector2(r.size.x, 18)), Rect2(global_position.x + r.position.x, 0, r.size.x, 18))
			draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Color("#0d1220", 0.8))
			for e: float in [r.position.x, r.end.x]:  # Broken ends, where boards and wires hang down.
				if e > WALL + 1.0 and e < width - WALL - 1.0:
					var way := -1.0 if e == r.position.x else 1.0
					for i in 5:
						var ln := rnd.randf_range(3.0, 15.0)
						draw_line(Vector2(e, r.position.y + 1 + i * 2.6), Vector2(e + way * ln, r.position.y + 1 + i * 2.6 + ln * 0.3), Color("#6e5040") if i < 2 else Color("#3c485c"), 2.0)
					draw_texture_rect_region(IVY, Rect2(e - (0.0 if way < 0 else 34.0), r.end.y - 1, 34, 40), Rect2(rnd.randi_range(0, 90), 0, 34, 40))
	for k in rooms.size():
		for s: Array in [[left, -10.0], [right, width - WALL]]:
			if s[0][k] == 1:
				var at := Vector2(s[1], -k * STOREY - SILL)
				draw_rect(Rect2(at, Vector2(WALL + 10, 5)), Color("#8b8e96"))
				draw_rect(Rect2(at, Vector2(WALL + 10, 1)), Color("#d6d3cb"))
				draw_rect(Rect2(at + Vector2(0, 4), Vector2(WALL + 10, 1)), Color("#2c3242"))
				draw_texture_rect_region(IVY, Rect2(at + Vector2(0, 4), Vector2(24, 34)), Rect2(rnd.randi_range(0, 100), 0, 24, 34))
	var x := WALL  # An aerial or two on the roof.
	while x < width - 60.0:
		x += rnd.randf_range(60.0, 170.0)
		if holes.size() > 0 and absf(x - holes[-1].y) < 160.0:
			continue
		var top := -height()
		var tall := rnd.randf_range(26.0, 48.0)
		draw_line(Vector2(x, top), Vector2(x, top - tall), Color("#333b5b"), 2.0)
		for i in 4:
			draw_line(Vector2(x - 12 + i * 2, top - tall + 3 + i * 5), Vector2(x + 12 - i * 2, top - tall + 1 + i * 5), Color("#333b5b"), 1.0)


## A window in the back wall. Nothing is painted there, so you see the real sky.
func _view(at: Vector2) -> void:
	draw_rect(Rect2(at, Vector2(84, 84)), Color("#24364d", 0.2))
	for r: Rect2 in [Rect2(-5, -5, 94, 5), Rect2(-5, 84, 94, 5), Rect2(-5, 0, 5, 84), Rect2(84, 0, 5, 84), Rect2(40, 0, 4, 84), Rect2(0, 27, 84, 3)]:
		draw_rect(Rect2(at + r.position, r.size), Color("#666b78"))
		draw_rect(Rect2(at + r.position, Vector2(r.size.x, 1)), Color("#abacae"))
	draw_rect(Rect2(at + Vector2(-9, 88), Vector2(102, 5)), Color("#8b8e96"))
	draw_rect(Rect2(at + Vector2(-9, 88), Vector2(102, 1)), Color("#d6d3cb"))
	for s: Array in [[Vector2(2, 2), Vector2(18, 2), Vector2(2, 24)], [Vector2(82, 82), Vector2(60, 82), Vector2(82, 50)]]:
		draw_colored_polygon(PackedVector2Array([at + s[0], at + s[1], at + s[2]]), Color("#a9c2c8", 0.3))


## The last light of the day falls in through the back windows.
func _draw_light() -> void:
	if only_front:
		return
	for v in views:
		var at := Vector2(v.y, -(int(v.x) + 1) * STOREY + SLAB + 36.0)
		var floor_y := -int(v.x) * STOREY
		for i in 3:
			var e := i * 7.0
			_light.draw_colored_polygon(PackedVector2Array([at + Vector2(e, e), at + Vector2(84 - e, e),
					Vector2(at.x + 176 - e, floor_y), Vector2(at.x + 58 + e, floor_y)]), Color(1.0, 0.78, 0.62, 0.035))


func _tile(on: Node2D, k: int, i: int, pick: int, part := 110.0) -> void:
	on.draw_texture_rect_region(FRONTS[look], Rect2(_edge() + i * 110.0, -(k + 1) * STOREY, part, STOREY), Rect2(pick * 110, 0, part, STOREY))


func _edge() -> float:
	return 0.0 if only_front else WALL


func _fill(on: Node2D, k: int, rnd: RandomNumberGenerator) -> void:
	var wide := width - _edge() * 2.0
	var i := 0
	while i * 110.0 < wide:
		var part := minf(110.0, wide - i * 110.0)
		var pick: int = rnd.randi_range(0, 3) if k > 0 else [6, 5, 4, 6][(i + random_seed) % 4]
		if part < 100.0:  # Not enough room for a window, so only bare wall fits.
			on.draw_texture_rect_region(PLASTER, Rect2(_edge() + i * 110.0, -(k + 1) * STOREY, part, STOREY), Rect2(0, 0, part, STOREY))
		else:
			_tile(on, k, i, pick)
		i += 1


func _draw_front() -> void:
	var rnd := RandomNumberGenerator.new()
	for k in rooms.size():
		rnd.seed = random_seed * 31 + k
		if rooms[k] != "shut":
			_fill(_front, k, rnd)


func _draw_shut() -> void:
	var rnd := RandomNumberGenerator.new()
	for k in rooms.size():
		rnd.seed = random_seed * 31 + k
		if rooms[k] == "shut":
			_fill(_shut, k, rnd)
	if only_front:
		_shut.draw_texture_rect_region(ROOF, Rect2(-3, -height() - 3, width + 6, 20), Rect2(0, 0, width + 6, 20))
		_shut.draw_rect(Rect2(0, -height(), width, height()), Color(0.09, 0.1, 0.2, 0.34))
