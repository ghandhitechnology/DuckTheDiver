@tool
class_name WashingLine
extends Node2D
## A washing line between two hooks. Land on it and it throws you back like a trampoline. What you do
## decides how high, and the same answer always gives the same height:
##
##   nothing            a small bounce that dies out, until you stand on it and wobble
##   hold Jump          THROW
##   press it just in time, at the lowest point    PERFECT, with a bright note
##   Down + Attack      STAB, the highest of all
##   hold Down          it slips out from under you
##
## The path of the duck is worked out exactly, so it never depends on luck or on the speed of the
## screen. Everything you see (the wave, the washing, the pegs) is loose springs that follow along.
##
## The duck doesn't know about any of this. While it is on the line, the line moves it. Once it stands
## still, there is a small floor under its feet that moves with the line.

enum M { FREE, SINK, PUSH, STAND }

const THROW := 124.0  ## How high each one throws you, in pixels.
const PERFECT := 156.0
const STAB := 190.0
const KEEPS := 0.42  ## How much of your speed a bounce without Jump gives back.
const EARLY := 0.12  ## Seconds before the push in which pressing Jump counts already.
const SHARP := 0.075  ## A perfect one is this close to the lowest point, before or after.
const SINK := 12.0  ## How fast it gives. Higher is stiffer. The lowest point comes after 0.13 seconds.
const LETS_GO := 0.13  ## Seconds of holding Down while standing.
const BOUNCES := 3  ## How many a frayed line has left.

const GAP := 10.0  ## Between two points of the rope you see.
const TIGHT := 7600.0  ## How fast a wave runs along it.
const DULL := 2.6  ## How soon the wave dies.
const SHEETS := {"tarp": [preload("res://art/w_tarp.png"), 36.0], "awning": [preload("res://art/w_awning.png"), 36.0]}
## The radio's tune, in half steps from A. Every perfect bounce in a row plays the next note.
const TUNE: Array[int] = [7, 3, 2, 3, 5, 3, 0, 5, 8, 7, 5, 3, 2, -5]

## The other hook, seen from this one. Always to the right.
@export var to := Vector2(300, 0):
	set(v):
		to = v
		queue_redraw()
@export var slack := 24.0:  ## How deep it hangs in the middle.
	set(v):
		slack = v
		queue_redraw()
@export_enum("rope", "tarp", "awning") var look := "rope"
## What hangs on it, and where its middle is: "shirt 120". See lines_cloth.gd.
@export var washing: PackedStringArray = []
@export var pegs := 6  ## Pegs that hold nothing any more.
## Old and thin. It holds a few bounces, then it snaps. It is mended while you sleep.
@export var frayed := false

static var holder: WashingLine  ## The one the duck is on right now.
static var in_tune := 0  ## Perfect bounces in a row.

var snapped := false
var bounces_left := BOUNCES

var _mode := M.FREE
var _above := false  ## The duck was above it last, so it lands when it comes down.
var _skip := 0.0  ## Seconds in which it doesn't catch the duck.
var _p := 0.0  ## How far the duck has pushed it down, and how fast.
var _pv := 0.0
var _t := 0.0
var _hit := 0.0  ## How fast the duck landed.
var _dig := 0.0
var _from := 0.0
var _from_v := 0.0
var _speed := 0.0
var _for := 0.1
var _into := 0.0  ## Seconds into the way back up.
var _good := 0  ## 0 nothing, 1 a throw, 2 a perfect one.
var _since_press := 9.0
var _was_down := false
var _stabbed := false
var _down_for := 0.0
var _stood := 0.0
var _floor: StaticBody2D
var _shape: CollisionShape2D

var _u: PackedFloat32Array = []  ## How far every point of the rope is below its place, and how fast.
var _v: PackedFloat32Array = []
var _clothes: Array[LinesCloth] = []
var _peg_x: PackedFloat32Array = []
var _peg_h: PackedFloat32Array = []  ## How high a peg is in the air.
var _peg_v: PackedFloat32Array = []
var _riders := {}  ## Whoever sits on it, and where.
var _halves: Array[Rope] = []  ## What is left after it snapped.
var _break_at := 0.0
var _time := 0.0
var _glow := 0.0
var _creak := 0.0
var _winds: Array[WindZone] = []


func _ready() -> void:
	var count := maxi(3, roundi(to.x / GAP) + 1)
	_u.resize(count)
	_v.resize(count)
	z_index = 3
	if Engine.is_editor_hint():
		return
	process_physics_priority = 10  # After the duck.
	for g in ["washing_lines", "airy", "hittable"]:
		add_to_group(g)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_floor = StaticBody2D.new()
	_floor.add_to_group("one_way")
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(30, 6)
	_shape.shape = box
	_shape.position = Vector2(0, 3)
	_shape.one_way_collision = true
	_shape.disabled = true
	_floor.add_child(_shape)
	add_child(_floor)
	var r := RandomNumberGenerator.new()
	r.seed = int(position.x * 7.0 + position.y)
	for w in washing:
		var part := w.split(" ")
		_clothes.append(LinesCloth.new(part[0], float(part[1])))
	for i in pegs if look == "rope" else 0:
		_peg_x.append(r.randf_range(0.06, 0.94) * to.x)
		_peg_h.append(0.0)
		_peg_v.append(0.0)
	_time = r.randf() * 20.0
	for c in _clothes:
		c.settle(self)


func _exit_tree() -> void:
	if holder == self:
		holder = null


# --------------------------------------------------------------------------- where it is

## Height of the line at rest, in its own space.
func rest_at(x: float) -> float:
	var f := clampf(x / to.x, 0.0, 1.0)
	return to.y * f + slack * 4.0 * f * (1.0 - f)


## A place on the rope as you see it right now, waves and all.
func point_at(x: float) -> Vector2:
	if snapped:
		var left := x < _break_at
		var half := _halves[0 if left else 1]
		var i := clampf((x if left else to.x - x) / GAP, 0.0, half.points.size() - 1.001)
		return half.points[int(i)].lerp(half.points[int(i) + 1], fposmod(i, 1.0)) - global_position
	var k := clampf(x / to.x, 0.0, 0.9999) * (_u.size() - 1)
	return Vector2(x, rest_at(x) + lerpf(_u[int(k)], _u[int(k) + 1], fposmod(k, 1.0)))


# --------------------------------------------------------------------------- what the duck does to it

func _physics_process(dt: float) -> void:
	if Engine.is_editor_hint() or Game.player == null:
		return
	var duck := Game.player
	_since_press += dt
	var down := Input.is_action_pressed("jump")
	if Input.is_action_just_pressed("jump") or (down and not _was_down):
		_since_press = 0.0
	_was_down = down
	if snapped:
		if duck.state == Duckling.S.REST or duck.state == Duckling.S.DEAD:
			mend()
	else:
		_feel_duck(duck, dt)
	if _near(duck):
		_wave(dt)


func _near(duck: Duckling) -> bool:
	var at := duck.global_position - global_position
	return at.x > -400.0 and at.x < to.x + 400.0 and at.y > minf(0.0, to.y) - 250.0 and at.y < maxf(0.0, to.y) + slack + 320.0


func _feel_duck(duck: Duckling, dt: float) -> void:
	var at := duck.global_position - global_position
	var line := rest_at(at.x)
	_skip -= dt
	if _stabbed:  # The point of the umbrella hit it before the feet did.
		_stabbed = false
		_grab(duck)
		_p = maxf(0.0, at.y - line)
		_throw_stab(duck, at.y - line)
		return
	if _mode == M.FREE:
		if at.y < line - 0.5:
			_above = true
		elif at.x < 0.0 or at.x > to.x or at.y > line + 46.0:
			_above = false
		elif _above and _skip <= 0.0 and at.x > 3.0 and at.x < to.x - 3.0 and duck.velocity.y >= 0.0 and holder == null \
				and not duck.is_on_floor() and not duck.state in [Duckling.S.FINISH, Duckling.S.REST]:
			_catch(duck, at.y - line)
		return
	if at.x < 1.0 or at.x > to.x - 1.0 or duck.state in [Duckling.S.FINISH, Duckling.S.HURT] or absf(at.y - line - _p) > 26.0:
		_let_go()  # Off the end, thrown off, or taken somewhere else.
		return
	if duck.state in [Duckling.S.DOWN_STAB, Duckling.S.DIVE]:
		_throw_stab(duck, _p)
		return
	match _mode:
		M.SINK: _sink(duck, dt)
		M.PUSH: _push(duck, dt)
		M.STAND: _stand(duck, dt, line)
	if _mode != M.FREE:
		_carry(duck, line)


func _grab(duck: Duckling) -> void:
	holder = self
	duck._refresh_air()


func _catch(duck: Duckling, deep: float) -> void:
	_grab(duck)
	_hit = clampf(duck.velocity.y, 60.0, 420.0)
	_dig = maxf(9.0, _hit / SINK) * _give(duck.global_position.x - global_position.x)
	_p = clampf(deep, 0.0, _dig * 0.9)
	_t = asin(_p / _dig) / SINK
	_good = 0
	_mode = M.SINK
	var hard := _hit / Duckling.MAX_FALL
	duck.body.squash = Vector2(1.0 + 0.3 * hard, 1.0 - 0.28 * hard)
	_jolt(hard)
	Game.sfx("line_thrum", -13.0 + 9.0 * hard, 0.05, lerpf(1.25, 0.9, hard) * (0.72 if look != "rope" else 1.0))
	Game.noise(duck.global_position, 60.0 + 80.0 * hard)


## Close to a hook it can't give as much.
func _give(x: float) -> float:
	return 0.5 + 0.5 * sqrt(sin(clampf(x / to.x, 0.0, 1.0) * PI))


func _sink(duck: Duckling, dt: float) -> void:
	_t += dt
	var a := minf(_t * SINK, PI * 0.5)
	var deeper := _dig * sin(a)
	var stopped := duck.test_move(duck.global_transform, Vector2(0, maxf(0.0, deeper - _p)))  # Something solid under the line.
	if not stopped:
		_pv = _dig * cos(a) * SINK
		_p = deeper
	if a < PI * 0.5 and not stopped:
		return
	_pv = 0.0
	if duck.iy > 0.0 and look == "rope":
		_slip(duck)
	elif Input.is_action_pressed("jump") or _since_press < EARLY:
		_plan(2 if _since_press <= SHARP else 1)
	elif _hit * KEEPS < 48.0:
		_mode = M.STAND
		_t = 0.0
		_stood = 0.0
		_down_for = 0.0
	else:
		_plan(0)


## Works out the way back up, so that it ends at the line with exactly the right speed.
func _plan(good: int) -> void:
	_good = good
	_speed = sqrt(2.0 * Duckling.GRAVITY_UP * (THROW if good == 1 else PERFECT)) if good > 0 else minf(_hit * KEEPS, 165.0)
	_from = _p
	_from_v = _pv
	_for = clampf(2.2 * _p / _speed, 0.03, 0.16)
	if _mode != M.PUSH:
		_t = 0.0
		_mode = M.PUSH
	_into = 0.0


func _push(duck: Duckling, dt: float) -> void:
	_t += dt
	_into += dt
	if _since_press == 0.0 and _good < 1:
		_plan(2 if _t <= SHARP else 1)
		return
	var s := _into / _for
	if s < 1.0:
		var was := _p
		_p = _from * (2.0 * s * s * s - 3.0 * s * s + 1.0) + _from_v * _for * (s * s * s - 2.0 * s * s + s) - _speed * _for * (s * s * s - s * s)
		_pv = (_p - was) / dt
	elif duck.state == Duckling.S.DASH:  # Dashing along the line. It waits, and throws when the dash is over.
		_p = 0.0
		_pv = 0.0
	else:
		var late := _into - _for if _pv != 0.0 else 0.0
		_p = 0.0
		_carry(duck, rest_at(duck.global_position.x - global_position.x))
		_fling(duck, _speed, late)


## Off it goes. Late is how long ago, inside this step, it should have left.
func _fling(duck: Duckling, speed: float, late := 0.0) -> void:
	duck.global_position.y -= speed * late - 0.5 * Duckling.GRAVITY_UP * late * late
	duck.velocity.y = -speed + Duckling.GRAVITY_UP * late
	_let_go()
	_shake_off(clampf(speed / 420.0, 0.0, 1.4))
	if _good == 0:
		in_tune = 0
		return
	duck.body.squash = Vector2(0.72, 1.34)
	duck.gain_flow(0.06 if _good == 1 else 0.14)
	var at := duck.global_position
	Game.fx.dust(at, 3)
	if _good == 1:
		in_tune = 0
		Game.sfx("line_twang", -11.0, 0.03, 0.5 if look == "rope" else 0.36)
	else:
		_glow = 1.0
		Game.sfx("line_twang", -1.0, 0.0, pow(2.0, TUNE[in_tune % TUNE.size()] / 12.0))
		Game.fx.sparks(at, Vector2.UP, 9, Color("#fff2b0"))
		Game.fx.ring(at, 22.0)
		in_tune += 1
	_wear()


## However far above or below the line the duck is, it ends up equally high.
func _throw_stab(duck: Duckling, below: float) -> void:
	var speed := sqrt(2.0 * Duckling.GRAVITY_UP * maxf(20.0, STAB + below))
	duck.go(Duckling.S.FREE)
	duck.body.flip(1.0, 0.46)
	duck.combo = 2
	duck.combo_wait = 0.9
	duck.velocity.y = -speed
	_p = maxf(0.0, _p)
	_let_go()
	_skip = 0.2
	in_tune = 0
	var at := Vector2(duck.global_position.x, global_position.y + rest_at(duck.global_position.x - global_position.x))
	_dent(at.x - global_position.x, 30.0, -260.0)
	_shake_off(1.4)
	_glow = 1.0
	Game.sfx("line_thrum", 0.0, 0.03, 0.8)
	Game.sfx("line_twang", -4.0, 0.0, 0.75)
	Game.fx.ring(at, 30.0)
	Game.fx.dust(at, 7)
	Game.shake(0.1)
	_wear()


func _slip(duck: Duckling) -> void:
	duck.velocity.y = 130.0
	_above = false
	_let_go()
	_skip = 0.1
	Game.sfx("line_pegs", -14.0, 0.1, 0.8)


## Standing on it: a small floor that wobbles.
func _stand(duck: Duckling, dt: float, line: float) -> void:
	_t += dt
	_stood += dt
	if duck.velocity.y < -40.0:  # It jumped, or the wind took it.
		_v[_index(duck.global_position.x - global_position.x)] += 90.0
		_let_go()
		return
	_down_for = _down_for + dt if duck.iy > 0.0 and look == "rope" else 0.0
	if _down_for > LETS_GO or (duck.global_position.y > global_position.y + line + _p + 1.5 and duck.iy > 0.0):
		_slip(duck)
		return
	var weight := 6.0 * _give(duck.global_position.x - global_position.x)
	var restless := sin(_time * 5.1) * 16.0 + sin(_time * 8.3) * 9.0 + sin(duck.body.walk * 2.0) * minf(absf(duck.velocity.x), 100.0) * 0.7
	_pv += ((weight - _p) * 130.0 - _pv * 4.0 + restless) * dt
	_p += _pv * dt
	_creak -= dt
	if _creak < 0.0 and absf(_pv) > 9.0:
		_creak = randf_range(0.5, 1.4)
		Game.sfx("creak", -24.0, 0.2, 1.5)
	if frayed and _stood > 3.0:
		_stood = 0.0
		_wear()


## Moves the duck along with the line.
func _carry(duck: Duckling, line: float) -> void:
	duck.global_position.y = global_position.y + line + _p
	var x := duck.global_position.x - global_position.x
	if _mode == M.STAND:
		_floor.position = Vector2(x, line + _p)
		_shape.disabled = false
		_dent(x, _p, _pv)
		return
	duck.velocity.y = _pv
	duck.on_floor = true  # Only for how it looks: feet on the rope.
	_dent(x, _p, _pv)


func _let_go() -> void:
	_mode = M.FREE
	_shape.disabled = true
	if holder == self:
		holder = null


## Holds the rope you see down where the duck is.
func _dent(x: float, deep: float, speed: float) -> void:
	var i := clampi(int(x / GAP), 1, _u.size() - 3)
	for k in [i, i + 1]:
		_u[k] = deep
		_v[k] = speed


func _index(x: float) -> int:
	return clampi(roundi(x / GAP), 1, _u.size() - 2)


# --------------------------------------------------------------------------- being stabbed

## Only the point of the umbrella coming down on it counts as a hit.
func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	var duck := Game.player
	if snapped or _skip > 0.0 or not duck.state in [Duckling.S.DOWN_STAB, Duckling.S.DIVE] or (holder != null and holder != self):
		return Vector2.INF
	var p := b - global_position
	if p.x < 4.0 or p.x > to.x - 4.0 or not _above:
		return Vector2.INF
	var line := rest_at(p.x)
	if a.y - global_position.y > line or p.y + r * 0.5 < line:
		return Vector2.INF
	return Vector2(b.x, global_position.y + line)


func hit_circle(_at: Vector2, _r: float) -> Vector2:
	return Vector2.INF


func nearest_point(_from_at: Vector2) -> Vector2:
	return Vector2.INF


func take_hit(_what: Dictionary) -> void:
	_stabbed = true


# --------------------------------------------------------------------------- old rope

func _wear() -> void:
	if not frayed or snapped:
		return
	bounces_left -= 1
	Game.sfx("creak", -9.0, 0.1, 1.3)
	Game.fx.dust(global_position + point_at(_weak()), 4)
	if bounces_left <= 0:
		_snap()


func _weak() -> float:
	return to.x * (0.42 if int(position.x) % 2 else 0.6)


## The two ends swing down, and hang there until it is mended.
func _snap() -> void:
	_let_go()
	var i := clampi(roundi(_weak() / GAP), 2, _u.size() - 3)
	var at: PackedVector2Array = []
	for k in _u.size():
		at.append(global_position + point_at(k * GAP))
	_break_at = i * GAP
	for left in [true, false]:
		var part := at.slice(0, i + 1) if left else at.slice(i)
		if not left:
			part.reverse()
		var rope := Rope.new(part[0], (part.size() - 1) * GAP, part.size())
		rope.points = part
		rope._was = part.duplicate()
		_halves.append(rope)
	snapped = true
	Game.sfx("line_snap", 1.0)
	Game.shake(0.14)
	Game.fx.dust(at[i], 9)
	get_tree().call_group("pigeons", "line_shaken", self, 1.0)


func mend() -> void:
	snapped = false
	bounces_left = BOUNCES
	_halves.clear()
	_u.fill(0.0)
	_v.fill(0.0)
	for c in _clothes:
		c.settle(self)
	queue_redraw()


# --------------------------------------------------------------------------- the loose part

## Somebody small lands on it, or leaves.
func sit(who: Node2D, x: float) -> void:
	_riders[who] = x
	_v[_index(x)] += 70.0


func leave(who: Node2D) -> void:
	if _riders.erase(who) and not snapped:
		_v[_index(who.global_position.x - global_position.x)] -= 60.0


func _jolt(hard: float) -> void:
	if hard > 0.35:
		_shake_off(hard)


## Everything on it flies up.
func _shake_off(power: float) -> void:
	var duck := Game.player.global_position.x - global_position.x
	for i in _peg_x.size():
		if absf(_peg_x[i] - duck) < 190.0 and power > 0.5 and _peg_h[i] <= 0.0:
			_peg_v[i] = randf_range(90.0, 190.0) * power * (1.0 - absf(_peg_x[i] - duck) / 230.0)
			_peg_h[i] = 0.5
	if power > 0.7:
		Game.sfx("line_pegs", -13.0, 0.12)
	for c in _clothes:
		var near := 1.0 - absf(c.at - duck) / 260.0
		if near > 0.0:
			c.push(Vector2(c.at, rest_at(c.at)), c.size.y * 1.6 + 30.0, Vector2(signf(c.at - duck) * 0.5, -2.4) * power * near, 0.0)
	if power > 0.35:
		get_tree().call_group("pigeons", "line_shaken", self, power)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var here := at - global_position
	if here.x < -140.0 or here.x > to.x + 140.0 or here.y < minf(0.0, to.y) - 90.0 or here.y > maxf(0.0, to.y) + slack + 150.0:
		return
	for c in _clothes:
		c.push(here, radius * 2.1, dir * power * 7.0, power * 4.5)
	if snapped:
		return
	for k in range(1, _u.size() - 1):
		var d := Vector2(k * GAP, rest_at(k * GAP)) - here
		if d.length() < radius * 1.3:
			_v[k] += (d.normalized().y + dir.y) * power * 110.0 * (1.0 - d.length() / (radius * 1.3))


func _wave(dt: float) -> void:
	_time += dt
	if snapped:
		for h in _halves:
			h.push(h.points.size() - 1, Vector2(sin(_time * 0.9) * 0.01, 0))
			h.tick(dt, h.points[0], 700.0, 0.8)
		return
	for who: Node2D in _riders:
		var k := _index(_riders[who])
		_v[k] += 420.0 * dt * 3.0
	var last := _u.size() - 1
	var before := _u[0]
	var calm := exp(-DULL * dt)
	for k in range(1, last):
		var here := _u[k]
		_v[k] = (_v[k] + ((before + _u[k + 1] - 2.0 * here) * TIGHT - here * 26.0) * dt) * calm
		before = here
	for k in range(1, last):
		_u[k] += _v[k] * dt
	if holder == self and _mode != M.FREE:
		_dent(Game.player.global_position.x - global_position.x, _p, _pv)
	for i in _peg_x.size():
		if _peg_h[i] > 0.0:
			_peg_v[i] -= 560.0 * dt
			_peg_h[i] += _peg_v[i] * dt
			if _peg_h[i] <= 0.0:
				_peg_h[i] = 0.0


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or Game.player == null or not _near(Game.player):
		return
	_glow = maxf(0.0, _glow - dt * 3.0)
	var duck := Game.player
	var body := duck.center() - global_position
	var step := minf(dt, 1.0 / 30.0)
	if _winds.is_empty():
		_find_winds()
	if step > 0.0:
		for c in _clothes:
			if absf(body.x - c.at) > 440.0:
				continue
			var wind := Vector2.ZERO
			var middle := c.points[c.points.size() / 2] + global_position
			for w in _winds:
				if w is LinesGust:
					wind += w.seen_at(middle)
				elif w:
					wind += w.wind_at(middle)
			if absf(body.x - c.at) < c.size.x * 0.5 + 30.0 and duck.velocity.length() > 40.0:
				c.push(body, 17.0, duck.velocity * step * 0.1, 0.6)
			c.tick(step, self, wind)
	queue_redraw()


## Only the wind that can reach this line. It ends with null, so an empty list means nobody looked yet.
func _find_winds() -> void:
	var here := Rect2(global_position, Vector2(to.x, 0)).expand(global_position + to).grow(130.0)
	for w: WindZone in get_tree().get_nodes_in_group("wind"):
		if here.intersects(Rect2(w.global_position, w.size)):
			_winds.append(w)
	_winds.append(null)


# --------------------------------------------------------------------------- looks

func _draw() -> void:
	if Engine.is_editor_hint():
		for i in 24:
			draw_line(Vector2(to.x * i / 24.0, rest_at(to.x * i / 24.0)), Vector2(to.x * (i + 1) / 24.0, rest_at(to.x * (i + 1) / 24.0)), Color("#c9b28a"), 2.0)
		return
	var duck := Game.player.global_position.x - global_position.x if Game.player else 0.0
	for c in _clothes:
		if absf(duck - c.at) < 440.0:
			c.draw(self)
	if snapped:
		for h in _halves:
			var own: PackedVector2Array = []
			for p in h.points:
				own.append(p - global_position)
			_rope(own)
			for k in 4:
				draw_line(own[-1], own[-1] + Vector2(k * 1.6 - 2.4, 4.0 + k % 2 * 2.0), Color("#c9b28a"), 1.0)
	else:
		var at: PackedVector2Array = []
		for k in _u.size():
			at.append(Vector2(k * to.x / (_u.size() - 1), rest_at(k * to.x / (_u.size() - 1)) + _u[k]))
		if look == "rope":
			_rope(at)
		else:
			_sheet(at)
	for c in _clothes:  # Two pegs hold each piece.
		for e: float in [-0.5, 0.5]:
			_peg(point_at(c.at + e * (c.size.x - 5.0)), 0.0)
	for i in _peg_x.size():
		_peg(point_at(_peg_x[i]) - Vector2(0, _peg_h[i]), _peg_h[i] * 0.23 + (0.12 if i % 2 else -0.1))


func _peg(at: Vector2, turn: float) -> void:
	var d := Vector2(0, 3).rotated(turn)
	draw_line(at - d, at + d, Color("#5a4636"), 3.0)
	draw_line(at - d, at + d, Color("#b39a78"), 1.0)


func _rope(at: PackedVector2Array) -> void:
	var tone := Color("#a08b70") if frayed else Color("#b9a98e")
	tone = tone.lerp(Color("#fff2b0"), _glow)
	draw_polyline(at, Color("#2a2430"), 3.0)
	draw_polyline(at, tone, 1.0)
	if not frayed or snapped:
		return
	var w := Vector2(_weak(), 0.0)
	w.y = point_at(w.x).y
	for k in 7:  # The place where it will go. The worse it gets, the more threads stand out.
		var x := (k - 3) * 3.0
		var out := (3.0 + (k * 7 % 5)) * (1.0 + (BOUNCES - bounces_left) * 0.7)
		draw_line(w + Vector2(x, 0), w + Vector2(x + (2.0 if k % 2 else -2.0), -out if k % 3 else out), Color("#d8c39a"), 1.0)


func _sheet(at: PackedVector2Array) -> void:
	var tex: Texture2D = SHEETS[look][0]
	var tall: float = SHEETS[look][1]
	var pts: PackedVector2Array = []
	var uv: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var tones: PackedColorArray = []
	for k in at.size():
		var shake := sin(_time * 2.1 + k * 0.6) * 1.2 + _v[k] * 0.012
		pts.append_array([at[k], at[k] + Vector2(shake, tall - _u[k] * 0.25)])
		uv.append_array([Vector2(at[k].x / 128.0, 0.0), Vector2(at[k].x / 128.0, 1.0)])
		tones.append_array([Color.WHITE.lerp(Color("#fff2b0"), _glow), Color.WHITE])
		if k > 0:
			var a := k * 2 - 2
			idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, tones, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	draw_polyline(at, Color("#93a183") if look == "tarp" else Color("#abacae"), 1.0)
