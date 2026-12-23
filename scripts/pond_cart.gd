class_name PondCart
extends Node2D
## The feeding cart. It hangs from its rail and still rolls. Open the umbrella while you stand in it, and it goes
## the other way. Its position is where it starts: the middle of its floor.

const HALF := 31.0
const HIGH := 50.0  ## From its floor up to the rail.
const PUSH := 118.0
const FASTEST := 210.0
const BACK := preload("res://art/pond_cart.png")
const FRONT := preload("res://art/pond_cart_front.png")
const RAIL := preload("res://art/pond_rail.png")

@export var from_x := 0.0  ## The ends of the rail, in the world.
@export var to_x := 300.0

var speed := 0.0
var _swing := 0.0
var _swing_vel := 0.0
var _dip := 0.0
var _dip_vel := 0.0
var _on := false
var _body: StaticBody2D
var _front := Node2D.new()
var _sound := AudioStreamPlayer2D.new()
var _quiet := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = -4
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_body = YardThing.ledge(Rect2(-HALF, 0, HALF * 2.0, 4))
	add_child(_body)
	_front.z_as_relative = false
	_front.z_index = 8
	add_child(_front)
	_front.draw.connect(func():
		_front.draw_set_transform(Vector2(0, -HIGH), _swing)
		_front.draw_texture(FRONT, Vector2(-36, HIGH - 7.0 + _dip)))
	_sound.stream = Game.loop("pond_cart")
	_sound.max_distance = 700.0
	_sound.volume_db = -60.0
	add_child(_sound)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(0, -10) - at
	if _on and d.length() < radius + 40.0 and Game.player.umbrella.is_expanding():
		if absf(dir.x) > 0.3:  # Your push is its push, only the other way round.
			speed = clampf(speed - dir.x * minf(power, 2.0) * PUSH, -FASTEST, FASTEST)
			_swing_vel += dir.x * power * 1.5
		return
	var reach := radius * 1.2 + HALF
	if absf(d.y) < radius + 24.0 and absf(d.x) < reach:
		speed = clampf(speed + (signf(d.x) * 0.5 + dir.x) * power * 95.0 * (1.0 - absf(d.x) / reach), -FASTEST, FASTEST)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 760.0:
		return
	_quiet -= dt
	var was := global_position.x
	var d := duck.global_position - global_position
	var on := duck.is_on_floor() and absf(d.x) < HALF + 4.0 and absf(d.y - _dip) < 6.0
	if on and not _on:
		_dip_vel += clampf(duck._fall_speed, 0.0, 400.0) * 0.16
		_swing_vel += d.x * 0.004
		Game.sfx_at("clank", global_position, -15.0, 0.1, 0.7)
	_on = on
	speed = move_toward(speed, 0.0, (13.0 + absf(speed) * 0.1) * dt)
	var x := was + speed * dt
	if x < from_x + HALF or x > to_x - HALF:
		x = clampf(x, from_x + HALF, to_x - HALF)
		if absf(speed) > 16.0 and _quiet <= 0.0:
			_quiet = 0.3
			Game.sfx_at("clank", global_position + Vector2(signf(speed) * HALF, -HIGH), -8.0, 0.06, 0.55)
			Game.fx.sparks(global_position + Vector2(signf(speed) * HALF, -HIGH), Vector2(-signf(speed), -0.4), 5, Color("#ffd98a"))
			_swing_vel += signf(speed) * 1.4
		speed *= -0.3
	_swing_vel += (-_swing * 34.0 - _swing_vel * 1.7 - (speed * dt - (x - was)) * 0.4) * dt
	_swing = clampf(_swing + _swing_vel * dt, -0.16, 0.16)
	_dip_vel += (((2.5 if on else 0.0) - _dip) * 160.0 - _dip_vel * 9.0) * dt
	var old := _dip
	_dip = clampf(_dip + _dip_vel * dt, -3.0, 8.0)
	global_position.x = x
	_body.position.y = _dip
	if on:
		YardThing.carry(duck, Vector2(x - was, _dip - old))
	var loud := clampf(absf(speed) / 120.0, 0.0, 1.0)
	_sound.volume_db = -22.0 + linear_to_db(maxf(loud, 0.001))
	_sound.pitch_scale = 0.7 + loud * 0.6
	if loud > 0.03 and not _sound.playing and not Game.muted:
		_sound.play()
	elif loud <= 0.03 and _sound.playing:
		_sound.stop()
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	var a := from_x - global_position.x
	draw_texture_rect_region(RAIL, Rect2(a, -HIGH - 9.0, to_x - from_x, 7), Rect2(from_x, 0, to_x - from_x, 7))
	draw_set_transform(Vector2(0, -HIGH), _swing)
	draw_texture(BACK, Vector2(-36, -14 + _dip * 0.5))
