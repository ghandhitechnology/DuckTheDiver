class_name FlatMan
extends Node2D
## M., who sat down to wait for his daughter's dog and turned the radio up. He is still holding the
## lead. Its position is the floor under the middle of his chair.

const PICTURE := preload("res://art/flat_father.png")
const HAND := Vector2(51, -36)
const LEATHER := Color("#8a5232")

var _lead: Rope
var _time := 0.0


func _ready() -> void:
	z_index = -5
	modulate = Color(1.1, 1.0, 0.88)  # Lamplight.
	add_to_group("airy")
	_lead = Rope.new(global_position + HAND, 58.0, 12)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in range(1, _lead.points.size()):
		var d := _lead.points[i] - at
		if d.length() < radius:
			_lead.push(i, (d.normalized() + dir) * power * 0.5 * (1.0 - d.length() / radius))


func _physics_process(dt: float) -> void:
	_time += dt
	var duck := Game.player
	var floor_y := global_position.y - 1.0
	for i in range(1, _lead.points.size()):
		_lead.push(i, Vector2(sin(_time * 0.9 + i * 0.5) * 0.002, 0))
		if duck and _lead.points[i].distance_to(duck.center()) < 12.0:
			_lead.push(i, Vector2(duck.velocity.x * dt * 0.05, 0))
	_lead.tick(dt, global_position + HAND, 620.0, 2.6)
	for i in range(1, _lead.points.size()):  # The rest of it lies on the floor, going the way of the door.
		if _lead.points[i].y > floor_y:
			_lead.points[i] = Vector2(_lead.points[i].x + dt * 4.0 * float(i - 6 < 5 and _lead.points[-1].x < global_position.x + 84.0), floor_y)
	queue_redraw()


func _draw() -> void:
	draw_texture(PICTURE, Vector2(-60, -121))
	var p := _lead.points
	for i in p.size() - 1:
		draw_line(p[i] - global_position + Vector2(0, 1), p[i + 1] - global_position + Vector2(0, 1), Color("#3a2118"), 2.0)
	for i in p.size() - 1:
		draw_line(p[i] - global_position, p[i + 1] - global_position, LEATHER, 1.0)
	draw_rect(Rect2((p[-1] - global_position).round() + Vector2(-1, -2), Vector2(4, 3)), Color("#c4ced0"))  # The clip that belongs on a collar.
	draw_arc(HAND + Vector2(-1, 0), 3.0, 0.0, TAU, 8, LEATHER, 1.0)
