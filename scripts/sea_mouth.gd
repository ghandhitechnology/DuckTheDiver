class_name SeaMouth
extends Node2D
## Where the pipe ends: a round, barred opening onto the ocean. The first real daylight since the
## swamp. Its position is the middle of the opening.

@export var radius := 104.0
@export var sound := "above_sea"

const BARS := preload("res://art/pipe_bars.png")
const SKY: Array[Color] = [Color("#5f9fc0"), Color("#86bdd0"), Color("#b4d9da"), Color("#e2efdb"), Color("#fbf3d2")]
const SEA: Array[Color] = [Color("#d9eee0"), Color("#7fbfca"), Color("#4a93ad"), Color("#2f6f8e"), Color("#23566f")]

var _time := 0.0
var _birds: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("lights")
	add_to_group("safe_light")
	z_index = -7
	for i in 9:  # A thin V, very far away.
		_birds.append({"x": absf(i - 4) * 5.0, "y": (i - 4) * 3.2, "w": randf() * TAU})
	if not Game.muted:
		var p := AudioStreamPlayer2D.new()
		p.stream = Game.loop(sound)
		p.volume_db = -3.0
		p.max_distance = 1000.0
		p.attenuation = 1.7
		add_child(p)
		p.play()


func covers(p: Vector2) -> bool:
	return p.x > global_position.x - 330.0


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	if seen.end.x < global_position.x - 640.0:
		return
	var p := 0.95 + 0.05 * sin(_time * 0.9)
	var sway := sin(_time * 0.5) * 6.0
	Dark.beam(on, global_position + Vector2(-92, 14), global_position + Vector2(-430, 122 + sway), radius * 1.9, radius * 2.7, Color("#bfe6f2"), 0.72 * p, 0.0)
	Dark.beam(on, global_position + Vector2(-96, 0), global_position + Vector2(-560, 60 + sway), radius * 1.0, radius * 1.3, Color("#fff0c8"), 0.34 * p, 0.0)
	Dark.glow(on, global_position, radius * 2.7, Color("#cfeef5"), 0.62 * p)
	Dark.glow(on, global_position, radius * 1.5, Color("#ffffff"), 0.4)
	Dark.beam(on, global_position + Vector2(-10, 100), global_position + Vector2(-240, 190), 260.0, 200.0, Color("#8fd0e6"), 0.6 * p, 0.0)


func _draw() -> void:
	if get_global_transform_with_canvas().origin.x > 660.0 + radius:
		return
	var horizon := 14.0
	for i in range(int(-radius), int(radius) + 1, 2):  # Row by row, cut to a circle.
		var half := roundf(sqrt(maxf(0.0, radius * radius - i * i)))
		var c: Color
		if i < horizon:
			var f := clampf((i + radius) / (radius + horizon), 0.0, 0.999) * 4.0
			c = SKY[int(f)].lerp(SKY[int(f) + 1], snappedf(fposmod(f, 1.0), 0.25))
		else:
			var f := clampf((i - horizon) / (radius - horizon), 0.0, 0.999) * 4.0
			c = SEA[int(f)].lerp(SEA[int(f) + 1], snappedf(fposmod(f, 1.0), 0.25))
		draw_rect(Rect2(-half, i, half * 2.0, 2), c)
	for r: float in [15.0, 11.0]:  # A low sun and its path over the water.
		draw_circle(Vector2(26, horizon - 13), r, Color("#fff6d6") if r < 12.0 else Color("#ffe9ae", 0.7))
	for i in 15:
		var y := horizon + 3.0 + i * 5.6
		var wide := (5.0 + i * 1.5) * (0.6 + 0.4 * sin(_time * 2.0 + i * 1.7))
		draw_rect(Rect2(roundf(26 - wide + sin(_time * 1.3 + i) * 3.0), roundf(y), roundf(wide * 2.0), 1 + int(i > 7)), Color("#fff3cf", 0.8))
	var flock := Vector2(-52.0 + fposmod(_time * 1.5, 110.0), -44.0 - fposmod(_time * 1.5, 110.0) * 0.12)
	for b in _birds:
		var up := sin(_time * 5.0 + b.w) * 1.6
		var p: Vector2 = flock + Vector2(-b.x, b.y)
		if p.length() < radius - 10.0:
			draw_line(p.round(), (p + Vector2(-3, -up)).round(), Color("#36586a"), 1.0)
			draw_line(p.round(), (p + Vector2(3, -up)).round(), Color("#36586a"), 1.0)
	# The thick wall around the opening, lit on its lower lip, and the bars.
	for k in 4:
		draw_arc(Vector2.ZERO, radius + 2.0 + k * 3.5, 0, TAU, 72, [Color("#1b2a30"), Color("#33484c"), Color("#4f6965"), Color("#2b3c40")][k], 4.0)
	draw_arc(Vector2.ZERO, radius + 0.5, 0.35, PI - 0.35, 40, Color("#e6f3e4"), 1.0)
	var x := -radius + 14.0
	while x < radius:
		var half := sqrt(maxf(0.0, radius * radius - x * x))
		draw_rect(Rect2(x - 3, -half, 6, half * 2.0), Color("#1c2529"))
		draw_rect(Rect2(x + 2, -half, 1, half * 2.0), Color("#a87a58"))
		x += 26.0
	for y: float in [-46.0, 46.0]:
		var half := sqrt(radius * radius - y * y)
		draw_rect(Rect2(-half, y - 3, half * 2.0, 6), Color("#1c2529"))
		draw_rect(Rect2(-half, y - 3, half * 2.0, 1), Color("#a87a58"))
