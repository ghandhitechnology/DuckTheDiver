class_name DuckBody
extends Node2D
## What the duck looks like: one soft pale shape with a beak, two legs and an eye.
##
## There are no sprites and no animation frames. The rump, chest, head and tail are four points
## with a little weight, each pulled towards where the pose wants it. The body is simply drawn
## around them, so it bends, stretches and flops with whatever the duck is doing.
##
## Poses are written in "facing space": x is forwards, y is down, and (0, 0) is between the feet.

const SKIN := Color("#f3efe2")
const SHADE := Color("#b9b8ac")
const WARM := Color("#f08a3e")
const WARM_FAR := Color("#b9622f")
const EYE := Color("#10181f")

# --- Size of each part. Growing up will mostly mean changing these.
const RUMP := 4.6
const CHEST := 4.2
const NECK := 3.6
const HEAD := 5.5

# --- How quickly each part follows. Low numbers feel floppier.
const PULL := [760.0, 900.0, 520.0, 300.0]
const DRAG := [38.0, 42.0, 25.0, 15.0]

const MIDDLE := Vector2(0, -10)  ## What a somersault turns around.
const BALL: Array[Vector2] = [Vector2(-2.8, -8.4), Vector2(-0.6, -11.2), Vector2(3.0, -11.0), Vector2(-7.6, -6.4)]

enum { RUMP_AT, CHEST_AT, HEAD_AT, TAIL_AT }

var duck: Duckling
var front: Node2D

var squash := Vector2.ONE
var squash_vel := Vector2.ZERO
var walk := 0.0
var beak_open := 0.0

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
		out.append(_to_world(MIDDLE + (_to_facing(p) - MIDDLE).rotated(_roll)))
	return out


## Tumbles forwards. The duck curls up, goes round and opens out again.
func flip(turns: float, seconds: float) -> void:
	_roll_turn = turns * TAU
	_roll_for = seconds
	_roll_t = 0.0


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
			return [Vector2(-2.5, -4.2 + breath * 0.4), Vector2(2.2, -4.4 + breath * 0.4), Vector2(3.8, -7.6 + breath * 0.7), Vector2(-8.4, -4.4)]
		Duckling.S.DEAD:
			if duck.on_floor:
				return [Vector2(4, -3.6), Vector2(-0.6, -3.4), Vector2(-7.6, -3.6), Vector2(10, -4)]
			return [Vector2(3, -6), Vector2(-1, -9), Vector2(-7, -10), Vector2(8, -3)]
		Duckling.S.DIVE:  # An arrow.
			return [Vector2(-4.0, -14.8), Vector2(-1.8, -11.2), Vector2(1.2, -6.6), Vector2(-8.6, -16.6)]
		Duckling.S.DASH, Duckling.S.LUNGE:
			return [Vector2(-6.6, -7.8), Vector2(-1.4, -8.8), Vector2(5.0, -10.4), Vector2(-14.0, -8.0)]
		Duckling.S.HURT:
			return [Vector2(1.6, -7.0), Vector2(-1.0, -9.4), Vector2(-4.8, -14.4), Vector2(7.0, -5.0)]
		Duckling.S.COIL:
			var shiver := sin(_time * 70.0) * 0.5 * duck.coil
			return [Vector2(-4.8 + shiver, -5.6), Vector2(-3.4, -7.6), Vector2(-1.2 + shiver, -12.4), Vector2(-10.6, -7.6)]
		Duckling.S.EAT:
			var nod := maxf(0.0, sin(duck.state_t * 28.0)) * 2.4
			return [r + Vector2(-1, 0.6), c + Vector2(0.4, 1.6), Vector2(4.6, -11.8 + nod), r + Vector2(-7, -5)]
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
	var pivot := Vector2(0.5, -15.0)
	var out: Array[Vector2] = [r, c, h, r + tail]
	for i in 4:
		var at := out[i]
		if _swing != 0.0 and not duck.on_floor:
			at = pivot + (at - pivot).rotated(_swing)
		at = at.lerp(BALL[i], _tuck)
		out[i] = Vector2(at.x * squash.x, at.y * squash.y)
	return out


func _look_goal() -> float:
	match duck.state:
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
	_p[HEAD_AT] = _p[CHEST_AT] + (_p[HEAD_AT] - _p[CHEST_AT]).limit_length(10.5)
	_p[RUMP_AT] = _p[CHEST_AT] + (_p[RUMP_AT] - _p[CHEST_AT]).limit_length(7.5)
	_p[TAIL_AT] = _p[RUMP_AT] + (_p[TAIL_AT] - _p[RUMP_AT]).limit_length(10.0)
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
static func shape(on: CanvasItem, rump: Vector2, chest: Vector2, head: Vector2, tail: Vector2, color: Color) -> void:
	limb(on, rump, 3.4, tail, 1.0, color)
	limb(on, rump, RUMP, chest, CHEST, color)
	limb(on, chest, NECK, head, NECK, color)
	on.draw_circle(head, HEAD, color)


func _leg(side: int, rump: Vector2, chest: Vector2) -> void:
	var speed := minf(absf(duck.velocity.x), 150.0)
	var color := WARM_FAR if side == 0 else WARM
	var hip := rump + Vector2(0.2 + side * 2.0, 3.2)
	var foot: Vector2
	var flat := duck.on_floor
	if _tuck > 0.4:
		foot = hip + Vector2(1.6 + side, 2.6)
	elif flat:
		var ph := walk + side * PI
		foot = Vector2(-2.6 + side * 3.6, -1.0)
		foot += Vector2(cos(ph) * minf(speed * 0.048, 5.0), -maxf(0.0, sin(ph)) * minf(speed * 0.034, 3.6))
	else:
		# Loose legs hang off the back end and trail behind whatever way it is going.
		var tail_end := (rump - chest).normalized()
		hip = rump + tail_end * 2.6 + Vector2(side * 1.8 - 0.4, 1.4)
		var drift := _to_facing(duck.global_position - duck.velocity * 0.02).limit_length(5.0)
		foot = hip + (Vector2(-0.6 + side * 1.4, 3.4) + tail_end * 1.5 + drift).limit_length(5.6)
	foot = foot.round()
	draw_line(hip, foot, color, 1.0)
	draw_rect(Rect2(foot + Vector2(0, 0), Vector2(3, 1)), color)


func _draw() -> void:
	if duck == null:
		return
	var rump := _to_facing(_p[RUMP_AT])
	var chest := _to_facing(_p[CHEST_AT])
	var head := _to_facing(_p[HEAD_AT]).round()
	var tail := _to_facing(_p[TAIL_AT])
	draw_set_transform(MIDDLE - MIDDLE.rotated(_roll), _roll)
	if not duck.state in [Duckling.S.REST, Duckling.S.DEAD]:
		_leg(0, rump, chest)
		_leg(1, rump, chest)
	shape(self, rump, chest, head, tail, SHADE)
	# The same shape again, a pixel higher, leaves a thin shadow underneath.
	var up := Vector2(0, -1).rotated(-_roll)
	shape(self, rump + up, chest + up, head, tail + up * 0.5, SKIN)


func _draw_front() -> void:
	if duck == null:
		return
	var head := _to_facing(_p[HEAD_AT]).round()
	var chest := _to_facing(_p[CHEST_AT])
	front.draw_set_transform(MIDDLE - MIDDLE.rotated(_roll), _roll)
	limb(front, chest + Vector2(0, -1), NECK, head, NECK, SKIN)
	front.draw_circle(head, HEAD, SKIN)
	var ahead := Vector2.from_angle(_look)
	var down := -ahead.orthogonal()
	# Beak: one small wedge, or two when it is open.
	var root := head + ahead * 4.4 + down * 1.6
	if beak_open > 0.0:
		_wedge(root - down * 0.9, ahead.rotated(-0.3), 1.3, 3.8)
		_wedge(root + down * 1.2, ahead.rotated(0.4), 1.0, 3.0)
	else:
		_wedge(root, ahead, 1.5, 3.9)
	# One eye. Closed, it is a short line.
	var eye := (head + ahead * 1.6 - down * 0.4).round()
	if _blink < 0.0 or duck.state in [Duckling.S.REST, Duckling.S.DEAD, Duckling.S.HURT, Duckling.S.EAT]:
		front.draw_rect(Rect2(eye + Vector2(-1, 0), Vector2(3, 1)), EYE)
	else:
		front.draw_rect(Rect2(eye + Vector2(0, -1), Vector2(2, 3)), EYE)
	# The wing is a plain stub. It only shows where it reaches out past the body.
	if duck.state != Duckling.S.DEAD:
		var grip := MIDDLE + (duck.hand_offset() - MIDDLE).rotated(-_roll)
		limb(front, chest, 1.7, grip, 1.2, SKIN)


func _wedge(root: Vector2, dir: Vector2, half: float, length: float) -> void:
	var s := dir.orthogonal() * half
	RenderingServer.canvas_item_add_triangle_array(front.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
			PackedVector2Array([root - s, root + dir * length - s * 0.35, root + dir * length + s * 0.35, root + s]),
			PackedColorArray([WARM]))
