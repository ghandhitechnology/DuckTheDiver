class_name VillageFloat
extends Node2D
## What floats in a drowned room. It bobs, sinks a little under you, and drifts when you push it.
##
## Its position is its middle, at the water.

## Picture, how far its top left corner is from the middle, half its width, and whether you can stand on it.
const KINDS := {
	"table": [preload("res://art/vl_table.png"), Vector2(-55, -21), 50.0, true],
	"chair": [preload("res://art/vl_chair.png"), Vector2(-20, -34), 16.0, false],
}
const TOP := 7.0

@export_enum("table", "chair") var kind := "table"
@export var from_x := 0.0
@export var to_x := 200.0

var speed := 0.0
var _y := 0.0
var _vy := 0.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _load := 0.0
var _body: StaticBody2D
var _water: VillageWater
var _on := false


func _ready() -> void:
	add_to_group("airy")
	z_index = -1
	_y = global_position.y
	if KINDS[kind][3]:
		_body = YardThing.ledge(Rect2(-KINDS[kind][2], -TOP, KINDS[kind][2] * 2.0, 4))
		add_child(_body)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	var reach: float = radius * 1.3 + KINDS[kind][2]
	if absf(d.y) < radius and absf(d.x) < reach:
		var f := 1.0 - absf(d.x) / reach
		speed += (signf(d.x) * 0.6 + dir.x) * power * f * 50.0
		_vy += power * f * 24.0
		_tilt_vel += signf(-d.x) * power * f * 1.3


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 420.0:
		return
	if _water == null:
		_water = get_tree().get_first_node_in_group("village_water")
		if _water == null:
			return
	var half: float = KINDS[kind][2]
	var was := global_position
	var d := duck.global_position - was
	var on := _body != null and duck.is_on_floor() and absf(d.x) < half + 4.0 and absf(d.y + TOP) < 7.0
	if on and not _on:
		_vy += clampf(duck._fall_speed, 0.0, 420.0) * 0.22
		_tilt_vel += d.x * clampf(duck._fall_speed, 0.0, 420.0) * 0.00012
		_water.splash(global_position.x + signf(d.x) * half, 0.3)
		Game.sfx_at("village_knock", global_position, -14.0, 0.1, 1.2)
	_on = on
	_load = move_toward(_load, 1.0 if on else 0.0, dt * 6.0)
	if not on and duck.afloat and absf(d.x) < half + 7.0 and signf(duck.velocity.x) == -signf(d.x):
		speed = move_toward(speed, duck.velocity.x * 0.8, 150.0 * dt)
	speed += (-speed * 0.5 + 2.4 * sin(Game.time * 0.31 + from_x)) * dt
	var x := was.x + speed * dt
	if x < from_x + half or x > to_x - half:
		x = clampf(x, from_x + half, to_x - half)
		speed *= -0.4
	var surface := _water.surface_at(x)
	_vy += ((surface + _load * 4.0 - _y) * 130.0 - _vy * 5.0) * dt
	_y = clampf(_y + _vy * dt, surface - 14.0, surface + 16.0)
	_tilt_vel += ((_load * d.x * 0.0011 + sin(Game.time * 0.9 + from_x) * (0.02 if on else 0.05) - _tilt) * 46.0 - _tilt_vel * 3.0) * dt
	_tilt = clampf(_tilt + _tilt_vel * dt, -0.2, 0.2)
	global_position = Vector2(x, _y)
	if _body:
		_body.rotation = _tilt
	if on:
		YardThing.carry(duck, Vector2(x - was.x, _y - TOP + d.x * tan(_tilt) - absf(tan(_tilt)) * 5.0 - duck.global_position.y))
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _tilt)
	draw_texture(KINDS[kind][0], KINDS[kind][1])
