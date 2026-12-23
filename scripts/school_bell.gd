class_name SchoolBell
extends Node2D
## The school bell. Nobody has rung it for thirty years. The draught does, now and then.
##
## Its position is the bracket it hangs from.

const BELL := preload("res://art/sc_bell.png")
const LONG := 34.0

var angle := 0.0
var speed := 0.0
var _clapper := 0.0
var _clapper_vel := 0.0
var _quiet := 0.0
var _time := randf() * 30.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("hittable")
	z_index = 3


func _middle() -> Vector2:
	return global_position + Vector2(sin(angle), cos(angle)) * LONG


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := _middle() - at
	if d.length() < radius * 1.4 + 10.0:
		speed += (signf(d.x) * 0.5 + dir.x) * power * 5.0


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	return _middle() if Game.seg_dist(_middle(), a, b) < r + 9.0 else Vector2.INF


func hit_circle(_at: Vector2, _r: float) -> Vector2:
	return Vector2.INF


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF


func take_hit(hit: Dictionary) -> void:
	speed += hit.dir.x * 8.0 * clampf(hit.power, 0.5, 1.5)
	_ring(1.0)


func _ring(hard: float) -> void:
	if _quiet > 0.0:
		return
	_quiet = 0.22 + 0.3 * (1.0 - hard)
	Game.sfx_at("school_bell", global_position, -24.0 + 17.0 * hard, 0.0, 1.0)


func _physics_process(dt: float) -> void:
	_time += dt
	_quiet -= dt
	# The draught comes in long breaths, and most of them are too weak.
	var draught := maxf(0.0, sin(_time * 0.29) * sin(_time * 0.61 + 1.0) - 0.2) * 3.0 * sin(_time * 4.8)
	speed += (-sin(angle) * 26.0 - speed * 0.5 + draught) * dt
	angle = clampf(angle + speed * dt, -1.3, 1.3)
	_clapper_vel += (-sin(_clapper) * 60.0 - _clapper_vel * 0.8) * dt
	_clapper += _clapper_vel * dt
	var side := _clapper - angle
	if absf(side) > 0.26:  # It meets the rim.
		var hard := absf(_clapper_vel - speed)
		_clapper = angle + signf(side) * 0.26
		if (_clapper_vel - speed) * side > 0.0:
			_clapper_vel = speed - (_clapper_vel - speed) * 0.4
			if hard > 0.7:
				_ring(clampf(hard * 0.12, 0.05, 1.0))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(18, -20, 6, 34), Color("#2a3446"))  # An iron arm that comes out of the wall.
	draw_rect(Rect2(18, -20, 6, 1), Color("#91a1aa"))
	draw_line(Vector2(20, 9), Vector2(5, -4), Color("#495968"), 2.0)
	draw_rect(Rect2(-4, -7, 24, 4), Color("#495968"))
	draw_rect(Rect2(-4, -7, 24, 1), Color("#c4ced0"))
	draw_circle(Vector2(0, -2), 2.5, Color("#687a88"))
	draw_line(Vector2.ZERO, Vector2(sin(angle), cos(angle)) * 20.0, Color("#91a1aa"), 2.0)
	draw_set_transform(Vector2(sin(angle), cos(angle)) * 18.0, -angle)
	var c := Vector2(sin(-_clapper + angle), cos(_clapper - angle)) * 27.0
	draw_line(Vector2(0, 6), Vector2(-c.x, c.y), Color("#1d2733"), 1.0)
	draw_circle(Vector2(-c.x, c.y), 2.2, Color("#495968"))
	draw_texture(BELL, Vector2(-13, 0))
	draw_set_transform(Vector2.ZERO)  # The cord for the smallest of them, who could not reach.
	var p := Vector2(sin(angle), cos(angle)) * 44.0
	for i in 5:
		var q := p + Vector2(sin(_time * 1.1 + i * 0.7) * 0.8 - speed * 0.6, 7.0)
		draw_line(p, q, Color("#b9936e"), 1.0)
		p = q
	draw_rect(Rect2(p - Vector2(2, 0), Vector2(4, 4)), Color("#86707a"))
