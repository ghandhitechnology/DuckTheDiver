class_name StopTyre
extends Node2D
## An old tyre, or the ball he has chewed for thirty years. Both roll when something bumps them.
##
## The Good Boy throws the tyres. Send one back and he catches it, and for a moment he is happy.

enum M { LOOSE, HELD, THROWN, BACK }

const TYRE := preload("res://art/stop_tyre.png")
const BALL := preload("res://art/stop_ball.png")
const WEIGHT := 620.0

@export var ball := false

var mode := M.LOOSE
var velocity := Vector2.ZERO
var owner_dog: Node2D
var _r := 13.0
var _angle := 0.0
var _floor := 0.0
var _home := Vector2.ZERO
var _bounces := 0
var _back_from := Vector2.ZERO
var _back_t := 0.0
var _joy := 1.0  ## How hard it was sent back.
var _tail := Streamer.new()


func _ready() -> void:
	z_index = 6
	_r = 6.0 if ball else 13.0
	_floor = global_position.y
	_home = global_position
	global_position.y -= _r
	add_to_group("airy")
	add_to_group("stop_ball" if ball else "stop_tyre")
	_angle = global_position.x * 0.1


## Everything back where it lay, for the next try.
func come_home() -> void:
	mode = M.LOOSE
	velocity = Vector2.ZERO
	global_position = _home - Vector2(0, _r)
	remove_from_group("hittable")


func free_to_take() -> bool:
	return mode == M.LOOSE


func hold(dog: Node2D) -> void:
	mode = M.HELD
	owner_dog = dog


func drop(push := Vector2.ZERO) -> void:
	mode = M.LOOSE
	velocity = push
	_bounces = 0
	remove_from_group("hittable")


func throw_at(target: Vector2, speed := 330.0) -> void:
	mode = M.THROWN
	_bounces = 0
	var d := target - global_position
	var time := clampf(d.length() / speed, 0.34, 0.95)
	velocity = d / time - Vector2(0, 0.5 * WEIGHT * time)
	add_to_group("hittable")
	Game.fx.thud(global_position, d.normalized(), 0.6, Color("#8f8a86"))
	Game.fx.blade(global_position, d.normalized(), 17.0, Color("#c8d4dc"), 150.0, 0.3)


## Back to him, however it was sent.
func send_back(joy: float) -> void:
	if mode != M.THROWN or not is_instance_valid(owner_dog):
		return
	remove_from_group("hittable")
	if not owner_dog.wants_tyre():
		drop(Vector2(signf(owner_dog.global_position.x - global_position.x) * 160.0, -190.0))
		return
	mode = M.BACK
	_joy = joy
	_back_from = global_position
	_back_t = 0.0
	Game.sfx("stop_tyre", 0.0, 0.05, 1.3)
	Game.fx.rays(global_position, 7, 40.0, Color("#ffdf8a"), 0.25)
	owner_dog.look_out(self)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	if mode in [M.HELD, M.BACK] or d.length() > radius + _r:
		return
	if mode == M.THROWN:
		if power > 0.6 and at.distance_to(Game.player.center()) < 60.0:
			send_back(0.8)
		return
	velocity += (d.normalized() + dir + Vector2(0, -0.6)) * power * (150.0 if ball else 70.0)


# --------------------------------------------------------------------------- hit with the umbrella

func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if mode != M.THROWN or Game.seg_dist(global_position, a, b) > r + _r:
		return Vector2.INF
	return global_position


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF


func take_hit(_hit: Dictionary) -> void:
	send_back(0.7)


# --------------------------------------------------------------------------- moving

func _physics_process(dt: float) -> void:
	_tail.tick(dt)
	match mode:
		M.HELD:
			if not is_instance_valid(owner_dog):
				drop()
				return
			global_position = owner_dog.mouth()
			velocity = Vector2.ZERO
			return
		M.BACK:
			_tail.add(global_position)
			_back_t += dt / 0.5
			if not is_instance_valid(owner_dog):
				drop()
				return
			var to: Vector2 = owner_dog.mouth()
			global_position = _back_from.lerp(to, _back_t) - Vector2(0, sin(_back_t * PI) * 54.0)
			_angle += dt * 20.0
			if _back_t >= 1.0:
				owner_dog.catch_tyre(self, _joy)
			return
	var was := global_position
	velocity.y += WEIGHT * dt
	global_position += velocity * dt
	_angle += velocity.x / _r * dt
	if global_position.y > _floor - _r:
		global_position.y = _floor - _r
		if velocity.y > 70.0:
			_bounces += 1
			Game.sfx_at("stop_tyre", global_position, -14.0 + minf(12.0, velocity.y * 0.03), 0.1, 2.1 if ball else 1.0)
			if not ball:
				Game.fx.dust(Vector2(global_position.x, _floor), int(minf(9.0, velocity.y * 0.03)))
			velocity.y *= -0.5 if not ball else -0.62
		else:
			velocity.y = 0.0
		velocity.x = move_toward(velocity.x, 0.0, (150.0 if not ball else 60.0) * dt)
	_stay_in()
	var duck := Game.player
	if duck == null:
		return
	if mode == M.THROWN:
		_tail.add(global_position)
		_fly(was, duck)
	elif ball and absf(duck.velocity.x) > 40.0 and duck.global_position.distance_to(global_position) < 15.0:
		velocity = Vector2(duck.velocity.x * 1.25, minf(velocity.y, -70.0))  # Of course you can kick it.
		Game.sfx_at("stop_tyre", global_position, -12.0, 0.1, 2.2)


func _stay_in() -> void:
	var room := get_parent()
	if not room is Room:
		return
	var from: float = room.arena.position.x if not ball else room.bounds.position.x + 20.0
	var to: float = room.arena.end.x if not ball else room.bounds.end.x - 90.0
	if global_position.x < from + _r or global_position.x > to - _r:
		global_position.x = clampf(global_position.x, from + _r, to - _r)
		velocity.x *= -0.5


func _fly(was: Vector2, duck: Duckling) -> void:
	if _bounces >= 2 or velocity.length() < 70.0:
		drop(velocity)
		return
	if duck.touched_by(was, global_position, _r - 4.0) == "":
		return
	var answer := duck.receive({"dir": velocity.normalized(), "damage": 1, "force": 1.0, "strain": 0.34, "at": duck.center().lerp(global_position, 0.5)})
	match answer:
		"parry":
			send_back(1.0)
		"block", "hit":
			drop(Vector2(-velocity.x * 0.3, -170.0))
			Game.sfx("stop_tyre", 1.0)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if mode in [M.THROWN, M.BACK]:
		draw_set_transform(-global_position)
		_tail.draw(self, 9.0, Color("#ffdf8a", 0.5) if mode == M.BACK else Color(owner_dog.light() if is_instance_valid(owner_dog) else Color.WHITE, 0.4))
	var tex: Texture2D = BALL if ball else TYRE
	draw_set_transform(Vector2.ZERO, snappedf(_angle, PI / 12.0))
	draw_texture(tex, -tex.get_size() * 0.5)
