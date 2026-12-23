@tool
class_name PumpWall
extends Node2D
## The inside of the pump house: brick, old green paint, and one big window without anything painted behind it.
## Its position is the left end of the floor.

const WALL := preload("res://art/pump_wall.png")
const FLOOR := preload("res://art/pump_floor.png")
const PONDS := preload("res://art/pump_ponds.png")
const PONDS_LOW := preload("res://art/pump_ponds_low.png")
const OPEN := Rect2(262, -242, 236, 112)  ## The window, seen from here.
const PANES := [59.0, 118.0, 177.0]

var _ponds := Node2D.new()
var _frame := Node2D.new()
var _low := 0.0  ## 0 to 1: how far the water has sunk.
var _runs: Array[Vector3] = []  ## Drops on the glass: x, y, speed.
var _time := 0.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -9
	if Engine.is_editor_hint():
		return
	for n: Array in [[_ponds, -12, _draw_ponds], [_frame, -8, _draw_frame]]:
		n[0].z_as_relative = false
		n[0].z_index = n[1]
		n[0].draw.connect(n[2])
		add_child(n[0])
	_low = 1.0 if Game.done.has("ponds_low") else 0.0
	for i in 26:
		_runs.append(Vector3(randf() * OPEN.size.x, randf() * OPEN.size.y, randf_range(8, 60)))


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += dt
	var room := get_tree().current_scene as PumpRoom
	if room and room.camera.position.x < 700.0:  # It waits until you look.
		_low = move_toward(_low, 1.0 if Game.done.has("ponds_low") else 0.0, dt / 4.0)
	if room == null or absf(room.camera.position.x - 380.0) > 470.0:
		return
	if room.rain_now() > 0.05 or room.event == SwampRoom.OVER:
		for i in _runs.size():
			var r := _runs[i]
			var stuck := sin(_time * (0.7 + r.z * 0.01) + i * 2.4) > 0.1
			r.y += r.z * dt * (0.1 if stuck else 2.2)
			if r.y > OPEN.size.y:
				r = Vector3(randf() * OPEN.size.x, -4.0, randf_range(8, 60))
			_runs[i] = r
	_ponds.queue_redraw()
	_frame.queue_redraw()


func _draw() -> void:
	draw_texture(WALL, Vector2(0, -WALL.get_height()))
	draw_rect(Rect2(-80, -WALL.get_height() - 60, WALL.get_width() + 160, 60), Color("#0b1213"))


## Far away things move less than the window does.
func _draw_ponds() -> void:
	var room := get_tree().current_scene as PumpRoom
	if room == null:
		return
	var gone := room.dark_now() * (1.0 - room.clearing_now())
	var tint := Color.WHITE.lerp(Color(0.56, 0.6, 0.46), gone)
	var x := roundf(clampf((room.camera.position.x - 380.0) * 0.3, -100.0, 100.0))
	var from := Vector2(112.0 + x, 0.0)
	var size := Vector2(OPEN.size.x, 76.0)
	var at := Vector2(OPEN.position.x, OPEN.end.y - size.y)
	_ponds.draw_texture_rect_region(PONDS_LOW if _low >= 1.0 else PONDS, Rect2(at, size), Rect2(from, size), tint)
	if _low > 0.0 and _low < 1.0:  # The mud comes up line by line.
		_ponds.draw_texture_rect_region(PONDS_LOW, Rect2(at, size), Rect2(from, size), Color(tint, smoothstep(0.0, 1.0, _low)))


func _draw_frame() -> void:
	var room := get_tree().current_scene as PumpRoom
	if room == null:
		return
	var o := OPEN.position
	var h := OPEN.size.y
	# Two panes are gone. The others were never washed.
	for k: Array in [[0.0, 59.0, 0.2], [59.0, 59.0, 0.08], [177.0, 59.0, 0.22]]:
		_frame.draw_rect(Rect2(o + Vector2(k[0], 0), Vector2(k[1], h)), Color(0.34, 0.44, 0.42, k[2]))
		_frame.draw_colored_polygon(PackedVector2Array([o + Vector2(k[0] + 8, h * 0.52), o + Vector2(k[0] + 34, 0), o + Vector2(k[0] + 44, 0), o + Vector2(k[0] + 18, h * 0.52)]), Color(0.78, 0.88, 0.8, 0.1))
	var wet := maxf(room.rain_now(), room.gleam_now() * 0.5)
	if wet > 0.03:
		for r in _runs:
			if r.x > 118.0 and r.x < 177.0:  # Nothing to run down on here.
				continue
			var p := o + Vector2(r.x, r.y).round()
			var tail := minf(r.y, 7.0 + r.z * 0.22)
			_frame.draw_rect(Rect2(p - Vector2(0, tail), Vector2(1, tail)), Color(0.04, 0.06, 0.06, 0.45 * wet))
			_frame.draw_rect(Rect2(p, Vector2(2, 3)), Color(0.03, 0.05, 0.05, 0.85 * wet))
			_frame.draw_rect(Rect2(p + Vector2(0, 1), Vector2.ONE), Color(0.75, 0.78, 0.6, 0.7 * wet))
	var rattle := roundf(sin(_time * 61.0) * room.trembling * 0.8)
	var steel := Color("#22383b")
	var lit := Color("#5d7d74")
	for x: float in PANES:
		_frame.draw_rect(Rect2(o + Vector2(x - 2 + rattle, 0), Vector2(4, h)), steel)
		_frame.draw_rect(Rect2(o + Vector2(x - 2 + rattle, 0), Vector2(1, h)), lit)
	for part: Vector2 in [Vector2(0, 118), Vector2(177, 59)]:
		_frame.draw_rect(Rect2(o + Vector2(part.x, 38 + rattle), Vector2(part.y, 3)), steel)
		_frame.draw_rect(Rect2(o + Vector2(part.x, 38 + rattle), Vector2(part.y, 1)), lit)
	for k: Array in [[Vector2(120, 0), Vector2(140, 0), Vector2(120, 22)], [Vector2(175, h), Vector2(175, h - 26), Vector2(158, h)]]:  # What is left of the third.
		_frame.draw_colored_polygon(PackedVector2Array([o + k[0], o + k[1], o + k[2]]), Color(0.6, 0.76, 0.72, 0.32))
	_frame.draw_rect(Rect2(o, Vector2(OPEN.size.x, 2)), Color(0.02, 0.05, 0.06, 0.6))
	_frame.draw_rect(Rect2(o, Vector2(2, h)), Color(0.02, 0.05, 0.06, 0.5))
