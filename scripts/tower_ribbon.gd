class_name TowerRibbon
extends Node2D
## Strips of cloth that somebody tied to the railing to see where the wind comes from. They know about every
## gust almost a second before you do.
##
## Its position is the knot.

const TONES: Array[Color] = [Color("#d2c89e"), Color("#c49a4a"), Color("#4d8289")]

@export var long := 34.0
@export var strips := 2

var _ropes: Array[Rope] = []
var _gusts: Array[Node] = []
var _flap := 0.0


func _ready() -> void:
	z_index = 7
	add_to_group("airy")
	for i in strips:
		_ropes.append(Rope.new(global_position, long * (1.0 - i * 0.24), 7))


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for r in _ropes:
		for i in range(1, r.points.size()):
			var d := r.points[i] - at
			if d.length() < radius * 1.4:
				r.push(i, (d.normalized() + dir) * power * (1.0 - d.length() / (radius * 1.4)))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.y - global_position.y) > 330.0:
		return
	if _gusts.is_empty():
		_gusts = get_tree().get_nodes_in_group("tower_gusts")
	var air := Vector2(14.0 * sin(Game.time * 0.9 + global_position.y), 0)
	for g: TowerGust in _gusts:
		air += g.seen_at(global_position)
	_flap -= dt * air.length()
	if _flap < 0.0 and air.length() > 90.0:
		_flap = randf_range(60, 220)
		Game.sfx_at("tower_flag", global_position, -17.0, 0.2, 1.2)
	for k in _ropes.size():
		var r := _ropes[k]
		for i in range(1, r.points.size()):
			var f := float(i) / r.points.size()
			r.push(i, (air * 0.00042 + air.orthogonal() * 0.0002 * sin(Game.time * 23.0 + i * 1.3 + k)) * f)
		r.tick(dt, global_position + Vector2(0, k * 2.0), 420.0, 2.4)
	queue_redraw()


func _draw() -> void:
	for k in _ropes.size():
		var p := _ropes[k].points
		for i in p.size() - 1:
			draw_line(p[i] - global_position, p[i + 1] - global_position, TONES[k % 3].darkened(0.12 * (i % 2)), 3.0 if i < 4 else 2.0)
	draw_rect(Rect2(-2, -2, 4, 4), Color("#3f5458"))
