class_name Critter
extends Node2D
## Something small to eat. Walk into it. The bigger animals like them too, and when the siren of the
## swamp sounds, beetles dig themselves in and moths sit down under a leaf.

@export_enum("beetle", "moth", "glowworm") var kind := "beetle"
@export var roam := 60.0
@export var regrow := 14.0

var _home := Vector2.ZERO
var _t := 0.0
var _gone := 0.0
var _push := Vector2.ZERO
var _dir := 1.0
var _hidden := 0.0  ## 1 when it is dug in, or sits under its leaf.
var _scared := 0.0


func _ready() -> void:
	add_to_group("airy")
	if kind == "glowworm":
		add_to_group("lights")
	else:
		add_to_group("small")
	_home = global_position
	_t = randf() * 10.0
	z_index = 4


## True while it can be found and eaten.
func there() -> bool:
	return visible and _gone <= 0.0 and _hidden < 0.5


## Another animal got it. It is back after a while, like when the duck eats it.
func eaten() -> void:
	_gone = regrow
	visible = false


## Something big is right behind it.
func scare(from: Vector2) -> void:
	_scared = 0.7
	_dir = signf(global_position.x - from.x) if global_position.x != from.x else _dir


func on_burst(center: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - center
	if _gone <= 0.0 and d.length() < radius:
		_push += (d.normalized() + dir) * power * 120.0


func shine(on: Node2D, seen: Rect2) -> void:
	if _gone <= 0.0 and seen.has_point(global_position):
		var beat := 0.75 + 0.25 * sin(_t * 1.6)
		Dark.glow(on, global_position, 44.0, Color("#6fd8ff"), 0.55 * beat)
		Dark.glow(on, global_position, 11.0, Color("#c4f4ff"), 1.1 * beat)


func _process(dt: float) -> void:
	if _gone > 0.0:
		_gone -= dt
		if _gone <= 0.0:
			global_position = _home
		visible = _gone <= 0.0
		return
	_t += dt
	_scared -= dt
	if Game.siren or _hidden > 0.0:
		var hide := Game.siren and kind != "glowworm" and get_tree().current_scene is SwampRoom
		_hidden = move_toward(_hidden, 1.0 if hide else 0.0, dt * (1.6 if hide else 0.5))
	if _hidden > 0.0:
		_dig_in(dt)
		return
	if kind == "glowworm":  # Clings to the wall and sways a little.
		global_position = _home + Vector2(sin(_t * 0.5) * 2.0, sin(_t * 0.8) * 1.5)
	elif kind == "beetle":
		if absf(global_position.x - _home.x) > roam:
			_dir = signf(_home.x - global_position.x)
		var walking := fmod(_t, 3.0) < 2.0
		var speed := 46.0 if _scared > 0.0 else (16.0 if walking else 0.0)
		global_position.x += (_dir * speed + _push.x) * dt
		global_position.y = minf(_home.y, global_position.y + _push.y * dt)
	else:
		var goal := _home + Vector2(sin(_t * 0.9) * roam, sin(_t * 1.7) * 14.0 + sin(_t * 9.0) * 3.0)
		global_position += ((goal - global_position) * 2.2 + _push + Game.wind_at(global_position) * 0.4) * dt
	_push = _push.move_toward(Vector2(0, 60.0 if kind == "beetle" else 0.0), 260.0 * dt)
	_feed_duck()
	queue_redraw()


func _dig_in(dt: float) -> void:
	_push = Vector2.ZERO
	if kind == "moth":  # Down to where its leaf is.
		global_position = global_position.lerp(_home + Vector2(0, 10), 1.0 - pow(0.02, dt))
	_feed_duck()
	queue_redraw()


func _feed_duck() -> void:
	var duck := Game.player
	if duck and duck.hp > 0 and duck.food < Duckling.MAX_FOOD and duck.center().distance_to(global_position) < 14.0:
		duck.feed(1)
		_gone = regrow
		visible = false


func _draw() -> void:
	if kind == "glowworm":
		for i in 4:
			var p := Vector2(-4.0 + i * 2.6, sin(_t * 1.7 + i * 0.9) * 1.3).round()
			draw_rect(Rect2(p, Vector2(3, 3)), [Color("#2f8fb8"), Color("#5cc8ee"), Color("#a4ecff"), Color("#eafcff")][i])
	elif _hidden > 0.0 and kind == "beetle":  # Only its back shows, and that shivers.
		var down := roundf(_hidden * 3.0)
		var shiver := roundf(sin(_t * 41.0) * 0.6)
		draw_rect(Rect2(-3 + shiver, -4 + down, 6, 4 - down), Color("#3aa28a"))
		draw_rect(Rect2(-2 + shiver, -5 + down, 4, 1), Color("#8fe3bd"))
		draw_rect(Rect2(-5, -1, 3, 1), Color("#6f7a52"))
		draw_rect(Rect2(3, -1, 3, 1), Color("#6f7a52"))
	elif _hidden > 0.0 and kind == "moth":
		var shiver := roundf(sin(_t * 37.0) * 0.6)
		draw_rect(Rect2(-1 + shiver, -1, 2, 3), Color("#d8b870"))
		draw_line(Vector2(-7, -3), Vector2(1, -5), Color("#7b8450"), 2.0)
		draw_line(Vector2(1, -5), Vector2(7, -2), Color("#506a49"), 2.0)
	elif kind == "beetle":
		var leg := int(_t * 10.0) % 2
		draw_rect(Rect2(-3, -4, 6, 3), Color("#3aa28a"))
		draw_rect(Rect2(-2, -5, 4, 1), Color("#8fe3bd"))
		draw_rect(Rect2(3.0 * _dir - 1.0, -3, 2, 2), Color("#173039"))
		for x in [-2, 0, 2]:
			draw_rect(Rect2(x + (leg if x == 0 else -leg * 0.5), -1, 1, 1), Color("#173039"))
	else:
		var up := int(_t * 14.0) % 2 == 0
		draw_rect(Rect2(-1, -1, 2, 2), Color("#fff4c4"))
		draw_rect(Rect2(-4, -3 if up else 0, 3, 2), Color("#ffe08a", 0.9))
		draw_rect(Rect2(1, -3 if up else 0, 3, 2), Color("#ffe08a", 0.9))
