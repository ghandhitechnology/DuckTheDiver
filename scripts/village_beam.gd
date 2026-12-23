class_name VillageBeam
extends Node2D
## The well sweep: a long arm on a forked post, with stones on its short end and a bucket on its long one.
## Walk up it, and once you are past the middle it sinks under you and sets you down. Jump off its tip and
## it whips back up.
##
## Its position is the pivot.

const ARM := preload("res://art/vl_crane_arm.png")
const POST := preload("res://art/vl_crane_post.png")
const BUCKET := preload("res://art/vl_bucket.png")
const SHORT := 64.0
const LONG := 130.0
const REST := -0.48  ## Turned like a clock's hand: below zero the long end is up.
const LOW := 0.42
const HIGH := -0.56
const STIFF := 5.0
const DAMP := 2.7
const WEIGHT := 0.04

var angle := REST
var turn := 0.0
var _body: StaticBody2D
var _on := false
var _x := 0.0
var _swing := 0.0
var _swing_vel := 0.0
var _quiet := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = -2
	_body = YardThing.ledge(Rect2(-SHORT, -4, SHORT + LONG, 6))
	add_child(_body)
	_body.rotation = angle


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := at.x - global_position.x
	if d > -SHORT - 10.0 and d < LONG + 10.0 and absf(at.y - global_position.y - top(d)) < radius:
		turn += clampf(d / LONG, -1.0, 1.0) * power * (0.35 + dir.y) * 0.7


## Height of its upper side at x, both seen from the pivot.
func top(x: float) -> float:
	return x * tan(angle) - 4.0 / cos(angle)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 520.0:
		return
	_quiet -= dt
	var x := duck.global_position.x - global_position.x
	var gap := duck.global_position.y - global_position.y - top(x)
	var on := duck.is_on_floor() and absf(gap) < 8.0 and x > -SHORT * cos(angle) - 4.0 and x < LONG * cos(angle) + 4.0
	if on and not _on:
		turn += x / LONG * clampf(duck._fall_speed, 0.0, 400.0) * 0.0024
		_creak(-9.0)
	elif _on and not on and x > 60.0:
		_creak(-8.0)
	_on = on
	turn += ((REST - angle) * STIFF + (x * WEIGHT if on else 0.0) - turn * DAMP) * dt
	var was := angle
	angle += turn * dt
	if angle > LOW or angle < HIGH:
		angle = clampf(angle, HIGH, LOW)
		if absf(turn) > 0.7:
			Game.sfx_at("village_knock", global_position, -12.0, 0.1, 0.7)
		turn *= -0.25
	if absf(turn) > 0.25:
		_creak(-14.0)
	_body.rotation = angle
	if on and angle != was:
		YardThing.carry(duck, Vector2(0, global_position.y + top(x) - absf(tan(angle)) * 5.0 - duck.global_position.y))
	var tip := Vector2(LONG - 6.0, 0).rotated(angle)
	_swing_vel += (-_swing * 9.0 - _swing_vel * 0.9 + Game.wind_at(global_position + tip).x * 0.03 - turn * sin(angle) * 6.0) * dt
	_swing = clampf(_swing + _swing_vel * dt, -0.9, 0.9)
	queue_redraw()


func _creak(loud: float) -> void:
	if _quiet <= 0.0:
		_quiet = 0.8
		Game.sfx_at("village_sweep", global_position, loud, 0.12)


func _draw() -> void:
	draw_texture(POST, Vector2(-15, -22))
	var tip := Vector2(LONG - 6.0, 0).rotated(angle)
	var end := tip + Vector2(sin(_swing), cos(_swing)) * 58.0
	draw_line(tip, end, Color("#8b7039"), 1.0)
	draw_set_transform(end, -_swing)
	draw_texture(BUCKET, Vector2(-10, 0))
	draw_set_transform(Vector2.ZERO, angle)
	draw_texture(ARM, Vector2(-SHORT - 4.0, -9))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-2, -2, 4, 4), Color("#8d978a"))
