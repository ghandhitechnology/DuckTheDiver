class_name Fx
extends Node2D
## Every short-lived visual: dust, sparks, feathers, rings and slashes.

const LIMIT := 420

var _bits: Array[Dictionary] = []
var _shapes: Array[Dictionary] = []


func _ready() -> void:
	Game.fx = self
	add_to_group("airy")
	z_index = 20


func on_burst(center: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for b in _bits:
		var d: Vector2 = b.p - center
		var l := d.length()
		if l < radius:
			b.v += (d / maxf(l, 4.0) + dir * 0.8) * power * 150.0 * (1.0 - l / radius)


func _add(kind: String, p: Vector2, v: Vector2, life: float, size: float, color: Color, drag := 2.0, weight := 0.0) -> void:
	if _bits.size() < LIMIT:
		_bits.append({"k": kind, "p": p, "v": v, "t": life, "life": life, "s": size, "c": color,
			"d": drag, "g": weight, "a": randf() * TAU, "w": randf_range(-6, 6)})


func dust(at: Vector2, count: int, push := Vector2(0, -14)) -> void:
	for i in count:
		_add("puff", at + Vector2(randf_range(-6, 6), randf_range(-3, 0)),
				push + Vector2(randf_range(-46, 46), randf_range(-26, 4)),
				randf_range(0.25, 0.55), randf_range(1.5, 3.6), Color("#b9a878", 0.75), 4.0, -14.0)


func sparks(at: Vector2, dir: Vector2, count: int, color: Color) -> void:
	for i in count:
		_add("spark", at, dir.rotated(randf_range(-1.0, 1.0)) * randf_range(60, 230),
				randf_range(0.14, 0.36), 1.0, color, 3.5, 240.0)


func drops(at: Vector2, count: int, power: float) -> void:
	for i in count:
		_add("drop", at + Vector2(randf_range(-5, 5), 0),
				Vector2(randf_range(-55, 55), randf_range(-150, -50)) * power,
				randf_range(0.35, 0.7), 1.0, Color("#d8efe2"), 0.4, 520.0)


func feathers(at: Vector2, push: Vector2, count: int, color := Color("#a4bcc2")) -> void:
	for i in count:
		_add("feather", at + Vector2(randf_range(-8, 8), randf_range(-8, 8)),
				push + Vector2.from_angle(randf() * TAU) * randf_range(20, 130),
				randf_range(0.8, 2.0), randf_range(2.0, 3.6), color.lightened(randf_range(0.0, 0.35)), 2.6, 46.0)


func stab(owner: Duckling, degrees: float, length: float, big: bool) -> void:
	_shapes.append({"k": "stab", "o": owner, "a": deg_to_rad(degrees), "r": length, "t": 0.13, "life": 0.13,
		"w": 7.0 if big else 4.5})


func snap(at: Vector2, dir: Vector2, radius: float, power: float) -> void:
	_shapes.append({"k": "snap", "p": at, "a": dir.angle(), "r": radius, "t": 0.2, "life": 0.2, "w": 4.0 + power * 2.6})
	sparks(at + dir * radius * 0.7, dir, int(5 * power), Color("#ffe3a0"))


func whirl(at: Vector2, radius: float) -> void:
	_shapes.append({"k": "whirl", "p": at, "a": randf() * TAU, "r": radius, "t": 0.16, "life": 0.16, "w": 3.0})


func bloom_ring(at: Vector2, dir: Vector2, radius: float, strength: float) -> void:
	_shapes.append({"k": "bloom", "p": at, "a": dir.angle(), "r": radius, "t": 0.22, "life": 0.22, "w": 2.0 + strength * 2.2})
	for i in int(5 + 5 * strength):
		var d := dir.rotated(randf_range(-1.2, 1.2))
		_add("streak", at + d * 8.0, d * randf_range(130, 260) * minf(strength, 2.2), randf_range(0.1, 0.22), 1.0, Color("#f4efd8"), 5.0)


func parry(at: Vector2) -> void:
	_shapes.append({"k": "star", "p": at, "a": randf_range(-0.3, 0.3), "r": 46.0, "t": 0.26, "life": 0.26, "w": 5.0})
	_shapes.append({"k": "ring", "p": at, "a": 0.0, "r": 58.0, "t": 0.34, "life": 0.34, "w": 3.0})
	sparks(at, Vector2.UP, 22, Color("#fff2b0"))


## A last-moment dodge: a thin ring closes in on the duck and lines rush past.
func slip(at: Vector2, danger: Vector2) -> void:
	_shapes.append({"k": "close", "p": at, "a": 0.0, "r": 44.0, "t": 0.2, "life": 0.2, "w": 2.6})
	var past := (at - danger).normalized()
	for i in 12:
		_add("streak", at + Vector2(randf_range(-16, 16), randf_range(-16, 12)), past * randf_range(90, 240),
				randf_range(0.14, 0.3), 1.0, Color("#eafff4"), 3.0)


func ring(at: Vector2, radius: float) -> void:
	_shapes.append({"k": "ring", "p": at, "a": 0.0, "r": radius, "t": 0.3, "life": 0.3, "w": 2.5})


func _process(dt: float) -> void:
	for b in _bits:
		b.t -= dt
		var wind := Game.wind_at(b.p) * 0.9 if b.k in ["feather", "puff"] else Vector2.ZERO
		b.v += (wind - b.v) * minf(1.0, b.d * dt)
		b.v.y += b.g * dt
		if b.k == "feather":
			b.a += b.w * dt
			b.v.x += sin(b.t * 5.0 + b.w) * 60.0 * dt
		b.p += b.v * dt
	_bits = _bits.filter(func(b): return b.t > 0.0)
	for s in _shapes:
		s.t -= dt
	_shapes = _shapes.filter(func(s): return s.t > 0.0)
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var f: float = b.t / b.life
		var p: Vector2 = b.p.round()
		match b.k:
			"puff":
				var r: float = b.s * (0.4 + 0.9 * sin(minf(1.0, f) * PI * 0.8 + 0.4))
				draw_rect(Rect2(p - Vector2(r, r * 0.7), Vector2(r * 2, r * 1.4)), Color(b.c, b.c.a * f))
				draw_rect(Rect2(p - Vector2(r * 0.6, r), Vector2(r * 1.2, r * 2)), Color(b.c, b.c.a * f))
			"feather":
				var d: Vector2 = Vector2.from_angle(b.a) * float(b.s)
				var c := Color(b.c, minf(1.0, f * 3.0))
				draw_line(p - d, p + d, c, 1.0)
				draw_line(p - d * 0.4 + Vector2(0, 1), p + d * 0.5 + Vector2(0, 1), c.darkened(0.25), 1.0)
			"streak", "spark":
				draw_line(p, p - b.v * 0.03, Color(b.c, minf(1.0, f * 2.0)), 1.0)
			"drop":
				draw_rect(Rect2(p, Vector2(1, 2)), Color(b.c, minf(1.0, f * 2.0)))
	for s in _shapes:
		_draw_shape(s)


## A crescent from angle a0 to a1, thick in the middle and pointed at both ends.
func _crescent(at: Vector2, radius: float, a0: float, a1: float, width: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 12
	for i in n + 1:
		var f := float(i) / n
		var d := Vector2.from_angle(lerpf(a0, a1, f))
		pts.append(at + d * radius)
		pts.append(at + d * (radius - width * sin(f * PI)))
		if i < n:
			idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, PackedColorArray([color]))


func _draw_shape(s: Dictionary) -> void:
	var f: float = s.t / s.life
	var grow := 1.0 - f * f
	var hot := Color("#fffbe8", minf(1.0, f * 1.8))
	var warm := Color("#ffcf7a", minf(1.0, f * 1.4) * 0.8)
	match s.k:
		"stab":
			if not is_instance_valid(s.o):
				return
			var o: Duckling = s.o
			var d := o.to_world_dir(Vector2.from_angle(s.a))
			var side: Vector2 = d.orthogonal() * float(s.w) * f
			var a: Vector2 = o.center() + d * (6.0 + 12.0 * grow)
			var b: Vector2 = o.center() + d * (s.r + 9.0)
			var m := a.lerp(b, 0.7)
			var pts := PackedVector2Array([a, m + side, b, m - side])
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
					pts, PackedColorArray([hot]))
		"snap":
			_crescent(s.p, s.r * (0.75 + 0.35 * grow), s.a - 1.15, s.a + 1.15, s.w * f * 1.5, warm)
			_crescent(s.p, s.r * (0.72 + 0.3 * grow), s.a - 0.95, s.a + 0.95, s.w * f, hot)
		"whirl":
			for k in 2:
				_crescent(s.p, s.r, s.a + k * PI + grow * 2.0, s.a + k * PI + grow * 2.0 + 1.9, s.w * f, hot)
		"bloom":
			var r: float = s.r * (0.45 + 0.75 * grow)
			_crescent(s.p - Vector2.from_angle(s.a) * 8.0, r, s.a - 1.25, s.a + 1.25, s.w * f, hot)
			_crescent(s.p - Vector2.from_angle(s.a) * 8.0, r * 0.72, s.a - 0.9, s.a + 0.9, s.w * f * 0.6, warm)
		"ring":
			_crescent(s.p, s.r * grow, 0, PI, s.w * f, hot)
			_crescent(s.p, s.r * grow, PI, TAU, s.w * f, hot)
		"close":
			_crescent(s.p, s.r * f + 6.0, 0, PI, s.w * (1.2 - f), hot)
			_crescent(s.p, s.r * f + 6.0, PI, TAU, s.w * (1.2 - f), hot)
		"star":
			for k in 4:
				var d := Vector2.from_angle(s.a + k * PI / 4.0)
				var l: float = s.r * (1.0 if k % 2 == 0 else 0.45) * (0.5 + 0.7 * grow)
				var side: Vector2 = d.orthogonal() * float(s.w) * f * 0.5
				RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),
						PackedInt32Array([0, 1, 2, 0, 2, 3]),
						PackedVector2Array([s.p - d * l, s.p + side, s.p + d * l, s.p - side]), PackedColorArray([hot]))
