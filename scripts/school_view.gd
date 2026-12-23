class_name SchoolView
extends Node2D
## The last window of the school. From here you can see all the way down the road, to the stop.
## Something is sitting there. It doesn't move.
##
## Its position is the top left corner of the glass.

const VIEW := preload("res://art/sc_view.png")
const DOG := Vector2(226, 120)  ## Where he is in the picture.

@export var size := Vector2(284, 122)

var _time := 0.0
var _off := Vector2.ZERO
var gaze := 0.0  ## Goes to 1 while the duck stands here and looks.


func _ready() -> void:
	z_index = -6
	add_child(YardThing.ledge(Rect2(-8, size.y, size.x + 16, 5)))


func middle() -> Vector2:
	return global_position + size * 0.5


func _process(dt: float) -> void:
	_time += dt
	var duck := Game.player
	if duck == null:
		return
	var d := duck.center() - middle()
	var here := absf(d.x) < size.x * 0.5 + 26.0 and absf(d.y) < size.y
	gaze = move_toward(gaze, 1.0 if here else 0.0, dt * 0.55)
	# Far things move less than the window does.
	var goal := Vector2(clampf(d.x * 0.09, -26.0, 26.0), clampf(d.y * 0.06, -7.0, 7.0))
	_off = _off.lerp(goal, 1.0 - pow(0.02, dt))
	if absf(d.x) < 700.0:
		queue_redraw()


func _draw() -> void:
	var from := (DOG - Vector2(size.x * 0.52, 74.0) + _off).round()
	draw_texture_rect_region(VIEW, Rect2(Vector2.ZERO, size), Rect2(from, size))
	for i in 7:  # Mist that comes up the road, very slowly.
		var x := fposmod(i * 61.0 + _time * (2.0 + i % 3), size.x + 120.0) - 60.0
		var y := 82.0 + (i * 23) % 24 - _off.y
		var wide := 34.0 + (i * 17) % 30
		var a := maxf(x - wide, 0.0)
		var b := minf(x + wide, size.x)
		if b > a:
			draw_rect(Rect2(a, y, b - a, 1 + i % 2), Color(0.95, 0.8, 0.7, 0.1))
	for x: float in [0.0, 70.0, 212.0, size.x - 4.0]:  # The middle pane is gone. The others never were washed.
		draw_rect(Rect2(x, 0, 4, size.y), Color("#666b78"))
		draw_rect(Rect2(x, 0, 1, size.y), Color("#abacae"))
	for q: Rect2 in [Rect2(4, 0, 66, size.y), Rect2(216, 0, 64, size.y)]:
		draw_rect(q, Color(0.36, 0.44, 0.52, 0.2))
		draw_rect(Rect2(q.position + Vector2(0, 40), Vector2(q.size.x, 3)), Color("#666b78"))
		draw_colored_polygon(PackedVector2Array([q.position + Vector2(6, 38), q.position + Vector2(24, 0), q.position + Vector2(34, 0), q.position + Vector2(16, 38)]), Color(0.75, 0.85, 0.88, 0.16))
	for p: PackedVector2Array in [PackedVector2Array([Vector2(74, 0), Vector2(92, 0), Vector2(78, 13), Vector2(74, 34)]), PackedVector2Array([Vector2(212, size.y), Vector2(212, size.y - 22), Vector2(200, size.y - 6), Vector2(186, size.y)])]:
		draw_colored_polygon(p, Color(0.66, 0.78, 0.82, 0.34))
	draw_rect(Rect2(-6, -6, size.x + 12, 6), Color("#666b78"))
	draw_rect(Rect2(-6, -6, size.x + 12, 1), Color("#c4c3bf"))
	draw_rect(Rect2(-6, 0, 6, size.y), Color("#565c6b"))
	draw_rect(Rect2(size.x, 0, 6, size.y), Color("#565c6b"))
	draw_rect(Rect2(-10, size.y, size.x + 20, 7), Color("#8b8e96"))
	draw_rect(Rect2(-10, size.y, size.x + 20, 1), Color("#e8d3b8"))
	draw_rect(Rect2(-10, size.y + 6, size.x + 20, 1), Color("#2c3242"))
	draw_colored_polygon(PackedVector2Array([Vector2(60, size.y + 7), Vector2(230, size.y + 7), Vector2(268, size.y + 47), Vector2(20, size.y + 47)]), Color(1.0, 0.78, 0.55, 0.09))
