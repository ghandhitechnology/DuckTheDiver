class_name StairsLeaf
extends StaticBody2D
## One leaf of the plant that took over a flat. It is big enough to stand on, and it nods when you do.
##
## It is a static body on purpose: a jump off a moving one would be weaker or stronger every time.
##
## Its position is where its stalk begins. The leaf grows to the side given in `way`.

const PICTURE := preload("res://art/stairs_leaf.png")
const STIFF := 160.0
const DAMP := 5.6
const WEIGHT := 900.0
const LONG := 58.0

@export var way := 1

var dip := 0.0
var _vel := 0.0
var _sway := 0.0
var _sway_vel := 0.0
var _on := false
var _home := Vector2.ZERO
var _time := randf() * 20.0


func _ready() -> void:
	collision_mask = 0
	z_index = 4
	add_to_group("one_way")
	add_to_group("airy")
	_home = position
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(LONG - 8.0, 4)
	shape.shape = box
	shape.one_way_collision = true
	shape.position = Vector2(way * (LONG * 0.5 + 4.0), 2)
	add_child(shape)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(way * LONG * 0.6, 0) - at
	if d.length() < radius * 1.5 + 20.0:
		_vel += (signf(d.y) + dir.y) * power * 60.0
		_sway_vel += (signf(d.x) + dir.x) * power * 2.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	_time += dt
	var p := duck.global_position - global_position
	var on := duck.is_on_floor() and absf(p.y) < 4.0 and p.x * way > 2.0 and p.x * way < LONG + 7.0
	if on and not _on:
		_vel += clampf(duck._fall_speed, 0.0, 300.0) * 0.34
		Game.sfx_at("cloth", global_position, -11.0, 0.1, 1.5)
		for i in 3:
			Game.fx.dust(global_position + Vector2(way * randf_range(10, LONG), 0), 1, Vector2(0, 10))
	_on = on
	_vel += ((WEIGHT if on else 0.0) - dip * STIFF - _vel * DAMP) * dt
	dip = clampf(dip + _vel * dt, -9.0, 15.0)
	_sway_vel += (sin(_time * 0.9 + _home.x) * 0.3 - _sway * 60.0 - _sway_vel * 3.0) * dt
	_sway += _sway_vel * dt
	position = _home + Vector2(0, dip)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, -dip * 0.8), way * (dip * 0.013 + _sway * 0.06), Vector2(way, 1))
	draw_texture(PICTURE, Vector2(-4, -17))
	draw_set_transform(Vector2.ZERO)
