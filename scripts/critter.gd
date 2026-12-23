class_name Critter
extends Node2D
## Something small to eat. Walk into it.

@export_enum("beetle", "moth") var kind := "beetle"
@export var roam := 60.0
@export var regrow := 14.0

var _home := Vector2.ZERO
var _t := 0.0
var _gone := 0.0
var _push := Vector2.ZERO
var _dir := 1.0


func _ready() -> void:
	add_to_group("airy")
	_home = global_position
	_t = randf() * 10.0
	z_index = 4


func on_burst(center: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - center
	if _gone <= 0.0 and d.length() < radius:
		_push += (d.normalized() + dir) * power * 120.0


func _process(dt: float) -> void:
	if _gone > 0.0:
		_gone -= dt
		if _gone <= 0.0:
			global_position = _home
		visible = _gone <= 0.0
		return
	_t += dt
	if kind == "beetle":
		if absf(global_position.x - _home.x) > roam:
			_dir = signf(_home.x - global_position.x)
		var walking := fmod(_t, 3.0) < 2.0
		global_position.x += (_dir * 16.0 * (1.0 if walking else 0.0) + _push.x) * dt
		global_position.y = minf(_home.y, global_position.y + _push.y * dt)
	else:
		var goal := _home + Vector2(sin(_t * 0.9) * roam, sin(_t * 1.7) * 14.0 + sin(_t * 9.0) * 3.0)
		global_position += ((goal - global_position) * 2.2 + _push + Game.wind_at(global_position) * 0.4) * dt
	_push = _push.move_toward(Vector2(0, 60.0 if kind == "beetle" else 0.0), 260.0 * dt)
	var duck := Game.player
	if duck and duck.hp > 0 and duck.food < Duckling.MAX_FOOD and duck.center().distance_to(global_position) < 14.0:
		duck.feed(1)
		_gone = regrow
		visible = false
	queue_redraw()


func _draw() -> void:
	if kind == "beetle":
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
