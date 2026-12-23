class_name LitWindow
extends Node2D
## The only light left in the city. Someone is sitting in there, in an armchair, with his back to
## you. He has been sitting there for a very long time.
##
## Its position is the top left corner of the glass.

const SIZE := Vector2(62, 88)

var _time := 0.0
var _glow: Texture2D = preload("res://art/glow.png")


func _ready() -> void:
	z_index = -7


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _draw() -> void:
	var flick := 0.94 + 0.06 * sin(_time * 9.0) * sin(_time * 2.3)
	draw_texture_rect(_glow, Rect2(-104, -90, 270, 270), false, Color(1.0, 0.72, 0.38, 0.62 * flick))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#8a5a30"))
	for i in 6:  # Lamplight on old wallpaper, brightest by the radio.
		var r := 60.0 - i * 9.0
		var from := Vector2(16, 40) - Vector2(r, r)
		var part := Rect2(from, Vector2(r, r) * 2.0).intersection(Rect2(Vector2.ZERO, SIZE))
		draw_rect(part, Color(1.0, 0.75, 0.42, 0.13 * flick))
	for i in 5:
		draw_rect(Rect2(6 + i * 12, 0, 4, 60), Color(0.45, 0.24, 0.12, 0.16))
	# A small table, and the radio on it. Its dial glows.
	draw_rect(Rect2(2, 60, 24, 3), Color("#3a2118"))
	draw_rect(Rect2(5, 63, 2, 25), Color("#3a2118"))
	draw_rect(Rect2(4, 44, 20, 16), Color("#4c2c1c"))
	draw_rect(Rect2(4, 44, 20, 1), Color("#a5703c"))
	draw_rect(Rect2(6, 47, 9, 10), Color("#2b1812"))
	for i in 4:
		draw_rect(Rect2(7, 48 + i * 2, 7, 1), Color("#5f3a22"))
	draw_rect(Rect2(17, 48, 5, 4), Color(1.0, 0.86, 0.5).lerp(Color.WHITE, 0.3 * flick))
	draw_line(Vector2(21, 44), Vector2(29, 26), Color("#2b1812"), 1.0)
	# The armchair from behind, a sleeve, and a dog's lead that has slipped down to the floor.
	var dark := Color("#24141a")
	var chair := Color("#4a2a22")
	draw_colored_polygon(PackedVector2Array([Vector2(35, 52), Vector2(37, 42), Vector2(41, 39), Vector2(49, 39), Vector2(53, 42), Vector2(55, 52)]), dark)
	draw_circle(Vector2(45, 34), 5.0, dark)  # His head has sunk a little to one side.
	draw_colored_polygon(PackedVector2Array([Vector2(38, 32), Vector2(41, 28), Vector2(49, 28), Vector2(52, 32), Vector2(52, 33), Vector2(37, 34)]), Color("#33201f"))
	draw_line(Vector2(38, 32), Vector2(41, 28), Color("#d9984f"), 1.0)
	draw_line(Vector2(41, 28), Vector2(46, 28), Color("#d9984f"), 1.0)
	draw_line(Vector2(36, 47), Vector2(37, 42), Color("#b9763c"), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(30, 88), Vector2(29, 54), Vector2(33, 47), Vector2(57, 47), Vector2(61, 54), Vector2(61, 88)]), chair)
	draw_line(Vector2(33, 47), Vector2(57, 47), Color("#c98a4a"), 1.0)
	draw_line(Vector2(29, 54), Vector2(33, 47), Color("#e0a35a"), 1.0)
	for q in [Vector2(39, 58), Vector2(51, 58), Vector2(45, 68)]:
		draw_rect(Rect2(q, Vector2(1, 1)), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(31, 58), Vector2(23, 61), Vector2(24, 70), Vector2(29, 70)]), dark)
	draw_rect(Rect2(24, 70, 3, 4), Color("#cdbb98"))
	var p := Vector2(25, 74)
	for i in 6:
		var q := Vector2(25 + sin(i * 0.9) * 3.0, 74 + i * 2.4)
		draw_line(p, q, Color("#7a4a2c"), 1.0)
		p = q
	# The curtain that was never drawn, the frame, and the crossbars.
	for i in 3:
		draw_rect(Rect2(50 + i * 4 + sin(_time * 0.6 + i) * 0.7, 0, 4, 62 - i * 4), [Color("#7c4c2a"), Color("#93602f"), Color("#6a3f26")][i])
	for r: Rect2 in [Rect2(-5, -5, 72, 5), Rect2(-5, 0, 5, 92), Rect2(62, 0, 5, 92), Rect2(29, 0, 3, 88), Rect2(0, 29, 62, 3)]:
		draw_rect(r, Color("#5a4c4c"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color("#e8b47a"))
	draw_rect(Rect2(-9, 91, 80, 6), Color("#8b8e96"))
	draw_rect(Rect2(-9, 91, 80, 1), Color("#ffe0ac"))
