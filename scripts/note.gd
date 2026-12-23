class_name Note
extends Node2D
## A piece of paper. The player can read it. The duck can't.

@export_multiline var text := ""
@export var signed_by := ""
@export var picture: Texture2D  ## A drawing on the paper. The text becomes a line under it.

var read := false
var _time := randf() * 6.0
var _paper: Texture2D = preload("res://art/note.png")
var _glow: Texture2D = preload("res://art/glow.png")


func _ready() -> void:
	z_index = 3
	add_to_group("usable")
	add_to_group("lights")


func shine(on: Node2D, seen: Rect2) -> void:
	if seen.has_point(global_position):
		Dark.glow(on, global_position + Vector2(0, -6), 38.0, Color("#ffe9b8"), 0.35 if read else 0.75)


func use_text() -> String:
	return "{up}  READ"


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < 18.0 and absf(p.y - global_position.y) < 26.0


func use() -> void:
	read = true
	get_tree().call_group("hud", "show_note", text, signed_by, picture)


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _draw() -> void:
	var a := 0.3 + 0.14 * sin(_time * 2.4)
	draw_texture_rect(_glow, Rect2(-20, -26, 40, 40), false, Color(1.0, 0.92, 0.7, a * (0.4 if read else 1.0)))
	draw_set_transform(Vector2(0, -6), sin(_time * 1.3) * 0.08 + 0.12)
	draw_texture(_paper, Vector2(-5, -5))
