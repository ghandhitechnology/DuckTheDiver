class_name LinesBehind
extends Node2D
## The courtyards behind this one: more blocks, more lines, more washing that nobody took in. You can
## see it all and never reach it. Every piece hangs like a pendulum and feels the same gusts.

## Picture, how much of the camera's movement it follows, its two blocks, the height of the roofs, how
## small the washing is, its colour, and the lines: height on the left, height on the right.
const LAYERS := [
	{"tex": preload("res://art/w_block_1.png"), "slide": 0.26, "left": -150.0, "right": 742.0, "top": -40.0, "small": 0.42, "tone": Color("#7b7c98"),
		"lines": [[70, 90], [150, 130], [236, 250], [330, 312], [420, 436], [510, 500]]},
	{"tex": preload("res://art/w_block_0.png"), "slide": 0.52, "left": -190.0, "right": 1010.0, "top": -190.0, "small": 0.66, "tone": Color("#515a7c"),
		"lines": [[90, 60], [196, 226], [318, 290], [430, 452], [560, 536], [668, 690]]},
]
const FAR := preload("res://art/w_far.png")  ## The washing in the haze: one row for each layer, nearest first.
const PIECES := 9

var _nodes: Array[Node2D] = []
var _hung: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	z_index = -60
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in LAYERS.size():
		var n := Node2D.new()
		n.draw.connect(_draw_layer.bind(i, n))
		add_child(n)
		_nodes.append(n)
		for k in LAYERS[i].lines.size():
			var x := r.randf_range(0.06, 0.16)
			while x < 0.94:
				_hung.append({"i": i, "k": k, "x": x, "what": r.randi() % PIECES, "a": 0.0, "v": 0.0, "soft": r.randf_range(0.8, 1.25)})
				x += r.randf_range(0.09, 0.24)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	_time += dt
	global_position = (cam.position - Vector2(320, 180)).round()
	var air := 0.0
	for w in get_tree().get_nodes_in_group("wind"):
		if w is LinesGust:
			air += w.wind.x * w._level(w._clock + LinesGust.AHEAD + 0.2)
	for h in _hung:
		h.v += (-h.a * 34.0 * h.soft - h.v * 1.7 - air * 0.03 * h.soft - sin(_time * 1.1 + h.x * 9.0) * 0.5) * dt
		h.a = clampf(h.a + h.v * dt, -1.1, 1.1)
	for n in _nodes:
		n.queue_redraw()


func _line(l: Dictionary, k: int, f: float) -> Vector2:
	var a := Vector2(l.left + 326.0, l.top + l.lines[k][0])
	var b := Vector2(l.right + 4.0, l.top + l.lines[k][1])
	return a.lerp(b, f) + Vector2(0, 24.0 * l.small * 4.0 * f * (1.0 - f))


func _draw_layer(i: int, n: Node2D) -> void:
	var l: Dictionary = LAYERS[i]
	var shift: Vector2 = (-global_position * float(l.slide)).round()
	if shift.y + l.top > 372.0:
		return
	for x: float in [l.left, l.right]:
		if shift.x + x > -330.0 and shift.x + x < 640.0:
			n.draw_texture(l.tex, shift + Vector2(x, l.top))
	for k: int in l.lines.size():
		var y: float = shift.y + l.top + l.lines[k][0]
		if y < -110.0 or y > 380.0:
			continue
		var pts: PackedVector2Array = []
		for s in 25:
			pts.append(shift + _line(l, k, s / 24.0))
		n.draw_polyline(pts, l.tone.darkened(0.25), 1.0)
	for h in _hung:
		if h.i != i:
			continue
		var at: Vector2 = shift + _line(l, h.k, h.x)
		if at.x < -60.0 or at.x > 700.0 or at.y < -80.0 or at.y > 370.0:
			continue
		# Hung by its top edge, it leans instead of turning.
		n.draw_set_transform_matrix(Transform2D(Vector2(l.small, 0), Vector2(-sin(h.a), cos(h.a)) * l.small, at.round()))
		n.draw_texture_rect_region(FAR, Rect2(-50, 0, 100, 96), Rect2(h.what * 100, (1 - i) * 100, 100, 96))
	n.draw_set_transform(Vector2.ZERO)
