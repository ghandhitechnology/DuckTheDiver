class_name VillageCock
extends Node2D
## A weathercock. It looks into the wind, so its tail shows you the way a boat will go. It turns a moment
## before the wind is there.
##
## Its position is the foot of its pole.

const COCK := preload("res://art/vl_cock.png")
const TURN := 11.0
const RUST := 1.5

@export var tall := 20.0

var _yaw := 0.4  ## 0 looks to the right, half a turn to the left.
var _vel := 0.0
var _wind: VillageWind
var _quiet := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = -6


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if (global_position + Vector2(0, -tall) - at).length() < radius + 16.0:
		_vel += (dir.x + 0.4) * power * 9.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 460.0:
		return
	if _wind == null:
		_wind = get_tree().get_first_node_in_group("village_wind")
		if _wind == null:
			return
	_quiet -= dt
	var goal := PI if _wind.way > 0.0 else 0.0
	var pull := 0.5 + _wind.strength
	_vel += sin(goal - _yaw) * TURN * pull * dt + (0.4 * pull * dt if absf(sin(goal - _yaw)) < 0.05 and cos(goal - _yaw) < 0.0 else 0.0)
	_vel += sin(Game.time * 3.1) * sin(Game.time * 1.7) * 3.0 * _wind.strength * dt
	_vel -= _vel * RUST * dt
	var was := _yaw
	_yaw += _vel * dt
	if absf(_vel) > 0.9 and _quiet <= 0.0 and cos(was) * cos(_yaw) < 0.0:
		_quiet = 0.7
		Game.sfx_at("village_cock", global_position + Vector2(0, -tall), -14.0, 0.12)
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, 0), Vector2(0, -tall - 8.0), Color("#17272e"), 2.0)
	draw_line(Vector2(1, 0), Vector2(1, -tall - 8.0), Color("#8d978a"), 1.0)
	draw_line(Vector2(-7, -tall + 1.0), Vector2(8, -tall + 1.0), Color("#273a42"), 1.0)
	var wide := cos(_yaw)
	if absf(wide) < 0.12:
		wide = 0.12 if wide >= 0.0 else -0.12
	draw_set_transform(Vector2(0, -tall), 0.0, Vector2(wide, 1.0))
	draw_texture(COCK, Vector2(-19, -29))
