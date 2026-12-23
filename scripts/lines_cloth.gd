class_name LinesCloth
extends RefCounted
## One piece of washing: a small net of points pinned to the line along its top edge. Wind, the duck and
## the jolt of the line all pull on the same net.
##
## All points are in the washing line's own space.

const KINDS := {
	"sheet": preload("res://art/w_sheet.png"), "mended": preload("res://art/w_sheet_b.png"),
	"shirt": preload("res://art/w_shirt.png"), "stripes": preload("res://art/w_shirt_b.png"),
	"trousers": preload("res://art/w_trousers.png"), "overalls": preload("res://art/w_overalls.png"),
	"dress": preload("res://art/w_dress.png"), "sock": preload("res://art/w_sock.png"), "odd_sock": preload("res://art/w_sock_b.png"),
	"blanket": preload("res://art/w_blanket.png"), "towel": preload("res://art/w_towel.png"),
	"kid0": preload("res://art/w_kid_0.png"), "kid1": preload("res://art/w_kid_1.png"), "kid2": preload("res://art/w_kid_2.png"),
	"kid3": preload("res://art/w_kid_3.png"), "kid4": preload("res://art/w_kid_4.png"), "kid5": preload("res://art/w_kid_5.png"),
}
const WEIGHT := 640.0
const STIFF := 0.09
const CATCH := 3.0  ## How much of the wind the cloth takes on.

var at := 0.0  ## Its middle, along the line.
var size := Vector2.ZERO
var points: PackedVector2Array = []

var _tex: Texture2D
var _was: PackedVector2Array = []
var _wide := 3  ## Points across, and down.
var _tall := 3
var _gap := Vector2.ONE
var _uv: PackedVector2Array = []
var _corners: PackedInt32Array = []
var _time := 0.0


func _init(kind: String, where: float) -> void:
	_tex = KINDS[kind]
	at = where
	size = _tex.get_size()
	_wide = clampi(roundi(size.x / 13.0) + 1, 2, 7)
	_tall = clampi(roundi(size.y / 13.0) + 1, 3, 7)
	_gap = size / Vector2(_wide - 1, _tall - 1)
	_time = where * 0.37
	for j in _tall:
		for i in _wide:
			_uv.append(Vector2(float(i) / (_wide - 1), float(j) / (_tall - 1)))
			points.append(Vector2(at - size.x * 0.5 + i * _gap.x, j * _gap.y))
	for j in _tall - 1:
		for i in _wide - 1:
			var a := j * _wide + i
			_corners.append_array([a, a + 1, a + _wide + 1, a, a + _wide + 1, a + _wide])
	_was = points.duplicate()


## Puts it straight under the line, for the start and for a line that was mended.
func settle(line: WashingLine) -> void:
	for i in _wide:
		var top := line.point_at(at - size.x * 0.5 + i * _gap.x)
		for j in _tall:
			points[j * _wide + i] = top + Vector2(0, j * _gap.y)
	_was = points.duplicate()


func push(from: Vector2, radius: float, by: Vector2, away: float) -> void:
	for k in range(_wide, points.size()):
		var d := points[k] - from
		var l := d.length()
		if l < radius:
			points[k] += (d / maxf(l, 1.0) * away + by) * (1.0 - l / radius)


func tick(dt: float, line: WashingLine, wind: Vector2) -> void:
	_time += dt
	var hold := exp(-3.4 * dt)
	var blown := clampf(CATCH * dt, 0.0, 1.0) * dt
	var rough := wind.length()
	for i in _wide:  # Pegged at both ends, so the top edge droops a little in between.
		var f := float(i) / (_wide - 1)
		points[i] = line.point_at(at - size.x * 0.5 + i * _gap.x) + Vector2(0, 1.0 + 2.0 * sin(f * PI))
	for j in range(1, _tall):
		var loose := float(j) / (_tall - 1)
		for i in _wide:
			var k := j * _wide + i
			var p := points[k]
			var v := (p - _was[k]) * hold
			_was[k] = p
			# Wind that slides past makes it flap, from the top down.
			var flap := sin(_time * 11.0 - j * 1.1 + i * 0.7) * rough * 0.5 + sin(_time * 1.3 + at) * 7.0
			p += v + Vector2(flap * loose * 5.0, WEIGHT) * dt * dt
			p += (wind - v / dt) * blown * float(rough > 1.0)
			# The thread above holds it, and so do the ones beside it.
			var up := points[k - _wide]
			if j > 1:  # Stiff enough not to fold up on itself.
				p = p.lerp(up * 2.0 - points[k - _wide * 2], STIFF)
			var d := p - up
			p = up + d * (_gap.y / maxf(d.length(), 0.01))
			if i > 0:
				var side := p.x - points[k - 1].x
				if side > _gap.x or side < _gap.x * 0.35:
					var fix := (clampf(side, _gap.x * 0.35, _gap.x) - side) * 0.5
					p.x += fix
					points[k - 1].x -= fix
			points[k] = p


func draw(on: CanvasItem) -> void:
	var tones: PackedColorArray = []
	for j in _tall:
		for i in _wide:
			var k := j * _wide + i
			var a := points[k - (1 if i > 0 else 0)]
			var b := points[k + (1 if i < _wide - 1 else 0)]
			# Pushed together it folds, and folds are dark. Turned to the light in the east it is brighter.
			var tight := (b.x - a.x) / (_gap.x * (2.0 if i > 0 and i < _wide - 1 else 1.0))
			var lean := (points[k].x - points[i].x) / maxf(size.y, 1.0)
			var v := clampf(0.5 + 0.48 * tight - lean * 0.22 - (0.07 if (i + j) % 2 else 0.0) * absf(lean) * 3.0, 0.45, 1.08)
			tones.append(Color(v, v, v * 1.02))
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _corners, points, tones, _uv, PackedInt32Array(), PackedFloat32Array(), _tex.get_rid())
