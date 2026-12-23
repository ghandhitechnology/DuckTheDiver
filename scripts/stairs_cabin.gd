class_name StairsCabin
extends StaticBody2D
## The lift. It stopped between two floors thirty years ago and hangs there by one cable. It takes a
## duckling's weight, but it lets you know: it drops a hand's width, groans and swings.
##
## It is a static body on purpose: a jump off a moving one would be weaker or stronger every time.
##
## Its position is the middle of its roof when nobody stands on it.

const SIZE := Vector2(92, 112)  ## So wide that nothing fits between it and the walls.
const STIFF := 62.0  ## The cable, as a spring.
const DAMP := 2.3
const WEIGHT := 640.0  ## One duckling. It hangs about 10 px lower with you on it.
const DEEPEST := 24.0  ## The brake catches here, whatever falls on it.
const SWING := 38.0
const MOST_TILT := 0.035
const SWING_DAMP := 1.1

const PICTURE := preload("res://art/stairs_cabin.png")

@export var lean := 2.2  ## Degrees. One of its two cables is gone.
@export var cable := 380.0  ## How far up it is fixed.

var drop := 0.0
var _drop_vel := 0.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _home := Vector2.ZERO
var _loaded := false
var _quiet := 0.0
var _time := 0.0


func _ready() -> void:
	collision_mask = 0
	z_index = -4
	add_to_group("airy")
	_home = position
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	shape.shape = box
	shape.position = Vector2(0, SIZE.y * 0.5)
	add_child(shape)
	rotation = deg_to_rad(lean)


func carries(duck: Duckling) -> bool:
	var p := to_local(duck.global_position)
	return duck.is_on_floor() and absf(p.x) < SIZE.x * 0.5 + 6.0 and absf(p.y) < 5.0


## Wind and blooms rock it a little.
func on_burst(at: Vector2, radius: float, power: float, _dir: Vector2) -> void:
	var d := global_position + Vector2(0, SIZE.y * 0.5) - at
	if d.length() < radius + 70.0:
		_tilt_vel += signf(d.x) * power * 0.05


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	_time += dt
	_quiet -= dt
	var on := carries(duck)
	var side := (duck.global_position.x - global_position.x) / (SIZE.x * 0.5)
	if on and not _loaded:
		var hard := clampf(duck._fall_speed / 300.0, 0.3, 1.0)
		_drop_vel += 90.0 * hard
		_tilt_vel += side * 0.5 * hard
		if _quiet <= 0.0:
			_quiet = 0.9
			Game.sfx_at("stairs_cabin", global_position, -2.0 + 4.0 * hard, 0.06)
			Game.shake(0.14 + 0.16 * hard)
			for i in 5:
				Game.fx.dust(global_position + Vector2(randf_range(-40, 40), 2), 1, Vector2(0, 30))
	elif _loaded and not on:
		_drop_vel -= 30.0
		if _quiet <= 0.0:
			_quiet = 0.7
			Game.sfx_at("creak", global_position, -8.0, 0.1, 0.7)
	_loaded = on
	_drop_vel += ((WEIGHT if on else 0.0) - drop * STIFF - _drop_vel * DAMP) * dt
	drop += _drop_vel * dt
	if drop > DEEPEST:
		drop = DEEPEST
		_drop_vel *= -0.25
	var air := Game.wind_at(_home + Vector2(0, SIZE.y + 30.0)).y
	_tilt_vel += ((side * 0.05 if on else 0.0) * SWING - _tilt * SWING - _tilt_vel * SWING_DAMP) * dt
	_tilt_vel += sin(_time * 5.3) * absf(air) * 0.00022 * dt * 60.0 * 0.1
	_tilt = clampf(_tilt + _tilt_vel * dt, -MOST_TILT, MOST_TILT)
	rotation = deg_to_rad(lean) + _tilt
	position = _home + Vector2(0, drop)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, -rotation)
	var up := Vector2(sin(rotation) * 6.0, -cable - drop)
	var hum := sin(_time * 40.0) * clampf(absf(_drop_vel) * 0.02, 0.0, 1.2)
	var mid := up * 0.5 + Vector2(hum, 0)
	for part: Array in [[Vector2(0, -8), mid], [mid, up]]:
		draw_line(part[0], part[1], Color("#0d1220"), 3.0)
		draw_line(part[0] + Vector2(0.5, 0), part[1] + Vector2(0.5, 0), Color("#687a88"), 1.0)
	draw_set_transform(Vector2.ZERO)
	draw_texture(PICTURE, Vector2(-roundf(PICTURE.get_width() * 0.5), SIZE.y - PICTURE.get_height()))
