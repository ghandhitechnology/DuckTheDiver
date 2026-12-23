class_name DuckBody
extends Node2D
## What the duck looks like: one soft pale shape with a beak, two legs and an eye.
##
## There are no sprites and no animation frames. The rump, chest, head and tail are four points
## with a little weight, each pulled towards where the pose wants it. The body is simply drawn
## around them, so it bends, stretches and flops with whatever the duck is doing.
##
## Poses are written in "facing space": x is forwards, y is down, and (0, 0) is between the feet.
## They are the duckling's poses. `stage` stretches them: 0 is the duckling, 1 is half grown.

const SKIN := Color("#f3efe2")
const SHADE := Color("#b9b8ac")
const WARM := Color("#f08a3e")
const WARM_FAR := Color("#b9622f")
const EYE := Color("#10181f")

# --- Size of each part, as a duckling and half grown.
const RUMP: Array[float] = [4.6, 4.9]
const CHEST: Array[float] = [4.2, 4.3]
const NECK: Array[float] = [3.6, 2.9]
const HEAD: Array[float] = [5.5, 5.0]
const TAIL: Array[float] = [3.4, 3.0]
const LONG_NECK := 1.54  ## How much longer the neck gets.
const LONG_LEGS := 3.0

# --- How quickly each part follows. Low numbers feel floppier.
const PULL := [760.0, 900.0, 520.0, 300.0]
const DRAG := [38.0, 42.0, 25.0, 15.0]

const MIDDLE := Vector2(0, -10)  ## What a somersault turns around, on a duckling's legs.
const BALL: Array[Vector2] = [Vector2(-2.8, -8.4), Vector2(-0.6, -11.2), Vector2(3.0, -11.0), Vector2(-7.6, -6.4)]

enum { RUMP_AT, CHEST_AT, HEAD_AT, TAIL_AT }

var duck: Duckling
var front: Node2D

var squash := Vector2.ONE
var squash_vel := Vector2.ZERO
var walk := 0.0
var beak_open := 0.0
var stage := 0.0
var itch := 0.0  ## 0 to 1: something wants to come out.
var _stage_goal := 0.0
var _stage_vel := 0.0
var _shake := 0.0  ## Seconds left of shaking itself like a wet dog.
var _shake_for := 1.0
var _wobble := 0.0  ## Tips backwards on its feet and swings upright again.
var _wobble_vel := 0.0
var _duck_down := 0.0  ## How far the head is pulled in under a low ceiling.
var _tuft := Vector2.ZERO  ## Loose feathers lag behind.
var _tuft_vel := Vector2.ZERO

var _p: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _v: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _roll := 0.0  ## Somersault angle.
var _tuck := 0.0  ## 1 is curled into a ball.
var _roll_turn := 0.0
var _roll_t := 1.0
var _roll_for := 1.0
var _look := 0.0  ## Where the head points, in facing space.
var _swing := 0.0
var _swing_vel := 0.0
var _blink := 2.0
var _time := 0.0


func setup(owner_duck: Duckling, front_layer: Node2D) -> void:
	duck = owner_duck
	front = front_layer
	front.draw.connect(_draw_front)
	var pose := _pose()
	for i in 4:
		_p[i] = _to_world(pose[i])


func _to_world(at: Vector2) -> Vector2:
	return duck.global_position + Vector2(at.x * duck.facing, at.y)


func _to_facing(at: Vector2) -> Vector2:
	return Vector2((at.x - duck.global_position.x) * duck.facing, at.y - duck.global_position.y)


## Points to draw a fading copy of the body from.
func snapshot() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in _p:
		out.append(_to_world(_middle() + (_to_facing(p) - _middle()).rotated(_roll)))
	return out


## Tumbles forwards. The duck curls up, goes round and opens out again.
func flip(turns: float, seconds: float) -> void:
	_roll_turn = turns * TAU
	_roll_for = seconds
	_roll_t = 0.0


## Changes to another stage, either all at once or with a lot of spring in it.
func grow_to(goal: float, at_once: bool) -> void:
	_stage_goal = goal
	if at_once:
		stage = goal
		_stage_vel = 0.0
	else:
		_stage_vel = 9.0


func shake_off(seconds: float) -> void:
	_shake = seconds
	_shake_for = seconds


func wobble(power: float) -> void:
	_wobble_vel -= 9.0 * power


func _size(part: Array[float]) -> float:
	return lerpf(part[0], part[1], stage)


func _lift() -> float:
	return Duckling.GROWN_TALL * stage


func _middle() -> Vector2:
	return MIDDLE - Vector2(0, _lift())


# --------------------------------------------------------------------------- poses

## Returns rump, chest, head and tail tip.
func _pose() -> Array[Vector2]:
	var speed := clampf(absf(duck.velocity.x) / Duckling.RUN, 0.0, 1.0)
	var open: bool = duck.umbrella.is_shield()
	var breath := sin(_time * 2.6) * 0.35
	var r := Vector2(-1.8, -6.6)
	var c := Vector2(0.0, -8.8 - breath * 0.5)
	var h := Vector2(1.6, -15.6 - breath)
	var tail := Vector2(-6.0, -2.6)  # Measured from the rump.
	match duck.state:
		Duckling.S.REST:  # Curled up, chin on its back.
			if stage > 0.0:  # The neck is long enough now to go all the way round.
				var down: Array[Vector2] = [Vector2(-2.5, -4.2 + breath * 0.4), Vector2(2.2, -4.4 + breath * 0.4), Vector2(3.8, -7.6 + breath * 0.7), Vector2(-8.4, -4.4)]
				var curled: Array[Vector2] = [Vector2(-3.4, -4.7 + breath * 0.4), Vector2(3.6, -5.0 + breath * 0.4), Vector2(0.2, -9.6 + breath * 0.8), Vector2(-11.4, -4.2)]
				for i in 4:
					down[i] = down[i].lerp(curled[i], stage)
				return down
			return [Vector2(-2.5, -4.2 + breath * 0.4), Vector2(2.2, -4.4 + breath * 0.4), Vector2(3.8, -7.6 + breath * 0.7), Vector2(-8.4, -4.4)]
		Duckling.S.DEAD:
			if duck.on_floor:
				return [Vector2(4, -3.6 - 0.4 * stage), Vector2(-0.6 - stage, -3.4), Vector2(-7.6 - 4.4 * stage, -3.6), Vector2(10 + 2.0 * stage, -4)]
			return _stretch([Vector2(3, -6), Vector2(-1, -9), Vector2(-7, -10), Vector2(8, -3)])
		Duckling.S.DIVE:  # An arrow.
			return _stretch([Vector2(-4.0, -14.8), Vector2(-1.8, -11.2), Vector2(1.2, -6.6), Vector2(-8.6, -16.6)])
		Duckling.S.DASH, Duckling.S.LUNGE:
			return _stretch([Vector2(-6.6, -7.8), Vector2(-1.4, -8.8), Vector2(5.0, -10.4), Vector2(-14.0, -8.0)])
		Duckling.S.HURT:
			return _stretch([Vector2(1.6, -7.0), Vector2(-1.0, -9.4), Vector2(-4.8, -14.4), Vector2(7.0, -5.0)])
		Duckling.S.COIL:
			var shiver := sin(_time * 70.0) * 0.5 * duck.coil
			return _stretch([Vector2(-4.8 + shiver, -5.6), Vector2(-3.4, -7.6), Vector2(-1.2 + shiver, -12.4), Vector2(-10.6, -7.6)])
		Duckling.S.EAT:
			var nod := maxf(0.0, sin(duck.state_t * 28.0)) * 2.4
			return _stretch([r + Vector2(-1, 0.6), c + Vector2(0.4, 1.6), Vector2(4.6, -11.8 + nod), r + Vector2(-7, -5)])
		Duckling.S.TUG:
			if duck.umbrella.hooking:  # Leaning back with everything it has.
				var lean := 0.85 * duck.pull + 0.5 * minf(duck.yank, 1.0)
				var shiver := sin(_time * 61.0) * 0.45 * duck.pull
				return _stretch([Vector2(-3.6 - 4.6 * lean, -5.6 + 0.9 * lean + shiver), Vector2(-1.6 - 2.9 * lean, -8.6 + shiver * 0.6),
						Vector2(0.2 - 6.4 * lean, -15.0 + 1.9 * lean), Vector2(-9.4 - 6.0 * lean, -6.6 + 3.2 * lean)])
		Duckling.S.GROW:
			var jitter := sin(_time * 63.0) * 1.5 * itch
			r += Vector2(jitter, 0.5 * itch)
			c += Vector2(-jitter * 0.7, 0.3 * itch)
			h += Vector2(jitter * 1.1 + 2.4 * duck.waking * sin(duck.state_t * 5.0), -duck.waking + 2.4 * itch * absf(sin(_time * 9.0)))
			tail += Vector2(0, jitter * 2.0)
		Duckling.S.SWING, Duckling.S.SNAP, Duckling.S.FLIPBACK, Duckling.S.SPIN:
			# The whole body follows the umbrella round.
			var n := Vector2.from_angle(duck.umbrella.angle)
			r = Vector2(-2.6, -6.6) - n * 1.4
			c = Vector2(0.2, -9.0) + n * 0.8
			h = Vector2(2.4, -14.4) + n * 2.8
			tail = Vector2(-5.6, -1.6) - n * 3.0
		Duckling.S.THRUST, Duckling.S.FINISH:
			var out := clampf(duck.umbrella.extend / 12.0, -1.0, 1.0)
			r = Vector2(-4.0 - 2.4 * maxf(0.0, out), -6.6)
			c = Vector2(0.2 + 0.8 * out, -8.8)
			h = Vector2(3.4 + 2.6 * out, -13.6 + 1.2 * out)
			tail = Vector2(-6.6, -1.4)
	if duck.state == Duckling.S.FREE or duck.state == Duckling.S.DOWN_STAB:
		if duck.on_floor and open:  # Braced behind the canopy.
			r = Vector2(-4.0, -6.2)
			c = Vector2(-1.8, -8.4)
			h = Vector2(0.4, -14.0)
		elif duck.on_floor:  # Leans into a run, with a bob on every step.
			var bob := absf(sin(walk)) * 1.7 * speed
			var sway := sin(walk) * 0.9 * speed
			r += Vector2(-2.6 * speed - sway * 0.4, -bob * 0.7 + 0.6 * speed)
			c += Vector2(0.6 * speed, 0.6 * speed - bob)
			h += Vector2(3.6 * speed + sway * 0.6, 2.0 * speed - bob * 0.8)
			tail += Vector2(-1.4 * speed, 1.6 * speed + sway * 1.4)
		else:  # Long on the way up, bunched on the way down.
			var fall := clampf(duck.velocity.y / 300.0, -1.0, 1.0)
			r += Vector2(-0.6, 1.6 * -fall)
			h += Vector2(0.6, -1.6 * absf(fall) + 1.4)
			tail += Vector2(0.6, -4.6 * fall) if not open else Vector2(1.4, 1.6)
	# Under an open canopy the whole body hangs from the wing and swings.
	var pivot := Vector2(0.5, -15.0 - _lift())
	var out := _stretch([r, c, h, r + tail])
	if _shake > 0.0:  # From the tail to the beak.
		var f := _shake / _shake_for
		for i in 4:
			out[i].x += sin(_time * 52.0 + i * 1.3) * 2.6 * f
	if absf(_wobble) > 0.01:
		for i in 4:
			out[i] = out[i].rotated(_wobble)
	if duck.boating:  # Long legs fold away under it.
		for i in 4:
			out[i].y += 3.4 * stage
	out[HEAD_AT].y += _duck_down
	out[CHEST_AT].y += _duck_down * 0.3
	for i in 4:
		var at := out[i]
		if _swing != 0.0 and not duck.on_floor:
			at = pivot + (at - pivot).rotated(_swing)
		at = at.lerp(BALL[i] - Vector2(0, _lift()) + Vector2(0.4, -0.6) * stage * float(i == HEAD_AT), _tuck)
		out[i] = Vector2(at.x * squash.x, at.y * squash.y)
	return out


## A duckling's pose on longer legs, with a longer neck and tail.
func _stretch(p: Array[Vector2]) -> Array[Vector2]:
	if stage == 0.0:
		return p
	p[HEAD_AT] = p[CHEST_AT] + (p[HEAD_AT] - p[CHEST_AT]) * lerpf(1.0, LONG_NECK, stage)
	p[TAIL_AT] = p[RUMP_AT] + (p[TAIL_AT] - p[RUMP_AT]) * lerpf(1.0, 1.22, stage)
	var up := Vector2(0.0, -LONG_LEGS * stage)
	p[RUMP_AT] += up + Vector2(-0.7 * stage, 0.0)
	p[TAIL_AT] += up + Vector2(-0.7 * stage, 0.0)
	p[CHEST_AT] += up
	p[HEAD_AT] += up
	return p


func _look_goal() -> float:
	match duck.state:
		Duckling.S.TUG: return -0.45 * duck.pull if duck.umbrella.hooking else 0.0
		Duckling.S.GROW: return 0.7 * duck.waking * float(duck.state_t < 2.3) - 0.5 * itch
		Duckling.S.DIVE: return 1.1
		Duckling.S.DEAD: return PI - 0.2
		Duckling.S.HURT: return -0.7
		Duckling.S.EAT: return 0.75
		Duckling.S.REST: return 0.25
		Duckling.S.SWING: return clampf(duck.umbrella.angle * 0.3, -0.5, 0.4)
	return duck.iy * 0.42 + _swing * 0.5


# --------------------------------------------------------------------------- motion

func tick(dt: float) -> void:
	_time += dt
	beak_open -= dt
	_blink -= dt
	if _blink < -0.11:
		_blink = randf_range(1.4, 5.0)
	squash_vel += ((Vector2.ONE - squash) * 520.0 - squash_vel * 24.0) * dt
	squash = (squash + squash_vel * dt).clamp(Vector2(0.62, 0.62), Vector2(1.45, 1.45))

	if stage != _stage_goal or _stage_vel != 0.0:  # Shoots past, and settles.
		_stage_vel += ((_stage_goal - stage) * 170.0 - _stage_vel * 8.0) * minf(dt, 0.02)
		stage += _stage_vel * minf(dt, 0.02)
		if absf(stage - _stage_goal) < 0.004 and absf(_stage_vel) < 0.05:
			stage = _stage_goal
			_stage_vel = 0.0
	_shake -= dt
	_wobble_vel += (-_wobble * 95.0 - _wobble_vel * 5.5) * minf(dt, 0.02)
	_wobble += _wobble_vel * minf(dt, 0.02)
	_duck_down = move_toward(_duck_down, duck.headroom_missing(), dt * 90.0)
	var lag := (Vector2(-duck.velocity.x * duck.facing, -duck.velocity.y) * 0.011).limit_length(2.4)
	_tuft_vel += ((lag - _tuft) * 260.0 - _tuft_vel * 11.0) * minf(dt, 0.02)
	_tuft += _tuft_vel * minf(dt, 0.02)

	if _roll_t < _roll_for:
		_roll_t += dt
		var f := clampf(_roll_t / _roll_for, 0.0, 1.0)
		_roll = _roll_turn * lerpf(f, 1.0 - pow(1.0 - f, 2.0), 0.6)
		_tuck = sin(f * PI)
	else:
		_roll = 0.0
		_tuck = 0.0

	var hang := 0.0
	if not duck.on_floor and duck.umbrella.area() > 0.4 and duck.umbrella.aim < 0.0:
		hang = clampf(duck.velocity.x * duck.facing * 0.0034, -0.6, 0.6)
	_swing_vel += ((hang - _swing) * 150.0 - _swing_vel * 9.0) * dt
	_swing += _swing_vel * dt
	_look = lerp_angle(_look, _look_goal(), 1.0 - pow(0.001, dt * 2.6))

	var pose := _pose()
	var steps := maxi(1, ceili(dt * 120.0))
	var h := dt / steps
	for s in steps:
		for i in 4:
			var goal := _to_world(pose[i])
			if _p[i].distance_to(goal) > 70.0:  # Woke up somewhere else.
				_p[i] = goal
				_v[i] = duck.velocity
			_v[i] += ((goal - _p[i]) * PULL[i] - (_v[i] - duck.velocity) * DRAG[i]) * h
			_p[i] += _v[i] * h
	# Nothing stretches so far that the shape breaks up.
	_p[HEAD_AT] = _p[CHEST_AT] + (_p[HEAD_AT] - _p[CHEST_AT]).limit_length(10.5 + 4.5 * stage)
	_p[RUMP_AT] = _p[CHEST_AT] + (_p[RUMP_AT] - _p[CHEST_AT]).limit_length(7.5 + stage)
	_p[TAIL_AT] = _p[RUMP_AT] + (_p[TAIL_AT] - _p[RUMP_AT]).limit_length(10.0 + 2.0 * stage)
	queue_redraw()
	front.queue_redraw()


# --------------------------------------------------------------------------- drawing

## A rounded shape from a to b that can be thicker at one end.
static func limb(on: CanvasItem, a: Vector2, ra: float, b: Vector2, rb: float, color: Color) -> void:
	on.draw_circle(a, ra, color)
	on.draw_circle(b, rb, color)
	var d := b - a
	var l := d.length()
	if l <= absf(ra - rb) + 0.01:
		return
	var lean := asin(clampf((ra - rb) / l, -1.0, 1.0))
	var n := d / l
	var u := n.rotated(PI / 2.0 - lean)
	var v := n.rotated(-PI / 2.0 + lean)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
			PackedVector2Array([a + u * ra, b + u * rb, b + v * rb, a + v * ra]), PackedColorArray([color]))


## The silhouette, used for the body and for the ghosts a dash leaves behind.
static func shape(on: CanvasItem, rump: Vector2, chest: Vector2, head: Vector2, tail: Vector2, color: Color, grown := 0.0) -> void:
	var neck := lerpf(NECK[0], NECK[1], grown)
	limb(on, rump, lerpf(TAIL[0], TAIL[1], grown), tail, 1.0, color)
	limb(on, rump, lerpf(RUMP[0], RUMP[1], grown), chest, lerpf(CHEST[0], CHEST[1], grown), color)
	limb(on, chest, lerpf(neck, 3.4, grown), head, neck, color)
	on.draw_circle(head, lerpf(HEAD[0], HEAD[1], grown), color)


func _leg(side: int, rump: Vector2, chest: Vector2) -> void:
	var speed := minf(absf(duck.velocity.x), 150.0)
	if duck.state == Duckling.S.GROW and speed > 8.0:  # It lifts them as if the floor were hot.
		speed = maxf(speed, 105.0 * duck.waking)
	var color := WARM_FAR if side == 0 else WARM
	var hip := rump + Vector2(0.2 + side * 2.0, 3.2)
	var foot: Vector2
	var bend := -1.7  # Half grown legs are long enough to have a joint in them.
	if _tuck > 0.4:
		foot = hip + Vector2(1.6 + side, 2.6)
	elif duck.state == Duckling.S.TUG and duck.umbrella.hooking:
		# Braced against the floor in front of it, slipping and stepping back again.
		var f := fposmod(walk / TAU + side * 0.5, 1.0)
		var slide := (lerpf(-2.2, 3.0, f / 0.7) if f < 0.7 else lerpf(3.0, -2.2, (f - 0.7) / 0.3)) * minf(1.0, duck.pull + duck.yank)
		foot = Vector2(1.0 + side * 3.6 + slide, -1.0 - (2.6 * sin((f - 0.7) / 0.3 * PI) * duck.pull if f > 0.7 else 0.0))
		bend = 1.4
	elif duck.on_floor:
		var ph := walk + side * PI
		var stride := lerpf(1.0, 1.4, stage)
		foot = Vector2(-2.6 + side * 3.6, -1.0)
		foot += Vector2(cos(ph) * minf(speed * 0.048, 5.0), -maxf(0.0, sin(ph)) * minf(speed * 0.034, 3.6)) * stride
	else:
		# Loose legs hang off the back end and trail behind whatever way it is going.
		var tail_end := (rump - chest).normalized()
		hip = rump + tail_end * 2.6 + Vector2(side * 1.8 - 0.4, 1.4)
		var drift := _to_facing(duck.global_position - duck.velocity * 0.02).limit_length(5.0)
		foot = hip + (Vector2(-0.6 + side * 1.4, 3.4) + tail_end * 1.5 + drift).limit_length(5.6) * lerpf(1.0, 1.5, stage)
	foot = foot.round()
	if stage > 0.3:
		var knee := hip.lerp(foot, 0.5) + Vector2(bend * stage, 0.0)
		draw_line(hip, knee, color, 1.0)
		draw_line(knee, foot + Vector2(0.5, 0.0), color, 1.0)
	else:
		draw_line(hip, foot, color, 1.0)
	draw_rect(Rect2(foot + Vector2(0, 0), Vector2(3, 1)), color)


## One pointed feather.
func _feather(on: CanvasItem, root: Vector2, dir: Vector2, length: float, half: float, color: Color) -> void:
	var d := dir.normalized()
	var s := d.orthogonal() * half
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), PackedInt32Array([0, 1, 2]),
			PackedVector2Array([root - s, root + d * length, root + s]), PackedColorArray([color]))


## Half grown: the first real feathers stick out through the down. They lag behind and flutter.
func _scruff(rump: Vector2, chest: Vector2, tail: Vector2) -> void:
	var back := (rump - chest).normalized()
	var out := (tail - rump).normalized()
	var far := rump + out * 7.0
	for k: Array in [[0.42, 4.2, SHADE], [-0.4, 4.6, SKIN], [0.02, 6.4, SKIN]]:  # A real tail, one day.
		_feather(self, far, out.rotated(k[0]) + _tuft * 0.12, k[1] * stage, 1.5, k[2])
	var breast := chest - back * 3.0
	_feather(self, breast + Vector2(0.6, 1.4), Vector2(0.7, 0.8) + _tuft * 0.2, 3.6 * stage, 1.4, SKIN)
	_feather(self, breast + Vector2(-1.8, 2.6), Vector2(0.1, 1.0) + _tuft * 0.2, 3.0 * stage, 1.3, SHADE)
	_feather(self, rump + Vector2(-2.0, -3.4), Vector2(-0.9, -0.55) + _tuft * 0.25, 4.2 * stage, 1.5, SKIN)


func _draw() -> void:
	if duck == null:
		return
	var rump := _to_facing(_p[RUMP_AT])
	var chest := _to_facing(_p[CHEST_AT])
	var head := _to_facing(_p[HEAD_AT]).round()
	var tail := _to_facing(_p[TAIL_AT])
	draw_set_transform(_middle() - _middle().rotated(_roll), _roll)
	if not duck.state in [Duckling.S.REST, Duckling.S.DEAD] and not (duck.boating and stage > 0.3):
		_leg(0, rump, chest)
		_leg(1, rump, chest)
	shape(self, rump, chest, head, tail, SHADE, stage)
	# The same shape again, a pixel higher, leaves a thin shadow underneath.
	var up := Vector2(0, -1).rotated(-_roll)
	shape(self, rump + up, chest + up, head, tail + up * 0.5, SKIN, stage)
	if stage > 0.25:
		_scruff(rump + up, chest + up, tail + up * 0.5)


func _draw_front() -> void:
	if duck == null:
		return
	var head := _to_facing(_p[HEAD_AT]).round()
	var chest := _to_facing(_p[CHEST_AT])
	front.draw_set_transform(_middle() - _middle().rotated(_roll), _roll)
	var neck := _size(NECK)
	limb(front, chest + Vector2(0, -1), lerpf(neck, 3.4, stage), head, neck, SKIN)
	front.draw_circle(head, _size(HEAD), SKIN)
	if stage > 0.25:  # A tuft that won't lie down.
		for k: Array in [[Vector2(-2.6, -3.0), Vector2(-0.9, -0.8), 3.4], [Vector2(-0.6, -4.0), Vector2(-0.6, -1.0), 2.6]]:
			_feather(front, head + k[0], k[1] + _tuft * 0.25, k[2] * stage, 1.3, SKIN)
	var ahead := Vector2.from_angle(_look)
	var down := -ahead.orthogonal()
	# Beak: one small wedge, or two when it is open.
	var root := head + ahead * lerpf(4.4, 4.1, stage) + down * 1.6
	if beak_open > 0.0:
		_wedge(root - down * 0.9, ahead.rotated(-0.3), 1.3, 3.8)
		_wedge(root + down * 1.2, ahead.rotated(0.4), 1.0, 3.0)
	else:
		_wedge(root, ahead, 1.5, lerpf(3.9, 4.6, stage))
	# One eye. Closed, it is a short line.
	var eye := (head + ahead * 1.6 - down * 0.4).round()
	var squeeze := duck.state == Duckling.S.TUG and maxf(duck.pull, duck.yank) > 0.7
	if squeeze or itch > 0.6 or _blink < 0.0 or duck.state in [Duckling.S.REST, Duckling.S.DEAD, Duckling.S.HURT, Duckling.S.EAT]:
		front.draw_rect(Rect2(eye + Vector2(-1, 0), Vector2(3, 1)), EYE)
	else:
		front.draw_rect(Rect2(eye + Vector2(0, -1), Vector2(2, 3)), EYE)
	# The wing is a plain stub. It only shows where it reaches out past the body.
	if duck.state != Duckling.S.DEAD:
		var grip := _middle() + (duck.hand_offset() - _middle()).rotated(-_roll)
		limb(front, chest, 1.7, grip, 1.2, SKIN)
		if stage > 0.25 and grip.distance_to(chest) > 6.0:  # Reaching out, the wing shows its first long feathers.
			var along := (grip - chest).normalized()
			for k: float in [0.45, 0.72]:
				_feather(front, chest.lerp(grip, k), along.rotated(1.9) + _tuft * 0.2, 3.6 * stage, 1.4, SKIN if k > 0.5 else SHADE)


func _wedge(root: Vector2, dir: Vector2, half: float, length: float) -> void:
	var s := dir.orthogonal() * half
	RenderingServer.canvas_item_add_triangle_array(front.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
			PackedVector2Array([root - s, root + dir * length - s * 0.35, root + dir * length + s * 0.35, root + s]),
			PackedColorArray([WARM]))
