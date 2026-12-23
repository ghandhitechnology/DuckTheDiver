class_name Cable
extends Node2D
## A loose cable hanging from the ceiling. It swings when you brush past. Most of them are cables.

@export var length := 74.0
@export var color := Color("#33464a")

var rope: Rope
var _time := randf() * 20.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 9
	rope = Rope.new(global_position, length, 9)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in range(1, rope.points.size()):
		var d := rope.points[i] - at
		if d.length() < radius * 1.4:
			rope.push(i, (d.normalized() + dir) * power * 2.4 * (1.0 - d.length() / (radius * 1.4)))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 420.0:
		return
	_time += dt
	for i in range(3, rope.points.size()):
		if rope.points[i].distance_to(duck.center()) < 12.0:
			rope.push(i, Vector2(duck.velocity.x * dt * 0.7, 0))
	rope.push(rope.points.size() - 1, Vector2(sin(_time * 0.7) * 0.012, 0))
	rope.tick(dt, global_position)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(-global_position)
	Rope.paint(self, rope.points, 2.0, color)
	var end := rope.tip()  # Frayed copper.
	for x in [-1.5, 0.0, 1.5]:
		draw_line(end, end + Vector2(x, 4), Color("#b87a4a"), 1.0)
