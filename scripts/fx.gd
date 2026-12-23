class_name Fx
extends Node2D
## Every short-lived visual: dust, sparks, feathers, rings and slashes.

const LIMIT := 620
const MAX_WAVES := 4

## Shockwaves bend the whole picture. The room hands them to the screen shader.
var waves: Array[Dictionary] = []

var _bits: Array[Dictionary] = []
var _shapes: Array[Dictionary] = []


func _ready() -> void:
	Game.fx = self
	add_to_group("airy")
	add_to_group("lights")
	z_index = 20


## In the dark, every blow lights up what is around it.
func shine(on: Node2D, seen: Rect2) -> void:
	for s in _shapes:
		if s.k in ["plume", "gale", "bubble", "stab"] or s.get("wait", 0.0) > 0.0 or not seen.has_point(s.p):
			continue
		var f: float = s.t / s.life
		var wide: float = maxf(26.0, s.r * 1.7) if s.k != "lance" else maxf(26.0, s.p.distance_to(s.q) * 1.6)
		Dark.glow(on, s.p, wide, s.get("c", Color("#ffe2ac")), 0.55 * f)
	for b in _bits:
		if b.k == "spark" and seen.has_point(b.p):
			Dark.glow(on, b.p, 9.0, b.c, 0.8 * b.t / b.life)
		elif b.k == "mote" and seen.has_point(b.p):
			Dark.glow(on, b.p, 7.0, b.c, 0.7 * b.t / b.life)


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


## A bubble that swells on the surface of something foul, then pops.
func bubble(at: Vector2, color: Color) -> void:
	_shapes.append({"k": "bubble", "p": at, "a": 0.0, "r": randf_range(1.6, 4.2), "t": 0.8, "life": 0.8, "w": 1.0, "c": color})


## Motes of poison that rise off something.
func fumes(at: Vector2, count: int, color := Color("#b6e04a")) -> void:
	for i in count:
		_add("mote", at + Vector2(randf_range(-7, 7), randf_range(-9, 3)), Vector2(randf_range(-12, 12), randf_range(-34, -12)),
				randf_range(0.5, 1.1), 1.0, color, 1.2, -16.0)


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


# --------------------------------------------------------------------------- big moments
# Made for bosses, but nothing here knows about any one of them.

## A ring that bends everything on screen as it runs outwards. power is in pixels.
func shock(at: Vector2, radius: float, power: float, seconds := 0.45) -> void:
	if waves.size() >= MAX_WAVES:
		waves.pop_front()
	waves.append({"p": at, "r": radius, "w": power, "t": seconds, "life": seconds})


## The streak a fast beak, claw or tail leaves behind.
func lance(a: Vector2, b: Vector2, width: float, color: Color, seconds := 0.17) -> void:
	_shapes.append({"k": "lance", "p": a, "q": b, "a": 0.0, "r": 0.0, "t": seconds, "life": seconds, "w": width, "c": color})


## Long thin beams of light bursting out of a point.
func rays(at: Vector2, count: int, length: float, color: Color, seconds := 0.4) -> void:
	for i in count:
		_shapes.append({"k": "ray", "p": at, "a": TAU * (i + randf() * 0.8) / count, "r": length * randf_range(0.55, 1.0),
			"t": seconds, "life": seconds * randf_range(0.75, 1.0), "w": randf_range(3.0, 8.0), "c": color})


## A column of water thrown up. Starts after wait seconds.
func plume(at: Vector2, height: float, width: float, wait := 0.0, lean := 0.0) -> void:
	_shapes.append({"k": "plume", "p": at, "a": randf() * TAU, "r": height * randf_range(0.75, 1.15), "t": 0.55, "life": 0.55,
		"w": width, "wait": wait, "new": true, "lean": lean + randf_range(-0.12, 0.12)})


## Water thrown up in a row, running away from a point on both sides.
func plumes(at: Vector2, count: int, gap: float, height: float) -> void:
	for i in count:
		var f := 1.0 - float(i) / count
		for side: float in [-1.0, 1.0]:
			plume(at + Vector2(side * gap * (i + randf_range(0.35, 0.95)), 0), height * f, 7.0 * f + 3.0, i * 0.045, side * 0.32)


## A line of wind that ends in a curl.
func gale(at: Vector2, way: float, length: float, color := Color("#f6f3dc")) -> void:
	_shapes.append({"k": "gale", "p": at, "a": randf() * TAU, "r": length, "t": 0.75, "life": 0.75,
		"w": way, "c": color, "curl": randf_range(5.0, 10.0)})


## A bright cut across whatever was hit.
func cut_mark(at: Vector2, dir: Vector2, length: float) -> void:
	var d := dir.rotated(randf_range(-0.5, 0.5)).normalized() * length
	lance(at - d, at + d, 2.6 + length * 0.05, Color("#fffdf0"), 0.13)


## Something solid that tumbles, bounces and rolls: a can, a shell, a piece of armour.
func scrap(at: Vector2, push: Vector2, floor_y: float, color: Color) -> void:
	_add("scrap", at, push, 2.4, 5.0, color, 0.25, 760.0)
	if _bits.size() > 0 and _bits[-1].k == "scrap":
		_bits[-1].floor = floor_y
		_bits[-1].w = signf(push.x) * 14.0


func _step_scrap(b: Dictionary, dt: float) -> void:
	b.a += b.w * dt
	if b.p.y > b.floor - 3.0 and b.v.y > 0.0:
		b.p.y = b.floor - 3.0
		if b.v.y > 60.0:
			Game.sfx("clank", -16.0 + minf(8.0, b.v.y * 0.02), 0.15, 1.3)
		b.v = Vector2(b.v.x * 0.72, -b.v.y * 0.42)
		b.w = b.v.x * 0.2


func _process(dt: float) -> void:
	for w in waves:
		w.t -= dt
	waves = waves.filter(func(w): return w.t > 0.0)
	for b in _bits:
		b.t -= dt
		var wind := Game.wind_at(b.p) * 0.9 if b.k in ["feather", "puff"] else Vector2.ZERO
		b.v += (wind - b.v) * minf(1.0, b.d * dt)
		b.v.y += b.g * dt
		if b.k == "feather":
			b.a += b.w * dt
			b.v.x += sin(b.t * 5.0 + b.w) * 60.0 * dt
		elif b.k == "scrap":
			_step_scrap(b, dt)
		b.p += b.v * dt
	_bits = _bits.filter(func(b): return b.t > 0.0)
	for s in _shapes:
		if s.get("wait", 0.0) > 0.0:
			s.wait -= dt
			continue
		if s.has("new"):
			s.erase("new")
			drops(s.p, int(s.r * 0.12), clampf(s.r / 60.0, 0.5, 1.5))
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
			"mote":
				draw_rect(Rect2(p, Vector2.ONE * (2.0 if f > 0.6 else 1.0)), Color(b.c, minf(1.0, f * 2.0)))
			"drop":
				draw_rect(Rect2(p, Vector2(1, 2)), Color(b.c, minf(1.0, f * 2.0)))
			"scrap":
				draw_set_transform(p, snappedf(b.a, PI / 8.0))
				draw_rect(Rect2(-7, -5, 14, 10), Color("#0a1a22", minf(1.0, f * 4.0)))
				draw_rect(Rect2(-6, -4, 12, 8), Color(b.c, minf(1.0, f * 4.0)))
				draw_rect(Rect2(-6, -4, 12, 2), Color(b.c.lightened(0.45), minf(1.0, f * 4.0)))
				draw_rect(Rect2(4, -4, 2, 8), Color(b.c.darkened(0.45), minf(1.0, f * 4.0)))
				draw_set_transform(Vector2.ZERO)
	for s in _shapes:
		if s.get("wait", 0.0) <= 0.0:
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


## A long diamond, thickest partway along.
func _blade(a: Vector2, b: Vector2, width: float, color: Color, belly := 0.7) -> void:
	var side := (b - a).normalized().orthogonal() * width
	var m := a.lerp(b, belly)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
			PackedVector2Array([a, m + side, b, m - side]), PackedColorArray([color]))


## Three ragged jets that lean apart, drawn in solid whole-pixel rows so they look like water
## and not like smoke.
func _draw_plume(s: Dictionary, f: float) -> void:
	var age := 1.0 - f
	var top: float = s.r * sin(minf(1.0, age * 1.1) * PI)
	if top < 2.0:
		return
	var base: Vector2 = s.p.round()
	var thin := minf(1.0, f * 2.2)  # It breaks up as it falls.
	for jet in 3:
		var lean: float = (s.lean + (jet - 1) * 0.3) * (0.4 + age)
		var tall: float = top * [0.62, 1.0, 0.74][jet] * (0.85 + 0.15 * sin(s.a * (jet + 2.0)))
		var tone: Color = [Color("#6f9c9c"), Color("#b4d3c9"), Color("#8db7b0")][jet]
		for y in range(0, int(tall), 2):
			var g := y / tall
			var ragged := 0.7 + 0.5 * absf(sin(s.a * 3.0 + y * 0.45 + jet * 2.1))
			var wide: float = s.w * (0.62 - 0.55 * g) * ragged * thin
			if wide < 0.5 and int(y + s.a * 9.0) % 3 != 0:
				continue
			var x := base.x + roundf(lean * y * (0.5 + g))
			var w := maxf(1.0, roundf(wide * 2.0))
			draw_rect(Rect2(x - floorf(w * 0.5), base.y - y - 2, w, 2), tone)
			if jet == 1 and w > 3.0:
				draw_rect(Rect2(x, base.y - y - 2, maxf(1.0, floorf(w * 0.3)), 2), Color("#e9f6ea"))


func _draw_gale(s: Dictionary, f: float) -> void:
	var head := (1.0 - f) * 1.5
	var last := Vector2.INF
	for i in 27:
		var u := head - 0.5 + i * 0.5 / 26.0
		if u < 0.0 or u > 1.0:
			last = Vector2.INF
			continue
		var p := Vector2(minf(u, 0.72) / 0.72 * s.r, sin(u * 6.0 + s.a) * 4.0)
		if u > 0.72:  # The curl.
			var c := (u - 0.72) / 0.28 * 5.2
			var r: float = s.curl * (1.0 - c / 8.0)
			p = Vector2(s.r + sin(c) * r, sin(4.32 + s.a) * 4.0 - s.curl + cos(c) * r)
		p = s.p + Vector2(p.x * s.w, p.y)
		if last != Vector2.INF:
			draw_line(last, p, Color(s.c, 0.75 * sin(float(i) / 26.0 * PI)), 1.0)
		last = p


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
		"bubble":
			if f > 0.14:
				var r: float = s.r * minf(1.0, (1.0 - f) * 2.4)
				draw_arc(s.p + Vector2(0, 0.5), r, PI, TAU, 7, Color(s.c, 0.95), 1.0)
				draw_rect(Rect2((s.p + Vector2(-r * 0.4, -r * 0.7)).round(), Vector2.ONE), Color("#f6ffd8"))
			else:
				for k in 3:
					draw_rect(Rect2((s.p + Vector2((k - 1) * (3.0 + (0.14 - f) * 24.0), -4.0 - (k % 2) * 2.0)).round(), Vector2.ONE), Color(s.c, 0.9))
		"lance":
			_blade(s.p.lerp(s.q, (1.0 - f) * 0.45), s.q, s.w * f, Color(s.c, minf(1.0, f * 1.6)))
			_blade(s.p.lerp(s.q, 0.2 + (1.0 - f) * 0.45), s.q, s.w * f * 0.45, hot)
		"ray":
			var d := Vector2.from_angle(s.a)
			_blade(s.p + d * s.r * (0.12 + 0.6 * grow), s.p + d * s.r * (0.4 + 0.7 * grow), s.w * f * 0.5, Color(s.c, minf(1.0, f * 1.5)), 0.4)
		"plume":
			_draw_plume(s, f)
		"gale":
			_draw_gale(s, f)
		"star":
			for k in 4:
				var d := Vector2.from_angle(s.a + k * PI / 4.0)
				var l: float = s.r * (1.0 if k % 2 == 0 else 0.45) * (0.5 + 0.7 * grow)
				var side: Vector2 = d.orthogonal() * float(s.w) * f * 0.5
				RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),
						PackedInt32Array([0, 1, 2, 0, 2, 3]),
						PackedVector2Array([s.p - d * l, s.p + side, s.p + d * l, s.p - side]), PackedColorArray([hot]))
