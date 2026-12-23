class_name VillageHer
extends Node2D
## Number 4. She locked the door from inside, carried what mattered up to the attic and sat down where she
## could see who was coming. Nobody came. Her chair still rocks when air gets in.
##
## Its position is the floor under the middle of the rocking chair.

const HER := preload("res://art/vl_her.png")
const FEATHERS := preload("res://art/vl_feathers.png")
const ROUND := 130.0  ## The runners are part of a circle this big.
const SWING := 7.4
const DAMP := 0.5

var _a := 0.0
var _vel := 0.0
var _side := 0.0
var _wool := Vector2(-58, -4)
var _wool_vel := 0.0
var _flown := 0.0
var _wind: VillageWind


func _ready() -> void:
	z_index = -3
	add_to_group("airy")


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(0, -44) - at
	if d.length() < radius + 50.0:
		_vel += clampf((signf(d.x) * 0.5 + dir.x) * power * 0.12, -0.3, 0.3)
	var f := global_position + Vector2(-50, -4) - at
	if f.length() < radius + 12.0 and _flown <= 0.0:
		_flown = 1.4
		for i in 6:
			Game.fx.feathers(global_position + Vector2(-50 + randf_range(-9, 9), -5), Vector2(dir.x * 40.0 + randf_range(-30, 30), randf_range(-70, -30)), 1, [Color("#e1d4a8"), Color("#93937a"), Color("#a98855")].pick_random())
		_wool_vel += signf(f.x) * power * 26.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 420.0:
		return
	if _wind == null:
		_wind = get_tree().get_first_node_in_group("village_wind")
	_flown -= dt
	var air := _wind.now() * _wind.strength if _wind else 0.0
	_vel += (-_a * SWING - _vel * DAMP + air * 0.0011 * (0.6 + 0.4 * sin(Game.time * 2.3))) * dt
	_a = clampf(_a + _vel * dt, -0.085, 0.085)
	if _side * _vel < 0.0 and absf(_a) > 0.016:
		Game.sfx_at("village_rock", global_position, -18.0 + minf(9.0, absf(_a) * 160.0), 0.08)
	_side = signf(_vel)
	var d := duck.global_position - global_position - _wool
	if absf(d.x) < 11.0 and absf(d.y) < 10.0 and duck.velocity.x * d.x < 0.0:
		_wool_vel = duck.velocity.x * 0.7
	_wool_vel *= exp(-2.4 * dt)
	_wool.x = clampf(_wool.x + _wool_vel * dt, -84.0, -44.0)
	queue_redraw()


func _draw() -> void:
	draw_texture(FEATHERS, Vector2(-70, -14))
	# It rolls on its runners.
	var turn := Transform2D(_a, Vector2(_a * ROUND, -ROUND + 1.0))
	draw_set_transform_matrix(turn)
	draw_texture(HER, Vector2(-48, ROUND - 98.0))
	draw_set_transform(Vector2.ZERO)
	var hand := turn * Vector2(-19, ROUND - 28.0)
	var last := hand
	for i in range(1, 8):  # The thread runs from her lap to the ball of wool.
		var f := i / 7.0
		var p := hand.lerp(_wool, f)
		p.y = minf(-1.0, p.y + sin(f * PI) * 16.0)
		draw_line(last, p, Color("#83a99a"), 1.0)
		last = p
	draw_circle(_wool + Vector2(0, -1), 4.6, Color("#2f6270"))
	draw_circle(_wool + Vector2(0.6, -1.8), 3.2, Color("#4d8289"))
	var r := _wool.x * 0.25
	draw_line(_wool + Vector2(-3, -2).rotated(r), _wool + Vector2(3, 0).rotated(r), Color("#83a99a"), 1.0)
	draw_line(_wool + Vector2(-1, -4).rotated(r), _wool + Vector2(1, 3).rotated(r), Color("#1e4757"), 1.0)
