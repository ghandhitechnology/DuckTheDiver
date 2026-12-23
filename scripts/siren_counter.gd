extends Node2D
## Stand-in for the counter that the "siren" builder makes: a small yellow box in the grass.


func _ready() -> void:
	z_index = 3
	if Game.done.has("counter"):
		queue_free()
		return
	add_to_group("usable")


func use_text() -> String:
	return "{up}  TAKE IT"


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < 20.0 and absf(p.y - global_position.y) < 26.0


func use() -> void:
	Game.done["counter"] = true
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(-5, -8, 10, 8), Color("#e3b13c"))
	draw_rect(Rect2(-3, -6, 4, 3), Color("#22383f"))
