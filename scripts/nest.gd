class_name Nest
extends Node2D
## Home: a nest under a heat lamp that somebody left switched on.

const SLEEP_COST := 4

@export var lamp_on := true  ## Only your first nest has a lamp.

var hint := ""
var _time := 0.0
var _nest: Texture2D = preload("res://art/nest.png")
var _straw: Texture2D = preload("res://art/nest_straw.png")
var _lamp: Texture2D = preload("res://art/lamp.png")
var _glow: Texture2D = preload("res://art/glow.png")


func _ready() -> void:
	z_index = 6
	add_to_group("usable")


func use_text() -> String:
	return "{up}  SLEEP" if Game.player.food >= SLEEP_COST else "TOO HUNGRY TO SLEEP"


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < 24.0 and absf(p.y - global_position.y) < 24.0


func use() -> void:
	if Game.player.food < SLEEP_COST:
		Game.sfx("hurt", -14.0)
		return
	Game.player.food -= SLEEP_COST
	Game.player.global_position.x = global_position.x
	Game.player.rest()


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _draw() -> void:
	if not lamp_on:
		draw_texture_rect(_glow, Rect2(-60, -40, 120, 64), false, Color(0.75, 0.82, 1.0, 0.16))
		draw_texture(_straw, Vector2(-27, -11))
		return
	var sway := sin(_time * 0.8) * 0.06
	var hook := Vector2(0, -150)
	var lamp := hook + Vector2(sin(sway), cos(sway)) * 78.0
	var flick := 0.93 + 0.07 * sin(_time * 11.0) * sin(_time * 3.7)
	draw_line(hook, lamp, Color("#26303a"), 1.0)
	# A cone of warm light in flat steps.
	for i in 4:
		var w := 58.0 - i * 11.0
		var pts := PackedVector2Array([lamp + Vector2(-5, 9), lamp + Vector2(5, 9), Vector2(w, -1), Vector2(-w, -1)])
		draw_colored_polygon(pts, Color(1.0, 0.74, 0.36, 0.1 * flick))
	draw_texture_rect(_glow, Rect2(lamp + Vector2(-48, -38), Vector2(96, 96)), false, Color(1.0, 0.66, 0.28, 0.85 * flick))
	draw_texture_rect(_glow, Rect2(-76, -48, 152, 76), false, Color(1.0, 0.6, 0.25, 0.55 * flick))
	draw_texture(_lamp, (lamp + Vector2(-7, -1)).round())
	draw_texture(_nest, Vector2(-27, -11))
