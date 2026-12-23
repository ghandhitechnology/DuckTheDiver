class_name PondBridge
extends Node2D
## A footbridge of planks on two ropes. It sags under whoever stands on it, and it shakes when somebody lands.
## Its position is one end, `to` is the other, seen from there.

const GAP := 14.0
const TIGHT := 3000.0
const HEAVY := 520.0  ## The planks themselves.
const DUCK := 5200.0  ## Whoever stands on it.
const DULL := 7.0
const PLANKS := preload("res://art/pond_planks.png")
const POST := preload("res://art/pond_bridge_post.png")

@export var to := Vector2(270, 0)
## Planks that are gone.
@export var lost: PackedInt32Array = []

var _n := 0
var _y: PackedFloat32Array = []
var _v: PackedFloat32Array = []
var _bodies: Array[StaticBody2D] = []
var _on := false
var _creak := 0.0
var _time := 0.0
var _look: PackedInt32Array = []


func _ready() -> void:
	add_to_group("airy")
	z_index = 4
	_n = roundi(to.x / GAP)
	_y.resize(_n + 1)
	_v.resize(_n + 1)
	var r := RandomNumberGenerator.new()
	r.seed = int(global_position.x)
	for i in _n:
		_look.append(-1 if i in lost else (3 if (i + 1) in lost or (i - 1) in lost else r.randi() % 3))
		if _look[i] < 0:
			_bodies.append(null)
			continue
		var b := StaticBody2D.new()
		b.add_to_group("one_way")
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(GAP + 3.0, 5.0)
		shape.shape = box
		shape.position.y = 2.5
		shape.one_way_collision = true
		b.add_child(shape)
		add_child(b)
		_bodies.append(b)
	for k in 900:  # It has been hanging there for a while.
		_step(1.0 / 120.0, -1.0, 0.0)
	_place()


## Height of the planks at x, both seen from the first end.
func top(x: float) -> float:
	var f := clampf(x / GAP, 0.0, _n - 0.001)
	return to.y * clampf(x / to.x, 0.0, 1.0) + lerpf(_y[int(f)], _y[int(f) + 1], fmod(f, 1.0))


func has_plank(x: float) -> bool:
	var i := int(x / GAP)
	return x > -4.0 and x < to.x + 4.0 and _look[clampi(i, 0, _n - 1)] >= 0


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in range(1, _n):
		var p := global_position + Vector2(i * GAP, _y[i])
		var d := p.distance_to(at)
		if d < radius:
			_v[i] += (signf(p.y - at.y) * 0.7 + dir.y) * power * 70.0 * (1.0 - d / radius)


func _step(dt: float, x: float, weight: float) -> void:
	for i in range(1, _n):
		var load := HEAVY
		if x >= 0.0:
			load += weight * maxf(0.0, 1.0 - absf(x / GAP - i))
		_v[i] += ((_y[i - 1] + _y[i + 1] - 2.0 * _y[i]) * TIGHT + load - _v[i] * DULL) * dt
	for i in range(1, _n):
		_y[i] += _v[i] * dt


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x - to.x * 0.5) > to.x * 0.5 + 420.0:
		return
	_time += dt
	_creak -= dt
	var at := duck.global_position - global_position
	var before := top(at.x)
	var on := at.x > -3.0 and at.x < to.x + 3.0 and absf(at.y - before) < 6.0 and duck.velocity.y > -20.0 and has_plank(at.x) and duck.is_on_floor()
	if on and not _on:
		var hard := clampf(duck._fall_speed, 0.0, 420.0)
		var i := clampi(roundi(at.x / GAP), 1, _n - 1)
		for k in range(-2, 3):
			if i + k > 0 and i + k < _n:
				_v[i + k] += hard * 0.42 * (1.0 - absf(k) * 0.28)
	_on = on
	var wind := sin(_time * 0.9) * 26.0
	for i in range(1, _n):
		_v[i] += wind * sin(i * 0.5 + _time * 1.3) * dt
	_step(dt, at.x if on else -1.0, DUCK * (0.35 if absf(duck.velocity.x) > 30.0 and sin(duck.body.walk * 2.0) > 0.0 else 1.0) if on else 0.0)
	_place()
	if on:
		YardThing.carry(duck, Vector2(0, top(at.x) - at.y))
		if _creak < 0.0 and absf(duck.velocity.x) > 20.0:
			_creak = randf_range(0.5, 1.1)
			Game.sfx_at("pond_plank", duck.global_position, -13.0, 0.2, randf_range(0.8, 1.2))
	queue_redraw()


func _place() -> void:
	for i in _n:
		if _bodies[i]:
			var a := top(i * GAP)
			var b := top((i + 1) * GAP - 0.01)
			_bodies[i].position = Vector2((i + 0.5) * GAP, (a + b) * 0.5)
			_bodies[i].rotation = atan2(b - a, GAP)


func _draw() -> void:
	var rope := Color("#b3a06a")
	var dark := Color("#33413c")
	draw_texture(POST, Vector2(-9, -36))
	draw_texture(POST, to + Vector2(-4, -36))
	var hand: PackedVector2Array = []
	for i in _n + 1:
		var f := float(i) / _n
		hand.append(Vector2(i * GAP, top(i * GAP) - 27.0 + sin(f * PI) * 5.0))
	draw_polyline(hand, dark, 2.0)
	draw_polyline(hand, rope, 1.0)
	for i in range(1, _n, 3):
		draw_line(hand[i], Vector2(i * GAP, top(i * GAP)), dark.lerp(rope, 0.4), 1.0)
	for i in _n:
		var a := Vector2(i * GAP, top(i * GAP))
		var b := Vector2((i + 1) * GAP, top((i + 1) * GAP - 0.01))
		draw_line(a + Vector2(0, 2), b + Vector2(0, 2), rope.darkened(0.3), 1.0)
		if _look[i] >= 0:
			draw_set_transform((a + b) * 0.5, snappedf((b - a).angle(), 0.02))
			draw_texture_rect_region(PLANKS, Rect2(-7, 0, 14, 6), Rect2(_look[i] * 14, 0, 14, 6))
			draw_set_transform(Vector2.ZERO)
