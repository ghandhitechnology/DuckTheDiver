class_name Sewer
extends MarshWater
## Water in the pipe. It can flow, be deep enough to float on, be toxic, and rise in a surge.

## Pixels a second. Above 0 it runs towards the ocean.
@export var flow := 0.0
@export var toxic := false
## Deep enough that the duck floats instead of standing.
@export var deep := false
@export var tint := Color("#0d1c1c")
@export var shine_color := Color("#bcd8c0")
@export var glow := Color("#9be03a")
@export_range(0.0, 1.5) var glow_power := 0.0

## A wall of water: everything left of `front` is higher by `surge` pixels.
var front := -99999.0
var surge := 0.0
var surge_speed := 0.0

var _time := 0.0
var _bubble := 0.0


func _ready() -> void:
	super()
	add_to_group("sewer")
	if glow_power > 0.0:
		add_to_group("lights")
	_mesh_mat.shader = preload("res://shaders/sewer.gdshader")
	_mesh_mat.set_shader_parameter("noise", preload("res://art/noise.png"))
	_mesh_mat.set_shader_parameter("flow", flow)
	_mesh_mat.set_shader_parameter("toxic", 1.0 if toxic else 0.0)
	_mesh_mat.set_shader_parameter("clear", 12.0 if deep else 5.0)
	_mesh_mat.set_shader_parameter("deep", tint)
	_mesh_mat.set_shader_parameter("shine", shine_color)


## How much a surge lifts the surface at x. Steep in front, with a crest, then a long back.
func lift(x: float) -> float:
	if surge <= 0.0 or x > front + 14.0:
		return 0.0
	var d := front - x
	var face := smoothstep(-14.0, 16.0, d)
	return surge * face * (1.0 + 0.3 * exp(-pow((d - 26.0) / 26.0, 2.0)) - 0.25 * smoothstep(120.0, 700.0, d))


func contains(x: float) -> bool:
	return x > global_position.x and x < global_position.x + width


## The height of the surface at x in the world.
func surface_at(x: float) -> float:
	var i := clampi(int((x - global_position.x) / STEP), 0, _y.size() - 1)
	return global_position.y + _y[i] - lift(x)


## How fast the water carries things along at x.
func pull_at(x: float) -> float:
	if surge > 0.0 and x < front + 30.0 and x > front - 420.0:
		return surge_speed + clampf((front - x - 24.0) * 5.0, -120.0, 90.0)  # Settles on the crest.
	return flow


func _process(dt: float) -> void:
	_time += dt
	# Out of sight it costs nothing. Hiding it also skips copying the screen for its mirror.
	var left := get_global_transform_with_canvas().origin.x
	visible = left < 720.0 and left + width > -80.0
	if not visible and surge <= 0.0:
		return
	super(dt)
	if not toxic:
		return
	_bubble -= dt
	if _bubble <= 0.0:  # Fat, slow bubbles.
		_bubble = randf_range(0.05, 0.3) * 160.0 / maxf(80.0, width)
		var x := global_position.x + randf() * width
		if Game.player and absf(x - Game.player.global_position.x) < 380.0:
			poke(x, randf_range(-14.0, -5.0))
			Game.fx.bubble(Vector2(x, surface_at(x) - 1.0), glow)


func shine(on: Node2D, seen: Rect2) -> void:
	var a := maxf(global_position.x, seen.position.x)
	var b := minf(global_position.x + width, seen.end.x)
	if a >= b:
		return
	var pts := PackedVector2Array()
	var power := PackedFloat32Array()
	var n := maxi(2, int((b - a) / 22.0) + 1)
	if a > seen.position.x:  # It spills a little way past the edge of the pool.
		pts.append(Vector2(a - 46.0, surface_at(a)))
		power.append(0.0)
	for i in n:
		var x := lerpf(a, b, i / float(n - 1))
		var edge := clampf(minf(x - global_position.x, global_position.x + width - x) / 30.0, 0.5, 1.0)
		pts.append(Vector2(x, surface_at(x)))
		power.append(glow_power * edge * (0.8 + 0.2 * sin(_time * 1.3 + (x - flow * _time) * 0.031) + 0.12 * sin(_time * 3.1 + x * 0.09)))
	if b < seen.end.x:
		pts.append(Vector2(b + 46.0, surface_at(b)))
		power.append(0.0)
	Dark.strip(on, pts, power, 74.0, minf(depth, 60.0), glow)


func _draw() -> void:
	_mesh_mat.set_shader_parameter("world_x", global_position.x - get_global_transform_with_canvas().origin.x)
	var here := get_global_transform_with_canvas().origin.x
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	# Only the part that is on screen.
	var first := clampi(int(-here / STEP) - 2, 0, _y.size() - 1)
	var last := clampi(int((648.0 - here) / STEP) + 2, 0, _y.size() - 1)
	for i in range(first, last + 1):
		var x := i * STEP
		var top := roundf(_y[i] - lift(global_position.x + x))
		pts.append(Vector2(x, top))
		pts.append(Vector2(x, depth))
		uvs.append(Vector2(depth - top, 0))
		uvs.append(Vector2(depth - top, 1))
		if i > first:
			var b := (i - first) * 2
			idx.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	if idx.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, PackedColorArray([Color.WHITE]), uvs)
