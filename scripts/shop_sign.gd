@tool
class_name ShopSign
extends Node2D
## A sign that hangs from the roof on two chains and swings when the air moves. Pictures only, no
## words. A panel is a piece of the ceiling that hangs from its last wire. The position is where the
## chains are fixed.

const SIGNS := preload("res://art/shop_signs.png")

@export_enum("bread", "fish", "milk", "can", "panel") var kind := "bread"
@export var chain := 90.0
@export var broken := false  ## Hangs from one chain only.

var _turn := 0.0
var _speed := 0.0
var _creak := 0.0


func _ready() -> void:
	z_index = -3
	add_to_group("airy")


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(0, chain + 19.0) - at
	if d.length() < radius * 1.6:
		_speed += (signf(d.x) + dir.x * 1.6) * power * 1.5 * (1.0 - d.length() / (radius * 1.6))


func _physics_process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 430.0:
		return
	_creak -= dt
	if absf(duck.global_position.x - global_position.x) < 50.0 and absf(duck.center().y - global_position.y - chain - 19.0) < 26.0:
		_speed += duck.velocity.x * dt * 0.02
	var air := Game.wind_at(global_position + Vector2(0, chain + 19.0))
	_speed += (-sin(_turn - (0.42 if broken else 0.0)) * 900.0 / (chain + 20.0) - _speed * 0.5 + air.x * 0.01 + sin(Game.time * 5.0) * absf(air.y) * 0.004 + sin(Game.time * 0.7 + global_position.x) * 0.02) * dt
	var before := _turn
	_turn = clampf(_turn + _speed * dt, -1.1, 1.1)
	if absf(_speed) > 0.5 and signf(before) != signf(_turn) and _creak <= 0.0:
		_creak = 0.7
		Game.sfx_at("creak", global_position + Vector2(0, chain), -15.0, 0.15, 1.5)
	queue_redraw()


func _draw() -> void:
	if kind == "panel":
		var end := Vector2(sin(_turn), cos(_turn)) * chain
		draw_line(Vector2.ZERO, end, Color("#2f3c4a"), 1.0)
		draw_set_transform(end, 1.05 - _turn * 1.6)
		draw_rect(Rect2(0, 0, 44, 5), Color("#566277"))
		draw_rect(Rect2(0, 0, 44, 1), Color("#979fa9"))
		draw_rect(Rect2(0, 4, 44, 1), Color("#1c2433"))
		draw_rect(Rect2(30, 1, 9, 3), Color("#486641"))
		draw_set_transform(Vector2.ZERO)
		return
	var lean := _turn * (0.5 if not broken else 1.0)
	var mid := Vector2(sin(_turn), cos(_turn)) * chain
	draw_set_transform(mid, -lean)
	var ends: Array[Vector2] = []
	for x: float in [-36.0, 36.0]:
		ends.append(mid + Vector2(x, 0).rotated(-lean))
	draw_set_transform(Vector2.ZERO)
	for i in 2:
		if broken and i == 0:
			draw_line(Vector2(-36, 0), Vector2(-36 + sin(_turn * 0.6) * 20.0, chain * 0.36), Color("#495968"), 1.0)
			continue
		var from := Vector2(-36.0 if i == 0 else 36.0, 0)
		draw_line(from, ends[i], Color("#2f3c4a"), 2.0)
		draw_line(from, ends[i], Color("#687a88"), 1.0)
	draw_set_transform(mid, -lean)
	draw_texture_rect_region(SIGNS, Rect2(-46, 0, 92, 38), Rect2(["bread", "fish", "milk", "can"].find(kind) * 92, 0, 92, 38))
