class_name VillageBell
extends Node2D
## The bell on the pier. The fishermen's wives rang it to call the boats home, and it still brings the
## wind: it comes from behind the bell and blows across the water. The drowned bell answers.
##
## Its position is the foot of its post.

const POST := preload("res://art/vl_bell_post.png")
const BELL := preload("res://art/vl_bell.png")
const HANG := Vector2(-3, -69)  ## Where it hangs, seen from the foot of the post.

@export var side := -1  ## Where the wind will come from: -1 left, 1 right.

var _a := 0.0
var _vel := 0.0
var _pull := 0.0
var _quiet := 0.0
var _rope: Rope


func _ready() -> void:
	add_to_group("usable")
	add_to_group("airy")
	z_index = -4
	_rope = Rope.new(global_position + _hook() + Vector2(0, 12), 44.0, 8)


func _hook() -> Vector2:
	return HANG if side < 0 else HANG * Vector2(-1, 1)


func use_text() -> String:
	return "{up}  RING FOR THE WIND"


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x - _hook().x) < 18.0 and absf(p.y - global_position.y) < 24.0


func use() -> void:
	if _quiet > 0.0:
		return
	_pull = 1.0
	_ring(1.0)
	get_tree().call_group("village_wind", "call_from", side)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + _hook() - at
	if d.length() < radius + 20.0:
		_vel += (signf(d.x) * 0.6 + dir.x) * power * 7.0
		if power > 0.6 and _quiet <= 0.0:
			_ring(0.4)
	for i in range(1, _rope.points.size()):
		if (_rope.points[i] - at).length() < radius:
			_rope.push(i, (_rope.points[i] - at).normalized() * power * 0.9)


func _ring(hard: float) -> void:
	_quiet = 1.1 * hard
	_vel += 8.0 * hard * (1.0 if _a <= 0.0 else -1.0)
	Game.sfx_at("village_bell", global_position + _hook(), -4.0 + linear_to_db(hard), 0.0)
	Game.fx.ring(global_position + _hook() + Vector2(0, 6), 20.0 * hard + 6.0)
	Game.noise(global_position, 260.0 * hard)
	if hard > 0.9:
		get_tree().create_timer(0.62, false).timeout.connect(func(): if is_inside_tree(): Game.sfx_at("village_bell", global_position + _hook(), -9.0, 0.0))
		get_tree().call_group("village_deep_bell", "answer", 1.9)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 460.0:
		return
	_quiet -= dt
	_pull = move_toward(_pull, 0.0, dt * 2.6)
	_vel += (-_a * 60.0 - _vel * 1.5 + Game.wind_at(global_position + _hook()).x * 0.05 * sin(Game.time * 4.0)) * dt
	_a = clampf(_a + _vel * dt, -1.0, 1.0)
	for i in range(1, _rope.points.size()):
		_rope.push(i, Vector2(Game.wind_at(_rope.points[i]).x * 0.00006 * i, 0))
		if duck.center().distance_to(_rope.points[i]) < 9.0:
			_rope.push(i, Vector2(duck.velocity.x * dt * 0.1, 0))
	_rope.tick(dt, global_position + _hook() + Vector2(0, 12).rotated(-_a) + Vector2(0, 9.0 * sin(_pull * PI)), 620.0, 2.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-side, 1))
	draw_texture(POST, Vector2(-14 - 3, -78) if side < 0 else Vector2(-14 - 3, -78))
	draw_set_transform(_hook(), -_a)
	draw_texture(BELL, Vector2(-6, 0))
	draw_set_transform(Vector2.ZERO)
	var p := _rope.points
	for i in p.size() - 1:
		draw_line(p[i] - global_position, p[i + 1] - global_position, Color("#b98f47") if i < p.size() - 2 else Color("#e4d6a0"), 1.0 if i < p.size() - 2 else 2.0)
