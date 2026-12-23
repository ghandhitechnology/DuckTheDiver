class_name WorkLight
extends Node2D
## A caged lamp that somebody forgot to switch off. Some of them are dying.

@export var color := Color("#ffb45e")
@export var radius := 120.0
@export_range(0.0, 1.5) var power := 0.7
@export var broken := false  ## Flickers, and is dark more often than not.
@export var alarm := false  ## Only comes on, turning, while the siren sounds.

const CAGE := preload("res://art/pipe_cage.png")

var _time := randf() * 20.0
var _on := 1.0


func _ready() -> void:
	add_to_group("lights")
	z_index = -4


func _process(dt: float) -> void:
	_time += dt
	var goal := 1.0
	if alarm:
		goal = 1.0 if Game.siren else 0.0
	elif broken:
		var n := sin(_time * 1.1) + sin(_time * 2.7 + 1.0) * 0.7
		goal = 1.0 if n > 0.55 and fmod(_time * 13.0, 1.0) > 0.25 else 0.06
		if goal > 0.5 and _on < 0.2 and Game.player and absf(Game.player.global_position.x - global_position.x) < 300.0:
			Game.sfx_at("spark", global_position, -16.0, 0.2)
	_on = move_toward(_on, goal, dt * (22.0 if broken else 6.0))
	queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	if _on < 0.03 or not seen.grow(radius).has_point(global_position):
		return
	if alarm:  # A turning red beam, seen from the side.
		var turn := cos(_time * 5.0)
		var end := global_position + Vector2(turn * 190.0, 60.0)
		Dark.beam(on, global_position, end, 10.0, 90.0, Color("#ff4a30"), 1.3 * _on, 0.3 * _on)
		Dark.glow(on, global_position, radius * (0.5 + 0.2 * absf(turn)), Color("#ff4a30"), 0.9 * _on)
		return
	Dark.glow(on, global_position + Vector2(0, 9), radius, color, power * _on)
	Dark.glow(on, global_position + Vector2(0, 9), 24.0, color, 1.4 * _on)


func _draw() -> void:
	draw_line(Vector2(0, 0), Vector2(0, -8), Color("#1b282e"), 2.0)
	draw_texture(CAGE, Vector2(-8, 0), Color.WHITE.lerp(Color("#ff8a70"), 1.0 if alarm else 0.0) if _on > 0.4 else Color(0.45, 0.5, 0.52))
