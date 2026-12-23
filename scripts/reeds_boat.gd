class_name ReedsBoat
extends Node2D
## An old rowing boat that never sank. It rocks when you step in, leans to the side you stand on, and tugs
## at its rope.
##
## Its position is the middle of the boat, at the water.

const HULL := preload("res://art/reeds_boat.png")
const INSIDE := preload("res://art/reeds_boat_in.png")
const HALF := 64.0
const DECK := -12.0  ## Where you stand, seen from the water.

@export var post := Vector2(-104, -20)  ## What it is tied to, seen from its place.

var _home := Vector2.ZERO
var _x := 0.0
var _vx := 0.0
var _y := 0.0
var _vy := 0.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _on := false
var _load := 0.0
var _time := 0.0
var _knock := 0.0
var _body: StaticBody2D
var _front := Node2D.new()
var _rope: Rope


func _ready() -> void:
	add_to_group("airy")
	z_index = 3
	_home = global_position
	_body = WarmThing.ledge(Rect2(-HALF + 4, DECK, HALF * 2.0 - 8, 4))
	add_child(_body)
	_front.z_as_relative = false
	_front.z_index = 10  # Its near side stands before you.
	_front.draw.connect(_draw_front)
	add_child(_front)
	_rope = Rope.new(_home + post, 58.0, 9)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	if absf(d.x) < radius + HALF and absf(d.y) < radius + 14.0:
		_vx += dir.x * power * 16.0 + signf(d.x) * power * 5.0
		_vy += power * 22.0 * (1.0 if at.y < global_position.y else -1.0)
		_tilt_vel += clampf(-d.x / HALF, -1.0, 1.0) * power * 0.9


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - _home.x) > 620.0:
		return
	_time += dt
	_knock -= dt
	var d := duck.global_position - global_position
	var on := duck.is_on_floor() and absf(d.x) < HALF and absf(d.y - DECK - d.x * tan(_tilt)) < 7.0 and duck.state != Duckling.S.DEAD
	if on and not _on:
		var hard := clampf(duck._fall_speed, 0.0, 420.0)
		_vy += 10.0 + hard * 0.16
		_tilt_vel += clampf(d.x / HALF, -1.0, 1.0) * (0.25 + hard * 0.0035)
		_vx += duck.velocity.x * 0.12
		if _knock < 0.0:
			_knock = 0.4
			Game.sfx_at("reeds_boat", global_position, -13.0 + hard * 0.025, 0.08)
			for side: float in [-1.0, 1.0]:
				get_tree().call_group("water", "poke", global_position.x + side * HALF, 14.0 + hard * 0.12)
	_on = on
	_load = move_toward(_load, 1.0 if on else 0.0, dt * 5.0)
	_vx += (-_x * 1.9 - _vx * 0.7 + sin(_time * 0.43) * 1.4) * dt
	_x += _vx * dt
	_vy += ((_load * 3.0 + 1.1 * sin(_time * 1.25) - _y) * 70.0 - _vy * 4.0) * dt
	_y = clampf(_y + _vy * dt, -8.0, 9.0)
	_tilt_vel += ((_load * clampf(d.x / HALF, -1.0, 1.0) * 0.1 + 0.018 * sin(_time * 0.9 + 1.0) - _tilt) * 36.0 - _tilt_vel * 2.4) * dt
	_tilt = clampf(_tilt + _tilt_vel * dt, -0.2, 0.2)
	var was := global_position
	global_position = (_home + Vector2(_x, _y))
	_body.rotation = _tilt
	if on:
		var top := global_position.y + DECK + d.x * tan(_tilt) - absf(tan(_tilt)) * 4.0
		_carry(duck, Vector2(global_position.x - was.x, top - duck.global_position.y))
	if absf(_tilt_vel) > 0.5 and randf() < dt * 5.0:
		get_tree().call_group("water", "poke", global_position.x + signf(_tilt) * HALF, 9.0)
	_rope.tick(dt, _home + post, 420.0, 2.0, global_position + Vector2(-HALF + 2.0, -13).rotated(_tilt))
	queue_redraw()
	_front.queue_redraw()


## Takes the duck along. Its body has weight and would trail behind, so most of it comes too.
func _carry(duck: Duckling, by: Vector2) -> void:
	duck.global_position += by
	for i in duck.body._p.size():
		duck.body._p[i] += by * 0.9


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _tilt)
	draw_texture(INSIDE, Vector2(-55, -16))
	draw_line(Vector2(46, -14), Vector2(82, -40), Color("#2a2627"), 3.0)  # One oar is still where it was put down.
	draw_line(Vector2(46.5, -14), Vector2(82, -40), Color("#b49760"), 1.0)
	draw_line(Vector2(82, -40), Vector2(94, -48), Color("#887251"), 5.0)
	draw_set_transform(Vector2.ZERO)


func _draw_front() -> void:
	_front.draw_set_transform(-global_position)
	for i in _rope.points.size() - 1:
		_front.draw_line(_rope.points[i], _rope.points[i + 1], Color("#8d7a56"), 1.0)
	_front.draw_set_transform(Vector2.ZERO, _tilt)
	_front.draw_texture(HULL, Vector2(-66, -24))
