class_name ReedsCattail
extends Node2D
## A few cattails, ripe for thirty autumns. Hit one or blow at it, and it turns into a cloud.
## The first thing in the world that gives way when you push it, so it had better be fun.
##
## Its position is where the stalks come out of the ground.

const HEADS := preload("res://art/reeds_heads.png")
const GREEN: Array[Color] = [Color("#2c4c46"), Color("#7b8450"), Color("#b79c56")]
const GROWS_AGAIN := 45.0

@export var count := 3
@export var tall := 40.0
@export var random_seed := 1

var _stalks: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("hittable")
	z_index = 3
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	for i in count:
		_stalks.append({"x": (i - (count - 1) * 0.5) * 7.0 + r.randf_range(-2, 2), "h": tall * r.randf_range(0.72, 1.12), "b": 0.0, "v": 0.0, "lean": r.randf_range(-0.12, 0.12),
			"look": r.randi() % 4, "full": true, "gone": 0.0})
	_time = random_seed * 1.7


func _head(s: Dictionary) -> Vector2:
	var b: float = s.b + s.lean
	return Vector2(s.x, 0) + Vector2(sin(b * 0.45), -cos(b * 0.45)) * s.h * 0.55 + Vector2(sin(b), -cos(b)) * s.h * 0.45


# --------------------------------------------------------------------------- being hit

func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	for s in _stalks:
		if s.full:
			var at := global_position + _head(s)
			var low := global_position + Vector2(s.x, -6)
			var near := Geometry2D.get_closest_points_between_segments(a, b, low, at)
			if near[0].distance_to(near[1]) < r + 3.0:
				return near[1]
	return Vector2.INF


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF  # Swings go through reeds and never stop in front of them.


func take_hit(hit: Dictionary) -> void:
	for s in _stalks:
		s.v += hit.dir.x * 9.0 * hit.power
		var at := global_position + _head(s)
		if s.full and at.distance_to(hit.at) < 26.0 + 10.0 * hit.power:
			_go_off(s, hit.dir * 60.0 * hit.power)


func _go_off(s: Dictionary, push: Vector2) -> void:
	s.full = false
	s.gone = GROWS_AGAIN
	var at := global_position + _head(s) + Vector2(0, 6)
	ReedsFluff.puff(at, push + Vector2(0, -24), 20)
	Game.sfx_at("reeds_puff", at, -4.0, 0.14)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for s in _stalks:
		var d := global_position + _head(s) * 0.7 - at
		if d.length() < radius * 1.1 + 6.0:
			var f := 1.0 - d.length() / (radius * 1.1 + 6.0)
			s.v += (signf(d.x) + dir.x) * power * 11.0 * f
			if s.full and power * f > 0.5:
				_go_off(s, (d.normalized() + dir) * 60.0 * power)


# --------------------------------------------------------------------------- moving

func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 480.0:
		return
	dt = minf(dt, 0.033)
	_time += dt
	var d := duck.global_position - global_position
	for s in _stalks:
		var goal := 0.05 * sin(_time * 1.3 + s.x * 0.3) + 0.03 + Game.wind_at(global_position + _head(s)).x * 0.004
		if absf(d.x - s.x) < 8.0 and d.y > -s.h and d.y < 8.0:
			goal += duck.velocity.x * 0.0042
		s.v += ((goal - s.b) * 95.0 - s.v * 4.4) * dt
		s.b = clampf(s.b + s.v * dt, -1.3, 1.3)
		if not s.full:
			s.gone -= dt
			if s.gone < 0.0 and absf(d.x) > 380.0:
				s.full = true
	queue_redraw()


func _draw() -> void:
	for s in _stalks:
		var b: float = s.b + s.lean
		var a := Vector2(s.x, 1)
		var h: float = s.h
		var m := a + Vector2(sin(b * 0.45), -cos(b * 0.45)) * h * 0.55
		var e := m + Vector2(sin(b), -cos(b)) * h * 0.45
		draw_line(a, m, GREEN[0], 2.0)
		draw_line(a + Vector2(0.5, 0), m + Vector2(0.5, 0), GREEN[1], 1.0)
		draw_line(m, e, GREEN[2], 1.0)
		for k in 2:  # Two long leaves.
			var way := (1.0 if k == 0 else -1.0)
			var n := a + Vector2(way * 3.0 + sin(b * 0.6) * h * 0.4, -h * 0.5)
			draw_line(a, n, GREEN[1 - k], 1.0)
			draw_line(n, n + Vector2(way * 6.0 + sin(b) * h * 0.3, -h * (0.24 - 0.1 * k)), GREEN[1], 1.0)
		draw_set_transform(e, b)
		draw_texture_rect_region(HEADS, Rect2(-4, -5, 8, 16), Rect2((int(s.look) if s.full else 4) * 8, 0, 8, 16))
		draw_set_transform(Vector2.ZERO)
