@tool
class_name ShopRail
extends Node2D
## A pole for banners. It hangs on wires, or lies across two shelves. Its position is its left end.

@export var width := 120.0
@export var wires := 0.0  ## How far up they go. Zero if it rests on something.


func _ready() -> void:
	z_index = -4


func _draw() -> void:
	if wires > 0.0:
		for x: float in [10.0, width - 10.0]:
			draw_line(Vector2(x, 0), Vector2(x, -wires), Color("#2f3c4a"), 1.0)
			draw_line(Vector2(x, 0), Vector2(width * 0.5 + (x - width * 0.5) * 0.6, -26), Color("#495968"), 1.0)
	draw_rect(Rect2(0, -3, width, 4), Color("#1d2733"))
	draw_rect(Rect2(0, -3, width, 1), Color("#91a1aa"))
	for x: float in [0.0, width - 3.0]:
		draw_rect(Rect2(x, -5, 3, 8), Color("#687a88"))
