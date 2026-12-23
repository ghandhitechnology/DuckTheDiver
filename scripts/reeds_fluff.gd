class_name ReedsFluff
extends Node2D
## The down of cattails. It hangs in the air for seconds, goes wherever the air goes, settles on water and
## drifts there, and jumps up again when somebody runs past.
##
## Anything that bursts calls ReedsFluff.puff().

const MOST := 420

static var here: ReedsFluff

var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _t := PackedFloat32Array()
var _w := PackedFloat32Array()
var _low := PackedFloat32Array()  ## Where it will land.
var _still := PackedByteArray()  ## 0 in the air, 1 on the ground, 2 on water.
var _time := 0.0
var _waters: Array[Node] = []


func _ready() -> void:
	here = self
	add_to_group("airy")
	z_index = 13


func _exit_tree() -> void:
	if here == self:
		here = null


static func puff(at: Vector2, push: Vector2, count: int) -> void:
	if is_instance_valid(here):
		here._puff(at, push, count)


func _puff(at: Vector2, push: Vector2, count: int) -> void:
	_waters = get_tree().get_nodes_in_group("water")
	for i in count:
		if _p.size() >= MOST:
			return
		var way := Vector2.from_angle(randf() * TAU)
		_p.append(at + way * randf() * 5.0)
		_v.append(push * randf_range(0.3, 1.0) + way * randf_range(8, 85))
		_t.append(randf_range(5.0, 9.5))
		_w.append(randf() * TAU)
		_low.append(INF)
		_still.append(0)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in _p.size():
		var d := _p[i] - at
		var l := d.length()
		if l < radius * 1.3:
			_v[i] += (d / maxf(l, 4.0) + dir * 0.9 + Vector2(0, -0.35)) * power * 140.0 * (1.0 - l / (radius * 1.3))
			_still[i] = 0


## The ground or the water under it. Only looked up when it comes near.
func _floor_under(p: Vector2) -> float:
	for w: Node2D in _waters:
		if is_instance_valid(w) and p.x > w.global_position.x and p.x < w.global_position.x + w.width and p.y < w.global_position.y + 4.0:
			return w.global_position.y
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(p, p + Vector2(0, 260), 1))
	return hit.position.y if hit else p.y + 200.0


func _physics_process(dt: float) -> void:
	if _p.is_empty():
		return
	_time += dt
	var duck := Game.player
	var from := duck.center() if duck else Vector2.INF
	var pull := duck.velocity if duck else Vector2.ZERO
	var i := 0
	while i < _p.size():
		_t[i] -= dt
		if _t[i] <= 0.0:
			_drop(i)
			continue
		var p := _p[i]
		if from.distance_squared_to(p) < 260.0 and pull.length_squared() > 900.0:  # It swirls behind you.
			_v[i] += (pull * 2.6 + Vector2(0, -70)) * dt * 4.0
			_still[i] = 0
		if _still[i] == 0:
			if _low[i] == INF or p.y > _low[i]:
				_low[i] = _floor_under(p + Vector2(0, -6))
			var air := Vector2(9.0 + 13.0 * sin(_time * 0.8 + p.y * 0.03 + _w[i]), 7.0 + 9.0 * sin(_time * 1.7 + p.x * 0.05 + _w[i]))
			if i % 4 == 0:
				air += Game.wind_at(p) * 0.8
				_v[i] = _v[i].lerp(air, 1.0 - exp(-dt * 8.0))
			else:
				_v[i] = _v[i].lerp(air, 1.0 - exp(-dt * 2.1))
			_p[i] = p + _v[i] * dt
			if _p[i].y >= _low[i] and _v[i].y > 0.0:
				_p[i].y = _low[i]
				_still[i] = 2 if _waters.any(func(w: Node2D) -> bool: return is_instance_valid(w) and absf(w.global_position.y - _p[i].y) < 1.0 and p.x > w.global_position.x and p.x < w.global_position.x + w.width) else 1
				if _still[i] == 2:
					get_tree().call_group("water", "poke", p.x, 1.6)
		elif _still[i] == 2:
			_p[i].x += (3.0 + 3.0 * sin(_time * 0.5 + _w[i])) * dt
		i += 1
	queue_redraw()


func _drop(i: int) -> void:
	var last := _p.size() - 1
	_p[i] = _p[last]
	_v[i] = _v[last]
	_t[i] = _t[last]
	_w[i] = _w[last]
	_low[i] = _low[last]
	_still[i] = _still[last]
	_p.resize(last)
	_v.resize(last)
	_t.resize(last)
	_w.resize(last)
	_low.resize(last)
	_still.resize(last)


func _draw() -> void:
	for i in _p.size():
		var a := clampf(_t[i] * 0.7, 0.0, 1.0)
		var p := _p[i].round()
		draw_rect(Rect2(p, Vector2(1, 1)), Color(1.0, 0.96, 0.84, a))
		if _still[i] == 0:
			var up := 1.0 if sin(_time * 5.0 + _w[i]) > 0.0 else -1.0
			draw_rect(Rect2(p + Vector2(-1, -up), Vector2(3, 1)), Color(1.0, 0.94, 0.8, a * 0.55))
			draw_rect(Rect2(p + Vector2(0, -2.0 * up), Vector2(1, 1)), Color(1.0, 0.94, 0.8, a * 0.4))
