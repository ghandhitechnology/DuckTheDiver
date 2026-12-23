class_name YardWash
extends Node2D
## A washing line with clothes still on it. With `to` at zero its other end has come loose and it
## hangs straight down. Thirty years of rain, and it is all still very clean.

const COLORS := {"w": Color("#c9c7bd"), "o": Color("#a07c42"), "t": Color("#4b7480"), "r": Color("#86707a"), "g": Color("#5d7a68")}

@export var to := Vector2(300, 0)
@export var slack := 1.06
@export var length := 260.0  ## Only for a line that hangs down.
@export var points := 12
## One letter for every piece, from the start of the line: s(ock), h (shirt), p (trousers), d (dress), b (sheet), then its colour.
@export var pieces: PackedStringArray = ["hw", "sr", "sr", "pt", "bw", "do"]

var line: Rope
var _cloth: Array[Dictionary] = []
var _time := randf() * 30.0
var _flap := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 3
	var loose := to == Vector2.ZERO
	line = Rope.new(global_position, length if loose else to.length() * slack, points)
	if not loose:  # It has been hanging there for a long time.
		for i in points:
			var f := i / float(points - 1)
			line.points[i] = global_position + to * f + Vector2(0, sin(f * PI) * to.length() * sqrt(maxf(0.0, slack - 1.0)) * 0.6)
		line._was = line.points.duplicate()
	for k in pieces.size():
		var kind := pieces[k][0]
		var tall: float = {"s": 15.0, "h": 30.0, "p": 40.0, "d": 38.0, "b": 58.0}[kind]
		var wide: float = {"s": 6.0, "h": 24.0, "p": 18.0, "d": 24.0, "b": 46.0}[kind]
		var strips: Array[Rope] = []
		for i in (2 if kind == "s" else (6 if kind == "b" else 4)):
			strips.append(Rope.new(global_position, tall, 5 if tall > 20.0 else 3))
		var at := (k + 0.7) / (pieces.size() + 0.4)
		for s in strips:
			for i in s.points.size():
				s.points[i] += _on_line(at) - global_position
			s._was = s.points.duplicate()
		_cloth.append({"k": kind, "c": COLORS[pieces[k][1]], "at": at, "w": wide, "s": strips, "air": Vector2.ZERO})


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for c in _cloth:
		for s: Rope in c.s:
			for i in range(1, s.points.size()):
				var d := s.points[i] - at
				if d.length() < radius * 1.6:
					s.push(i, (d.normalized() + dir) * power * 1.3 * (1.0 - d.length() / (radius * 1.6)))


func _on_line(f: float) -> Vector2:
	var q := clampf(f, 0.0, 0.999) * (line.points.size() - 1)
	return line.points[int(q)].lerp(line.points[int(q) + 1], fmod(q, 1.0))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	var middle := global_position + (to * 0.5 if to != Vector2.ZERO else Vector2(0, length * 0.5))
	if duck == null or absf(duck.global_position.x - middle.x) > 420.0 + absf(to.x) * 0.5 or absf(duck.global_position.y - middle.y) > 460.0:
		return
	_time += dt
	_flap -= dt
	var gust := 0.5 + 0.5 * sin(_time * 0.37) * sin(_time * 0.83 + 1.0)
	var span := to.length() if to != Vector2.ZERO else length
	for i in range(1, line.points.size()):
		line.push(i, Vector2(sin(_time * 1.3 + i * 0.4) * 0.006 * gust, 0))
		if line.points[i].distance_to(duck.center()) < 13.0:
			line.push(i, Vector2(duck.velocity.x * dt * 0.16, 0))
	line.tick(dt, global_position, 620.0, 1.4, global_position + to if to != Vector2.ZERO else Vector2.INF)
	for c in _cloth:
		var n: int = c.s.size()
		for k in n:
			var s: Rope = c.s[k]
			var side: float = (k / float(n - 1) - 0.5) * c.w
			var hold := _on_line(c.at + side / span) if to != Vector2.ZERO else _on_line(c.at) + Vector2(side * 0.5, absf(side) * 0.5)
			var air := Game.wind_at(hold) if k == 0 else Vector2.ZERO
			c.air = air if k == 0 else c.air
			for i in range(1, s.points.size()):
				var f := float(i) / s.points.size()
				s.push(i, Vector2(0.0025 + 0.011 * gust * sin(_time * 3.1 + i * 0.7 + k * 0.35 + c.at * 9.0), -0.002 * gust) * f)
				s.push(i, (c.air as Vector2) * 0.0002 * f * (1.0 + 0.5 * sin(_time * 9.0 + k)))
				var d := s.points[i] - duck.center()
				if d.length() < 14.0:
					s.push(i, Vector2(duck.velocity.x * dt * 0.1 + signf(d.x) * 0.02, 0))
					if _flap <= 0.0 and duck.velocity.length() > 60.0:
						_flap = 0.5
						Game.sfx_at("cloth", s.points[i], -12.0, 0.15, 1.1)
			s.tick(dt, hold, 560.0, 2.2)
	queue_redraw()


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), PackedVector2Array([a, b, c, d]), PackedColorArray([color]))


func _draw() -> void:
	draw_set_transform(-global_position)
	for c in _cloth:
		var base: Color = c.c
		var s: Array = c.s
		var last := s.size() - 1
		for k in last:
			var a: PackedVector2Array = s[k].points
			var b: PackedVector2Array = s[k + 1].points
			for i in a.size() - 1:
				if c.k == "p" and k == 1 and i > 0:
					continue  # Two legs.
				var fold := (b[i + 1] - a[i + 1]).angle()
				var tone := base.darkened(clampf(0.16 + 0.1 * (k % 2) + fold * 0.3 + 0.05 * i, 0.02, 0.5))
				_quad(a[i], b[i], b[i + 1], a[i + 1], tone)
			draw_line(a[-1], b[-1], base.darkened(0.45), 1.0)
			draw_line(a[0], b[0], base.lightened(0.18), 1.0)
		if c.k == "h":  # Sleeves.
			for q: Array in [[0, -1.0], [last, 1.0]]:
				var p: PackedVector2Array = s[q[0]].points
				_quad(p[0], p[1], p[2] + Vector2(q[1] * 7.0, 3), p[1] + Vector2(q[1] * 8.0, 2), base.darkened(0.28))
		elif c.k == "d":  # A wide skirt.
			var p: PackedVector2Array = s[0].points
			var q: PackedVector2Array = s[last].points
			_quad(p[2], p[3], p[4] + Vector2(-6, 0), p[3] + Vector2(-3, 0), base.darkened(0.3))
			_quad(q[2], q[3], q[4] + Vector2(6, 0), q[3] + Vector2(3, 0), base.darkened(0.12))
		elif c.k == "s":
			var p: PackedVector2Array = s[last].points
			draw_line(p[-1], p[-1] + Vector2(5, 1), base.darkened(0.1), 4.0)
		for k: int in [0, last]:
			var p: Vector2 = s[k].points[0].round()
			draw_rect(Rect2(p + Vector2(-1, -3), Vector2(2, 5)), Color("#b9936e"))
	for i in line.points.size() - 1:
		draw_line(line.points[i], line.points[i + 1], Color("#c4c3bf", 0.85), 1.0)
