class_name MarshWater
extends Node2D
## Shallow water that mirrors the scene. The surface is a row of springs.

@export var width := 640.0
@export var depth := 70.0

const STEP := 5.0

var _y: PackedFloat32Array = []
var _v: PackedFloat32Array = []
var _was_in := false
var _wade := 0.0
var _mesh_mat: ShaderMaterial
var _rough := 0.0  ## 1 in a storm: waves, foam and dark water.
var _clock := 0.0
var _foam := Node2D.new()


func _ready() -> void:
	add_to_group("airy")
	add_to_group("water")
	z_index = 15
	var n := int(width / STEP) + 1
	_y.resize(n)
	_v.resize(n)
	_mesh_mat = ShaderMaterial.new()
	_mesh_mat.shader = load("res://shaders/water.gdshader")
	_mesh_mat.set_shader_parameter("noise", load("res://art/noise.png"))
	material = _mesh_mat
	# The mirror needs a picture of everything behind it. Taking one ourselves keeps it from
	# going black when an animal drawn as a group is off screen.
	var picture := BackBufferCopy.new()
	picture.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	picture.z_as_relative = false
	picture.z_index = z_index - 1
	add_child(picture)
	_foam.draw.connect(_draw_foam)
	add_child(_foam)


## The light of a boss fight: how dark it is, how stormy, and how bright the lightning is right now.
func mood(dark: float, rough: float, flash: float) -> void:
	_rough = rough
	_mesh_mat.set_shader_parameter("deep", Color("#081f26").lerp(Color("#060d16"), dark))
	_mesh_mat.set_shader_parameter("shine", Color("#fcdb99").lerp(Color("#f0a868").lerp(Color("#9fb4ba"), rough), dark).lerp(Color("#f4faff"), minf(1.0, flash * 1.5)))
	_mesh_mat.set_shader_parameter("rough", rough)


## A front of wind that has just run from one place to another drives a wave along.
func push_wave(from: float, to: float, force: float) -> void:
	var a := clampi(int((minf(from, to) - global_position.x) / STEP), 0, _v.size() - 1)
	var b := clampi(int((maxf(from, to) - global_position.x) / STEP), 0, _v.size() - 1)
	if from < global_position.x and to < global_position.x or a == b and a in [0, _v.size() - 1]:
		return
	for i in range(a, b + 1):
		_v[i] -= force


func poke(x: float, force: float) -> void:
	var i := int((x - global_position.x) / STEP)
	for k in range(-2, 3):
		if i + k >= 0 and i + k < _v.size():
			_v[i + k] += force * (1.0 - absf(k) * 0.3)


func splash(x: float, force: float) -> void:
	if x < global_position.x or x > global_position.x + width:
		return
	poke(x, force * 60.0)
	Game.fx.drops(Vector2(x, global_position.y), int(4 + force * 7), clampf(force, 0.4, 1.4))
	if force > 0.3:
		Game.sfx("splash", -12.0 + force * 5.0)


func on_burst(center: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if absf(center.y - global_position.y) > radius:
		return
	for i in _v.size():
		var dx := global_position.x + i * STEP - center.x
		if absf(dx) < radius:
			_v[i] += power * 62.0 * (1.0 - absf(dx) / radius) * (1.0 + dir.y * 0.5)
	if power > 0.6 and absf(center.y - global_position.y) < 45.0:
		Game.fx.drops(Vector2(center.x + dir.x * 14.0, global_position.y), int(power * 9), minf(1.3, 0.6 + power * 0.3))


func _process(dt: float) -> void:
	dt = minf(dt, 0.033)  # The springs would shake themselves apart in longer steps.
	var duck := Game.player
	if duck:
		var x := duck.global_position.x
		var inside := duck.global_position.y > global_position.y - 1.0 and x > global_position.x and x < global_position.x + width
		if inside != _was_in:
			splash(x, clampf(absf(duck._fall_speed) / 330.0, 0.25, 1.4))
		_was_in = inside
		_wade -= dt
		if inside and absf(duck.velocity.x) > 40.0 and _wade < 0.0:
			_wade = 0.11
			poke(x + signf(duck.velocity.x) * 6.0, -absf(duck.velocity.x) * 0.14)
			Game.fx.drops(Vector2(x, global_position.y), 1, 0.45)
	_clock += dt
	for i in _y.size():
		var l := _y[maxi(0, i - 1)]
		var r := _y[mini(_y.size() - 1, i + 1)]
		var goal := 0.0 if _rough <= 0.0 else _rough * (1.7 * sin(_clock * 2.1 + i * 0.19) + 1.1 * sin(_clock * 3.7 + i * 0.43))
		_v[i] += ((l + r - 2.0 * _y[i]) * 420.0 - (_y[i] - goal) * 36.0 - _v[i] * 1.9) * dt
	for i in _y.size():
		_y[i] = clampf(_y[i] + _v[i] * dt, -9.0, 9.0)
	var view := get_viewport_rect().size
	_mesh_mat.set_shader_parameter("surface", get_global_transform_with_canvas().origin.y / view.y)
	_mesh_mat.set_shader_parameter("world_x", global_position.x - get_global_transform_with_canvas().origin.x)
	queue_redraw()
	_foam.queue_redraw()


## White water on the crests.
func _draw_foam() -> void:
	var c := Color("#cfe4e0", minf(0.9, 0.35 + _rough))
	for i in range(1, _y.size() - 1):
		if _y[i] < -2.6 and _y[i] < _y[i - 1] - 0.05 and _y[i] <= _y[i + 1]:
			var wide := minf(14.0, -_y[i] * 2.2)
			_foam.draw_rect(Rect2(roundf(i * STEP - wide * 0.5), roundf(_y[i]), roundf(wide), 1), c)
			_foam.draw_rect(Rect2(roundf(i * STEP - wide * 0.2), roundf(_y[i]) + 2.0, roundf(wide * 0.8), 1), Color(c, c.a * 0.5))


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in _y.size():
		pts.append(Vector2(i * STEP, roundf(_y[i])))
		pts.append(Vector2(i * STEP, depth))
		uvs.append(Vector2(i * STEP / width, 0))
		uvs.append(Vector2(i * STEP / width, 1))
		cols.append(Color(1, 1, 1))
		cols.append(Color(1, 1, 1))
		if i > 0:
			var b := i * 2
			idx.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
