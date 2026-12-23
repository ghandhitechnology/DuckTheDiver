@tool
class_name Prop
extends Node2D
## Small leftovers from people. Only for looks.

@export_enum("vent", "greenhouse", "chain", "barrel", "bottle") var kind := "barrel":
	set(v):
		kind = v
		queue_redraw()

const VENT := preload("res://art/vent.png")
const GLOW := preload("res://art/glow.png")
const DARK := Color("#17313a")
const MID := Color("#2c4a50")
const LIT := Color("#6d8580")
const RUST := Color("#8a4f3a")
const RUST_LIT := Color("#c27a4c")


func _ready() -> void:
	z_index = -6 if kind in ["greenhouse", "chain"] else 1


func _draw() -> void:
	match kind:
		"vent":
			draw_texture(VENT, Vector2(-15, -5))
			draw_texture(VENT, Vector2(15, -5))
			draw_texture_rect(GLOW, Rect2(-50, -36, 130, 60), false, Color(1.0, 0.7, 0.4, 0.28))
		"chain":
			for i in 60:
				var y := -2.0 - i * 6.0
				draw_rect(Rect2(-1, y - 3, 2, 3), MID)
				draw_rect(Rect2(0, y - 6, 1, 3), DARK)
		"barrel":
			draw_rect(Rect2(-9, -25, 18, 25), DARK)
			draw_rect(Rect2(-8, -24, 16, 24), RUST)
			draw_rect(Rect2(3, -24, 4, 24), RUST_LIT)
			for y in [-24, -16, -8]:
				draw_rect(Rect2(-9, y, 18, 2), Color("#5b352e"))
			draw_rect(Rect2(-5, -20, 7, 3), Color("#e6c27a"))
		"bottle":
			draw_rect(Rect2(-6, -4, 9, 4), Color("#5f9a8a"))
			draw_rect(Rect2(3, -3, 4, 2), Color("#5f9a8a"))
			draw_rect(Rect2(-5, -4, 6, 1), Color("#c5ecd4"))
		"greenhouse":
			_draw_greenhouse()


## A broken glass frame around the nest.
func _draw_greenhouse() -> void:
	var glass := Color(0.62, 0.86, 0.8, 0.09)
	var bars := [Vector2(-84, 0), Vector2(-84, -98), Vector2(0, -154), Vector2(84, -98), Vector2(84, 0)]
	draw_colored_polygon(PackedVector2Array(bars), glass)
	for pane: Array in [[Vector2(-84, -98), Vector2(-42, -126), Vector2(-42, -60), Vector2(-84, -50)],
			[Vector2(0, -154), Vector2(42, -126), Vector2(34, -90), Vector2(0, -98)],
			[Vector2(42, -50), Vector2(84, -50), Vector2(84, -14), Vector2(56, -4)]]:
		draw_colored_polygon(PackedVector2Array(pane), Color(0.8, 0.95, 0.85, 0.1))
	for i in 4:
		draw_line(bars[i], bars[i + 1], DARK, 4.0)
		draw_line(bars[i] + Vector2(1, -1), bars[i + 1] + Vector2(1, -1), LIT, 1.0)
	for x in [-42, 0, 42]:
		var top := -154.0 + absf(x) * 0.667
		var broken := 34.0 if x == 42 else 0.0
		draw_line(Vector2(x, -broken), Vector2(x, top), DARK, 2.0)
		draw_line(Vector2(x + 1, -broken), Vector2(x + 1, top), MID, 1.0)
	draw_line(Vector2(-84, -50), Vector2(30, -50), DARK, 2.0)
	draw_line(Vector2(-84, -98), Vector2(84, -98), DARK, 2.0)
	draw_line(Vector2(-84, -99), Vector2(84, -99), MID, 1.0)
	for s: Vector2 in [Vector2(-70, -98), Vector2(18, -98), Vector2(66, -98)]:  # Vines.
		var p := s
		for i in 11:
			var q := p + Vector2(sin(i * 1.3 + s.x) * 2.0, 4.0)
			draw_line(p, q, Color("#50694a"), 1.0)
			if i % 2 == 0:
				draw_rect(Rect2(q + Vector2(1 if i % 4 else -3, -1), Vector2(3, 2)), Color("#7b8450"))
			p = q
