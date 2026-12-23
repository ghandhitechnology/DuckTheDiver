class_name Watchers
extends Node2D
## Eyes in the dark. They open where nothing shines, follow the duck, and go out when it comes
## close. Nobody ever sees what they belong to.

@export var size := Vector2(600, 120)
@export var pairs := 8
@export var random_seed := 1
@export var bold := false  ## Opens all of them at once, however close the duck is.

var _eyes: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	add_to_group("lights")
	add_to_group("watchers")
	z_index = -8
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	for i in pairs:
		_eyes.append({"p": Vector2(r.randf(), r.randf()) * size, "gap": r.randf_range(3.0, 7.0), "big": r.randf() < 0.3,
			"open": 0.0, "wait": r.randf_range(1.0, 7.0), "stay": 0.0, "blink": r.randf_range(1.0, 5.0), "tilt": r.randf_range(-1.0, 1.0)})


func _process(dt: float) -> void:
	_time += dt
	var duck := Game.player
	if duck == null or absf(global_position.x + size.x * 0.5 - duck.global_position.x) > size.x * 0.5 + 460.0:
		return
	for e in _eyes:
		var at: Vector2 = global_position + e.p
		var far := at.distance_to(duck.center())
		var goal := 0.0
		if bold:
			goal = 1.0 if far > 26.0 else 0.0
		else:
			e.wait -= dt
			if e.wait < 0.0 and far > 120.0 and far < 330.0 and not Game.is_lit(at):
				e.stay = randf_range(2.5, 6.5)
				e.wait = e.stay + randf_range(3.0, 11.0)
			e.stay -= dt
			if far < 96.0 and e.stay > 0.0:  # Too close. Gone.
				e.stay = 0.0
				if randf() < 0.5:
					Game.sfx_at("skitter", at, -9.0, 0.2)
			goal = 1.0 if e.stay > 0.0 else 0.0
		e.blink -= dt
		if e.blink < 0.0:
			e.blink = randf_range(1.4, 5.5)
		if e.blink < 0.1:
			goal = 0.0
		e.open = move_toward(e.open, goal, dt * (9.0 if goal < e.open else 2.2))
	queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	for e in _eyes:
		var at: Vector2 = global_position + e.p
		if e.open > 0.05 and seen.has_point(at):
			Dark.glow(on, at, 17.0 if e.big else 13.0, Color("#e9f3c4"), 1.5 * e.open)


func _draw() -> void:
	var duck := Game.player
	for e in _eyes:
		if e.open < 0.05 or duck == null:
			continue
		var look: Vector2 = (duck.center() - global_position - e.p).normalized()
		for side: float in [-1.0, 1.0]:
			var p: Vector2 = (e.p + Vector2(side * e.gap * 0.5, side * e.tilt) + look * 1.2).round()
			var w := 3.0 if e.big else 2.0
			var h := maxf(1.0, roundf((3.0 if e.big else 2.0) * e.open))
			draw_rect(Rect2(p - Vector2(w, h) * 0.5, Vector2(w, h)), Color("#f3f7d2"))
			if e.big and h > 2.0:
				draw_rect(Rect2((p + look * 0.6 - Vector2(0.5, 0.5)).round(), Vector2.ONE), Color("#141a12"))
