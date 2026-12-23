class_name PondSluice
extends Node2D
## A sluice gate in the wall between two basins. Hit it, and it drops: the water runs from the higher basin into the
## lower one and takes everything along that floats. After a while it climbs up again, but never while somebody is
## in the way. Its position is the top of the gate, in the middle.

enum S { SHUT, OPEN, CLOSING }

const WIDE := 24.0
const TALL := 82.0
const DROP := 78.0
const RUNS := 3.4  ## Seconds that the water really pulls.
const STAYS := 9.0
const PULL := 250.0
const GATE := preload("res://art/pond_gate.png")
const FRAME := preload("res://art/pond_gate_frame.png")
const WHEEL := preload("res://art/pond_wheel.png")

var state := S.SHUT
var t := 0.0
var down := 0.0  ## How far it has dropped.
var left: PondWater
var right: PondWater
var _way := 1.0
var _flash := 0.0
var _gate := StaticBody2D.new()
var _front := Node2D.new()
var _rush := AudioStreamPlayer2D.new()


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("sluices")
	z_index = -3
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(WIDE + 4.0, TALL)
	shape.shape = box
	shape.position.y = TALL * 0.5
	_gate.add_child(shape)
	add_child(_gate)
	_front.z_as_relative = false
	_front.z_index = 17
	add_child(_front)
	_front.draw.connect(_draw_fall)
	_rush.stream = Game.loop("pond_rush")
	_rush.max_distance = 800.0
	add_child(_rush)
	_meet_water.call_deferred()


func _meet_water() -> void:
	for w: MarshWater in get_tree().get_nodes_in_group("water"):
		if w is PondWater:
			if absf(w.global_position.x + w.width - global_position.x) < 20.0:
				left = w
			elif absf(w.global_position.x - global_position.x) < 20.0:
				right = w


func wheel_at() -> Vector2:
	return global_position + Vector2(0, -32)


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if state != S.SHUT:
		return Vector2.INF
	for p: Vector2 in [wheel_at(), global_position + Vector2(0, -10)]:
		if Game.seg_dist(p, a, b) < r + 12.0:
			return p
	return Vector2.INF


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF  # Nothing to fight. You walk right past it.


func take_hit(hit: Dictionary) -> void:
	if state != S.SHUT:
		return
	_flash = 1.0
	Game.sfx("clank", -5.0, 0.05, 0.8)
	Game.fx.clink(hit.at, hit.dir, 0.4)
	open()


func open() -> void:
	if state != S.SHUT:
		return
	state = S.OPEN
	t = 0.0
	Game.sfx_at("pond_gate", global_position, 0.0, 0.03)
	Game.shake(0.12)
	if left and right:
		_way = 1.0 if left.global_position.y <= right.global_position.y else -1.0


## Nobody and nothing between the posts.
func _clear() -> bool:
	var duck := Game.player
	if duck and absf(duck.global_position.x - global_position.x) < WIDE * 0.5 + 12.0 and duck.global_position.y > global_position.y - 4.0:
		return false
	for f in get_tree().get_nodes_in_group("pond_floats"):
		if absf(f.global_position.x - global_position.x) < WIDE * 0.5 + f.half() + 3.0:
			return false
	for m: Node2D in get_tree().get_nodes_in_group("mobs"):
		if absf(m.global_position.x - global_position.x) < WIDE * 0.5 + 10.0 and m.global_position.y > global_position.y + 2.0 and m.global_position.y < global_position.y + TALL:
			return false
	return true


func _physics_process(dt: float) -> void:
	t += dt
	_flash = maxf(0.0, _flash - dt * 5.0)
	match state:
		S.OPEN:
			down = move_toward(down, DROP, dt * 340.0)
			if t < 0.25 and t + dt >= 0.25:
				Game.shake(0.15)
			_let_run(dt)
			if t > STAYS and _clear():
				state = S.CLOSING
				t = 0.0
				Game.sfx_at("tug_click", global_position, -6.0, 0.05, 0.8)
		S.CLOSING:
			if not _clear():
				down = move_toward(down, DROP, dt * 120.0)
				t = 0.0
			else:
				var was := down
				down = move_toward(down, 0.0, dt * 34.0)
				if int(was / 8.0) != int(down / 8.0):
					Game.sfx_at("tug_click", global_position, -13.0, 0.1, 0.8)
			if down <= 0.0:
				state = S.SHUT
				if left and right:
					left.held = false
					right.held = false
	_gate.position.y = down
	queue_redraw()
	_front.queue_redraw()


## The two levels meet somewhere in between.
func _let_run(dt: float) -> void:
	if left == null or right == null:
		return
	left.held = true
	right.held = true
	var middle := (left.home() * left.width + right.home() * right.width) / (left.width + right.width)
	left.level = move_toward(left.level, middle, dt * absf(left.home() - middle) / RUNS * 1.15)
	right.level = move_toward(right.level, middle, dt * absf(right.home() - middle) / RUNS * 1.15)
	var strong := clampf(t * 5.0, 0.0, 1.0) * (1.0 - smoothstep(RUNS * 0.65, RUNS, t))
	left.flow = PULL * _way * strong
	right.flow = PULL * _way * strong
	if strong > 0.05:
		if not _rush.playing and not Game.muted:
			_rush.play()
		_rush.volume_db = -5.0 + linear_to_db(strong)
		var low := maxf(left.global_position.y, right.global_position.y)
		var foot := Vector2(global_position.x + _way * 16.0, low)
		if randf() < dt * 60.0 * strong:
			Game.fx.spray(foot, Vector2(_way * 90.0, -90.0), 2, 9.0)
		if randf() < dt * 9.0 * strong:
			Game.fx.foam(foot + Vector2(_way * 10.0, 0), 34.0, 0.6)
		(right if _way > 0.0 else left).poke(foot.x, 22.0 * strong)
	elif _rush.playing:
		_rush.stop()


## True while floating things can pass.
func is_open() -> bool:
	return down > 40.0


func _draw() -> void:
	draw_texture(FRAME, Vector2(-28, -74))
	draw_texture(GATE, Vector2(-12, down))
	draw_set_transform(Vector2(0, -32), down * 0.09)
	draw_texture(WHEEL, Vector2(-11, -11), Color.WHITE.lerp(Color(1.6, 1.5, 1.2), _flash))
	draw_set_transform(Vector2.ZERO)


## The edge of the higher water, falling into the lower one.
func _draw_fall() -> void:
	if left == null or right == null or state == S.SHUT or down < 40.0:
		return
	var high := minf(left.global_position.y, right.global_position.y) - global_position.y
	var low := maxf(left.global_position.y, right.global_position.y) - global_position.y
	if low - high < 2.0:
		return
	for i in 11:
		var x := (i - 5) * 1.6 + _way * 3.0
		var sag := _way * 9.0 * (i / 10.0)
		var c := [Color("#2d5f66"), Color("#6fa9a4"), Color("#bfe0d2"), Color("#f2f7e2")][(i * 7 + int(t * 16.0)) % 4] as Color
		_front.draw_line(Vector2(x, high + (i % 3)), Vector2(x + sag, low), c, 2.0)
	for i in 5:
		var y := fposmod(t * 90.0 + i * 9.0, maxf(4.0, low - high))
		_front.draw_rect(Rect2(roundf(_way * 6.0 + i * 2.0 - 5.0), roundf(high + y), 2, 3), Color("#f6fbe8"))
	for i in 7:
		var x := _way * (6.0 + i * 3.0)
		_front.draw_circle(Vector2(x, low + sin(t * 17.0 + i) * 1.5), 2.5 + sin(t * 13.0 + i * 2.0), Color("#e6f3e2", 0.9))
