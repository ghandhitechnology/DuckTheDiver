@tool
class_name ShopLight
extends Node2D
## Lights that somebody forgot. The green sign over a way out never goes off. The tubes on the
## ceiling are dying, and light up when they feel like it.

const EXIT := preload("res://art/shop_exit.png")

@export_enum("exit", "tube", "dead") var kind := "exit"
@export var flip := false  ## The running man runs the other way.
@export var rod := 40.0
@export var reach := 200.0  ## How far down a tube's light falls.
@export var power := 1.0
@export_range(0.0, 1.0) var luck := 0.55  ## How often a tube is on.

var on := 1.0
var _time := randf() * 20.0


func _ready() -> void:
	z_index = -3
	if not Engine.is_editor_hint():
		add_to_group("lights")


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += dt
	if kind == "exit":
		on = 0.94 + 0.06 * sin(_time * 7.0) * sin(_time * 1.9)
	elif kind == "tube":
		var mood := 0.5 + 0.5 * sin(_time * 0.83) * sin(_time * 0.31 + 1.0)
		var goal := 1.0 if mood < luck else 0.05
		if absf(mood - luck) < 0.035:  # It stutters whenever it changes its mind.
			goal = 1.0 if fmod(_time * 11.0, 1.0) > 0.45 else 0.05
			if goal > 0.5 and on < 0.2 and Game.player and absf(Game.player.global_position.x - global_position.x) < 320.0:
				Game.sfx_at("spark", global_position + Vector2(0, rod), -21.0, 0.2, 1.5)
		on = move_toward(on, goal, dt * 24.0)
	else:
		on = 0.0
	queue_redraw()


func shine(to: Node2D, seen: Rect2) -> void:
	var at := global_position + Vector2(0, rod)
	if on < 0.03 or not seen.grow(reach).has_point(at):
		return
	if kind == "exit":
		to.draw_rect(Rect2(at + Vector2(-23, 0), Vector2(46, 22)), Color(0.46, 0.5, 0.47))
		Dark.glow(to, at + Vector2(0, 14), 104.0, Color("#62f0ac"), 0.6 * on * power)
		Dark.beam(to, at + Vector2(0, 20), at + Vector2(0, 20.0 + reach), 40.0, 150.0, Color("#62f0ac"), 0.34 * on * power, 0.2 * on * power)
	else:
		Dark.beam(to, at + Vector2(0, 6), at + Vector2(0, reach), 100.0, 260.0, Color("#cfe6ff"), 0.95 * on, 0.4 * on)
		Dark.glow(to, at + Vector2(0, 6), 90.0, Color("#dcefff"), 0.8 * on)


func _draw() -> void:
	var dark := Color("#1d2733")
	if kind == "exit":
		for x: float in [-16.0, 16.0]:
			draw_line(Vector2(x, 0), Vector2(x, rod), dark, 1.0)
		draw_set_transform(Vector2(0, rod), 0.0, Vector2(-1 if flip else 1, 1))
		draw_texture(EXIT, Vector2(-23, 0))
		return
	var tilt := 0.5 if kind == "dead" else 0.0
	draw_line(Vector2(-34, 0), Vector2(-34, rod), dark, 1.0)
	if kind == "tube":
		draw_line(Vector2(34, 0), Vector2(34, rod), dark, 1.0)
	draw_set_transform(Vector2(-34, rod), tilt)
	draw_rect(Rect2(-8, 0, 84, 4), Color("#495968"))
	draw_rect(Rect2(-8, 0, 84, 1), Color("#91a1aa"))
	draw_rect(Rect2(-4, 4, 76, 3), Color("#3f5363").lerp(Color("#f4fbff"), on))
