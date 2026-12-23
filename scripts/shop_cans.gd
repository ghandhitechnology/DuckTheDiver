class_name ShopCans
extends Node2D
## Empty cans: a tower somebody built with care, and some that rolled away. They are exactly the
## size of the homes that tin crabs look for. They fall, bounce and roll when anything moves them.
##
## Its position is the floor under the middle of the tower.

const R := 5.0
const WEIGHT := 900.0
const BODY := Color("#7f9794")

@export_range(0, 6) var rows := 4  ## Cans in the lowest row of the tower.
@export var loose := 3  ## And this many lie around it.
@export var width := 120.0  ## How far around.
@export_range(0, 2) var label := 0

var _p: PackedVector2Array = []
var _v: PackedVector2Array = []
var _a: PackedFloat32Array = []
var _awake: PackedByteArray = []
var _round: PackedByteArray = []  ## 1 once it lies on its side and rolls.
var _count := 0  ## How many are awake.
var _clink := 0.0
var _rolling := 0.0
var _duck_in := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 4
	var r := RandomNumberGenerator.new()
	r.seed = int(global_position.x * 7.0 + global_position.y)
	for row in rows:
		var n := rows - row
		for i in n:
			_add(global_position + Vector2((i - (n - 1) * 0.5) * 15.0 + r.randf_range(-1, 1), -R - row * 10.0), 0)
	for i in loose:
		var side := -1.0 if i % 2 else 1.0
		_add(global_position + Vector2(side * r.randf_range(rows * 9.0 + 8.0, maxf(rows * 9.0 + 12.0, width * 0.5)), -R), 1)


func _add(at: Vector2, lying: int) -> void:
	_p.append(at)
	_v.append(Vector2.ZERO)
	_a.append(float(lying) * at.x)
	_awake.append(0)
	_round.append(lying)


func moving() -> int:
	return _count


## Wakes one can, and with it everything that stood on it.
func _wake(i: int, push: Vector2) -> void:
	_v[i] += push
	if _awake[i]:
		return
	_awake[i] = 1
	_count += 1
	if _clink <= 0.0:
		_clink = 0.045
		Game.sfx_at("can_hit", _p[i], -9.0, 0.16)
		Game.noise(_p[i], 190.0)
	for j in _p.size():
		if not _awake[j] and _p[j].y < _p[i].y - 5.0 and absf(_p[j].x - _p[i].x) < 13.0 and _p[i].y - _p[j].y < 14.0:
			_wake(j, push * 0.5 + Vector2(randf_range(-24, 24), randf_range(-30, 0)))


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if power < 0.2:
		return
	var before := _count
	for i in _p.size():
		var d := _p[i] - at
		if d.length() < radius * 1.25:
			_wake(i, (d.normalized() + dir + Vector2(0, -0.8)) * power * 130.0 * (1.0 - d.length() / (radius * 1.25)))
	if _count - before > 4:
		Game.sfx_at("can_fall", at, -5.0, 0.08)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or (_count == 0 and absf(duck.global_position.x - global_position.x) > width + 90.0):
		return
	_clink -= dt
	_rolling -= dt
	_duck_in -= dt
	_kicked(duck)
	if _count == 0:
		return
	var space := get_world_2d().direct_space_state
	for i in _p.size():
		if _awake[i]:
			_fall(i, dt, space)
	queue_redraw()


## Feet and umbrellas.
func _kicked(duck: Duckling) -> void:
	var here := duck.center()
	if absf(here.y - global_position.y + 30.0) > 90.0:
		return
	var fast := duck.velocity.length() > 45.0
	var swings := duck.state in [Duckling.S.SWING, Duckling.S.THRUST, Duckling.S.SPIN, Duckling.S.DOWN_STAB, Duckling.S.LUNGE, Duckling.S.DIVE]
	if not fast and not swings:
		return
	var woken := 0
	for i in _p.size():
		var d := _p[i] - here
		if fast and absf(d.x) < 11.0 and absf(d.y) < 14.0 and _v[i].length() < 60.0:
			_wake(i, Vector2(duck.velocity.x * randf_range(0.7, 1.15), randf_range(-90, -30)))
			woken += 1
		elif swings and _duck_in <= 0.0 and Game.seg_dist(_p[i], duck.hand(), duck.tip()) < 9.0:
			_wake(i, Vector2(duck.facing * randf_range(120, 260), randf_range(-210, -80)))
			woken += 1
	if swings and woken > 0:
		_duck_in = 0.12
	if woken > 2:
		Game.sfx_at("can_fall", here, -5.0, 0.08)


func _fall(i: int, dt: float, space: PhysicsDirectSpaceState2D) -> void:
	var p := _p[i]
	var v := _v[i] + Vector2(0, WEIGHT * dt)
	var air := Game.wind_at(p)
	if air != Vector2.ZERO:
		v += (air - v) * 0.7 * dt
	v = v.limit_length(520.0)
	if absf(v.x) > 1.0:
		var side := space.intersect_ray(PhysicsRayQueryParameters2D.create(p, p + Vector2(v.x * dt + signf(v.x) * R, 0), 1))
		if side and absf(side.normal.x) > 0.7:
			v.x *= -0.4
		else:
			p.x += v.x * dt
	var on_floor := false
	if v.y >= 0.0:
		var low := space.intersect_ray(PhysicsRayQueryParameters2D.create(p, p + Vector2(0, v.y * dt + R), 1))
		if low:
			p.y = low.position.y - R
			on_floor = true
			if v.y > 70.0:
				if _clink <= 0.0:
					_clink = 0.06
					Game.sfx_at("can_hit", p, clampf(-22.0 + v.y * 0.045, -20.0, -7.0), 0.18)
				v.y *= -0.34
				v.x += randf_range(-22, 22)
			else:
				v.y = 0.0
			_round[i] = 1
	if not on_floor:
		p.y += v.y * dt
		_a[i] += (v.x * 0.05 + 4.0 * signf(v.x)) * dt
		if p.y > global_position.y + 900.0:
			_awake[i] = 0
			_count -= 1
	else:
		v.x = move_toward(v.x, 0.0, 62.0 * dt)
		_a[i] += v.x * dt / R
		if absf(v.x) > 45.0 and _rolling <= 0.0:
			_rolling = 0.75
			Game.sfx_at("can_roll", p, -15.0, 0.12)
		if absf(v.x) < 2.0 and v.y == 0.0:
			v = Vector2.ZERO
			_awake[i] = 0
			_count -= 1
	_p[i] = p
	_v[i] = v


func _draw() -> void:
	var paper: Color = TinCrab.LABELS[label]
	for i in _p.size():
		var at := (_p[i] - global_position).round()
		if _round[i] and (not _awake[i] or absf(_v[i].y) < 60.0):  # Seen from its end: a lid, and the lid's cut edge.
			draw_circle(at, 5.0, Color("#4a5f60"))
			draw_circle(at, 4.2, BODY)
			draw_circle(at, 2.6, Color("#5d7472"))
			draw_line(at + Vector2.from_angle(_a[i]) * 1.0, at + Vector2.from_angle(_a[i]) * 4.0, Color("#e6f0e6"), 1.0)
			draw_rect(Rect2(at + Vector2(-2, -5), Vector2(4, 1)), Color("#e6f0e6"))
			continue
		draw_set_transform(at, _a[i] if _awake[i] else 0.0)
		draw_rect(Rect2(-7, -5, 14, 10), BODY)
		draw_rect(Rect2(-4, -5, 9, 10), paper)
		draw_rect(Rect2(-4, -2, 9, 3), Color("#efe2bd"))
		draw_rect(Rect2(-7, -5, 14, 1), Color("#e6f0e6"))
		draw_rect(Rect2(-7, 4, 14, 1), Color("#4a5f60"))
		draw_rect(Rect2(-8, -4, 1, 8), Color("#c4d3cd"))
		draw_rect(Rect2(-2, 2, 3, 2), Color("#8a4f3a"))
		draw_set_transform(Vector2.ZERO)
