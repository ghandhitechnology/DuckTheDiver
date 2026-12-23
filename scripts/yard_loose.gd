class_name YardLoose
extends RigidBody2D
## A small light thing that somebody left lying about. It rolls and bounces when it is touched, hit
## or blown at, and it never leaves its own part of the room.

## Picture, radius if it is round, weight, how much it bounces, and its sound.
const KINDS := {
	"ball": [preload("res://art/y_ball.png"), 7.5, 0.5, 0.62, "yard_bounce", -6.0],
	"bucket": [preload("res://art/y_bucket.png"), 0.0, 0.7, 0.2, "tink", -16.0],
	"spade": [preload("res://art/y_spade.png"), 0.0, 0.5, 0.2, "tink", -20.0],
	"star": [preload("res://art/y_star.png"), 0.0, 0.4, 0.2, "tink", -21.0],
	"car": [preload("res://art/y_car.png"), 0.0, 0.7, 0.15, "tink", -18.0],
}

const HIGHEST := 330.0

@export var kind := "ball"
@export var from_x := -INF  ## It stays between these two places.
@export var to_x := INF

var radius := 7.5
var _home := Vector2.ZERO
var _half := Vector2(8, 8)
var _quiet := 0.0
var _speed := 0.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("yard_loose")
	z_index = 7
	collision_layer = 0
	collision_mask = 1
	_home = global_position
	var k: Array = KINDS[kind]
	_half = k[0].get_size() * 0.5
	var shape := CollisionShape2D.new()
	if k[1] > 0.0:
		var ball := CircleShape2D.new()
		ball.radius = k[1]
		shape.shape = ball
	else:
		var box := RectangleShape2D.new()
		box.size = k[0].get_size() - Vector2(3, 2)
		shape.shape = box
	radius = minf(_half.x, _half.y)
	add_child(shape)
	mass = k[2]
	var m := PhysicsMaterial.new()
	m.bounce = k[3]
	m.friction = 0.5
	physics_material_override = m
	gravity_scale = 0.8
	linear_damp = 0.25
	angular_damp = 1.2 if k[1] > 0.0 else 2.0
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY


func on_burst(at: Vector2, reach: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	var l := d.length()
	if l < reach * 1.3 + radius:
		sleeping = false
		linear_velocity += (d.normalized() + dir * 1.1 + Vector2(0, -0.45)) * power * 175.0 * (1.0 - l / (reach * 1.3 + radius)) / sqrt(mass * 2.0)
		angular_velocity += randf_range(-9, 9) * power


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 700.0:
		return
	_quiet -= dt
	var d := global_position - duck.center()
	if absf(d.x) < 5.0 + _half.x and absf(d.y) < 10.0 + _half.y:  # Nudged by the duck, and a little more if it runs.
		var way := signf(d.x) if absf(d.x) > 1.0 else float(duck.facing)
		var want := maxf(absf(duck.velocity.x) * 1.15, 34.0)
		if linear_velocity.x * way < want:
			sleeping = false
			linear_velocity.x = move_toward(linear_velocity.x, way * want, 2600.0 * dt)
			if absf(duck.velocity.x) > 90.0 and _quiet <= 0.0:
				linear_velocity.y -= 55.0
				_bump(absf(duck.velocity.x) * 0.7)
	if not sleeping:
		var air := Game.wind_at(global_position)
		if air != Vector2.ZERO:
			linear_velocity += (air - linear_velocity) * 1.5 * dt
	var fast := linear_velocity.length()
	if _speed - fast > 60.0:
		_bump(_speed - fast)
	_speed = fast


func _bump(hard: float) -> void:
	if _quiet > 0.0:
		return
	_quiet = 0.12
	var k: Array = KINDS[kind]
	Game.sfx_at(k[4], global_position, k[5] + minf(0.0, -14.0 + hard * 0.09), 0.1)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var v := state.linear_velocity.limit_length(620.0)
	var at := state.transform.origin
	if not at.is_finite() or at.y > _home.y + 60.0:
		state.transform = Transform2D(0.0, _home)
		v = Vector2.ZERO
	elif at.x < from_x and v.x < 0.0 or at.x > to_x and v.x > 0.0:
		v.x *= -0.6
		state.transform.origin.x = clampf(at.x, from_x, to_x)
	if at.y < _home.y - HIGHEST and v.y < 0.0:  # Nothing gets lost over the roofs.
		v.y = 0.0
	state.linear_velocity = v


func _draw() -> void:
	draw_texture(KINDS[kind][0], -_half)
