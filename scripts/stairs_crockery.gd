class_name StairsCrockery
extends Node2D
## Dinner is still laid. Every plate and cup is loose: they hop and rattle when you land on the table,
## slide when you push past, and fall off the end if you push far enough.
##
## Its position is the left end of the table top.

const PICTURE := preload("res://art/stairs_crockery.png")
const CELL := Vector2(26, 18)
## Cell in the picture, half as wide as the thing is, and whether it breaks.
const KINDS := {"plate": [0, 10.0, true], "cup": [1, 4.0, true], "pot": [2, 12.0, false], "glass": [3, 3.0, true], "bread": [4, 7.0, false]}

@export var width := 132.0
@export var high := 57.0  ## The floor is this far below.
@export var laid := PackedStringArray(["plate", "cup", "pot", "glass", "plate"])
@export var places := PackedFloat32Array([14, 34, 66, 98, 118])

var things: Array[Dictionary] = []
var _quiet := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = -3
	for i in laid.size():
		things.append({"kind": laid[i], "x": places[i], "h": 0.0, "vx": 0.0, "vh": 0.0, "a": 0.0, "va": 0.0, "low": 0.0, "whole": true})


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var c := at - global_position
	var on_table := dir == Vector2.DOWN and absf(c.y) < 5.0 and c.x > -8.0 and c.x < width + 8.0
	for t in things:
		var d := Vector2(t.x, -t.h - 4.0) - c
		if on_table and t.low == 0.0:  # The whole table jumps.
			_hop(t, power * 240.0 * (1.0 - absf(d.x) / 190.0))
		elif d.length() < radius * 1.3:
			_hop(t, power * 110.0)
			t.vx += (d.normalized().x + dir.x) * power * 90.0


func _hop(t: Dictionary, up: float) -> void:
	if not t.whole or up < 12.0:
		return
	t.vh = maxf(t.vh, up * randf_range(0.8, 1.2))
	t.va += randf_range(-3.0, 3.0)
	if _quiet <= 0.0:
		_quiet = 0.12
		Game.sfx_at("stairs_plates", global_position + Vector2(t.x, 0), -13.0 + minf(up * 0.09, 9.0), 0.1, randf_range(0.92, 1.12))


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 420.0:
		return
	_quiet -= dt
	var me := duck.global_position - global_position
	var moved := false
	for t in things:
		if not t.whole:
			continue
		var half: float = KINDS[t.kind][1]
		if absf(me.y + t.low * -1.0) < 6.0 and absf(me.x - t.x) < half + 5.0 and absf(duck.velocity.x) > 20.0:  # Out of the way, please.
			t.vx = move_toward(t.vx, duck.velocity.x * 0.55, 900.0 * dt)
			if t.h <= 0.0 and randf() < dt * 14.0:
				_hop(t, 26.0)
		if t.h <= 0.0 and t.vh <= 0.0 and absf(t.vx) < 1.0 and absf(t.a) < 0.01 and absf(t.va) < 0.05:
			continue
		moved = true
		t.x += t.vx * dt
		t.vh -= 620.0 * dt
		t.h += t.vh * dt
		var off: bool = t.low == 0.0 and (t.x < -2.0 or t.x > width + 2.0)
		if off:
			t.low = high
			t.h += high
			t.vh = minf(t.vh, 0.0)
		if t.h <= 0.0:
			t.h = 0.0
			if t.low > 0.0 and t.vh < -170.0 and KINDS[t.kind][2]:
				_smash(t)
				continue
			if t.vh < -46.0:
				if _quiet <= 0.0:
					_quiet = 0.07
					Game.sfx_at("stairs_plates", global_position + Vector2(t.x, t.low), -16.0 + minf(-t.vh * 0.05, 8.0), 0.1, randf_range(1.0, 1.3))
				t.vh *= -0.36
			else:
				t.vh = 0.0
			t.vx = move_toward(t.vx, 0.0, 420.0 * dt)
		t.va += (-t.a * 420.0 - t.va * 9.0) * dt
		t.a = clampf(t.a + t.va * dt, -0.5, 0.5)
	if moved:
		queue_redraw()


func _smash(t: Dictionary) -> void:
	t.whole = false
	var at := global_position + Vector2(t.x, t.low)
	Game.sfx_at("stairs_smash", at, -3.0, 0.08)
	for i in 5:
		Game.fx.scrap(at + Vector2(randf_range(-4, 4), -3), Vector2(randf_range(-70, 70), randf_range(-120, -50)), at.y, Color("#d6d3cb"))
	queue_redraw()


func _draw() -> void:
	for t in things:
		var at := Vector2(roundf(t.x), roundf(t.low - t.h))
		if not t.whole:
			for i in 5:
				draw_rect(Rect2(at + Vector2(i * 4 - 9, -2 - i % 2), Vector2(3, 2)), Color("#abacae") if i % 2 else Color("#d6d3cb"))
			continue
		draw_set_transform(at, t.a)
		draw_texture_rect_region(PICTURE, Rect2(-13, -18, 26, 18), Rect2(Vector2(KINDS[t.kind][0] * CELL.x, 0), CELL))
	draw_set_transform(Vector2.ZERO)
