@tool
class_name SchoolStairs
extends Node2D
## A flight of stairs, seen from the side. You can come up through it from below.
##
## Its position is one end, `to` is the other end.

@export var to := Vector2(120, -90)
@export var rail := true  ## A banister.
@export var stone := Color("#747f90")

const DARK := Color("#2a3446")


func _ready() -> void:
	z_index = -3
	if Engine.is_editor_hint():
		return
	var body := StaticBody2D.new()
	body.add_to_group("one_way")
	add_child(body)
	var top := to if to.y < 0.0 else Vector2.ZERO
	var low := Vector2.ZERO if to.y < 0.0 else to
	body.add_child(YardSlide.slope(low, top))


func _draw() -> void:
	var top := to if to.y < 0.0 else Vector2.ZERO
	var low := Vector2.ZERO if to.y < 0.0 else to
	var n := maxi(3, roundi((low.y - top.y) / 9.0))
	var each := (low - top) / n
	var way := signf(each.x)
	draw_set_transform(Vector2(way * YardSlide.HALF, 0))  # Feet are flat. Like this the middle of the duck is on the steps.
	for i in n:
		var a := top + each * i
		var tall := each.y + 9.0
		draw_rect(Rect2(minf(a.x, a.x + each.x), a.y, absf(each.x) + 0.5, tall), stone.darkened(0.42))
		draw_rect(Rect2(minf(a.x, a.x + each.x), a.y, absf(each.x) + 0.5, 3), stone)
		draw_rect(Rect2(minf(a.x, a.x + each.x), a.y, absf(each.x) + 0.5, 1), Color("#bdbfc0"))
		draw_rect(Rect2(minf(a.x, a.x + each.x), a.y + tall - 1, absf(each.x) + 0.5, 1), DARK)
		if i % 3 == 1:
			draw_rect(Rect2(a.x + each.x * 0.3, a.y, 4, 1), Color("#688453"))
	if rail:
		for i in range(0, n + 1, 2):
			var a := top + each * i
			draw_line(a, a + Vector2(0, -34), Color("#1d2733"), 2.0)
		draw_line(top + Vector2(-way * 4.0, -35), low + Vector2(0, -35), Color("#332423"), 4.0)
		draw_line(top + Vector2(-way * 4.0, -36), low + Vector2(0, -36), Color("#936f54"), 1.0)
