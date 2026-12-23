class_name ReedsFloat
extends Node2D
## Small things on the water. A buoy with a bell in it throws you high when you come down on it umbrella
## first. Lily pads bob. And under the boardwalk swims a wooden duck, painted brown, like real ones were.
##
## Its position is where the water is.

const BUOY := preload("res://art/reeds_buoy.png")
const DECOY := preload("res://art/reeds_decoy.png")
const PADS := preload("res://art/reeds_pads.png")
const UP := 1.18  ## A buoy bounces a little better than an animal.

@export_enum("buoy", "decoy", "pad") var kind := "buoy"
@export var pick := 0
@export var roam := 10.0  ## How far it drifts.

var _home := Vector2.ZERO
var _x := 0.0
var _vx := 0.0
var _y := 0.0
var _vy := 0.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _time := 0.0
var _quiet := 0.0
var _way := 1.0
var _shy := 0.0


func _ready() -> void:
	add_to_group("airy")
	if kind == "buoy":
		add_to_group("hittable")
	z_index = {"buoy": 7, "decoy": 7, "pad": 16}[kind]
	_home = global_position
	_time = _home.x * 0.37


# --------------------------------------------------------------------------- being hit

func _middle() -> Vector2:
	return global_position + Vector2(0, -9)


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if Game.seg_dist(_middle(), a, b) > r + 9.0:
		return Vector2.INF
	return Geometry2D.get_closest_point_to_segment(_middle(), a, b).lerp(_middle(), 0.4)


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return _middle()


func take_hit(hit: Dictionary) -> void:
	if hit.dir.y > 0.8:
		Game.player.spring = UP
		_vy += 150.0
		Game.sfx_at("reeds_buoy", global_position, 0.0, 0.02, 1.0 + 0.122 * pick)
		get_tree().call_group("water", "splash", global_position.x, 0.7)
	else:
		_vy += 30.0
		Game.sfx_at("reeds_buoy", global_position, -9.0, 0.03, 1.0 + 0.122 * pick)
	_vx += hit.dir.x * 60.0 * hit.power
	_tilt_vel += hit.dir.x * 6.0 * hit.power


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	if d.length() < radius * 1.3:
		var f := power * (1.0 - d.length() / (radius * 1.3))
		_vx += (signf(d.x) + dir.x) * f * 40.0
		_vy += f * 30.0
		_tilt_vel += signf(d.x) * f * 5.0
		if kind == "buoy" and f > 0.2 and _quiet < 0.0:
			_quiet = 0.8
			Game.sfx_at("reeds_buoy", global_position, -16.0, 0.03, 1.0 + 0.122 * pick)


# --------------------------------------------------------------------------- floating

func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - _home.x) > 460.0:
		return
	_time += dt
	_quiet -= dt
	var d := duck.global_position - global_position
	var goal := 0.0
	var near := absf(d.x) < 14.0 and d.y > -16.0 and d.y < 14.0
	if near and kind != "decoy":
		_vx += clampf(duck.velocity.x, -140, 140) * dt * 2.4
		_vy += absf(duck.velocity.x) * dt * 0.3
	if kind == "decoy":
		goal = _follow(dt, d)
	_vx += (goal - _x) * (1.6 if kind != "decoy" else 0.5) * dt - _vx * 0.9 * dt
	_x += _vx * dt
	_vy += ((1.2 * sin(_time * 1.4) - _y) * (55.0 if kind == "buoy" else 90.0) - _vy * 3.0) * dt
	_y = clampf(_y + _vy * dt, -9.0, 15.0)
	_tilt_vel += ((0.06 * sin(_time * 1.1) + _vx * 0.004 - _tilt) * 40.0 - _tilt_vel * 2.6) * dt
	_tilt = clampf(_tilt + _tilt_vel * dt, -0.8, 0.8)
	global_position = _home + Vector2(_x, _y)
	if absf(_vx) > 9.0 and randf() < dt * 6.0:
		get_tree().call_group("water", "poke", global_position.x, 3.0)
	queue_redraw()


## Wood can't follow anybody. It is only the water that you stir up. But it does come after you.
func _follow(dt: float, d: Vector2) -> float:
	if absf(d.x) < 120.0 and absf(d.y) < 40.0:
		_shy += dt
		if absf(d.x) > 22.0:
			_vx += signf(d.x) * 9.0 * dt * minf(1.0, _shy)
			_way = signf(d.x)
	else:
		_shy = 0.0
	return clampf(_x, -roam, roam)


func _draw() -> void:
	match kind:
		"buoy":
			draw_set_transform(Vector2.ZERO, _tilt)
			draw_texture(BUOY, Vector2(-13, -26))
		"decoy":
			draw_set_transform(Vector2.ZERO, _tilt * 0.6, Vector2(_way, 1))
			draw_texture(DECOY, Vector2(-14, -15))
		"pad":
			draw_texture_rect_region(PADS, Rect2(-13, -5, 26, 9), Rect2(pick * 26, 0, 26, 9))
