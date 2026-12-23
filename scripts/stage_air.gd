class_name StageAir
extends Node2D
## Everything loose in the air of a boss fight, near and far: leaves, feathers, embers, seeds and drops.
## All of it rides the same wind, and blooms and wing beats blow it about. Also the splashes that rain
## makes on the ground, the water, the boss and the umbrella. Both are drawn in one go.

const MANY := 84
const SPLASHES := 90
enum K { EMBER, SEED, FEATHER, LEAF, DROP, GOLD }
const NAMES := {"ember": K.EMBER, "seed": K.SEED, "feather": K.FEATHER, "leaf": K.LEAF, "drop": K.DROP, "gold": K.GOLD}

var stage: BossStage

var _at := PackedVector2Array()  ## On screen.
var _v := PackedVector2Array()
var _deep := PackedFloat32Array()  ## Below 1 is behind the fighters, above 1 in front.
var _kind := PackedInt32Array()
var _turn := PackedFloat32Array()
var _show := PackedFloat32Array()
var _corner := Vector2.INF
var _back: Fx.Batch
var _front: Fx.Batch
var _time := 0.0

var _drop_at := PackedVector2Array()
var _drop_t := PackedFloat32Array()
var _next := 0
var _tops := PackedFloat32Array()  ## The highest ground every 8 pixels.
var _tops_from := 0.0
var _wet_y := INF
var _wet_from := 0.0
var _wet_to := 0.0


func _ready() -> void:
	add_to_group("airy")
	top_level = true
	z_as_relative = false
	z_index = -5
	var m := ShaderMaterial.new()
	m.shader = Fx.MATTER
	material = m
	var near := Node2D.new()
	near.z_as_relative = false
	near.z_index = 56
	near.material = m
	add_child(near)
	_back = Fx.Batch.new(self)
	_front = Fx.Batch.new(near)
	for list in [_at, _v, _deep, _kind, _turn, _show]:
		list.resize(MANY)
	_drop_at.resize(SPLASHES)
	_drop_t.resize(SPLASHES)
	for i in MANY:
		_deep[i] = [0.45, 0.6, 0.8, 0.95, 1.0, 1.15, 1.5][i % 7] + Game.fx.luck.randf() * 0.08
		_at[i] = Vector2(Game.fx.luck.randf_range(-30, 670), Game.fx.luck.randf_range(-20, 320))
		_turn[i] = Game.fx.luck.randf() * TAU
		_kind[i] = -1
	_find_tops()


## Looks once where the rain will land: on the highest solid thing at every place in the arena.
func _find_tops() -> void:
	var a: Rect2 = stage.room.arena
	_tops_from = a.position.x - 80.0
	_tops.resize(int((a.size.x + 160.0) / 8.0))
	_tops.fill(stage.look.floor)
	for body in stage.room.find_children("*", "StaticBody2D", true, false):
		if not "size" in body or body.global_position.y < 40.0:
			continue
		for i in _tops.size():
			var x := _tops_from + i * 8.0
			if x >= body.global_position.x and x <= body.global_position.x + body.size.x:
				_tops[i] = minf(_tops[i], body.global_position.y)
	for w in get_tree().get_nodes_in_group("water"):
		if "width" in w:
			_wet_y = w.global_position.y
			_wet_from = w.global_position.x
			_wet_to = _wet_from + w.width


## The surface that rain would hit there: ground, a ledge or water.
func top_at(x: float) -> float:
	var y := _tops[clampi(int((x - _tops_from) / 8.0), 0, _tops.size() - 1)]
	return minf(y, _wet_y) if x > _wet_from and x < _wet_to else y


func alive() -> bool:
	return stage.dawn >= 0.0 and stage.dawn < 26.0


func on_burst(center: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if not stage.visible:
		return
	var c := center - stage.corner
	radius *= 1.3
	for i in MANY:
		var d := _at[i] - c
		var l := d.length()
		if l < radius:
			_v[i] += (d / maxf(l, 6.0) + dir * 0.8) * power * 190.0 * (1.0 - l / radius) * minf(1.0, _deep[i])


## Everything in the air flies away from a place, for a scream.
func blow_out(at: Vector2, speed: float) -> void:
	for i in MANY:
		var d := _at[i] - (at - stage.corner)
		_v[i] += d.normalized() * speed * Game.fx.luck.randf_range(0.5, 1.2) * minf(1.2, _deep[i])


func step(dt: float) -> void:
	_time += dt
	if _corner == Vector2.INF:
		_corner = stage.corner
	var moved := stage.corner - _corner
	_corner = stage.corner
	_back.n = 0
	_front.n = 0
	var many := int(MANY * clampf(lerpf(0.55, 1.0, stage.storm) * stage.dark, 0.0, 1.0))
	var names: Array = stage.look.loose_storm if stage.storm > 0.5 else stage.look.loose
	if stage.dawn >= 0.0:
		names = stage.look.loose_won
		many = int(MANY * 0.8)
	if names.is_empty():
		many = 0
	var calm := 1.0 - 0.96 * stage.hush * (1.0 if stage.dawn < 0.0 else 0.0)  # Before the scream everything hangs in the air.
	var wind := Vector2.ZERO
	for i in MANY:
		var goal := 1.0 if i < many else 0.0
		_show[i] = move_toward(_show[i], goal, dt * 1.4)
		if _show[i] <= 0.0:
			_kind[i] = -1
			continue
		if _kind[i] < 0:
			_kind[i] = NAMES[names[i % names.size()]]
		var p := _at[i] - moved * _deep[i]
		var k := _kind[i]
		if i % 4 == 0:  # Neighbours share the wind. Asking for each one costs too much.
			wind = stage.air_at(p + stage.corner)
		var deep := _deep[i]
		var want := wind * deep
		var phase := _turn[i]
		match k:
			K.EMBER:
				want += Vector2(-9.0 + 12.0 * sin(_time * 1.3 + i), -15.0 - 6.0 * sin(_time * 0.8 + i * 2.0))
			K.SEED:
				want += Vector2(-7.0 + 7.0 * sin(_time * 0.6 + i), 3.0 + 5.0 * sin(_time * 0.9 + i * 1.3))
			K.FEATHER, K.GOLD:
				want += Vector2(24.0 * sin(_time * 1.7 + i * 2.1), 24.0)
				phase += (1.4 * sin(_time * 1.7 + i) + wind.x * 0.02) * dt
			K.LEAF:
				want += Vector2(-30.0, 26.0 + 20.0 * sin(_time * 2.3 + i))
				phase += (5.0 + wind.x * 0.03) * dt
			K.DROP:
				want += Vector2(-60.0, 250.0)
		_turn[i] = phase
		var v := _v[i]
		v += (want * calm - v) * minf(1.0, dt * 2.6)
		_v[i] = v
		p += v * dt * lerpf(1.0, calm, 0.9)
		if p.x < -30.0 or p.x > 670.0 or p.y < -30.0 or p.y > 340.0:
			p = Vector2(wrapf(p.x, -30.0, 670.0), wrapf(p.y, -30.0, 340.0))
			_kind[i] = NAMES[names[Game.fx.luck.randi() % names.size()]]
		_at[i] = p
		_paint(i, k, p + stage.corner, deep, minf(1.0, _show[i] * 1.5))
	_splashes(dt)
	queue_redraw()
	_front.node.queue_redraw()


func _paint(i: int, k: int, p: Vector2, deep: float, show: float) -> void:
	var on := _front if deep > 1.05 else _back
	var far := clampf(1.0 - deep, 0.0, 0.6)
	var lit := minf(0.7, stage.flash)
	match k:
		K.EMBER:
			if sin(_time * 5.0 + i * 1.7) > -0.5:
				on.dot(p, Vector2.ONE * (2.0 if deep > 0.9 else 1.0), Color(Color("#ffb05a").darkened(far * 0.7), show))
		K.SEED:
			on.dot(p, Vector2.ONE * (2.0 if deep > 1.1 else 1.0), Color(Color("#e6d4a4").darkened(far * 0.8), show * (0.45 + 0.4 * sin(_time * 1.1 + i))))
		K.FEATHER, K.GOLD:
			var c: Color = stage.look.feather if k == K.FEATHER else Color("#ffd97a")
			on.sprite(p, Vector2(int(fposmod(_turn[i], PI) / PI * 7.99) * 16, 320), Vector2(16, 16), Color(c.darkened(far).lerp(Color.WHITE, lit * 0.6), show))
		K.LEAF:
			on.sprite(p, Vector2(int(fposmod(_turn[i], PI) / PI * 7.99) * 8, 336), Vector2(8, 8), Color((stage.look.leaf if deep < 1.05 else Color("#0c1820")).darkened(far * 0.5).lerp(Color("#cfe0ea"), lit * 0.5), show))
		K.DROP:
			on.line(p, p - _v[i] * 0.04, 1.0, Color(Color("#a9c2d0"), show * 0.7))


## Rain that lands: a crown on water, sparks of spray on anything hard.
func _splashes(dt: float) -> void:
	var wet := smoothstep(0.4, 1.0, stage.storm) * (1.0 if stage.dawn < 0.0 else maxf(0.0, 1.0 - stage.dawn))
	if wet > 0.0:
		var duck: Duckling = stage.room.duck
		var under := duck.umbrella.open > 0.5 and not duck.umbrella.flipped and duck.aim_dir().y < -0.3
		var top := duck.canopy_center() if under else Vector2.ZERO
		var half := duck.umbrella.canopy_radius() if under else 0.0
		var many := dt * 300.0 * wet
		for i in int(many) + int(Game.fx.luck.randf() < fposmod(many, 1.0)):
			var x := stage.corner.x + Game.fx.luck.randf() * 640.0
			if under and i == 0 and Game.fx.luck.randf() < 0.35:
				x = top.x + Game.fx.luck.randf_range(-half, half)
			elif i == 1 and Game.fx.luck.randf() < 0.3 and is_instance_valid(stage.boss):
				x = stage.boss.global_position.x + Game.fx.luck.randf_range(-34, 34)
			var y := top_at(x)
			if under and absf(x - top.x) < half:
				y = top.y - 9.0 * (1.0 - pow((x - top.x) / half, 2.0))
			elif is_instance_valid(stage.boss) and stage.boss.has_method("rain_top"):
				y = minf(y, stage.boss.rain_top(x))
			_drop_at[_next] = Vector2(x, y)
			_drop_t[_next] = 0.2
			_next = (_next + 1) % SPLASHES
	var c := Color("#a9c6cf").lerp(Color("#f0f8ff"), minf(1.0, stage.flash * 1.4))
	for i in SPLASHES:
		var t := _drop_t[i]
		if t <= 0.0:
			continue
		_drop_t[i] = t - dt
		var p := _drop_at[i]
		var up := 1.0 - t / 0.2
		if p.y == _wet_y and up > 0.45:  # A ring on the water.
			var r := 1.0 + up * 4.0
			_front.dot(p + Vector2(-r - 1.0, 1), Vector2(2, 1), c)
			_front.dot(p + Vector2(r - 1.0, 1), Vector2(2, 1), c)
		else:
			_front.dot(p + Vector2(0, -1.0 - up * 3.0), Vector2.ONE, c)
			_front.dot(p + Vector2(-1.0 - up * 3.0, -up * 5.0), Vector2.ONE, c)
			_front.dot(p + Vector2(1.0 + up * 3.0, -up * 4.0), Vector2.ONE, c)
