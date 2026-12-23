class_name VillageWatcher
extends Node2D
## The heron, from far away: a thin grey line in the reeds that doesn't move. Look at it as long as you like.
## But when you turn round and look again, it has moved after all, and it is looking at you.
##
## Its position is where it stands when the camera is as far to the right as it goes.

const FAR := 0.5  ## It moves half as fast as the houses.
const GREY := Color("#43595f")
const PALE := Color("#8a9a94")
const STEPS := [Vector2.ZERO, Vector2(0, 0), Vector2(-11, 1), Vector2(-24, 2), Vector2(-38, 3)]

@export var camera_x := 3080.0

var step := 0
var _seen_for := 0.0
var _away_for := 0.0
var _eye := 0.0
var _quiet := 0.0


func _ready() -> void:
	z_index = -19
	if Game.done.has("heron"):
		queue_free()


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	var middle := 320.0 - get_viewport_transform().origin.x
	var at := global_position.x + (middle - camera_x) * FAR
	var on_screen := absf(at + STEPS[step].x - middle) < 300.0
	var looks: bool = on_screen and duck.facing > 0 and duck.global_position.x < at
	if looks:
		_seen_for += dt
		if _away_for > 1.2 and _seen_for > 0.0 and step < STEPS.size() - 1 and _was_seen:
			step += 1  # Only ever while you were not looking.
			_eye = 1.0
			Game.sfx_at("village_stare", Vector2(at, global_position.y), -14.0, 0.0)
		_away_for = 0.0
		if _seen_for > 0.8:
			_was_seen = true
	else:
		_away_for += dt
		_seen_for = 0.0
	_eye = move_toward(_eye, 0.0, dt * 0.16)
	_slide = roundf((middle - camera_x) * FAR)
	visible = on_screen
	queue_redraw()


var _was_seen := false
var _slide := 0.0


func _draw() -> void:
	draw_set_transform(Vector2(_slide, 0) + STEPS[step], 0.0, Vector2.ONE)
	var back := step > 0  # Looking at you.
	draw_rect(Rect2(-1, -13, 1, 13), GREY)
	draw_rect(Rect2(2, -13, 1, 13), GREY)
	for r: Rect2 in [Rect2(-4, -19, 9, 6), Rect2(-3, -21, 7, 3), Rect2(4, -17, 4, 3)]:
		draw_rect(r, GREY)
	draw_rect(Rect2(-3, -30, 2, 11), GREY)
	draw_rect(Rect2(-4, -36, 2, 8), GREY)
	draw_rect(Rect2(-5, -39, 4, 3), GREY)
	if back:
		draw_rect(Rect2(-12, -38, 7, 1), GREY)
	else:
		draw_rect(Rect2(-1, -38, 7, 1), GREY)
	draw_rect(Rect2(-3, -21, 7, 1), PALE)
	draw_rect(Rect2(-5, -39, 4, 1), PALE)
	if _eye > 0.0:
		draw_rect(Rect2(-5, -38, 1, 1), Color("#ffd34d", minf(1.0, _eye * 1.6)))
