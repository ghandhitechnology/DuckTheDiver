class_name Backdrop
extends Node2D
## Painted layers that slide at different speeds, with haze, smoke and sunbeams between them.

## [texture, sideways speed, up and down speed, x offset, y offset]
const LAYERS := [
	[preload("res://art/bg_sky.png"), 0.0, 0.0, 0, 0],
	[preload("res://art/bg_far.png"), 0.07, 0.05, 520, 0],
	[preload("res://art/bg_mid.png"), 0.2, 0.16, 60, 0],
	[preload("res://art/bg_near.png"), 0.46, 0.42, 300, 0],
]

const GLOW := preload("res://art/glow.png")
const LAMPS := preload("res://art/bg_lamps.png")

var _nodes: Array[Node2D] = []
var _smoke_group: CanvasGroup
var _smoke_node: Node2D
var _fogs: Array[ColorRect] = []
var _smoke: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	z_index = -100
	for i in LAYERS.size():
		if i == 1:  # One see-through group, so overlapping puffs do not show their edges.
			_smoke_group = CanvasGroup.new()
			_smoke_group.self_modulate = Color(1, 1, 1, 0.62)
			add_child(_smoke_group)
			_smoke_node = Node2D.new()
			_smoke_group.add_child(_smoke_node)
			_smoke_node.draw.connect(_draw_smoke)
		var n := Node2D.new()
		add_child(n)
		n.draw.connect(_draw_layer.bind(i, n))
		_nodes.append(n)
		if i > 0:
			_add_fog([0.0, 0.34, 0.3, 0.26][i], [Color("#f0c58c"), Color("#f0c58c"), Color("#cfa878"), Color("#8fa08c")][i], 0.004 * i)
	for i in 60:
		_smoke.append({"c": i % 3, "f": i / 60.0, "r": randf_range(0.7, 1.3), "w": randf() * 10.0})


func _add_fog(strength: float, color: Color, speed: float) -> void:
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fog.gdshader")
	m.set_shader_parameter("noise", load("res://art/noise.png"))
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("speed", speed + 0.004)
	r.material = m
	add_child(r)
	_fogs.append(r)


func follow(corner: Vector2, dt: float) -> void:
	_time += dt
	global_position = corner
	_smoke_node.queue_redraw()
	for n in _nodes:
		n.queue_redraw()
	for i in _fogs.size():
		var m: ShaderMaterial = _fogs[i].material
		m.set_shader_parameter("scroll", Vector2(corner.x * LAYERS[i + 1][1], corner.y * LAYERS[i + 1][2]))


func _draw_layer(i: int, n: Node2D) -> void:
	var l: Array = LAYERS[i]
	var tex: Texture2D = l[0]
	if i == 0:
		n.draw_texture(tex, Vector2.ZERO)
		return
	var x := -fposmod(global_position.x * l[1] + l[3], 1280.0)
	var y: float = -global_position.y * l[2] + l[4]
	while x < 640.0:
		n.draw_texture(tex, Vector2(x, y).round())
		if i == 1:
			n.draw_texture(LAMPS, Vector2(x, y).round())
		x += 1280.0
	n.draw_rect(Rect2(0, y + 359, 640, 400), [Color.BLACK, Color("#c9a274"), Color("#8f8468"), Color("#4d6157")][i])
	if i == 1:  # Warning lights on the chimneys.
		if fmod(_time, 2.4) < 1.2:
			for c: Vector2 in [Vector2(891, 71), Vector2(913, 95), Vector2(701, 113)]:
				var p := Vector2(fposmod(c.x + x, 1280.0), c.y + y).round()
				n.draw_rect(Rect2(p, Vector2(2, 2)), Color("#ff5a3c"))
				n.draw_texture_rect(GLOW, Rect2(p - Vector2(11, 11), Vector2(24, 24)), false, Color(1, 0.3, 0.15, 0.4))


## The plant still runs, so its chimneys still smoke.
func _draw_smoke() -> void:
	var x := -fposmod(global_position.x * LAYERS[1][1] + LAYERS[1][3], 1280.0)
	var y: float = -global_position.y * LAYERS[1][2]
	var mouths: Array[Vector2] = [Vector2(891, 72), Vector2(912, 96), Vector2(760, 142)]
	for tone in 3:
		for s in _smoke:
			var f := fposmod(s.f + _time * 0.016, 1.0)
			var m := mouths[s.c]
			var p := Vector2(fposmod(m.x + x, 1280.0), m.y + y)
			p += Vector2(-f * 250.0 + sin(_time * 0.3 + s.w) * 4.0, -sqrt(f) * 66.0 + sin(s.w * 3.0) * 8.0 * f)
			# Puffs swell, then shrink away to nothing.
			var r: float = (4.0 + f * 25.0) * s.r * minf(1.0, f * 12.0) * smoothstep(1.0, 0.45, f)
			r -= tone * (1.0 + r * 0.2)
			if r > 0.8:
				var up := Vector2(1, -1) * tone * r * 0.16
				_smoke_node.draw_circle((p + up).round(), roundf(r), [Color("#5a7a78"), Color("#6b8881"), Color("#7f988b")][tone])
