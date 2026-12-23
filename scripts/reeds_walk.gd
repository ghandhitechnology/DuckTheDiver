class_name ReedsWalk
extends Node2D
## A boardwalk. Every plank rests on its own two nails, so it dips and knocks under your feet, and some are
## gone. Jump on one, and the whole row feels it.
##
## Its position is the left end of its top.

const PLANK := 15.0
const PICTURE := preload("res://art/reeds_plank.png")
const PILE := preload("res://art/reeds_pile.png")

## One letter for every plank: = is a plank, a space is a missing one, and - is one that hangs by one nail.
@export var planks := "========"
@export var piles := PackedInt32Array([0, 4, 8])  ## Under which planks the posts stand.
@export var deep := 110.0  ## How long the posts are.

var _y := PackedFloat32Array()
var _v := PackedFloat32Array()
var _body: Array[StaticBody2D] = []
var _was := -1
var _air := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 4
	for i in planks.length():
		_y.append(0.0)
		_v.append(0.0)
		var b: StaticBody2D = null
		if planks[i] != " ":
			b = WarmThing.ledge(Rect2(i * PLANK, 0, PLANK, 4))
			add_child(b)
		_body.append(b)


func on_burst(at: Vector2, radius: float, power: float, _dir: Vector2) -> void:
	if absf(at.y - global_position.y) > radius:
		return
	for i in _v.size():
		var d := absf(global_position.x + (i + 0.5) * PLANK - at.x)
		if d < radius:
			_v[i] += power * 34.0 * (1.0 - d / radius) * (1.0 if at.y < global_position.y else -1.0)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x - planks.length() * PLANK * 0.5) > planks.length() * PLANK * 0.5 + 420.0:
		return
	var on := -1
	var x := duck.global_position.x - global_position.x
	var i := int(floorf(x / PLANK))
	if duck.is_on_floor() and i >= 0 and i < _y.size() and planks[i] != " " and absf(duck.global_position.y - global_position.y - _y[i]) < 5.0:
		on = i
	_air = 0.0 if on >= 0 else _air + dt
	if on >= 0 and on != _was:
		var hard := clampf(duck._fall_speed, 0.0, 400.0) if _was < 0 else 0.0
		_v[on] += 26.0 + hard * 0.22
		for side: int in [-1, 1]:
			if on + side >= 0 and on + side < _v.size():
				_v[on + side] += hard * 0.1
		if hard > 60.0 or absf(duck.velocity.x) > 20.0:
			Game.sfx_at("reeds_plank", duck.global_position, -20.0 + hard * 0.03, 0.12, 1.25 - 0.05 * (on % 5) - (0.2 if planks[on] == "-" else 0.0))
	if on >= 0 or _air > 0.12:
		_was = on
	for k in _y.size():
		var soft := 1.0 if planks[k] != "-" else 0.45
		var goal := (2.0 / soft if k == on else 0.0) + (0.8 if absi(k - on) == 1 and on >= 0 else 0.0)
		_v[k] += ((goal - _y[k]) * 260.0 * soft - _v[k] * 9.0) * dt
		_y[k] = clampf(_y[k] + _v[k] * dt, -3.0, 6.0)
		if _body[k]:
			_body[k].position.y = _y[k]


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	for i in piles:
		for p: float in [3.0, 11.0]:
			var far := p > 5.0
			draw_texture_rect_region(PILE, Rect2(i * PLANK + p - 5.0, 3 if far else 1, 10, deep), Rect2(0, 0, 10, deep), Color(0.6, 0.66, 0.68) if far else Color.WHITE)
	for i in planks.length():
		if planks[i] == " ":
			continue
		var tilt := (_y[mini(i + 1, _y.size() - 1)] - _y[maxi(i - 1, 0)]) * 0.012 + (0.16 if planks[i] == "-" else 0.0)
		draw_set_transform(Vector2((i + 0.5) * PLANK, _y[i]), tilt)
		draw_texture_rect_region(PICTURE, Rect2(-8, -1, 16, 9), Rect2((i * 7 + int(global_position.x)) % 4 * 16, 0, 16, 9))
	draw_set_transform(Vector2.ZERO)
