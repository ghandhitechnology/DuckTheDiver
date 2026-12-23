class_name StairsPiano
extends Node2D
## The keys of a piano. A duckling is just heavy enough to press them. It is still more or less in tune,
## and in the same key as the radio upstairs.
##
## Its position is the left end of the keys.

const WIDE := 7.0
const SCALE := [-12, -10, -9, -7, -5, -4, -2, 0, 2, 3, 5, 7, 8, 10]  ## Steps from A, in A minor.
const TUNING := [0.0, 0.0, 0.12, 0.0, -0.1, 0.0, 0.0, 0.0, 0.0, 0.14, 0.0, 0.0, -0.12, 0.0]  ## Thirty damp years.

var _key := -1
var _down: PackedFloat32Array = []


func _ready() -> void:
	z_index = -4
	_down.resize(SCALE.size())


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	var p := duck.global_position - global_position
	var k := -1
	if duck.is_on_floor() and absf(p.y) < 3.0:
		k = floori(p.x / WIDE)
		if k < 0 or k >= SCALE.size():
			k = -1
	if k != _key and k >= 0:
		Game.sfx_at("stairs_key", duck.global_position, 0.0, 0.0, pow(2.0, (SCALE[k] + TUNING[k]) / 12.0))
		_down[k] = 1.0
	_key = k
	var moving := false
	for i in _down.size():
		if _down[i] > 0.0:
			_down[i] = 1.0 if i == k else maxf(0.0, _down[i] - dt * 6.0)
			moving = true
	if moving:
		queue_redraw()


func _draw() -> void:
	for i in _down.size():
		var low := roundf(_down[i])
		draw_rect(Rect2(i * WIDE, low, WIDE - 1.0, 3), Color("#d6d3cb") if low == 0.0 else Color("#8b8e96"))
		draw_rect(Rect2(i * WIDE + WIDE - 1.0, 0, 1, 3), Color("#2c3242"))
		if i % 7 in [0, 1, 3, 4, 5]:
			draw_rect(Rect2(i * WIDE + WIDE - 3.0, -1, 4, 2), Color("#10161f"))
