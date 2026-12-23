class_name TowerHoist
extends Node2D
## A hoist that needs nobody. On one end of the rope hangs a tub, on the other a barrel under a rain pipe. A
## full barrel is heavier than a tub with a duck in it, so once you step in and the catch lets go, the barrel
## sinks and you rise. At the bottom it hits its valve and runs empty, and the tub comes down again.
##
## Its position is the wheel over the tub.

enum M { READY, RISE, TOP, SINK, FILL }

const TUB := preload("res://art/tw_bucket.png")
const BARREL := preload("res://art/tw_barrel.png")
const WHEEL := preload("res://art/tw_wheel.png")
const SPEED := 74.0
const HOLDS := 0.3  ## Seconds of standing in it before the catch lets go.
const WAITS := 5.0  ## If you stay in it at the top, it takes you down again after this long.

@export var low := 320.0  ## How far below the wheel the floor of the tub is, at the bottom and at the top.
@export var high := 108.0
@export var apart := -46.0  ## Where the barrel hangs, seen from the tub.

var mood := M.READY
var part := 0.0  ## 0 is at the bottom, 1 at the top.
var water := 1.0
var _t := 0.0
var _speed := 0.0
var _on_for := 0.0
var _off_for := 0.0
var _turn := 0.0
var _swing := 0.0
var _swing_vel := 0.0
var _sag := 0.0
var _sag_vel := 0.0
var _was_on := false
var _body: StaticBody2D
var _near := Node2D.new()
var _voice: AudioStreamPlayer2D


func _ready() -> void:
	add_to_group("airy")
	z_index = -4
	_body = YardThing.ledge(Rect2(-23, 0, 46, 5))
	_body.position.y = low
	add_child(_body)
	_near.z_as_relative = false
	_near.z_index = 9
	_near.draw.connect(_draw_near)
	add_child(_near)
	if not Game.muted:
		_voice = AudioStreamPlayer2D.new()
		_voice.stream = Game.loop("tower_hoist")
		_voice.volume_db = -70.0
		_voice.max_distance = 600.0
		add_child(_voice)
		_voice.play()


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if (global_position + Vector2(0, floor_y()) - at).length() < radius + 30.0:
		_swing_vel += dir.x * power * 0.5


## The floor of the tub, below the wheel.
func floor_y() -> float:
	return lerpf(low, high, part) + _sag


func carries(duck: Duckling) -> bool:
	var d := duck.global_position - global_position - Vector2(_swing * floor_y() * 0.12, floor_y())
	return duck.is_on_floor() and absf(d.x) < 27.0 and absf(d.y) < 8.0


func _go(next: M) -> void:
	mood = next
	_t = 0.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	_t += dt
	var on := carries(duck)
	_on_for = _on_for + dt if on else 0.0
	_off_for = 0.0 if on else _off_for + dt
	if on and not _was_on:
		_sag_vel += 60.0 + clampf(duck._fall_speed, 0.0, 400.0) * 0.2
		_swing_vel += (duck.global_position.x - global_position.x) * 0.02
		Game.sfx_at("creak", global_position + Vector2(0, floor_y()), -11.0, 0.1, 0.9)
	_was_on = on
	var was := floor_y()
	var was_x := _swing * was * 0.12
	var goal := 0.0
	match mood:
		M.READY:
			if _on_for > HOLDS:
				_go(M.RISE)
				Game.sfx_at("tower_latch", global_position + Vector2(0, low), -4.0)
		M.RISE:
			goal = SPEED * clampf((1.0 - part) * (low - high) / 26.0 + 0.12, 0.0, 1.0)
			if part >= 1.0:
				_go(M.TOP)
				Game.sfx_at("tower_latch", global_position + Vector2(0, high), -7.0, 0.05, 0.8)
				Game.sfx_at("tower_pour", global_position + Vector2(apart, low), -6.0)
		M.TOP:
			water = move_toward(water, 0.0, dt * 0.62)
			if water > 0.02 and randf() < dt * 40.0:
				Game.fx.drops(global_position + Vector2(apart + randf_range(-3, 3), _barrel_y() + 60.0), 1, 0.3)
			if _t > 1.8 and (_off_for > 1.2 or _t > WAITS):
				_go(M.SINK)
		M.SINK:
			goal = -SPEED * 1.15 * clampf(part * (low - high) / 26.0 + 0.12, 0.0, 1.0)
			if part <= 0.0:
				_go(M.FILL)
				Game.sfx_at("tower_latch", global_position + Vector2(0, low), -9.0, 0.05, 0.9)
		M.FILL:
			water = move_toward(water, 1.0, dt * 0.55)
			if water >= 1.0 and _t > 1.0:
				_go(M.READY)
				_on_for = 0.0
	_speed = move_toward(_speed, goal, 130.0 * dt)
	part = clampf(part + _speed * dt / (low - high), 0.0, 1.0)
	_turn += _speed * dt / 11.0
	_sag_vel += (((5.0 if on else 0.0) - _sag) * 90.0 - _sag_vel * 7.0) * dt
	_sag = clampf(_sag + _sag_vel * dt, -4.0, 13.0)
	_swing_vel += (-_swing * 5.0 - _swing_vel * 1.1 + Game.wind_at(global_position + Vector2(0, floor_y() - 40.0)).x * 0.0022) * dt
	_swing = clampf(_swing + _swing_vel * dt, -0.22, 0.22)
	_body.position = Vector2(_swing * floor_y() * 0.12, floor_y())
	if on:
		YardThing.carry(duck, Vector2(_body.position.x - was_x, global_position.y + floor_y() - duck.global_position.y))
	if _voice:
		_voice.position.y = floor_y()
		_voice.volume_db = lerpf(-40.0, -9.0, clampf(absf(_speed) / SPEED, 0.0, 1.0)) if absf(_speed) > 2.0 else -70.0
	queue_redraw()
	_near.queue_redraw()


func _barrel_y() -> float:
	return lerpf(high, low, part) - 60.0


func _draw() -> void:
	var iron := Color("#273a42")
	var lit := Color("#8d978a")
	for x: float in [0.0, apart]:  # The arm it hangs from.
		draw_line(Vector2(x, 0), Vector2(x, -15), iron, 3.0)
	draw_line(Vector2(apart - 10.0, -15), Vector2(66, -15), iron, 6.0)
	draw_line(Vector2(apart - 10.0, -18), Vector2(66, -18), lit, 1.0)
	draw_line(Vector2(apart + 8.0, -12), Vector2(58, 26), iron, 3.0)
	draw_line(Vector2(66, -44), Vector2(apart + 4.0, -17), iron, 2.0)
	draw_line(Vector2(apart, -11), Vector2(0, -11), Color("#8b7039"), 1.0)
	for x: float in [0.0, apart]:
		draw_set_transform(Vector2(x, 0), _turn)
		draw_texture(WHEEL, Vector2(-15, -15))
	draw_set_transform(Vector2.ZERO)
	var tub := _body.position
	draw_line(Vector2(0, 11), tub - Vector2(0, 56), Color("#8b7039"), 1.0)
	draw_line(Vector2(apart, 11), Vector2(apart, _barrel_y()), Color("#8b7039"), 1.0)
	# The rain pipe, and what comes out of it.
	draw_line(Vector2(apart - 34.0, high - 74.0), Vector2(apart - 6.0, high - 66.0), Color("#3f5458"), 4.0)
	draw_line(Vector2(apart - 34.0, high - 76.0), Vector2(apart - 6.0, high - 68.0), lit, 1.0)
	draw_line(Vector2(apart - 34.0, high - 75.0), Vector2(apart - 34.0, high - 170.0), Color("#3f5458"), 4.0)
	draw_line(Vector2(apart - 34.0, high - 170.0), Vector2(66, high - 176.0), Color("#3f5458"), 3.0)
	if mood == M.FILL and water < 1.0:
		draw_line(Vector2(apart - 4.0, high - 64.0), Vector2(apart - 1.0, _barrel_y() + 24.0), Color("#c4dfd6", 0.75), 2.0)
	elif fmod(Game.time, 1.7) < 0.5:
		var f := fmod(Game.time, 1.7) / 0.5
		draw_rect(Rect2(apart - 5.0, high - 64.0 + f * f * 22.0, 1, 3), Color("#c4dfd6", 0.8))
	draw_texture(BARREL, Vector2(apart - 20.0, _barrel_y()))
	if water < 0.98 and mood == M.TOP and water > 0.02:
		draw_line(Vector2(apart, _barrel_y() + 59.0), Vector2(apart, _barrel_y() + 82.0), Color("#c4dfd6", 0.8), 3.0)
	draw_texture(TUB, tub + Vector2(-32, -56))


func _draw_near() -> void:  # Its side hides your feet.
	_near.draw_texture_rect_region(TUB, Rect2(_body.position + Vector2(-32, 0), Vector2(64, 30)), Rect2(0, 56, 64, 30))
