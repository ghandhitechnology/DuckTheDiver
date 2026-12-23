class_name FlatBall
extends Node2D
## A rubber ball that somebody chewed for years. Walk into it and it rolls away and squeaks.

const SIZE := 4.5

@export var from := 24.0  ## It stays between these two.
@export var to := 1176.0

var velocity := Vector2.ZERO
var _turn := 0.6
var _floor := 0.0
var _quiet := 0.0


func _ready() -> void:
	z_index = 4
	add_to_group("airy")
	_floor = position.y - SIZE
	position.y = _floor


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	if d.length() < radius:
		_kick((d.normalized() + dir * 0.7) * power * 120.0 * (1.0 - d.length() / radius))


func _kick(push: Vector2) -> void:
	velocity += push
	velocity.y = minf(velocity.y, -absf(push.x) * 0.45)
	if _quiet <= 0.0 and push.length() > 30.0:
		_quiet = 0.35
		Game.sfx_at("flat_ball", global_position, -9.0, 0.1)


func _physics_process(dt: float) -> void:
	_quiet -= dt
	var duck := Game.player
	if duck:
		var d := position - (duck.global_position + Vector2(0, -5))
		if absf(d.x) < 9.0 and absf(d.y) < 11.0:
			var way := signf(d.x) if d.x != 0.0 else float(duck.facing)
			if velocity.x * way < absf(duck.velocity.x) + 20.0:
				_kick(Vector2(way * (absf(duck.velocity.x) * 1.15 + 24.0) - velocity.x, 0))
	if velocity == Vector2.ZERO:
		return
	velocity.y += 700.0 * dt
	velocity.x = move_toward(velocity.x, 0.0, (34.0 if position.y >= _floor - 0.5 else 4.0) * dt)
	position += velocity * dt
	_turn += velocity.x * dt / SIZE
	if position.x < from or position.x > to:
		position.x = clampf(position.x, from, to)
		velocity.x *= -0.6
	if position.y >= _floor:
		position.y = _floor
		velocity.y = -velocity.y * 0.5 if velocity.y > 60.0 else 0.0
		if absf(velocity.x) < 1.0 and velocity.y == 0.0:
			velocity = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, SIZE + 1.0, Color("#0a1a22"))
	draw_circle(Vector2.ZERO, SIZE, Color("#b8944f"))
	draw_circle(Vector2(1, -1), SIZE - 2.0, Color("#d5b875"))
	for i in 2:  # Teeth marks go round with it.
		var d := Vector2.from_angle(_turn + i * 2.4)
		draw_rect(Rect2((d * 3.0).round() - Vector2(1, 1), Vector2(2, 2)), Color("#6a4f2a"))
