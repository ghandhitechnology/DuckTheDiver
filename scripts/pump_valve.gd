class_name PumpValve
extends Node2D
## A wheel on a pipe. Turn it with Up, or hit it: every push takes it a bit further, and it squeals. When it is all
## the way round, Game.done[flag] stays set. Its position is on the ground or ledge below it.

signal opened

@export var flag := "pump_steam"
@export var text := "{up}  TURN IT"
@export var pushes := 1  ## How often you have to turn it.
@export var high := 26.0  ## How far above the ledge the wheel sits.

const WHEEL := preload("res://art/pump_wheel.png")

var turned := 0.0  ## 0 to 1.
var _angle := 0.0
var _spin := 0.0
var _busy := 0.0
var _time := randf() * 5.0


func _ready() -> void:
	z_index = 5
	add_to_group("usable")
	add_to_group("hittable")
	add_to_group("lights")
	if Game.done.has(flag):
		turned = 1.0
		_angle = TAU * 0.8


func use_text() -> String:
	return text


func in_reach(p: Vector2) -> bool:
	return turned < 1.0 and absf(p.x - global_position.x) < 24.0 and absf(p.y - global_position.y) < 22.0


func use() -> void:
	if _busy > 0.0 or turned >= 1.0:
		return
	_busy = 0.55
	_spin = 7.0
	turned = minf(1.0, turned + 1.0 / pushes)
	Game.sfx_at("pump_valve", _hub(), 0.0, 0.05, lerpf(0.8, 1.15, turned))
	Game.player.body.squash_vel += Vector2(3.0, -4.0)
	Game.shake(0.08)
	Game.fx.chips(_hub(), 5, Vector2(0, -60), Color("#8a4f3a"))
	if turned > 0.99:
		turned = 1.0
		Game.done[flag] = true
		opened.emit()


func _hub() -> Vector2:
	return global_position + Vector2(0, -high)


# --- It can be hit like an animal, but nothing it does ever hurts.

func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	return _hub() if turned < 1.0 and Game.seg_dist(_hub(), a, b) < r + 12.0 else Vector2.INF


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


## Nobody leaps at a valve.
func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF


func take_hit(hit: Dictionary) -> void:
	Game.fx.sparks(hit.at, hit.dir, 5, Color("#ffd98a"))
	Game.sfx_at("clank", _hub(), -8.0, 0.08, 1.2)
	use()


func shine(on: Node2D, seen: Rect2) -> void:
	if turned < 1.0 and seen.has_point(global_position):
		Dark.glow(on, _hub(), 34.0, Color("#ffd98a"), 0.4 + 0.12 * sin(_time * 2.2))


func _process(dt: float) -> void:
	_time += dt
	_busy -= dt
	_spin = move_toward(_spin, 0.0, dt * 11.0)
	_angle += _spin * dt
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-5, -high, 10, high), Color("#0e1a1e"))
	draw_rect(Rect2(-4, -high, 8, high), Color("#304b4e"))
	draw_rect(Rect2(-3, -high, 2, high), Color("#69877f"))
	draw_rect(Rect2(-9, -6, 18, 6), Color("#20353a"))
	draw_rect(Rect2(-9, -6, 18, 1), Color("#69877f"))
	draw_set_transform(Vector2(0, -high), snappedf(_angle, 0.1), Vector2(1.0, 0.94))
	draw_texture(WHEEL, Vector2(-14, -14))
	draw_set_transform(Vector2.ZERO)
	if turned < 1.0:  # It catches the light now and then.
		var g := maxf(0.0, sin(fmod(_time, 3.1) * 9.0)) * float(fmod(_time, 3.1) < 0.35)
		if g > 0.0:
			draw_line(Vector2(7 - 4 * g, -high - 8), Vector2(7 + 4 * g, -high - 8), Color("#fff6c8", g), 1.0)
			draw_line(Vector2(7, -high - 8 - 4 * g), Vector2(7, -high - 8 + 4 * g), Color("#fff6c8", g), 1.0)
