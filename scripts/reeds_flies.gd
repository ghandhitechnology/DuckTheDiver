class_name ReedsFlies
extends Node2D
## Dragonflies that rest on the tips of the reeds. They have six wings, which is two too many. Come close
## and all of them are up at once. After a while each one finds another tip.
##
## Its position is the middle of the ground they rest over.

const TONES: Array[Color] = [Color("#4fb0a0"), Color("#d08a3c"), Color("#5f8fd0")]

@export var count := 5
@export var width := 90.0
@export var tall := 34.0
@export var random_seed := 1

var _flies: Array[Dictionary] = []
var _time := 0.0
var _quiet := 0.0
var _hidden := false
var _left := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 12
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	for i in count:
		var tip := Vector2((i + r.randf()) / count * width - width * 0.5, -tall * r.randf_range(0.7, 1.15))
		_flies.append({"tip": tip, "p": tip, "v": Vector2.ZERO, "up": 0.0, "tone": r.randi() % 3, "w": r.randf() * TAU, "way": 1.0 if r.randf() < 0.5 else -1.0, "goal": tip})


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for f in _flies:
		var d: Vector2 = global_position + f.p - at
		if d.length() < radius * 1.5:
			_scare(f, (d.normalized() + dir) * 150.0 * power)


func _scare(f: Dictionary, push: Vector2) -> void:
	if f.up <= 0.0 and _quiet < 0.0:
		_quiet = 0.3
		Game.sfx_at("reeds_wings", global_position + f.p, -14.0, 0.15)
	f.up = randf_range(2.6, 5.5)
	f.v += push


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 480.0:
		return
	dt = minf(dt, 0.033)
	_time += dt
	_quiet -= dt
	if Game.siren and not _hidden:  # They know before you do.
		for f in _flies:
			_scare(f, Vector2(randf_range(-60, 60), -130))
		_left = 1.6
	_hidden = Game.siren
	_left -= dt
	visible = not _hidden or _left > 0.0
	var at := duck.center() - global_position
	for f in _flies:
		var d: Vector2 = f.p - at
		if f.up <= 0.0:
			f.p = f.tip + Vector2(sin(_time * 1.5 + f.w) * 1.5, 0)
			if d.length() < 40.0 and duck.velocity.length() > 24.0:
				_scare(f, d.normalized() * 90.0 + Vector2(0, -80))
			continue
		f.up -= dt
		if fmod(_time * 1.4 + f.w, 1.0) < dt * 1.4:  # They dart, stand still, and dart again.
			f.goal = Vector2(randf_range(-0.8, 0.8) * width, -tall - randf_range(8, 74))
		var goal: Vector2 = f.goal if f.up > 0.7 else f.tip
		if d.length() < 34.0:
			goal = f.p + d.normalized() * 60.0
		f.v += ((goal - f.p) * 26.0 - f.v * 7.0) * dt
		f.p += f.v * dt
		if absf(f.v.x) > 12.0:
			f.way = signf(f.v.x)
		if f.up <= 0.0 and f.p.distance_to(f.tip) > 6.0:
			f.up = 0.2
	queue_redraw()


func _draw() -> void:
	for f in _flies:
		var p: Vector2 = f.p.round()
		var tone: Color = TONES[f.tone]
		var way: float = f.way
		if f.up > 0.0:
			var beat := int(_time * 34.0 + f.w * 5.0) % 2
			for k in 3:
				var root := p + Vector2(way * (1.0 - k * 1.5), -1)
				draw_line(root, root + Vector2(-way * (1.0 + k), -4.0 if (beat + k) % 2 == 0 else 2.0), Color(0.93, 0.98, 0.9, 0.55), 1.0)
		else:
			for k in 3:
				draw_line(p + Vector2(way * (1.0 - k * 1.5), -1), p + Vector2(way * (1.0 - k * 1.5) - way * 3.0, -3.0 + k), Color(0.93, 0.98, 0.9, 0.6), 1.0)
		draw_line(p + Vector2(way * 2.0, 0), p + Vector2(-way * 6.0, 1.0 if f.up <= 0.0 else 0.0), tone, 1.0)
		draw_rect(Rect2(p + Vector2(way * 2.0 - 1.0, -1), Vector2(2, 2)), tone.lightened(0.3))
