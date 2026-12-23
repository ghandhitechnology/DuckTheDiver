class_name Curtain
extends Node2D
## Cloth on a rail. It breathes with the warm air, billows when you open the umbrella and parts
## when you fly through it. Its position is the left end of the rail.

const COLORS := {"ochre": Color("#a07c42"), "teal": Color("#4b7480"), "rose": Color("#86707a"), "green": Color("#5d7a68")}

@export var width := 40.0
@export var length := 96.0
@export_enum("ochre", "teal", "rose", "green") var color := "ochre"
@export var torn := 0.0  ## Up to 1. Some strips are shorter than they were.

var _strips: Array[Rope] = []
var _time := randf() * 20.0
var _swish := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 9
	var n := maxi(3, int(width / 8.0))
	var r := RandomNumberGenerator.new()
	r.seed = int(global_position.x * 3.0 + global_position.y)
	for i in n:
		_strips.append(Rope.new(global_position + Vector2(i * width / (n - 1), 0), length * (1.0 - torn * r.randf() * 0.6), 6))


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for s in _strips:
		for i in range(1, s.points.size()):
			var d := s.points[i] - at
			if d.length() < radius * 1.7:
				s.push(i, (d.normalized() + dir * 1.3) * power * 1.1 * (1.0 - d.length() / (radius * 1.7)))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 420.0:
		return
	_time += dt
	_swish -= dt
	for k in _strips.size():
		var s := _strips[k]
		var air := Game.wind_at(s.points[3] + Vector2(18, 0)) + Game.wind_at(s.points[3] - Vector2(18, 0))
		for i in range(1, s.points.size()):
			var f := float(i) / s.points.size()
			s.push(i, Vector2(sin(_time * 1.1 + k * 0.5) * 0.0022, 0) * f)
			s.push(i, Vector2(sin(_time * 7.0 + i * 0.8 + k * 0.4) * 0.00022 * absf(air.y), air.y * 0.00016) * f)
			var d := s.points[i] - duck.center()
			if d.length() < 13.0:
				s.push(i, Vector2(duck.velocity.x * dt * 0.07 + signf(d.x) * 0.012, 0))
				if _swish <= 0.0 and duck.velocity.length() > 60.0:
					_swish = 0.5
					Game.sfx_at("cloth", s.points[i], -13.0, 0.15)
		s.tick(dt, global_position + Vector2(k * width / (_strips.size() - 1), 0), 640.0, 2.4)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(-global_position)
	var base: Color = COLORS[color]
	draw_line(global_position + Vector2(-5, -1), global_position + Vector2(width + 5, -1), Color("#1d2733"), 2.0)
	for k in _strips.size() - 1:
		var a := _strips[k].points
		var b := _strips[k + 1].points
		# Folds: the closer two strips hang, the deeper the shadow between them.
		for i in a.size() - 1:
			var gap := absf(b[i].x - a[i].x) / (width / (_strips.size() - 1))
			var c := base.darkened(clampf(0.5 - gap * 0.3 + (0.12 if k % 2 else 0.0), 0.05, 0.6))
			var pts := PackedVector2Array([a[i], b[i], b[i + 1], a[i + 1]])
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), pts, PackedColorArray([c]))
		draw_line(a[-1], b[-1], base.darkened(0.55), 1.0)
		draw_line(a[0], a[2], base.lightened(0.12), 1.0)
