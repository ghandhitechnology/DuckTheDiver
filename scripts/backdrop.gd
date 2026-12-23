class_name Backdrop
extends Node2D
## Painted layers that slide at different speeds, with haze, smoke and sunbeams between them.
##
## A room can ask for another `mood`: in the drowned village the nearest layer is the rest of the village, and
## the watchtower climbs out of all this (scripts/tower_view.gd). heron_water, the title and the boss's
## stage rely on where everything is, so nothing that is here may move.

## [texture, sideways speed, up and down speed, x offset, y offset]
const LAYERS := [
	[preload("res://art/bg_sky.png"), 0.0, 0.0, 0, 0],
	[preload("res://art/bg_far.png"), 0.07, 0.05, 520, 0],
	[preload("res://art/bg_mid.png"), 0.2, 0.16, 60, 0],
	[preload("res://art/bg_near.png"), 0.46, 0.42, 300, 0],
]

## What takes the place of the nearest layer in the drowned village. Its water line meets the real one.
const VILLAGE := [preload("res://art/bg_village.png"), 0.46, 0.42, 130, 0]

const GLOW := preload("res://art/glow.png")
const LAMPS := preload("res://art/bg_lamps.png")

@export_enum("swamp", "village", "tower") var mood := "swamp"

var layers: Array = LAYERS.duplicate()
var view: TowerView  ## Only in the watchtower.
var _nodes: Array[Node2D] = []
var _smoke_group: CanvasGroup
var _smoke_node: Node2D
var _fogs: Array[ColorRect] = []
var _smoke: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	z_index = -100
	if mood == "village":
		layers[3] = VILLAGE
	for i in layers.size():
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
	if mood == "tower":
		view = TowerView.new()
		add_child(view)
	_settle_life()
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
		m.set_shader_parameter("scroll", Vector2(corner.x * layers[i + 1][1], corner.y * layers[i + 1][2]))
	_live(dt)
	if view:
		view.follow(corner, dt)
		var seen := view.shown < 1.0  # Above the mist nothing of this is left.
		for i in range(1, _nodes.size()):
			_nodes[i].visible = seen
		for f in _fogs:
			f.visible = seen
		_smoke_group.visible = seen


func _draw_layer(i: int, n: Node2D) -> void:
	var l: Array = layers[i]
	var tex: Texture2D = l[0]
	if i == 0:
		var up := view.sky_up() if view else 0.0  # From the top of the watchtower the horizon lies higher.
		n.draw_texture(tex, Vector2(0, up))
		if up < 0.0:
			n.draw_rect(Rect2(0, 360.0 + up, 640, 80), Color("#c9a274"))
		return
	var wide := float(tex.get_width())
	var x := -fposmod(global_position.x * l[1] + l[3], wide)
	var y: float = -global_position.y * l[2] + l[4]
	while x < 640.0:
		n.draw_texture(tex, Vector2(x, y).round())
		if i == 1:
			n.draw_texture(LAMPS, Vector2(x, y).round(), Color(1, 1, 1, _lamps_now()))
		x += wide
	n.draw_rect(Rect2(0, y + tex.get_height() - 1, 640, 400), Color("#24424b") if tex == VILLAGE[0] else [Color.BLACK, Color("#c9a274"), Color("#8f8468"), Color("#4d6157")][i])
	if i == 1:
		_draw_far_life(n, Vector2(x - wide, y))
	elif i == 2:
		_draw_crows(n, Vector2(x - wide, y))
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


# --------------------------------------------------------------------------- life, far away

## Where the wires of the pylons can carry a crow: x and y in bg_mid.png.
const PERCHES := [Vector2(204, 157), Vector2(212, 159), Vector2(226, 177), Vector2(604, 164), Vector2(611, 163), Vector2(842, 170), Vector2(866, 175), Vector2(1190, 164)]
const CROW := Color("#24464d")

var _crows: Array[Dictionary] = []
var _gnats: Array[Vector3] = []
var _power := 1.0  ## The plant's lamps. Once in a while its power trips, and one after the other they come back.
var _trip := 40.0
var _alarm := false
var _luck := RandomNumberGenerator.new()  ## Its own dice, so nothing in the room rolls differently because of a crow.


func _settle_life() -> void:
	_luck.randomize()
	for i in PERCHES.size():
		_crows.append({"at": PERCHES[i], "home": PERCHES[i], "to": PERCHES[i], "f": 1.0, "wait": _luck.randf_range(6.0, 40.0), "w": _luck.randf() * 9.0})
	for i in 26:
		_gnats.append(Vector3(_luck.randf() * 9.0, _luck.randf_range(0.6, 1.5), _luck.randf_range(3.0, 11.0)))
	_trip = _luck.randf_range(20.0, 70.0)


## Every crow takes off at once, as they do when the siren sounds.
func startle() -> void:
	for c in _crows:
		_fly(c, _luck.randf_range(0.0, 0.7), true)


func _fly(c: Dictionary, after: float, far := false) -> void:
	c.home = c.at
	c.to = PERCHES[_luck.randi() % PERCHES.size()] if not far else PERCHES[_luck.randi() % PERCHES.size()] + Vector2(_luck.randf_range(-30, 30), -160)
	c.f = -after
	c.wait = _luck.randf_range(14.0, 60.0)


## How bright the plant's windows are. They stutter before they stay on again.
func _lamps_now() -> float:
	if _power >= 1.0:
		return 1.0
	return 0.0 if _power < 0.4 else float(fmod(_time * 6.0 + sin(_time * 17.0), 1.0) < _power)


func _live(dt: float) -> void:
	if Game.siren != _alarm:
		_alarm = Game.siren
		if _alarm:
			startle()
	_trip -= dt
	if _trip < 0.0:
		_power = 0.0
		_trip = _luck.randf_range(50.0, 130.0)
	_power = minf(1.0, _power + dt * 0.4)
	for c in _crows:
		if c.f < 1.0:
			var before: float = c.f
			c.f = minf(1.0, c.f + dt / maxf(2.6, c.home.distance_to(c.to) / 34.0))
			var f := smoothstep(0.0, 1.0, maxf(0.0, c.f))
			c.at = c.home.lerp(c.to, f) + Vector2(0, -sin(f * PI) * minf(46.0, c.home.distance_to(c.to) * 0.3))
			if before < 1.0 and c.f >= 1.0 and not c.to in PERCHES:
				c.at = Vector2(c.to.x, -200)
		else:
			c.wait -= dt
			if c.wait < 0.0:
				_fly(c, 0.0)


func _draw_crows(n: Node2D, from: Vector2) -> void:
	for c in _crows:
		var p := Vector2(fposmod(c.at.x + from.x, 1280.0), c.at.y + from.y).round()
		if p.x > 646.0:
			continue
		if c.f > 0.0 and c.f < 1.0:
			var up := sin(_time * 11.0 + c.w) * 2.4
			n.draw_line(p, p + Vector2(-3, -up), CROW, 1.0)
			n.draw_line(p, p + Vector2(3, -up), CROW, 1.0)
		else:
			n.draw_rect(Rect2(p - Vector2(1, 3), Vector2(2, 3)), CROW)
			n.draw_rect(Rect2(p + Vector2(0 if fmod(_time * 0.3 + c.w, 2.0) < 1.0 else -1, -4), Vector2(1, 1)), CROW)


## Steam creeps out of the cooling towers, and gnats dance over the reeds.
func _draw_far_life(n: Node2D, from: Vector2) -> void:
	for t: Vector3 in [Vector3(760, 143, 21), Vector3(832, 159, 17)]:
		for i in 7:
			var f := fposmod(i / 7.0 + _time * 0.03, 1.0)
			var p := Vector2(fposmod(t.x + from.x, 1280.0), t.y + from.y) + Vector2(sin(i * 2.4 + _time * 0.2) * t.z * 0.5 - f * 26.0, -f * 24.0)
			var r := (7.0 + f * 9.0) * minf(1.0, f * 5.0)
			n.draw_texture_rect(GLOW, Rect2(p - Vector2(r * 1.5, r), Vector2(r * 3.0, r * 2.0)), false, Color(0.8, 0.86, 0.78, 0.3 * (1.0 - f)))
	for i in _gnats.size():
		var g := _gnats[i]
		var c := Vector2(fposmod((330.0 if i % 2 else 1100.0) + from.x, 1280.0), 252.0 + from.y)
		var p := c + Vector2(sin(_time * g.y + g.x) * g.z, cos(_time * g.y * 1.7 + g.x * 2.0) * g.z * 1.4 - 8.0)
		n.draw_rect(Rect2(p.round(), Vector2.ONE), Color(0.2, 0.36, 0.38, 0.55))
