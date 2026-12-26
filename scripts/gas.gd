class_name Gas
extends Node2D
## A cloud of poison. Any gust or bloom blows a hole in it, and it slowly creeps back.

@export var size := Vector2(150, 70)  ## Spreads out from the middle.
@export var puffs := 18
@export var color := Color("#a8d838")

const CREEP := 0.42  ## How fast it closes in again.

var _p: Array[Dictionary] = []
var _time := randf() * 20.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("gas")
	add_to_group("lights")
	z_index = 16
	for i in puffs:
		# Like the seeds of a sunflower, a little shaken. Purely by chance there would sometimes be a hole in the middle.
		var home := Vector2.from_angle(i * 2.4) * sqrt((i + 0.5) / puffs) * 0.5
		home = (home + Vector2(randf_range(-0.07, 0.07), randf_range(-0.07, 0.07))) * size
		_p.append({"home": home, "p": home, "v": Vector2.ZERO, "r": randf_range(15.0, 26.0), "a": 1.0, "w": randf() * TAU})


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var c := to_local(at)
	var reach := radius * 1.7
	for q in _p:
		var d: Vector2 = q.p - c
		var l := d.length()
		if l < reach:
			var f := power * (1.0 - l / reach)
			q.v += (d / maxf(l, 6.0) + dir * 1.1) * f * 330.0
			q.a = maxf(0.0, q.a - f * 1.5)


## How thick it is at a point, from 0 to about 1.
func thickness(at: Vector2) -> float:
	var c := to_local(at)
	if absf(c.x) > size.x or absf(c.y) > size.y:
		return 0.0
	var sum := 0.0
	for q in _p:
		sum += q.a * maxf(0.0, 1.0 - c.distance_to(q.p) / (q.r * 1.05))
	return minf(1.0, sum)


func _process(dt: float) -> void:
	_time += dt
	for q in _p:
		var drift := Vector2(sin(_time * 0.5 + q.w) * 12.0, sin(_time * 0.8 + q.w * 2.0) * 7.0)
		q.v += ((q.home + drift - q.p) * CREEP - q.v * 1.7 + Game.wind_at(to_global(q.p)) * 1.5) * dt
		q.p += q.v * dt
		q.a = minf(1.0, q.a + dt * 0.28 * (0.2 if q.v.length() > 40.0 else 1.0))
	queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	if not seen.grow(size.x).has_point(global_position):
		return
	for i in range(0, _p.size(), 2):
		var q := _p[i]
		Dark.glow(on, to_global(q.p), q.r * 2.5, color, 0.2 * q.a)


func _draw() -> void:
	if absf(get_global_transform_with_canvas().origin.x - 320.0) > 340.0 + size.x:
		return
	# Three flat tones, each smaller than the last, so the cloud reads as one soft shape.
	for tone in 3:
		var c: Color = [Color("#2c4218", 0.34), Color("#587a22", 0.26), Color("#93b534", 0.2)][tone]
		for q in _p:
			var r: float = q.r * (1.12 - tone * 0.3) * (0.92 + 0.08 * sin(_time * 1.4 + q.w)) * smoothstep(0.0, 0.5, q.a)
			if r > 1.5:
				draw_circle((q.p + Vector2(0, -tone * 2.0)).round(), roundf(r), Color(c, c.a * minf(1.0, q.a * 1.4)))
