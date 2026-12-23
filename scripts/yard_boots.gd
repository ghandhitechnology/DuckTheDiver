class_name YardBoots
extends Node2D
## A row of small rain boots, still in pairs. They rock when the air moves, and then they stand still
## again. Nothing you do can make them fall.
##
## Its position is the left end of what they stand on.

const BOOTS := preload("res://art/y_boots.png")

@export var pairs: PackedInt32Array = [0, 1, 2, 3, 4]
@export var gap := 18.0

var _lean: PackedFloat32Array = []
var _vel: PackedFloat32Array = []


func _ready() -> void:
	add_to_group("airy")
	z_index = 2
	_lean.resize(pairs.size() * 2)
	_vel.resize(pairs.size() * 2)


func _spot(i: int) -> Vector2:
	return Vector2((i >> 1) * gap + (i & 1) * 8.0, 0)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in _lean.size():
		var d := global_position + _spot(i) + Vector2(4, -7) - at
		if d.length() < radius * 1.2:
			_vel[i] += (signf(d.x) * 0.6 + dir.x) * power * randf_range(2.6, 4.2) * (1.0 - d.length() / (radius * 1.2))


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 420.0:
		return
	var moving := false
	for i in _lean.size():
		var d := duck.global_position - global_position - _spot(i)
		if absf(d.x - 4.0) < 9.0 and absf(d.y) < 12.0 and absf(duck.velocity.x) > 20.0:
			_vel[i] += duck.velocity.x * dt * 0.1
		if _lean[i] == 0.0 and absf(_vel[i]) < 0.01:
			continue
		moving = true
		var was := _lean[i]
		_vel[i] += (-signf(_lean[i]) * 7.0 * minf(1.0, absf(_lean[i]) * 8.0) - _vel[i] * 1.2) * dt  # It stands on its edge and tips back.
		_lean[i] = clampf(_lean[i] + _vel[i] * dt, -0.42, 0.42)
		if was * _lean[i] < 0.0:
			if absf(_vel[i]) > 0.5:
				Game.sfx_at("step", global_position + _spot(i), -12.0 + minf(8.0, absf(_vel[i]) * 3.0), 0.1, 0.8)
			_vel[i] *= 0.45
			if absf(_vel[i]) < 0.35:
				_vel[i] = 0.0
				_lean[i] = 0.0
	if moving:
		queue_redraw()


func _draw() -> void:
	for i in _lean.size():
		var foot := _spot(i) + Vector2(8.0 if _lean[i] > 0.0 else 0.0, 0)
		draw_set_transform(foot, _lean[i])
		var x := pairs[i >> 1] * 19 + (i & 1) * 8 + 1
		draw_texture_rect_region(BOOTS, Rect2(_spot(i) - foot + Vector2(0, -17), Vector2(8, 17)), Rect2(x, 0, 8, 17))
