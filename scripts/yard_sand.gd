class_name YardSand
extends Node2D
## A sandpit. The sand is a row of small heights: feet press into it, landings throw it up, and it
## always trickles back until it can lie still. You wade through it.
##
## Its position is the left end, on the ground.

const STEP := 2.0
const STEEP := 1.15  ## Any steeper and it trickles.
const BOX := preload("res://art/y_sandbox.png")
const FILL := preload("res://art/y_sand.png")
const GRAINS: Array[Color] = [Color("#b8944f"), Color("#d5b875"), Color("#927038")]

@export var width := 150.0

var _y: PackedFloat32Array = []
var _bits: Array[Dictionary] = []
var _was_in := false
var _step_in := 0.0
var _awake := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 9
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for i in int(width / STEP) + 1:
		var x := i * STEP
		_y.append(8.0 + 3.0 * exp(-pow((x - 104.0) / 15.0, 2.0)) - 2.0 * exp(-pow((x - 76.0) / 12.0, 2.0)) + sin(x * 0.2) * 0.5)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var c := to_local(at)
	if c.y < -radius - 12.0 or c.x < -radius or c.x > width + radius or power < 0.12:
		return
	_awake = 5.0
	var thrown := 0
	for i in _y.size():
		var d := i * STEP - c.x
		var f := 1.0 - Vector2(d, c.y + 8.0).length() / radius
		if f > 0.0:
			var take := minf(_y[i] - 3.5, f * power * 2.2)
			if take > 0.0:
				_y[i] -= take
				if thrown < 26 and randf() < 0.7:
					thrown += 1
					_throw(Vector2(i * STEP, -_y[i]), Vector2(signf(d) * randf_range(10, 70) + dir.x * 60.0, randf_range(-150, -40)) * minf(power, 1.6), take * 0.6)
				else:
					_drop(i * STEP + signf(d) * randf_range(6, 22), take)
	if thrown > 4:
		Game.sfx_at("yard_sand", at, -9.0 + 4.0 * minf(power, 2.0), 0.12)


func _throw(p: Vector2, v: Vector2, much: float) -> void:
	_bits.append({"p": p, "v": v, "m": much, "c": GRAINS[randi() % 3]})


func _drop(x: float, much: float) -> void:
	var i := clampi(int(clampf(x, 0.0, width) / STEP), 0, _y.size() - 1)
	_y[i] = minf(12.0, _y[i] + much)


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x - width * 0.5) > 520.0:
		return
	var p := to_local(duck.global_position)
	var inside := p.x > 2.0 and p.x < width - 2.0 and p.y > -10.0
	if inside:
		var hard := absf(duck._fall_speed) if not _was_in and p.y > -3.0 else 0.0
		var walking := absf(duck.velocity.x)
		_step_in -= dt * walking
		if hard > 120.0 or (walking > 30.0 and _step_in < 0.0):
			_awake = 5.0
			_step_in = 17.0
			var deep := clampf(hard * 0.012, 0.0, 4.5) + (1.4 if walking > 30.0 else 0.0)
			for i in _y.size():
				var d := i * STEP - p.x
				if absf(d) < 9.0:
					var take := minf(_y[i] - 4.0, deep * (1.0 - absf(d) / 9.0))
					if take > 0.0:
						_y[i] -= take
						_drop(i * STEP + (signf(d) if randf() < 0.75 else -signf(d)) * randf_range(7, 13), take)
			for i in int(1 + deep * 2.0 + walking * 0.012):
				_throw(p + Vector2(randf_range(-6, 6), -8), Vector2(randf_range(-30, 30) + duck.velocity.x * 0.45, randf_range(-90, -30) - hard * 0.12), 0.3)
			Game.sfx_at("yard_sand", duck.global_position, -20.0 + deep * 2.5, 0.15, 1.1)
	_was_in = inside
	if _awake <= 0.0 and _bits.is_empty():
		return
	_awake -= dt
	for i in range(1, _y.size()):
		var over := _y[i] - _y[i - 1]
		if absf(over) > STEEP:
			var move := (absf(over) - STEEP) * 0.5 * minf(1.0, dt * 22.0)
			_y[i] -= signf(over) * move
			_y[i - 1] += signf(over) * move
		var flat := over * minf(0.4, dt * 0.5)  # And in the end it lies nearly level.
		_y[i] -= flat
		_y[i - 1] += flat
	for b in _bits:
		b.v.y += 620.0 * dt
		b.p += b.v * dt
		var i := int(b.p.x / STEP)
		if b.p.y > (-_y[i] if i >= 0 and i < _y.size() else 0.0) and b.v.y > 0.0:
			if i >= 0 and i < _y.size():
				_y[i] = minf(12.0, _y[i] + b.m)
			else:
				_drop(b.p.x, b.m)  # The wind brings it back.
			b.m = -1.0
			_awake = maxf(_awake, 0.6)
	_bits = _bits.filter(func(b): return b.m >= 0.0)
	queue_redraw()


func _draw() -> void:
	for i in _y.size() - 1:
		var h := roundf((_y[i] + _y[i + 1]) * 0.5)
		var x := i * STEP
		var lean := _y[i + 1] - _y[i]  # Light from the right.
		draw_texture_rect_region(FILL, Rect2(x, -h, STEP, h), Rect2(global_position.x + x, 0, STEP, h))
		draw_rect(Rect2(x, -h, STEP, 1), Color("#ead7a2") if lean < 0.25 else Color("#927038"))
	for b in _bits:
		draw_rect(Rect2(b.p.round(), Vector2(1, 1) if b.m < 0.4 else Vector2(2, 1)), b.c)
	draw_texture_rect_region(BOX, Rect2(-2, -6, width + 4, 12), Rect2(0, 0, 150, 12))
