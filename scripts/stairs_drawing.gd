class_name StairsDrawing
extends Note
## A child's drawing on a fridge. You see it small, and press Up to look at it properly.


func _draw() -> void:
	var a := 0.26 + 0.12 * sin(_time * 2.4)
	draw_texture_rect(_glow, Rect2(-30, -30, 60, 48), false, Color(1.0, 0.92, 0.7, a * (0.4 if read else 1.0)))
	draw_set_transform(Vector2(0, -8), 0.05 + 0.02 * sin(_time * 0.9))
	draw_texture(preload("res://art/note_ducks_small.png"), Vector2(-17, -10))
	draw_rect(Rect2(-2, -12, 4, 4), Color("#b52b34").darkened(0.35))  # The magnet.
	draw_rect(Rect2(-2, -12, 2, 1), Color("#d2bfab"))
