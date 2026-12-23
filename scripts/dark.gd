class_name Dark
extends Node
## Light for places without a sun. Every light is painted into a small picture, and the screen
## shader multiplies the scene by it.
##
## Anything can give off light: join the group "lights" and write shine(on, seen).
##   on     draw on this with Dark.glow, Dark.beam or Dark.strip, in world coordinates
##   seen   the part of the world that is on screen, to skip work that can't be seen
## Full brightness is 0.5, so two lights can add up to something brighter than normal.

const SCALE := 0.5  ## The picture is half the size of the screen. It gets blurred anyway.

static var _round: GradientTexture2D

var texture: Texture2D:
	get: return _view.get_texture()

var _view := SubViewport.new()
var _canvas := Node2D.new()
var _corner := Vector2.ZERO


func _ready() -> void:
	_view.size = Vector2i(320, 180)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.disable_3d = true
	add_child(_view)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(320, 180)
	_view.add_child(black)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_canvas.material = add
	_canvas.scale = Vector2.ONE * SCALE
	_view.add_child(_canvas)
	_canvas.draw.connect(_paint)


func _exit_tree() -> void:
	_round = null  # Made again when the next dark room needs it.


## Stops painting while nobody needs it, for places that are only dark now and then.
func rest(on := true) -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS


func follow(corner: Vector2) -> void:
	_corner = corner
	_canvas.position = -corner * SCALE
	_canvas.queue_redraw()


func _paint() -> void:
	var seen := Rect2(_corner, Vector2(640, 360)).grow(40.0)
	for source in get_tree().get_nodes_in_group("lights"):
		source.shine(_canvas, seen)


## A soft round light.
static func glow(on: CanvasItem, at: Vector2, radius: float, color: Color, energy := 1.0) -> void:
	if _round == null:
		_round = GradientTexture2D.new()
		_round.width = 128
		_round.height = 128
		_round.fill = GradientTexture2D.FILL_RADIAL
		_round.fill_from = Vector2(0.5, 0.5)
		_round.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.42, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0)])
		_round.gradient = g
	on.draw_texture_rect(_round, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false,
			Color(color.r, color.g, color.b, 0.5 * energy))


## A beam that falls from a to b and spreads from one width to another. Its sides are soft.
static func beam(on: CanvasItem, a: Vector2, b: Vector2, wide_a: float, wide_b: float, color: Color, energy_a := 1.0, energy_b := 0.5) -> void:
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	# One extra row at each end, where the light fades to nothing.
	var past := minf(0.2, 26.0 / maxf(1.0, a.distance_to(b)))
	for i in 9:
		var f := (i - 1) / 6.0
		if i == 0:
			f = -past * 0.5
		elif i == 8:
			f = 1.0 + past * 1.6
		var at := a.lerp(b, f)
		var half := lerpf(wide_a, wide_b, f) * 0.5
		var e := 0.5 * lerpf(energy_a, energy_b, f) if i > 0 and i < 8 else 0.0
		for k: Array in [[-1.0, 0.0], [-0.62, 1.0], [0.62, 1.0], [1.0, 0.0]]:
			pts.append(at + side * half * k[0])
			cols.append(Color(color, e * k[1]))
		if i > 0:
			for k in 3:
				var p := i * 4 + k
				idx.append_array([p - 4, p - 3, p, p - 3, p + 1, p])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), idx, pts, cols)


## Light rising from a line, such as glowing water. strengths holds one value for each point.
static func strip(on: CanvasItem, points: PackedVector2Array, strengths: PackedFloat32Array, up: float, down: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in points.size():
		var e := 0.5 * strengths[i]
		for k: Array in [[-up, 0.0], [-up * 0.35, 0.3], [0.0, 1.0], [down, 0.0]]:
			pts.append(points[i] + Vector2(0, k[0]))
			cols.append(Color(color, e * k[1]))
		if i > 0:
			for k in 3:
				var p := i * 4 + k
				idx.append_array([p - 4, p - 3, p, p - 3, p + 1, p])
	if idx.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), idx, pts, cols)
