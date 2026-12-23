class_name ReedsThicket
extends Node2D
## Dead reeds that have grown together. You can push through them slowly, but a dash goes through like a
## cannonball. After a while they stand up again.
##
## Its position is the middle of its foot.

const TONES: Array[Color] = [Color("#3a4f43"), Color("#7b8450"), Color("#b79c56"), Color("#dcbc70")]
const SLOW := 34.0  ## As fast as you get through on foot.
const UP_AGAIN := 14.0

@export var width := 46.0
@export var tall := 50.0
@export var random_seed := 1

var _stems: Array[Dictionary] = []
var _time := 0.0
var _noise := 0.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("hittable")
	z_index = 11
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	for i in int(width * 1.15):
		_stems.append({"x": r.randf_range(-0.5, 0.5) * width, "h": tall * r.randf_range(0.55, 1.1), "lean": r.randf_range(-0.34, 0.34), "b": 0.0, "v": 0.0,
			"tone": clampi(int(r.randfn(1.6, 0.9)), 0, 3), "flat": 0.0, "way": 1.0})
	_stems.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tone < b.tone)


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	var left := global_position.x - width * 0.5
	for k in 6:
		var p := a.lerp(b, k / 5.0)
		if p.x > left - r and p.x < left + width + r and p.y > global_position.y - tall and p.y < global_position.y + 4.0 and _thick(p.x) > 0.3:
			return p
	return Vector2.INF


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF


func take_hit(hit: Dictionary) -> void:
	_lay(hit.at.x, 11.0 + 7.0 * hit.power, signf(hit.dir.x + 0.01))


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for s in _stems:
		var d: float = global_position.x + s.x - at.x
		if absf(d) < radius and absf(at.y - global_position.y) < radius + tall:
			s.v += (signf(d) + dir.x) * power * 7.0 * (1.0 - absf(d) / radius)


## How much of it still stands around x, from 0 to 1.
func _thick(x: float) -> float:
	var up := 0.0
	var all := 0.0
	for s in _stems:
		if absf(global_position.x + s.x - x) < 7.0:
			all += 1.0
			up += 1.0 if s.flat <= 0.0 else 0.0
	return up / maxf(all, 1.0)


func _lay(x: float, reach: float, way: float) -> void:
	var fell := 0
	for s in _stems:
		if absf(global_position.x + s.x - x) < reach and s.flat <= 0.0:
			s.flat = UP_AGAIN * randf_range(0.8, 1.3)
			s.way = way * randf_range(0.8, 1.25)
			fell += 1
			if fell % 3 == 0:
				ReedsFluff.puff(global_position + Vector2(s.x, -s.h), Vector2(way * 90.0, -40), 2)
	if fell > 2:
		Game.sfx_at("reeds_rustle", Vector2(x, global_position.y), -7.0, 0.1)
		Game.fx.leaves(Vector2(x, global_position.y - 22.0), Vector2(way * 90.0, -50), 5, Color("#b79c56"))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > width * 0.5 + 8.0:
		return
	var at := duck.global_position
	if at.y > global_position.y + 4.0 or at.y < global_position.y - tall * 0.8:
		return
	_noise -= dt
	if absf(duck.velocity.x) > 170.0:  # A dash, or anything as wild.
		_lay(at.x + signf(duck.velocity.x) * 7.0, 11.0, signf(duck.velocity.x))
		return
	if _thick(at.x + duck.facing * 5.0) > 0.5 and absf(duck.velocity.x) > SLOW:
		duck.velocity.x = move_toward(duck.velocity.x, signf(duck.velocity.x) * SLOW, 3200.0 * dt)
	if absf(duck.velocity.x) > 15.0 and _noise < 0.0:
		_noise = 0.42
		Game.sfx_at("reeds_rustle", at, -15.0, 0.15, 1.3)


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 460.0:
		return
	dt = minf(dt, 0.033)
	_time += dt
	var d := duck.global_position - global_position
	for s in _stems:
		var goal := 0.04 * sin(_time * 1.4 + s.x * 0.12)
		if s.flat > 0.0:
			s.flat -= dt
			goal = 1.36 * s.way
			if s.flat <= 0.0 and absf(d.x) < width * 0.5 + 60.0:
				s.flat = 2.0  # Not while somebody stands on them.
		elif absf(d.x - s.x) < 8.0 and d.y > -s.h and d.y < 6.0:
			goal += clampf(duck.velocity.x * 0.02, -0.9, 0.9) + (0.25 if d.x < s.x else -0.25)
		s.v += ((goal - s.b) * 90.0 - s.v * 6.0) * dt
		s.b = clampf(s.b + s.v * dt, -1.5, 1.5)
	queue_redraw()


func _draw() -> void:
	for s in _stems:
		var b: float = s.b + s.lean * (1.0 - absf(s.b) / 1.5)
		var h: float = s.h
		var a := Vector2(s.x, 1)
		var m := a + Vector2(sin(b * 0.7), -cos(b * 0.7)) * h * 0.55
		var e := m + Vector2(sin(b), -cos(b)) * h * 0.45
		var tone: int = s.tone
		draw_line(a, m, TONES[maxi(0, tone - 1)], 1.0)
		draw_line(m, e, TONES[tone], 1.0)
		if tone > 1:  # A feathery top.
			draw_line(e, e + Vector2(sin(b + 0.5), -cos(b + 0.5)) * 6.0, TONES[3], 1.0)
			draw_line(e, e + Vector2(sin(b - 0.35), -cos(b - 0.35)) * 5.0, TONES[2], 1.0)
