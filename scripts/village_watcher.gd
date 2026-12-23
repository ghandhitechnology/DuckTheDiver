class_name VillageWatcher
extends Node2D
## The heron, from far away: a thin grey line in the reeds that doesn't move. Look at it as long as you like.
## But when you turn round and look again, it has moved after all, and it is looking at you.
##
## Its position is where it stands when the camera is as far to the right as it goes.

const FAR := 0.5  ## It moves half as fast as the houses.
const PICTURE := preload("res://art/vl_watcher.png")
const STEPS: Array[Vector2] = [Vector2.ZERO, Vector2(0, 0), Vector2(-5, 1), Vector2(-9, 1)]

@export var camera_x := 3080.0

var step := 0
var _seen_for := 0.0
var _away_for := 0.0
var _eye := 0.0
var _quiet := 0.0


func _ready() -> void:
	z_index = -15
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
	var at := Vector2(_slide, 0) + STEPS[step]
	draw_texture_rect_region(PICTURE, Rect2(at - Vector2(14, 48), Vector2(28, 50)), Rect2(28 if step > 0 else 0, 0, 28, 50))
	if _eye > 0.0:
		draw_rect(Rect2(at + Vector2(-2, -43), Vector2.ONE), Color("#ffd34d", minf(1.0, _eye * 1.6)))
		draw_rect(Rect2(at + Vector2(1, -43), Vector2.ONE), Color("#ffd34d", minf(1.0, _eye * 1.6)))
