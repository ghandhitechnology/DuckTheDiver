class_name CityBackdrop
extends Node2D
## Empty Windows at dusk. Thousands of windows, and one of them is lit.

const SKY := preload("res://art/city_sky.png")
## [texture, sideways speed, up and down speed, x offset, y offset]
const LAYERS := [[preload("res://art/city_far.png"), 0.05, 0.05, 40, 10], [preload("res://art/city_mid.png"), 0.16, 0.16, 300, -70],
	[preload("res://art/city_near.png"), 0.36, 0.38, 120, -96]]
const GLOW := preload("res://art/glow.png")

## Where the lit window is on the middle layer, or nowhere if it is below zero.
@export var lit := Vector2(720, 196)

var _nodes: Array[Node2D] = []
var _fogs: Array[ShaderMaterial] = []
var _time := 0.0


func _ready() -> void:
	z_index = -100
	var back := Node2D.new()
	back.draw.connect(func(): back.draw_texture(SKY, Vector2.ZERO))
	add_child(back)
	for i in LAYERS.size():
		var n := Node2D.new()
		n.draw.connect(_draw_layer.bind(i, n))
		add_child(n)
		_nodes.append(n)
		_fog([0.36, 0.34, 0.4][i], [Color("#e6c2ae"), Color("#b7a2b0"), Color("#77779a")][i], 0.006 + 0.004 * i)


func _fog(strength: float, color: Color, speed: float) -> void:
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fog.gdshader")
	m.set_shader_parameter("noise", preload("res://art/noise.png"))
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("speed", speed)
	r.material = m
	add_child(r)
	_fogs.append(m)


func follow(corner: Vector2, dt: float) -> void:
	_time += dt
	global_position = corner
	for i in _nodes.size():
		_nodes[i].queue_redraw()
		_fogs[i].set_shader_parameter("scroll", Vector2(corner.x * LAYERS[i][1], corner.y * LAYERS[i][2]))


func _draw_layer(i: int, n: Node2D) -> void:
	var l: Array = LAYERS[i]
	var tex: Texture2D = l[0]
	var x := -fposmod(global_position.x * l[1] + l[3], 1280.0)
	var y: float = l[4] - global_position.y * l[2]
	while x < 640.0:
		n.draw_texture(tex, Vector2(x, y).round())
		x += 1280.0
	n.draw_rect(Rect2(0, y + tex.get_height() - 1.0, 640, 400), [Color("#dfbfae"), Color("#a293a0"), Color("#6c6c88")][i])
	if i == 1 and lit.x > 0.0:
		var p := Vector2(lit.x - global_position.x * l[1], y + lit.y).round()
		var flick := 0.9 + 0.1 * sin(_time * 7.0) * sin(_time * 1.7)
		n.draw_rect(Rect2(p - Vector2(1, 1), Vector2(11, 13)), Color("#333b5b"))
		n.draw_rect(Rect2(p, Vector2(9, 11)), Color("#ffcf86"))
		n.draw_rect(Rect2(p + Vector2(5, 4), Vector2(3, 7)), Color("#7a4a3a"))
		n.draw_texture_rect(GLOW, Rect2(p - Vector2(24, 23), Vector2(58, 58)), false, Color(1.0, 0.74, 0.42, 0.7 * flick))
