class_name ReedsScarecrow
extends Node2D
## A scarecrow made by the plant's workers out of their own things, to keep birds away from the ponds.
## There are none left to keep away. It swings on its post when it is hit, and it never hits back.
##
## Its position is where the post comes out of the ground.

const BODY := preload("res://art/reeds_scarecrow.png")
const HEAD := preload("res://art/reeds_scare_head.png")
const HAT := preload("res://art/reeds_scare_hat.png")
const TALL := 52.0  ## Height of its shoulders.

var angle := 0.05
var turn := 0.0
var _head := 0.0
var _head_vel := 0.0
var _hits := 0
var _hat_on := true
var _hat := Vector2.ZERO
var _hat_vel := Vector2.ZERO
var _hat_turn := 0.0
var _hat_down := false
var _creak := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("hittable")
	z_index = 2


func _middle() -> Vector2:
	return global_position + Vector2(sin(angle), -cos(angle)) * (TALL - 14.0)


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if Game.seg_dist(_middle(), a, b) > r + 15.0:
		return Vector2.INF
	return Geometry2D.get_closest_point_to_segment(_middle(), a, b).lerp(_middle(), 0.4)


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return _middle() + Vector2(0, 14)


func take_hit(hit: Dictionary) -> void:
	_hits += 1
	turn += hit.dir.x * (2.2 + 2.2 * hit.power)
	_head_vel -= hit.dir.x * 9.0 * hit.power
	Game.sfx_at("hit", hit.at, -8.0, 0.1, 0.8)
	Game.fx.leaves(hit.at, hit.dir * 50.0 + Vector2(0, -40), 5, Color("#c19750"))
	Game.fx.cut_mark(hit.at, hit.dir, 11.0)
	if _hat_on and _hits >= 4:
		_lose_hat(hit.dir)


## There was something in it.
func _lose_hat(dir: Vector2) -> void:
	_hat_on = false
	_hat = _head_at() + Vector2(0, -12)
	_hat_vel = Vector2(dir.x * 70.0, -190.0)
	Game.sfx_at("clank", _hat + global_position, -10.0, 0.05, 0.7)
	for i in 2:
		var m := Morsel.new()
		m.velocity = Vector2(randf_range(-60, 60), randf_range(-170, -120))
		m.floor_y = global_position.y
		m.position = position + _hat
		get_parent().add_child.call_deferred(m)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := _middle() - at
	if d.length() < radius * 1.2 + 14.0:
		turn += (signf(d.x) * 0.7 + dir.x) * power * 2.4
		_head_vel += randf_range(-3, 3) * power


func _head_at() -> Vector2:
	return Vector2(sin(angle), -cos(angle)) * (TALL + 9.0) + Vector2(sin(angle + _head), -cos(angle + _head)) * 4.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 480.0:
		return
	_time += dt
	_creak -= dt
	var was := turn
	turn += (-angle * 62.0 - turn * 1.5 + sin(_time * 0.9) * 0.6 + Game.wind_at(_middle()).x * 0.02) * dt
	angle = clampf(angle + turn * dt, -0.75, 0.75)
	if was * turn < 0.0 and absf(angle) > 0.12 and _creak < 0.0:
		_creak = 0.25
		Game.sfx_at("reeds_creak", global_position, -19.0 + 13.0 * minf(1.0, absf(angle) * 1.8), 0.06, 0.8 + 0.4 * absf(angle))
	_head_vel += (-_head * 130.0 - _head_vel * 4.5 - turn * 2.0) * dt
	_head = clampf(_head + _head_vel * dt, -1.0, 1.0)
	if not _hat_on and not _hat_down:
		_hat_vel.y += 620.0 * dt
		_hat += _hat_vel * dt
		_hat_turn += 11.0 * dt
		if _hat.y > -4.0 and _hat_vel.y > 0.0:
			_hat.y = -4.0
			_hat_vel = Vector2(_hat_vel.x * 0.5, -_hat_vel.y * 0.35)
			Game.sfx_at("tink", global_position + _hat, -14.0, 0.1, 0.6)
			if absf(_hat_vel.y) < 30.0:
				_hat_down = true
				_hat_turn = 0.0
	queue_redraw()


func _draw() -> void:
	var up := Vector2(sin(angle), -cos(angle))
	draw_line(Vector2(0, 2), up * (TALL + 4.0), Color("#2a2627"), 4.0)
	draw_line(Vector2(0.5, 2), up * (TALL + 4.0) + Vector2(0.5, 0), Color("#887251"), 2.0)
	draw_set_transform(up * TALL, angle * 1.25)
	draw_texture(BODY, Vector2(-37, -16))
	var head := _head_at()
	draw_set_transform(head, angle + _head)
	draw_texture(HEAD, Vector2(-13, -16))
	if _hat_on:
		draw_texture(HAT, Vector2(-14, -23))
	else:
		draw_set_transform(_hat, _hat_turn)
		draw_texture(HAT, Vector2(-14, -8))
	draw_set_transform(Vector2.ZERO)
