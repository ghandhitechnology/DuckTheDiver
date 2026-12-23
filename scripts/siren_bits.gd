class_name SirenBits
extends Node2D
## The small things in the black rain: crowns where drops burst, rings on the water, threads of steam where it
## hisses, the curtain that runs off the umbrella, drips from every roof afterwards, and the birds that go up from
## the reeds before it all begins. All of it is one draw call.

enum K { CROWN, RING, STEAM, DROP, BIRD, SPARK }
const MOST := 260
const INK := Color("#05090b")
const SPLIT := Color("#8f9a76")
const STEAM := Color("#b4b98c")
const BIRD := Color("#10242c")

var sky: SirenSky

var _n := 0
var _kind := PackedInt32Array()
var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _t := PackedFloat32Array()
var _life := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _batch: Fx.Batch
var _due := 0.0
var _run := 0.0
var _drip := 0.0
var _canopy_was := Vector2.INF
var _canopy_v := Vector2.ZERO
var _flown := false
var _time := 0.0
var _ledges: Array[Solid] = []


func _ready() -> void:
	z_as_relative = false
	z_index = 18
	top_level = true
	add_to_group("airy")
	var m := ShaderMaterial.new()
	m.shader = Fx.MATTER
	material = m
	_batch = Fx.Batch.new(self)
	for list in [_kind, _p, _v, _t, _life, _floor]:
		list.resize(MOST)
	for s in sky.room.find_children("*", "StaticBody2D", true, false):
		if s is Solid and s.size.y < 40.0 and s.visible:
			_ledges.append(s)


func clear() -> void:
	_n = 0
	_flown = false
	queue_redraw()


func add(kind: K, p: Vector2, v: Vector2, life: float, floor_y := INF) -> void:
	if _n >= MOST:
		return
	_kind[_n] = kind
	_p[_n] = p
	_v[_n] = v
	_t[_n] = life
	_life[_n] = life
	_floor[_n] = floor_y
	_n += 1


func _drop(i: int) -> void:
	_n -= 1
	for list in [_kind, _p, _v, _t, _life, _floor]:
		list[i] = list[_n]


## Blooms and blows throw the drops about.
func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if sky.room.event == SwampRoom.CALM:
		return
	radius *= 1.3
	for i in _n:
		var d := _p[i] - at
		var l := d.length()
		if l < radius and _kind[i] != K.BIRD:
			_v[i] += (d / maxf(l, 4.0) + dir * 0.7) * power * 170.0 * (1.0 - l / radius)
	if sky.room.rain_now() > 0.3 and power > 0.7:  # Everything that hung on the cloth flies off.
		var luck := Game.fx.luck
		for i in 16:
			var a := TAU * i / 16.0
			add(K.DROP, at + Vector2.from_angle(a) * 9.0, Vector2.from_angle(a) * luck.randf_range(70, 170) * minf(1.4, power) + dir * 60.0, 1.1, sky.map.roof(at.x))


func step(dt: float) -> void:
	_time += dt
	var luck := Game.fx.luck
	var room := sky.room
	var rain := room.rain_now()
	if room.event == SwampRoom.WARNING and not _flown and room.event_t > 1.0:
		_flown = true
		if room.event_t < 4.0:
			_fly_up()
	elif room.event != SwampRoom.WARNING:
		_flown = false
	if rain > 0.0:
		_land(dt, rain)
	_canopy(dt, rain)
	_drips(dt)
	_batch.n = 0
	for i in range(_n - 1, -1, -1):
		_t[i] -= dt
		if _t[i] <= 0.0:
			_drop(i)
			continue
		match _kind[i]:
			K.DROP:
				_v[i].y += 560.0 * dt
				_v[i].x *= 1.0 - 0.7 * dt
				_p[i] += _v[i] * dt
				if _p[i].y > _floor[i]:
					var at := Vector2(_p[i].x, _floor[i])
					_drop(i)
					add(K.RING if sky.map.is_water(at.x) and absf(sky.map.roof(at.x) - at.y) < 3.0 else K.CROWN, at, Vector2.ZERO, 0.24 if not sky.map.is_water(at.x) else 0.6)
					continue
			K.STEAM:
				_p[i] += (_v[i] + Vector2(room.wind_now() * 34.0, 0)) * dt
			K.BIRD:
				_v[i] += Vector2(signf(_v[i].x) * 34.0, -26.0 + 52.0 * sin(_time * 3.0 + i)) * dt
				_p[i] += _v[i] * dt
	for i in _n:
		_paint(i)
	queue_redraw()


## Drops that burst on whatever is under the sky here.
func _land(dt: float, rain: float) -> void:
	var luck := Game.fx.luck
	_due += dt * 150.0 * rain
	var u := sky.room.duck.umbrella
	var under: bool = sky.room.duck.under_umbrella()
	var top := sky.room.duck.canopy_center() if under else Vector2.ZERO
	var half := u.canopy_radius() if under else 0.0
	var smog := sky.room.smog_y() if sky.room.smog_now() > 0.4 else INF
	while _due > 1.0:
		_due -= 1.0
		var x := sky.corner.x + luck.randf() * 640.0
		if under and luck.randf() < 0.16:
			x = top.x + luck.randf_range(-half, half)
		var y := sky.map.roof(x)
		if under and absf(x - top.x) < half and y > top.y:
			add(K.CROWN, Vector2(x, top.y - 9.0 * (1.0 - pow((x - top.x) / half, 2.0))), Vector2.ZERO, 0.2)
			continue
		if y > sky.corner.y + 364.0 or y < sky.corner.y - 4.0 or y > smog + 3.0:
			continue
		if sky.map.is_water(x):
			add(K.RING, Vector2(x, y), Vector2.ZERO, luck.randf_range(0.5, 0.8))
			if luck.randf() < 0.2:
				get_tree().call_group("water", "poke", x, luck.randf_range(5, 13))
		else:
			add(K.CROWN, Vector2(x, y), Vector2.ZERO, 0.24)
			if luck.randf() < 0.2:
				add(K.STEAM, Vector2(x, y - 2.0), Vector2(luck.randf_range(-5, 5), luck.randf_range(-26, -14)), luck.randf_range(0.5, 1.0))


## Water runs down the cloth and off the end of every rib, all around you.
func _canopy(dt: float, rain: float) -> void:
	var duck: Duckling = sky.room.duck
	var u := duck.umbrella
	u.wet = move_toward(u.wet, 1.0 if rain > 0.2 and duck.under_umbrella() and not sky.room.under_roof(duck.center()) else 0.0, dt * (1.6 if rain > 0.2 else 0.35))
	var at := duck.canopy_center()
	if _canopy_was != Vector2.INF and dt > 0.0:
		_canopy_v = _canopy_v.lerp((at - _canopy_was) / dt, 0.3)
	_canopy_was = at
	if u.wet <= 0.05 or u.open < 0.4:
		return
	var luck := Game.fx.luck
	_run += dt * lerpf(10.0, 105.0, u.wet * minf(1.0, rain * 2.0 + 0.1))
	while _run > 1.0:
		_run -= 1.0
		var rib := luck.randi() % Umbrella.RIBS
		var p := duck.hand() + duck.to_world_dir(u.rim(rib))
		var out := p.x - at.x
		if luck.randf() * u.canopy_radius() > absf(out) + 4.0:  # Most of it finds its way to the two sides.
			continue
		add(K.DROP, p + Vector2(luck.randf_range(-1, 1), luck.randf_range(0, 5)), _canopy_v * 0.55 + Vector2(signf(out) * luck.randf_range(0, 9), luck.randf_range(0, 40)), 1.6, _ground_under(p))


func _ground_under(p: Vector2) -> float:
	var y := sky.map.roof(p.x)
	return y if y > p.y else maxf(p.y + 60.0, sky.map.ground(p.x))


## Afterwards every roof lets go of what it caught, one bright drop after the other.
func _drips(dt: float) -> void:
	var wet := sky.room.gleam_now() + 0.3 * sky.room.rain_now()
	if wet <= 0.0 or _ledges.is_empty():
		return
	_drip += dt * 9.0 * wet
	while _drip > 1.0:
		_drip -= 1.0
		var s: Solid = _ledges[Game.fx.luck.randi() % _ledges.size()]
		var x := s.global_position.x + Game.fx.luck.randf() * s.size.x
		var y := s.global_position.y + s.size.y
		if x < sky.corner.x or x > sky.corner.x + 640.0 or y > sky.corner.y + 360.0:
			continue
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, y + 2.0), Vector2(x, y + 420.0), 1))
		add(K.SPARK if sky.room.rain_now() <= 0.1 else K.DROP, Vector2(x, y), Vector2.ZERO, 2.0, hit.position.y if not hit.is_empty() else y + 420.0)


## All the birds in the reeds, at once.
func _fly_up() -> void:
	var luck := Game.fx.luck
	for i in 17:
		var x := sky.corner.x + luck.randf_range(20, 620)
		var y := sky.map.roof(x)
		if y > sky.corner.y + 380.0:
			y = sky.corner.y + 340.0
		var way := -1.0 if x < sky.room.duck.global_position.x else 1.0
		add(K.BIRD, Vector2(x, y - luck.randf_range(4, 14)), Vector2(way * luck.randf_range(50, 130), luck.randf_range(-210, -120)), luck.randf_range(3.2, 4.4))


func _paint(i: int) -> void:
	var p := _p[i]
	var f := _t[i] / _life[i]
	match _kind[i]:
		K.CROWN:
			var up := 1.0 - f
			_batch.dot(p + Vector2(-1.0, -1.0), Vector2(3, 1), INK)
			_batch.dot(p + Vector2(-2.0 - up * 3.0, -1.0 - up * 5.0), Vector2.ONE, INK)
			_batch.dot(p + Vector2(2.0 + up * 3.0, -1.0 - up * 4.0), Vector2.ONE, INK)
			_batch.dot(p + Vector2(0.0, -2.0 - up * 4.0), Vector2.ONE, SPLIT)
		K.RING:
			var r := 1.0 + (1.0 - f) * 9.0
			for side: float in [-1.0, 1.0]:
				_batch.dot(p + Vector2(side * r - 1.0, 1.0), Vector2(2.0 + r * 0.25, 1), Color(INK, minf(1.0, f * 1.8)))
			_batch.dot(p + Vector2(-r * 0.6, 2.0 + r * 0.16), Vector2(r * 1.2, 1), Color(INK, f))
			_batch.dot(p + Vector2(-r * 0.5, 0.0), Vector2(r, 1), Color(SPLIT, f * 0.7))
			if f > 0.8:
				_batch.dot(p + Vector2(0, -3), Vector2(1, 3), INK)
		K.STEAM:
			var wide := 1.0 + roundf((1.0 - f) * 2.0)
			_batch.dot(p, Vector2(wide, wide), Color(STEAM, 0.75 * f))
		K.DROP:
			var long := clampf(_v[i].length() * 0.022, 1.0, 7.0)
			_batch.line(p, p - _v[i].normalized() * long, 1.0, INK)
			_batch.dot(p - Vector2(1, 0), Vector2(2, 2), INK)
		K.SPARK:
			_v[i].y += 420.0 * get_process_delta_time()
			_p[i] += _v[i] * get_process_delta_time()
			if _p[i].y > _floor[i]:
				_t[i] = 0.0
				Game.fx.drops(Vector2(p.x, _floor[i]), 1, 0.25)
			_batch.dot(p, Vector2(1, 2), Color("#fff3cc"))
		K.BIRD:
			var beat := sin(_time * 27.0 + i * 1.9)
			var way := signf(_v[i].x)
			var o := p.round()
			_batch.dot(o + Vector2(-2, 0), Vector2(5, 2), BIRD)
			_batch.dot(o + Vector2(way * 3.0, -1.0), Vector2(2, 2), BIRD)
			for side: float in [-1.0, 1.0]:
				var elbow := o + Vector2(side * 3.0, -2.0 - beat * 2.0)
				_batch.line(o + Vector2(0, 0.5), elbow, 2.0, BIRD)
				_batch.line(elbow, elbow + Vector2(side * 4.0 - way, beat * 5.0), 1.5, BIRD)
