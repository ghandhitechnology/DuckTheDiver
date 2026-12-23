class_name Drips
extends Node2D
## Drops that fall from the ceiling, each at its own slow pace, and ring when they land.

@export var width := 600.0
@export var count := 7
@export var random_seed := 1

var _drops: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("lights")
	z_index = 7
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	for i in count:
		_drops.append({"x": (i + r.randf()) * width / count, "y": 0.0, "v": 0.0, "top": 0.0, "to": -1.0,
			"wait": r.randf_range(0.0, 5.0), "every": r.randf_range(2.2, 7.5), "pitch": r.randf_range(0.72, 1.35), "hang": 0.0})
	await get_tree().physics_frame
	await get_tree().physics_frame
	for d in _drops:
		_measure(d)


## Finds the ceiling above and the ground or water below.
func _measure(d: Dictionary) -> void:
	var from := global_position + Vector2(d.x, 0)
	var space := get_world_2d().direct_space_state
	var up := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, -400), 1))
	var down := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 500), 1))
	d.top = up.position.y - global_position.y + 3.0 if up else -120.0
	d.to = down.position.y - global_position.y if down else 200.0
	for w: Sewer in get_tree().get_nodes_in_group("sewer"):
		if w.contains(from.x) and w.global_position.y > from.y:
			d.to = minf(d.to, w.global_position.y - global_position.y)
	d.y = d.top


func _process(dt: float) -> void:
	for d in _drops:
		if d.to < 0.0:
			continue
		if d.wait > 0.0:
			d.wait -= dt
			d.hang = clampf(1.0 - d.wait / 0.7, 0.0, 1.0)
			continue
		d.v += 760.0 * dt
		d.y += d.v * dt
		if d.y >= d.to:
			var at := global_position + Vector2(d.x, d.to)
			if Game.player and absf(at.x - Game.player.global_position.x) < 520.0:
				Game.fx.drops(at, 2, 0.32)
				get_tree().call_group("water", "poke", at.x, 16.0)
				Game.sfx_at("drip", at, -7.0, 0.03, d.pitch)
			d.y = d.top
			d.v = 0.0
			d.wait = d.every * randf_range(0.8, 1.25)
			d.hang = 0.0
	queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	for d in _drops:
		var at := global_position + Vector2(d.x, d.y)
		if d.v > 0.0 and seen.has_point(at):
			Dark.glow(on, at, 16.0, Color("#cfeee4"), 0.35)


func _draw() -> void:
	for d in _drops:
		if d.v > 0.0:
			draw_rect(Rect2(roundf(d.x), roundf(d.y - 3.0), 1, 4), Color("#dff5ea"))
		elif d.hang > 0.0:
			draw_rect(Rect2(roundf(d.x), roundf(d.top), 1, roundf(1.0 + d.hang * 2.0)), Color("#dff5ea"))
