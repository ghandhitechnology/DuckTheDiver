class_name HeronNeck
extends RefCounted
## The heron's neck. It never gets longer or shorter. What it doesn't need lies folded in the feathers of
## the breast, and the rest is a chain of even bones outside. Both ends are given, the body holds one and
## the skull the other, and the neck finds the way between them that a heron would choose: out of the
## breast to the front, back up to one sharp kink, and from there to the head.
##
## Only four directions describe it, in "facing space" (x is forwards, y is down): where it leaves the
## body, the part below the kink, the part above it, and where it meets the skull. Every step they are
## pulled towards an easy S. They remember where they were, so the neck can swing and unfold, but never
## jump from one shape to another. When it is drawn, all joints give way a little until it meets the head.
##
## The state is a plain list of numbers, so that afterimages can keep an old one:
##   0 to 3 the directions when it faces left, 4 to 7 when it faces right, 8 where the kink is,
##   9 how far it has turned round (-1 left, 1 right), 10 and 11 a sway and its speed,
##   12 how much of it is outside, 13 and 14 where the breast was a moment ago

const BONES := 18
const LENGTH := 74.0  ## All of it.
const FOLDED := 25.0  ## What is always outside.
const BEND := 0.9  ## The most one bone can turn against the next.

static var _weights := PackedFloat32Array()  ## The last ones, because they are asked for several times.
static var _for := Vector2.INF


## A neck at rest between two points.
static func settle(from: Vector2, to: Vector2, side: float, lean: float, look: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(15)
	s[8] = 0.6
	s[9] = side
	s[12] = 54.0
	s[13] = from.x
	s[14] = from.y
	for i in 4:
		s[i] = [-0.6, -2.3, -0.8, -0.6][i]
		s[i + 4] = s[i]
	for i in 40:
		s = step(s, 0.02, from, to, side, lean, look)
	return s


## from is inside the breast, to is behind the skull, look is where the beak points. A coil of 1
## lets out more of it than it needs, so that it folds up for a strike, and -1 pulls it tight.
static func step(was: PackedFloat32Array, dt: float, from: Vector2, to: Vector2, side: float, lean: float, look: float, coil := 0.0) -> PackedFloat32Array:
	var s := was.duplicate()
	# The head goes round first. The neck follows as soon as the head has come across.
	var over := smoothstep(-16.0, 8.0, (to.x - from.x) * side)
	s[9] = move_toward(s[9], side, dt * (3.0 + 9.0 * over))
	# A strike pulls it out at once. Coming back it takes longer to fold itself away.
	var gap := from.distance_to(to)
	var need := clampf(lerpf(9.0 + gap * 1.2 + maxf(coil, 0.0) * 13.0, gap * 1.05, maxf(-coil, 0.0)), FOLDED, LENGTH)
	var pull := 45.0 if coil < 0.0 else 10.0 if need > s[12] else 7.0 + 22.0 * smoothstep(0.6, 0.25, gap / s[12])
	s[12] = maxf(lerpf(s[12], need, 1.0 - exp(-dt * pull)), minf(gap * 1.012, LENGTH))
	# It unfolds from the breast up: the more it is stretched, the nearer the kink is to the head.
	s[8] = lerpf(s[8], lerpf(0.6, 0.8, smoothstep(0.7, 0.99, gap / s[12])), 1.0 - exp(-dt * 24.0))
	# What is loose swings after what is held: it hangs back when the body goes, and tips over when it stops.
	var pace := (from - Vector2(s[13], s[14])) / maxf(dt, 0.0001)
	s[13] = from.x
	s[14] = from.y
	var lag := clampf(pace.x * side * 0.0011 + pace.y * 0.0005, -0.3, 0.3)
	s[11] += ((lag - s[10]) * 130.0 - s[11] * 11.0) * dt
	s[10] = clampf(s[10] + s[11] * dt, -0.4, 0.4)
	for way: float in [-1.0, 1.0]:
		if absf(s[9]) >= 1.0 and way != side:
			continue
		_reach(s, 0 if way < 0.0 else 4, dt, Vector2((to.x - from.x) * way, to.y - from.y), lean, Vector2(cos(look) * way, sin(look)).angle())
	if absf(s[9]) >= 1.0:  # The other side starts from here when it turns.
		for i in 4:
			s[i + (4 if side < 0.0 else 0)] = s[i + (0 if side < 0.0 else 4)]
	return s


## Pulls one side towards the S that would suit it here.
static func _reach(s: PackedFloat32Array, at: int, dt: float, d: Vector2, lean: float, look: float) -> void:
	var far := clampf(d.length() / s[12], 0.0, 1.0)
	# Folded up small it has no direction of its own, so it goes on pointing up.
	var chord := (d + Vector2(1.5, -13.0) * (1.0 - far) * (1.0 - far)).angle()
	var fold := acos(clampf(far * 1.02, 0.0, 1.0)) * 1.04
	var chest := lerpf(0.25, -0.62, smoothstep(0.1, 0.5, far)) + lean * 0.8
	var p := Vector4(s[at], s[at + 1], s[at + 2], s[at + 3])
	var low := p.x - wrapf(p.x - chord + fold, -2.2, 4.08)
	# The further it is from where it would like to be, the more of a hurry it is in.
	var ease := 1.0 - exp(-dt * (18.0 + 26.0 * absf(low - s[10] - p.y)))
	p.x += (lerp_angle(chest, chord, smoothstep(0.72, 0.98, far)) - p.x) * ease
	p.y += (low - s[10] - p.y) * ease
	p.z += (low + fold * 2.0 - p.z) * ease
	p.w += (p.z + clampf(wrapf(look - p.z, -PI, PI) * 0.5, -0.8, 0.8) - p.w) * ease
	p = _within(p)
	s[at] = p.x
	s[at + 1] = p.y
	s[at + 2] = p.z
	s[at + 3] = p.w


## It always leaves the breast to the front or upwards. From there on each part can only turn so far
## against the one before it, and the kink bends one way only. So it can never fold over or wind itself up.
static func _within(p: Vector4) -> Vector4:
	p.x = clampf(p.x, -2.3, 1.3)
	p.y = clampf(p.y, p.x - 2.5, p.x + 0.8)
	p.z = clampf(p.z, p.y - 0.1, p.y + 2.6)
	p.w = clampf(p.w, p.z - 1.1, p.z + 1.1)
	return p


## How much each bone listens to each of the four directions.
static func weights(kink: float, out: float) -> PackedFloat32Array:
	if _for == Vector2(kink, out):
		return _weights
	var w := PackedFloat32Array()
	w.resize(BONES * 4)
	var sharp := lerpf(0.3, 0.18, smoothstep(FOLDED, 62.0, out))  # Little of it bends in a wide round.
	for i in BONES:
		var f := (i + 0.5) / BONES
		var a := 1.0 - smoothstep(-0.04, 0.32, f)
		var end := smoothstep(0.82, 1.04, f)
		var q := smoothstep(kink - sharp, kink + sharp, f) * (1.0 - a - end)
		w[i * 4] = a
		w[i * 4 + 1] = 1.0 - a - end - q
		w[i * 4 + 2] = q
		w[i * 4 + 3] = end
	_for = Vector2(kink, out)
	_weights = w
	return w


## The joints from the breast to the skull. Both ends are met exactly, and all bones are the same length.
## Only while it turns round you see it from an angle, so it looks flatter.
static func line(s: PackedFloat32Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	var w := weights(s[8], s[12])
	if absf(s[9]) >= 1.0:
		return _chain(s, 0 if s[9] < 0.0 else 4, s[9], from, to, w)
	var left := _chain(s, 0, -1.0, from, to, w)
	var right := _chain(s, 4, 1.0, from, to, w)
	var f := 0.5 + 0.5 * sin(s[9] * PI / 2.0)
	for i in left.size():
		left[i] = left[i].lerp(right[i], f)
	return left


static func _chain(s: PackedFloat32Array, at: int, way: float, from: Vector2, to: Vector2, w: PackedFloat32Array) -> PackedVector2Array:
	var bone := maxf(s[12], minf(LENGTH, from.distance_to(to))) / BONES
	var turn := PackedFloat32Array()
	turn.resize(BONES)
	for i in BONES:
		var k := i * 4
		turn[i] = s[at] * w[k] + s[at + 1] * w[k + 1] + s[at + 2] * w[k + 2] + s[at + 3] * w[k + 3]
	var goal := Vector2((to.x - from.x) * way, to.y - from.y) / bone
	var u := PackedVector2Array()
	u.resize(BONES)
	var e := Vector2.ZERO
	# What is still missing is shared out between all joints, so that it stays one smooth line.
	var most := lerpf(0.42, 0.78, smoothstep(FOLDED, LENGTH, bone * BONES))  # Short bones make rounder bends.
	var soft := 0.25
	var was := INF
	for again in 16:
		var p := Vector2.ZERO
		for i in BONES:
			u[i] = Vector2.from_angle(turn[i])
			p += u[i]
		e = goal - p
		if again == 15 or e.length_squared() < 0.0004:
			break
		if e.length_squared() > was * 0.7:  # Too hasty. Go on more gently.
			soft = minf(soft * 5.0, 12.0)
		was = e.length_squared()
		most = minf(most + 0.025, BEND * 0.95)  # If that isn't enough, it has to bend a little more.
		var xx := soft
		var yy := soft
		var xy := 0.0
		for i in BONES:
			var v := u[i]
			var g := 1.0 - 0.9 * w[i * 4]  # At the breast it is thick, and gives way least.
			xx += v.y * v.y * g
			yy += v.x * v.x * g
			xy -= v.x * v.y * g
		var y := Vector2(yy * e.x - xy * e.y, xx * e.y - xy * e.x) / (xx * yy - xy * xy)
		for i in BONES:
			turn[i] += clampf((u[i].x * y.y - u[i].y * y.x) * (1.0 - 0.9 * w[i * 4]), -0.3, 0.3)
			if i > 0:
				turn[i] = clampf(turn[i], turn[i - 1] - most, turn[i - 1] + most)
	var line := PackedVector2Array()
	line.resize(BONES + 1)
	line[0] = from
	e /= BONES  # Less than anyone can see.
	for i in BONES:
		line[i + 1] = line[i] + Vector2((u[i].x + e.x) * way, u[i].y + e.y) * bone
	return line
