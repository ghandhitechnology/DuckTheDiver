class_name WarmLoose
extends Node2D
## Small things that nobody nailed down: flower pots, a pane of glass, the watering can, and one brown feather.
##
## Pots and glass wobble when something lands near them, and break when they are hit or blown away. The can
## tips over and pours. What it pours on has waited for that for a long time.
##
## Its position is the middle of its foot.

const POTS := preload("res://art/warm_pots.png")
const CAN := preload("res://art/warm_can.png")
const FEATHER := preload("res://art/warm_feather.png")
const CUT := [Rect2(0, 0, 18, 18), Rect2(20, 0, 15, 18), Rect2(35, 0, 19, 18)]

@export_enum("pot", "can", "feather", "pane") var kind := "pot"
@export var pick := 0
@export var ground := 300.0  ## Where it lands when it falls off.
@export var flower := NodePath()  ## What the can waters.

var gone := false
var _tilt := 0.0
var _vel := 0.0
var _speed := Vector2.ZERO
var _falling := false
var _pour := 0.0
var _home := Vector2.ZERO
var _quiet := 0.0
var _time := randf() * 9.0


func _ready() -> void:
	add_to_group("airy")
	if kind != "feather":
		add_to_group("hittable")
	z_index = 1 if kind == "feather" else 3
	_home = global_position


# --------------------------------------------------------------------------- being hit

func _middle() -> Vector2:
	return global_position + Vector2(0, -8)


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if gone or _pour > 0.0 or Game.seg_dist(_middle(), a, b) > r + 7.0:
		return Vector2.INF
	return Geometry2D.get_closest_point_to_segment(_middle(), a, b)


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF  # Attacks reach it, but they don't aim at it.


func take_hit(hit: Dictionary) -> void:
	if kind == "can":
		_tip()
	else:
		_knock(Vector2(hit.dir.x * 110.0 * hit.power, -90.0))


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if gone:
		return
	var to := _middle() - at
	if to.length() > radius * 1.2:
		return
	var push := power * (1.0 - to.length() / (radius * 1.2))
	if kind == "feather":
		_speed += (to.normalized() + dir + Vector2(0, -0.8)) * push * 90.0
		_falling = true
	elif push > 0.75 and dir != Vector2.DOWN:
		if kind == "can":
			_tip()
		else:
			_knock(Vector2((signf(to.x) + dir.x) * 70.0, -60.0))
	else:
		_vel += signf(to.x + 0.01) * push * 9.0
		if push > 0.12 and _quiet <= 0.0:
			_quiet = 0.5
			Game.sfx_at(_voice(), global_position, -19.0, 0.15, 1.3)


func _knock(v: Vector2) -> void:
	if _falling:
		return
	_falling = true
	_speed = v
	_vel = signf(v.x) * 9.0
	Game.sfx_at(_voice(), global_position, -8.0, 0.1)


func _voice() -> String:
	return "warm_glass" if kind == "pane" else "warm_pot"


func _tip() -> void:
	if _pour > 0.0:
		return
	_pour = 3.4
	_vel = 5.0
	Game.sfx_at("tink", global_position, -10.0, 0.05, 0.7)
	Game.sfx_at("warm_pour", global_position, -5.0)


# --------------------------------------------------------------------------- moving

func _physics_process(dt: float) -> void:
	if gone:
		return
	_time += dt
	_quiet -= dt
	match kind:
		"feather": _float(dt)
		"can": _water(dt)
		_: _fall(dt)
	queue_redraw()


## A feather never falls straight. It comes to rest near the nest again.
func _float(dt: float) -> void:
	if not _falling:
		return
	_speed.y = lerpf(_speed.y, 15.0, 1.0 - exp(-dt * 3.0))
	_speed.x = lerpf(_speed.x, cos(_time * 2.6) * 20.0 + (_home.x - global_position.x) * 0.25, 1.0 - exp(-dt * 2.2))
	global_position += _speed * dt
	_tilt = lerpf(_tilt, cos(_time * 2.6) * 0.8, 1.0 - exp(-dt * 5.0))
	if global_position.y >= _home.y and _speed.y > 0.0:
		global_position.y = _home.y
		_falling = false
		_tilt = 0.0


func _water(dt: float) -> void:
	_vel += ((1.15 if _pour > 0.6 else 0.0) - _tilt) * 60.0 * dt - _vel * 7.0 * dt
	_tilt += _vel * dt
	if _pour <= 0.0:
		return
	_pour -= dt
	if _pour > 0.9 and _pour < 3.2:
		var spout := global_position + Vector2(20, -17).rotated(_tilt)
		Game.fx.spray(spout, Vector2(46, 24), 2, 1.5)
		var bud := get_node_or_null(flower) as WarmBud
		if bud and _pour < 2.5:
			bud.drink()


func _fall(dt: float) -> void:
	if not _falling:
		_vel += (-_tilt * 160.0 - _vel * 5.0) * dt
		_tilt += _vel * dt
		return
	_speed.y += 620.0 * dt
	global_position += _speed * dt
	_tilt += _vel * dt
	if _speed.y > 0.0 and global_position.y > (ground if absf(global_position.x - _home.x) > 14.0 or _home.y > ground - 4.0 else _home.y):
		_smash()


func _smash() -> void:
	gone = true
	visible = false
	Game.sfx_at("warm_smash", global_position, -3.0, 0.08, 1.0 + 0.12 * pick + (0.7 if kind == "pane" else 0.0))
	Game.fx.chips(global_position + Vector2(0, -4), 14, Vector2(_speed.x * 0.4, -130), Color("#8a4d36") if kind == "pot" else Color("#a9cfc0"))
	Game.fx.dust(global_position, 5)


func _draw() -> void:
	match kind:
		"feather":
			draw_set_transform(Vector2(0, -2), _tilt)
			draw_texture(FEATHER, Vector2(-6, -3))
		"can":
			draw_set_transform(Vector2(9.0 * minf(1.0, _tilt), 0) + Vector2(4, -1), _tilt)
			draw_texture(CAN, Vector2(-26, -24))
		"pane":
			draw_set_transform(Vector2(_tilt * 6.0, 0), _tilt * 0.6 + 0.09)
			draw_rect(Rect2(-13, -38, 26, 38), Color(0.55, 0.76, 0.68, 0.26))
			draw_colored_polygon(PackedVector2Array([Vector2(-13, -14), Vector2(3, -38), Vector2(10, -38), Vector2(-13, -4)]), Color(1.0, 0.95, 0.78, 0.2))
			draw_rect(Rect2(-13, -38, 26, 38), Color(0.88, 0.92, 0.78, 0.6), false, 1.0)
		_:
			var r: Rect2 = CUT[pick]
			draw_set_transform(Vector2(_tilt * 5.0, -r.size.y * 0.5), _tilt)
			draw_texture_rect_region(POTS, Rect2(-r.size * 0.5, r.size), r)
