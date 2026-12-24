class_name FriendGlow
extends Node2D
## The soft light around everybody who means you well. Friends are drawn as plain shapes with this around them,
## so you know them at a glance. Whatever is dangerous never has it.
##
## It breathes slowly, and it says how they are: it grows when they are glad and sinks when they are in pain.

const LIGHT := preload("res://art/glow.png")

## Gives back where the light sits, as pairs of a place in the world and how far it reaches.
var places: Callable
var color := Color("#ffe9bd")
var strength := 1.0  ## Where it wants to be. 1 is well and calm.

var _now := 0.0
var _time := randf() * 9.0


func _init(p_places: Callable, p_color := Color("#ffe9bd")) -> void:
	places = p_places
	color = p_color
	z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


func _process(dt: float) -> void:
	_time += dt
	_now = lerpf(_now, strength, 1.0 - pow(0.05, dt))
	queue_redraw()


func _draw() -> void:
	if _now < 0.02 or not places.is_valid():
		return
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	var breath := 1.0 + 0.06 * sin(_time * 1.7)
	for q: Array in places.call():
		var r: float = q[1] * breath * lerpf(0.8, 1.0, _now)
		draw_texture_rect(LIGHT, Rect2((q[0] as Vector2).round() - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(color, 0.62 * _now))
