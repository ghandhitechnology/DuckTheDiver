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
	for i in _y.size():
		var l := _y[maxi(0, i - 1)]
		var r := _y[mini(_y.size() - 1, i + 1)]
		_v[i] += ((l + r - 2.0 * _y[i]) * 420.0 - _y[i] * 36.0 - _v[i] * 1.9) * dt
	for i in _y.size():
		_y[i] = clampf(_y[i] + _v[i] * dt, -9.0, 9.0)
	var view := get_viewport_rect().size
	_mesh_mat.set_shader_parameter("surface", get_global_transform_with_canvas().origin.y / view.y)
	_mesh_mat.set_shader_parameter("world_x", global_position.x - get_global_transform_with_canvas().origin.x)
	queue_redraw()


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
