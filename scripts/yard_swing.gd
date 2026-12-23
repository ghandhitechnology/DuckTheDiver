class_name YardSwing
extends Node2D
## The seat of a swing, on two real ropes. Stand on it and lean the way it goes, and it goes further
## every time. Jump off, and you keep all of its speed.
##
## Its position is the bar it hangs from, above the middle of the seat.

const FALL := 900.0
const LEAN := 1.7  ## How hard the duck can push.
const RUB := 0.11
const FAR := 1.02  ## Beyond this the ropes go slack and it loses speed.
const THROW := 325.0  ## Any faster and the umbrella would break.
const SEAT := preload("res://art/y_seat.png")

@export var length := 138.0
@export var phase := 0.0

var angle := 0.0
var turn := 0.0  ## Speed of the angle.
var rider: Duckling
var _place := 0.0  ## Where on the seat it stands. It shuffles to the middle.
var _ropes: Array[Rope] = []
var _body: StaticBody2D
var _time := 0.0
var _squeal := 0.0
var _was_turn := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 3
	_time = phase
	angle = 0.03 * sin(phase)
	_body = YardThing.ledge(Rect2(-22, 0, 44, 5))
	add_child(_body)
	_body.position = _seat()
	for x: float in [-20.0, 20.0]:
		_ropes.append(Rope.new(global_position + Vector2(x, 0), length, 8))


func _seat() -> Vector2:
	return Vector2(sin(angle), cos(angle)) * length


func seat_speed() -> Vector2:
	return Vector2(cos(angle), -sin(angle)) * length * turn


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + _seat() - at
	if d.length() < radius * 1.3 + 14.0 and power > 0.3:
		var push := clampf(d.x / 24.0, -1.0, 1.0) * 0.6 + dir.x
		turn += push * power * (0.55 if rider else 1.0)
		for r in _ropes:
			for i in range(2, 7):
				r.push(i, Vector2(randf_range(-1, 1), 0) * power)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or (rider == null and absf(duck.global_position.x - global_position.x) > 640.0):
		return
	_time += dt
	_hold(duck)
	var force := -FALL / length * sin(angle) - RUB * turn - 0.05 * signf(turn) * minf(1.0, absf(turn) * 9.0)
	force += 0.05 * sin(_time * 0.9) * (1.0 if rider == null else 0.0)  # The draught never quite lets it stop.
	if rider:
		var way := duck.ix
		force += way * LEAN * (1.0 if way * turn >= -0.02 else 0.25)
		if duck.umbrella.is_shield():  # A sail.
			force -= turn * 0.5
			force += Game.wind_at(duck.center()).x * 0.01
	if absf(angle) > FAR and angle * turn > 0.0:
		force -= turn * 9.0
	turn += force * dt
	angle += turn * dt
	_body.position = _seat()
	if rider:
		var to := global_position + _body.position + Vector2(_place * pow(0.001, dt * 1.5), 0.0)
		_place = to.x - global_position.x - _body.position.x
		YardThing.carry(duck, to - duck.global_position)
		duck.velocity = Vector2.ZERO
		duck.rig.rotation = -angle * 0.35
	_sound(dt)
	for k in 2:
		var x := -20.0 + 40.0 * k
		_ropes[k].tick(dt, global_position + Vector2(x, 0), 500.0, 2.0, global_position + _body.position + Vector2(x, 1))


## Takes the duck along, and lets it go with everything it has gained.
func _hold(duck: Duckling) -> void:
	var on := duck.is_on_floor() and absf(duck.global_position.x - global_position.x - _body.position.x) < 27.0 \
			and absf(duck.global_position.y - global_position.y - _body.position.y) < 5.0 \
			and not duck.state in [Duckling.S.DASH, Duckling.S.DIVE, Duckling.S.LUNGE, Duckling.S.DEAD, Duckling.S.HURT]
	if on and rider == null:
		rider = duck
		_place = duck.global_position.x - global_position.x - _body.position.x
		turn += clampf(duck.velocity.x / length, -1.0, 1.0) * 0.6
		Game.sfx_at("yard_chain", global_position, -12.0, 0.08, 0.9)
	elif not on and rider:
		rider = null
		duck.rig.rotation = 0.0
		if not duck.state in [Duckling.S.DEAD, Duckling.S.HURT]:
			var gift := seat_speed()
			duck.velocity += Vector2(gift.x, minf(0.0, gift.y * 0.6))
			duck.velocity.x = clampf(duck.velocity.x, -THROW, THROW)
			if absf(gift.x) > 200.0:
				duck.body.flip(signf(gift.x * duck.facing), 0.55)
				Game.sfx("dash", -9.0, 0.05, 0.9)
		turn *= 0.55


func _sound(dt: float) -> void:
	_squeal -= dt
	if _was_turn * turn < 0.0 and absf(angle) > 0.12 and _squeal <= 0.0:  # At the end of every swing.
		_squeal = 0.3
		Game.sfx_at("yard_chain", global_position + Vector2(0, 20), -20.0 + 11.0 * minf(1.0, absf(angle)) + (3.0 if rider else 0.0), 0.05, 0.85 + 0.25 * absf(angle))
	_was_turn = turn


func _process(_dt: float) -> void:
	var duck := Game.player
	if duck and absf(duck.global_position.x - global_position.x) < 560.0:
		queue_redraw()


func _draw() -> void:
	draw_set_transform(-global_position)
	for r in _ropes:
		for i in r.points.size() - 1:
			draw_line(r.points[i], r.points[i + 1], Color("#2e2a30"), 2.0)
		for i in r.points.size() - 1:
			draw_line(r.points[i] + Vector2(0.5, 0), r.points[i + 1] + Vector2(0.5, 0), Color("#a58a63"), 1.0)
	draw_set_transform(Vector2.ZERO)
	draw_texture(SEAT, (_body.position + Vector2(-22, -1)).round())
