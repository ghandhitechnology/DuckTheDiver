class_name ShopCover
extends Node2D
## Bare concrete in front of the storeroom. It melts away once you are inside, and only then do you
## see its lamp.

const FILL := preload("res://art/shop_fill.png")

@export var size := Vector2(540, 200)
@export var lamps: PackedVector2Array = []  ## Lamps in the room behind it.

var shown := 1.0
var _cut := ShaderMaterial.new()
var _time := 0.0
var _bulbs := Node2D.new()


func _ready() -> void:
	_bulbs.z_as_relative = false
	_bulbs.z_index = -3
	_bulbs.draw.connect(_draw_bulbs)
	add_child(_bulbs)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = 17
	add_to_group("lights")
	_cut.shader = preload("res://shaders/dissolve.gdshader")
	material = _cut


func _process(dt: float) -> void:
	_time += dt
	var duck := Game.player
	var inside := duck != null and Rect2(global_position, size).has_point(duck.center())
	shown = move_toward(shown, 0.0 if inside else 1.0, dt * (3.0 if inside else 2.2))
	_cut.set_shader_parameter("show", shown)
	self_modulate.a = 1.0 if shown > 0.0 else 0.0


func shine(on: Node2D, _seen: Rect2) -> void:
	if shown >= 1.0:
		return
	var flick := (1.0 - shown) * (0.95 + 0.05 * sin(_time * 9.0) * sin(_time * 2.3))
	for p in lamps:
		Dark.glow(on, global_position + p, 250.0, Color("#ffb866"), 0.95 * flick)
		Dark.glow(on, global_position + p, 26.0, Color("#ffe2b0"), 1.4 * flick)
		Dark.beam(on, global_position + p, global_position + p + Vector2(0, 150), 24.0, 240.0, Color("#ffb866"), 1.2 * flick, 0.5 * flick)


## Two bulbs on a wire. Whoever packed this room meant to be back after lunch.
func _draw_bulbs() -> void:
	for p in lamps:
		_bulbs.draw_line(Vector2(p.x, 0), p + Vector2(0, -6), Color("#10161f"), 1.0)
		_bulbs.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -7), p + Vector2(3, -7), p + Vector2(10, 0), p + Vector2(-10, 0)]), Color("#406874"))
		_bulbs.draw_rect(Rect2(p + Vector2(-3, 0), Vector2(6, 3)), Color("#fff2cc"))


func _draw() -> void:
	draw_texture_rect_region(FILL, Rect2(Vector2.ZERO, size), Rect2(global_position, size))
	var dark := 0.0
	var y := 0.0
	while y < size.y:
		draw_rect(Rect2(0, y, size.x, minf(16.0, size.y - y)), Color(0.01, 0.03, 0.06, dark))
		dark = minf(0.6, dark + 0.1)
		y += 16.0
