class_name SchoolCoats
extends Node2D
## Small coats, still on their hooks. They swing when you walk past under them.
##
## Its position is the first hook. One letter for every hook: a colour, or a dash if the coat is gone.

const COLORS := {"o": Color("#a07c42"), "t": Color("#4b7480"), "r": Color("#86707a"), "g": Color("#5d7a68"), "b": Color("#566277"), "y": Color("#b8944f")}

@export var coats := "o-tr-g-y"
@export var gap := 19.0

var _coat: Array[Dictionary] = []
var _time := randf() * 20.0
var _swish := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 4
	for i in coats.length():
		if coats[i] == "-":
			continue
		var at := global_position + Vector2(i * gap, 0)
		var tall := 40.0 + (i * 7 % 3) * 5.0
		var strips: Array[Rope] = []
		for k in 4:
			strips.append(Rope.new(at + Vector2((k - 1.5) * 4.6, absf(k - 1.5) * 2.0), tall, 5))
		_coat.append({"at": at, "c": COLORS[coats[i]], "s": strips, "hood": i % 3 == 0, "scarf": i % 4 == 2})


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for c in _coat:
		for s: Rope in c.s:
			for i in range(1, s.points.size()):
				var d := s.points[i] - at
				if d.length() < radius * 1.6:
					s.push(i, (d.normalized() + dir * 1.2) * power * 0.9 * (1.0 - d.length() / (radius * 1.6)))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 560.0 or absf(duck.global_position.y - global_position.y) > 300.0:
		return
	_time += dt
	_swish -= dt
	for c in _coat:
		for k in 4:
			var s: Rope = c.s[k]
			for i in range(1, 5):
				s.push(i, Vector2(sin(_time * 0.9 + c.at.x) * 0.0016 * i, 0))
				var d := s.points[i] - duck.center()
				if d.length() < 15.0:
					s.push(i, Vector2(duck.velocity.x * dt * 0.09 + signf(d.x) * 0.014, 0))
					if _swish <= 0.0 and absf(duck.velocity.x) > 50.0:
						_swish = 0.45
						Game.sfx_at("cloth", s.points[i], -15.0, 0.15, 0.85)
			s.tick(dt, c.at + Vector2((k - 1.5) * 4.6, absf(k - 1.5) * 2.0), 640.0, 2.6)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(-global_position)
	for c in _coat:
		var base: Color = c.c
		var s: Array = c.s
		if c.hood:
			draw_circle(s[1].points[0] + Vector2(2, 0), 5.0, base.darkened(0.42))
		for q: Array in [[0, -1.0], [3, 1.0]]:  # Empty sleeves.
			var p: PackedVector2Array = s[q[0]].points
			var out := Vector2(q[1] * 3.4, 0)
			draw_line(p[0] + Vector2(0, 2), p[1] + out, base.darkened(0.36), 5.0)
			draw_line(p[1] + out, p[2] + out + Vector2(0, 5), base.darkened(0.3), 5.0)
			draw_line(p[2] + out + Vector2(-2, 7), p[2] + out + Vector2(3, 7), base.lightened(0.1), 1.0)
		for k in 3:
			var a: PackedVector2Array = s[k].points
			var b: PackedVector2Array = s[k + 1].points
			for i in 4:
				var tone := base.darkened([0.26, 0.1, 0.0][k] + 0.04 * i + 0.24 * (b[i + 1] - a[i + 1]).angle())
				var more := Vector2(1.4 * i * (k - 1), 0)
				RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
						PackedVector2Array([a[i] + more, b[i] + more, b[i + 1] + more, a[i + 1] + more]), PackedColorArray([tone]))
			draw_line(a[4], b[4], base.darkened(0.5), 1.0)
		var m: PackedVector2Array = s[2].points  # Buttons, all of them done up.
		for i in 4:
			draw_rect(Rect2((m[i].lerp(m[i + 1], 0.6) + Vector2(-2, 0)).round(), Vector2(2, 2)), Color("#d5b875"))
		draw_line(s[0].points[0], s[3].points[0], base.lightened(0.24), 1.0)
		if c.scarf:
			draw_line(s[1].points[0], s[1].points[3] + Vector2(-1, 0), Color("#c4c3bf"), 3.0)
			draw_line(s[1].points[2], s[1].points[3] + Vector2(-1, 0), Color("#86707a"), 3.0)
