class_name SchoolPlane
extends Node2D
## A paper plane. It lies where it landed thirty years ago, and any puff of air sends it off again.
##
## It flies the way a real one does. Speed makes lift, lift turns it upwards, going up costs speed,
## and so it swings along in long soft waves, and now and then right over its own back.

const WEIGHT := 165.0
const CRUISE := 78.0  ## The speed at which it carries itself.
const GLIDE := 8.5  ## So many steps forwards for one step down.
const FASTEST := 260.0

@export var from_x := 80.0  ## It turns round here.
@export var to_x := 1000.0
@export var tone := Color("#d6d3cb")

var flying := false
var speed := 0.0
var path := 0.0  ## The way it is going: above zero is up.
var way := 1.0
var _roll := 0.0
var _slide := 0.0
var _air := 0.0
var _tilt := 0.0  ## How it lies.


func _ready() -> void:
	add_to_group("airy")
	add_to_group("school_planes")
	z_index = 6
	way = -1.0 if int(global_position.x) % 2 else 1.0
	_tilt = 0.12


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	var l := d.length()
	var reach := radius * 1.7 + 8.0
	if l > reach or power < 0.18:
		return
	var push := (d.normalized() * 0.7 + dir * 0.9 + Vector2(0, -0.55)) * power * 150.0 * (1.0 - l / reach)
	push += Vector2(way * cos(path), -sin(path)) * speed * (1.0 if flying else 0.0)
	if push.length() < 26.0:
		return
	if not flying:
		Game.sfx_at("school_paper", global_position, -9.0, 0.15)
		push += push.normalized() * 34.0
	if absf(push.x) > 6.0:
		way = signf(push.x)
	speed = clampf(push.length(), 40.0, FASTEST)
	path = clampf(atan2(-push.y, absf(push.x)), -1.2, 1.35)
	flying = true
	_air = 0.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	if not flying:
		if absf(_slide) > 1.0:  # The last bit on its belly.
			position.x = clampf(position.x + _slide * dt, from_x, to_x)
			_slide = move_toward(_slide, 0.0, 190.0 * dt)
			queue_redraw()
		elif absf(duck.global_position.x - global_position.x) < 9.0 and absf(duck.global_position.y - global_position.y) < 8.0 and absf(duck.velocity.x) > 95.0:
			on_burst(duck.global_position + Vector2(-duck.facing * 8.0, 2.0), 20.0, 0.5, Vector2(duck.facing, -0.6))  # Kicked up in passing.
		return
	_air += dt
	var lift := WEIGHT / (CRUISE * CRUISE)
	speed = clampf(speed + (-WEIGHT * sin(path) - lift / GLIDE * speed * speed) * dt, 9.0, FASTEST)
	path = wrapf(path + clampf((lift * speed * speed - WEIGHT * cos(path)) / speed, -9.0, 9.0) * dt, -PI, PI)
	if cos(path) < -0.2 and absf(path) > 2.7:  # Over its back, and it simply goes the other way.
		way = -way
		path = PI - path if path > 0.0 else -PI - path
	_roll = lerpf(_roll, sin(_air * 2.1 + global_position.y * 0.01) * 0.5, dt * 2.0)
	var step := Vector2(way * cos(path), -sin(path)) * speed * dt + Game.wind_at(global_position) * 0.5 * dt
	var ahead := step.normalized() * 5.0
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + step + ahead, 1))
	if not hit.is_empty() and hit.normal.y <= 0.3:
		if hit.normal.y < -0.6:
			global_position = Vector2(hit.position.x, hit.position.y - 1.0)
			flying = false
			_slide = way * absf(cos(path)) * speed * 0.55
			_tilt = 0.12
			Game.sfx_at("school_paper", global_position, -19.0, 0.1, 0.8)
			queue_redraw()
			return
		way = signf(hit.normal.x) if absf(hit.normal.x) > 0.3 else -way
		speed *= 0.5
		path = -0.4
	elif not hit.is_empty() and hit.normal.y > 0.9 and not _soft(hit.collider):  # The ceiling.
		path = -0.25
		speed *= 0.8
	else:
		global_position += step
	if global_position.x < from_x or global_position.x > to_x:
		way = 1.0 if global_position.x < from_x else -1.0
		global_position.x = clampf(global_position.x, from_x, to_x)
		speed *= 0.8
	queue_redraw()


func _soft(what: Object) -> bool:
	return what is Node and what.is_in_group("one_way")


func _draw() -> void:
	var a := -path * way if flying else -_tilt * way
	draw_set_transform(Vector2(0, 0 if flying else -2), a, Vector2(way, 1))
	var wing := 3.2 + 2.6 * _roll if flying else 1.6
	var far := 3.4 - 2.2 * _roll if flying else 3.0
	_fold(PackedVector2Array([Vector2(9, 0), Vector2(-7, -far), Vector2(-5, 0)]), tone.darkened(0.3))
	_fold(PackedVector2Array([Vector2(9, 0), Vector2(-6, 0), Vector2(-5, 3.4)]), tone.darkened(0.45))
	_fold(PackedVector2Array([Vector2(9, 0), Vector2(-8, wing - 4.6), Vector2(-5.5, 0.6)]), tone)
	draw_line(Vector2(9, 0), Vector2(-7, 0), tone.lightened(0.5), 1.0)


func _fold(p: PackedVector2Array, color: Color) -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2]), p, PackedColorArray([color]))
