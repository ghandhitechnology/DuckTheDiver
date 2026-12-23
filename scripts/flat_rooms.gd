@tool
class_name FlatRooms
extends Node2D
## The flat behind the last lit window: a hall, the girl's room, a kitchen and the room with the
## radio, cut open like a doll's house. Dusk everywhere, and one lamp that nobody ever switched off.
##
## Its position is the bottom left corner, on the floor.

const HIGH := 206.0  ## From the floor to the ceiling.
const ROOF_THICK := 18.0
const WALL := 14.0
const PART := 12.0  ## A wall between two rooms.
const DOORWAY := 118.0

const WALLS := preload("res://art/flat_walls.png")
const PLASTER := preload("res://art/fill_plaster.png")
const BOARDS := preload("res://art/floor_boards.png")
const ROOF := preload("res://art/roof_edge.png")
const IVY := preload("res://art/ivy.png")
const GLOW := preload("res://art/glow.png")

@export var width := 1200.0
## Left edges of the walls between the rooms.
@export var parts: PackedFloat32Array = [270.0, 610.0, 836.0]
## Windows: left edge, how wide, and how high the sill is above the floor. All are 88 tall.
@export var views: PackedVector3Array = []
@export var door_x := 52.0  ## The door to the stairs.
@export var lamp := Vector2(1112, -130)  ## Where the warm light comes from.

const TALL := 88.0

var _time := 0.0
var _light := Node2D.new()
var _dusk := Node2D.new()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -7
	for n: Node2D in [_dusk, _light]:
		n.z_as_relative = false
		add_child(n)
	_dusk.z_index = -4  # Over the furniture, under everything alive.
	_light.z_index = 11
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = glow
	_dusk.draw.connect(_draw_dusk)
	_light.draw.connect(_draw_light)
	if Engine.is_editor_hint():
		return
	var body := StaticBody2D.new()
	add_child(body)
	for r: Rect2 in [Rect2(-80, 0, width + 160, 80), Rect2(-80, -HIGH - 60, width + 160, 60), Rect2(-80, -HIGH, 80 + WALL, HIGH), Rect2(width - WALL, -HIGH, 80 + WALL, HIGH)]:
		_block(body, r)
	for x in parts:
		_block(body, Rect2(x, -HIGH, PART, HIGH - DOORWAY))


func _block(body: StaticBody2D, r: Rect2) -> void:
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


## From where to where room i goes.
func room_at(i: int) -> Vector2:
	return Vector2(WALL if i == 0 else parts[i - 1] + PART, width - WALL if i == parts.size() else parts[i])


func glass(i: int) -> Rect2:
	var v := views[i]
	return Rect2(v.x, -v.z - TALL, v.y, TALL)


# --------------------------------------------------------------------------- what it is made of

func _paper(which: int, from: float, part: Rect2) -> void:
	var x := part.position.x
	while x < part.end.x:
		var u := fposmod(x - from, 64.0)
		var w := minf(64.0 - u, part.end.x - x)
		draw_texture_rect_region(WALLS, Rect2(x, part.position.y, w, part.size.y), Rect2(which * 64 + u, part.position.y + HIGH, w, part.size.y))
		x += w


func _plaster(r: Rect2) -> void:
	draw_texture_rect_region(PLASTER, r, Rect2(r.position, r.size))
	draw_rect(Rect2(r.position, Vector2(1, r.size.y)), Color("#8d93a4", 0.5))
	draw_rect(Rect2(r.end.x - 2, r.position.y, 2, r.size.y), Color("#e0bfa4", 0.4))


func _draw() -> void:
	for i in parts.size() + 1:
		var r := room_at(i)
		var x := r.x
		for v in views:  # The wall around every window. The sky behind it is the real one.
			if v.x > r.x and v.x < r.y:
				_paper(i % 4, r.x, Rect2(x, -HIGH, v.x - x, HIGH))
				_paper(i % 4, r.x, Rect2(v.x, -HIGH, v.y, HIGH - TALL - v.z))
				_paper(i % 4, r.x, Rect2(v.x, -v.z, v.y, v.z))
				x = v.x + v.y
		_paper(i % 4, r.x, Rect2(x, -HIGH, r.y - x, HIGH))
	_draw_front_door()
	for i in views.size():
		_draw_window(glass(i))
	for x in parts:
		var r := Rect2(x, -HIGH, PART, HIGH - DOORWAY)
		_plaster(r)
		draw_rect(Rect2(x - 3, -DOORWAY - 5, PART + 6, 5), Color("#6e5040"))
		draw_rect(Rect2(x - 3, -DOORWAY - 5, PART + 6, 1), Color("#b9936e"))
		draw_rect(Rect2(x - 3, -DOORWAY - 1, PART + 6, 1), Color("#1d1518"))
		for side: float in [x - 1.0, x + PART - 1.0]:  # The far side of the frame.
			draw_rect(Rect2(side, -DOORWAY, 2, DOORWAY), Color("#4d3730", 0.85))
		draw_rect(Rect2(x + 1, -DOORWAY, PART - 2, DOORWAY), Color(0.05, 0.05, 0.12, 0.42))
		draw_rect(Rect2(x - 2, -2, PART + 4, 2), Color("#6e5040"))
	_plaster(Rect2(0, -HIGH, WALL, HIGH))
	_plaster(Rect2(width - WALL, -HIGH, WALL, HIGH))
	_draw_roof()
	draw_texture_rect_region(BOARDS, Rect2(0, 0, width, 14), Rect2(0, 0, width, 14))
	_plaster(Rect2(0, 14, width, 60))
	for i in 5:  # Nobody has been downstairs for a long time either.
		draw_rect(Rect2(0, 14 + i * 9, width, 60), Color(0.03, 0.04, 0.1, 0.34))


func _draw_front_door() -> void:
	var at := Vector2(door_x - 29, 0)
	draw_rect(Rect2(at + Vector2(-5, -151), Vector2(68, 151)), Color("#4d3730"))
	draw_rect(Rect2(at + Vector2(-5, -151), Vector2(68, 1)), Color("#b9936e"))
	draw_rect(Rect2(at + Vector2(62, -150), Vector2(1, 150)), Color("#936f54"))
	draw_rect(Rect2(at + Vector2(0, -146), Vector2(58, 146)), Color("#131a2b"))
	for i in 5:  # The stairs go down behind it, with a little light from far below.
		draw_rect(Rect2(at + Vector2(20 + i * 8, -26 + i * 5), Vector2(38 - i * 8, 5)), Color("#2a3446"))
		draw_rect(Rect2(at + Vector2(20 + i * 8, -26 + i * 5), Vector2(38 - i * 8, 1)), Color("#566277"))
		draw_line(at + Vector2(24 + i * 8, -26 + i * 5), at + Vector2(24 + i * 8, -56 + i * 5), Color("#3c485c"), 1.0)
	draw_line(at + Vector2(20, -60), at + Vector2(57, -36), Color("#747f90"), 2.0)
	draw_texture_rect(GLOW, Rect2(at + Vector2(0, -100), Vector2(58, 100)), false, Color(0.6, 0.72, 1.0, 0.14))
	# The door itself stands open against the wall. He never closed it, in case somebody came.
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -146), at + Vector2(15, -140), at + Vector2(15, 0), at + Vector2(0, 0)]), Color("#6e5040"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(3, -134), at + Vector2(12, -130), at + Vector2(12, -76), at + Vector2(3, -78)]), Color("#4d3730"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(3, -68), at + Vector2(12, -67), at + Vector2(12, -12), at + Vector2(3, -12)]), Color("#4d3730"))
	draw_line(at + Vector2(15, -140), at + Vector2(15, 0), Color("#b9936e"), 1.0)
	draw_rect(Rect2(at + Vector2(10, -74), Vector2(3, 5)), Color("#d5b875"))


func _draw_window(r: Rect2) -> void:
	draw_rect(r, Color("#24364d", 0.14))
	var mid := roundf(r.size.x * 0.5)
	for f: Rect2 in [Rect2(-5, -5, r.size.x + 10, 5), Rect2(-5, r.size.y, r.size.x + 10, 5), Rect2(-5, 0, 5, r.size.y), Rect2(r.size.x, 0, 5, r.size.y),
			Rect2(mid - 2, 0, 3, r.size.y), Rect2(0, 29, r.size.x, 3)]:
		draw_rect(Rect2(r.position + f.position, f.size), Color("#666b78"))
		draw_rect(Rect2(r.position + f.position, Vector2(f.size.x, 1)), Color("#abacae"))
	draw_rect(Rect2(r.position + Vector2(-9, r.size.y + 4), Vector2(r.size.x + 18, 5)), Color("#8b8e96"))
	draw_rect(Rect2(r.position + Vector2(-9, r.size.y + 4), Vector2(r.size.x + 18, 1)), Color("#d6d3cb"))
	draw_rect(Rect2(r.position + Vector2(-9, r.size.y + 9), Vector2(r.size.x + 18, 2)), Color(0.03, 0.04, 0.1, 0.4))
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(2, 2), r.position + Vector2(16, 2), r.position + Vector2(2, 21)]), Color("#a9c2c8", 0.28))


func _draw_roof() -> void:
	var top := -HIGH - ROOF_THICK
	draw_texture_rect_region(PLASTER, Rect2(0, top + 6, width, ROOF_THICK - 6), Rect2(0, 0, width, ROOF_THICK - 6))
	draw_rect(Rect2(0, -HIGH - 2, width, 2), Color("#0d1220", 0.75))
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var x := 60.0
	var last := Vector2.INF
	while x < width - 30.0:  # Aerials, joined by one long wire.
		var tall := r.randf_range(24.0, 52.0)
		var tip := Vector2(x, top - tall)
		draw_line(Vector2(x, top + 2), tip, Color("#333b5b"), 2.0)
		for i in 4:
			draw_line(tip + Vector2(-12 + i * 2, 3 + i * 5), tip + Vector2(12 - i * 2, 1 + i * 5), Color("#333b5b"), 1.0)
		if last != Vector2.INF:
			var p := last
			for i in 9:
				var u := (i + 1) / 9.0
				var q := last.lerp(tip, u) + Vector2(0, sin(u * PI) * 13.0)
				draw_line(p, q, Color("#2a3250"), 1.0)
				p = q
		last = tip
		x += r.randf_range(130.0, 260.0)
	draw_rect(Rect2(742, top - 34, 34, 36), Color("#3e3140"))  # A chimney that has been cold for a long time.
	draw_rect(Rect2(772, top - 34, 4, 36), Color("#957f7c"))
	draw_rect(Rect2(738, top - 38, 42, 6), Color("#574653"))
	draw_rect(Rect2(738, top - 38, 42, 1), Color("#b59f93"))
	draw_texture_rect_region(ROOF, Rect2(-3, top - 2, width + 6, 20), Rect2(0, 0, width + 6, 20))
	for k in 9:
		var at := r.randf_range(10.0, width - 60.0)
		draw_texture_rect_region(IVY, Rect2(at, -HIGH - 1, 46, r.randf_range(12, 30)), Rect2(r.randi_range(0, 80), 0, 46, 40))


# --------------------------------------------------------------------------- light

## Evening in every room but one. It gets lighter towards the lamp.
func _draw_dusk() -> void:
	var warm := room_at(parts.size()).x
	for i in 24:
		var a := WALL + (warm - WALL) * i / 24.0
		var b := WALL + (warm - WALL) * (i + 1) / 24.0
		_dusk.draw_rect(Rect2(a, -HIGH, b - a, HIGH), Color(0.05, 0.06, 0.16, lerpf(0.4, 0.24, smoothstep(0.5, 1.0, i / 24.0))))
	for i in 7:  # Corners of the warm room.
		var f := i / 7.0
		_dusk.draw_rect(Rect2(warm, -HIGH, width - WALL - warm, 62.0 * (1.0 - f)), Color(0.12, 0.05, 0.08, 0.06))
		_dusk.draw_rect(Rect2(warm, -HIGH, 90.0 * (1.0 - f), HIGH), Color(0.12, 0.05, 0.1, 0.045))


func _draw_light() -> void:
	for i in views.size():
		var r := glass(i)
		for k in 3:
			var e := k * 7.0
			_light.draw_colored_polygon(PackedVector2Array([r.position + Vector2(e, e), Vector2(r.end.x - e, r.position.y + e),
					Vector2(r.end.x + 92 - e, 0), Vector2(r.position.x + 62 + e, 0)]), Color(1.0, 0.7, 0.52, 0.03))
	var flick := 0.95 + 0.05 * sin(_time * 9.0) * sin(_time * 2.3)
	for k: Array in [[580.0, 0.17], [320.0, 0.15], [120.0, 0.12]]:
		var s: float = k[0]
		_light.draw_texture_rect(GLOW, Rect2(lamp - Vector2(s, s * 0.8) * 0.5, Vector2(s, s * 0.8)), false, Color(1.0, 0.6, 0.26, k[1] * flick))
	# What gets through the door lies on the kitchen floor.
	var door: float = parts[parts.size() - 1]
	for k in 4:
		var e := k * 9.0
		_light.draw_colored_polygon(PackedVector2Array([Vector2(door, -DOORWAY + e * 1.6), Vector2(door, 0), Vector2(door - 150 + e * 2.0, 0), Vector2(door - 118 + e * 2.0, -34 + e)]),
				Color(1.0, 0.56, 0.26, 0.032 * flick))
