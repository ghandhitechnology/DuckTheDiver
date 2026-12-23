class_name StopDogBody
extends Node2D
## What The Good Boy looks like, and how he moves. good_boy.gd only says what he would like to do.
##
## There are no animation frames. His hips and his chest are two weights on springs, his feet step
## when they fall behind, and his painted parts bend along whatever line that makes. The ears, the
## tail and the long hair on his belly come after everything else.
##
## Poses are written in "facing space": x is forwards, y is down, and (0, 0) is the ground under him.

const TORSO := preload("res://art/dog_torso.png")
const NECK := preload("res://art/dog_neck.png")
const HEAD := preload("res://art/dog_head.png")
const FACE := preload("res://art/dog_face.png")
const JAW := preload("res://art/dog_jaw.png")
const EAR := preload("res://art/dog_ear.png")
const FORELEG := preload("res://art/dog_foreleg.png")
const HINDLEG := preload("res://art/dog_hindleg.png")
const PAW := preload("res://art/dog_paw.png")
const TAIL := preload("res://art/dog_tail.png")
const COLLAR := preload("res://art/dog_collar.png")
const COATS := preload("res://art/dog_coats.png")
const GLOW := preload("res://art/glow.png")

## Where everything wants to be.
##   hip, chest    the two weights
##   rump, brisket how his back goes on past them, seen from each
##   front, hind   where his feet stand
##   hock          the back ankle, seen from the back foot
##   head          the back of his skull, seen from his chest
##   look          which way his nose points. 0 is ahead, below 0 is up
##   tail          0 hangs straight back, above 0 hangs down
##   curl          how much his tail curls round. Curled, it lies in front of him
##   up            how high his front paws are, if they lean on something
const POSES := {
	"stand": {"hip": Vector2(-38, -77), "chest": Vector2(34, -79), "rump": Vector2(-19, 2), "brisket": Vector2(23, 5),
		"front": 31.0, "hind": -46.0, "hock": Vector2(-10, -22), "head": Vector2(24, -27), "look": 0.08, "tail": 1.0},
	"walk": {"hip": Vector2(-38, -74), "chest": Vector2(34, -76), "rump": Vector2(-19, 2), "brisket": Vector2(23, 6),
		"front": 31.0, "hind": -46.0, "hock": Vector2(-10, -22), "head": Vector2(29, -17), "look": 0.2, "tail": 1.05},
	"sit": {"hip": Vector2(-34, -29), "chest": Vector2(12, -78), "rump": Vector2(-15, 14), "brisket": Vector2(14, -15),
		"front": 24.0, "hind": -4.0, "hock": Vector2(-24, -5), "head": Vector2(16, -33), "look": 0.0, "tail": 0.55},
	"bow": {"hip": Vector2(-40, -80), "chest": Vector2(36, -38), "rump": Vector2(-19, -4), "brisket": Vector2(20, 12),
		"front": 66.0, "hind": -46.0, "hock": Vector2(-8, -23), "head": Vector2(30, -20), "look": -0.12, "tail": -0.7},
	"run": {"hip": Vector2(-42, -68), "chest": Vector2(38, -70), "rump": Vector2(-20, 0), "brisket": Vector2(24, 2),
		"front": 42.0, "hind": -42.0, "hock": Vector2(-14, -18), "head": Vector2(35, -16), "look": 0.0, "tail": -0.1},
	"plant": {"hip": Vector2(-40, -62), "chest": Vector2(36, -62), "rump": Vector2(-19, 4), "brisket": Vector2(23, 5),
		"front": 50.0, "hind": -56.0, "hock": Vector2(-12, -20), "head": Vector2(31, -12), "look": 0.25, "tail": 0.7},
	"dig": {"hip": Vector2(-38, -78), "chest": Vector2(36, -44), "rump": Vector2(-19, -3), "brisket": Vector2(20, 11),
		"front": 56.0, "hind": -48.0, "hock": Vector2(-9, -22), "head": Vector2(33, 4), "look": 0.75, "tail": -0.5},
	"howl": {"hip": Vector2(-34, -29), "chest": Vector2(10, -79), "rump": Vector2(-15, 14), "brisket": Vector2(14, -14),
		"front": 24.0, "hind": -4.0, "hock": Vector2(-24, -5), "head": Vector2(10, -38), "look": -1.05, "tail": 0.5},
	"rear": {"hip": Vector2(-30, -58), "chest": Vector2(22, -106), "rump": Vector2(-14, 12), "brisket": Vector2(15, -14),
		"front": 66.0, "hind": -38.0, "hock": Vector2(-13, -19), "head": Vector2(20, -25), "look": 0.12, "tail": -0.6, "up": 113.0},
	"down": {"hip": Vector2(-42, -23), "chest": Vector2(30, -27), "rump": Vector2(-19, 5), "brisket": Vector2(22, 5),
		"front": 72.0, "hind": -14.0, "hock": Vector2(-24, -5), "head": Vector2(37, 6), "look": 0.18, "tail": 0.25},
	"asleep": {"hip": Vector2(-38, -23), "chest": Vector2(30, -25), "rump": Vector2(-19, 5), "brisket": Vector2(20, 6),
		"front": 50.0, "hind": -8.0, "hock": Vector2(-24, -5), "head": Vector2(32, -12), "look": 0.05, "tail": 0.5, "curl": 0.62},
	"lie": {"hip": Vector2(-42, -24), "chest": Vector2(30, -31), "rump": Vector2(-19, 5), "brisket": Vector2(22, 6),
		"front": 70.0, "hind": -14.0, "hock": Vector2(-24, -5), "head": Vector2(30, -20), "look": 0.1, "tail": 0.22},
}
## Everything that makes up a pose, so that afterimages can draw an older one.
const POSE := ["dir", "lift", "_fold", "_hip", "_chest", "_rump", "_brisket", "_hock", "_head", "_look", "_turned", "_tilt", "_jaw",
	"_ear", "_tail", "_feet", "_lag", "_wave", "_wave_t", "stage"]
const GHOSTS := 5
const GHOST_LIFE := 0.22
const FORE_BONES := Vector2(30, 29)
const HIND_BONES := Vector2(32, 30)
const FAR := 0.7  ## His far legs are darker.

# --- What good_boy.gd sets.
var dir := 1
var vx := 0.0
var lift := 0.0  ## Height off the ground.
var wag := 0.0  ## 0 to 1.
var ears := 0.0  ## 1 is pricked up, -1 laid back.
var jaw := 0.0  ## 1 is wide open.
var turned := 1.0  ## Where his face is: 1 ahead, 0 to you, -1 over his shoulder.
var tilt := 0.0
var shut := 0.0  ## 1 is eyes closed.
var sad := 0.0
var tremble := 0.0  ## Legs that can hardly carry him.
var shaking := 0.0  ## Shaking the water out of his coat.
var gallop := false
var digging := 0.0
var limp := 1.0
var stage := 0  ## How much of the collar has broken off. 3 is hanging open, 4 is gone.
var tug := Vector2.ZERO  ## How far the collar has been pulled out of his fur.
var wet := 0.0
var lamp := 0.0  ## Warm light on him, and from which side.
var light := Color("#bfe9ff")  ## The colour of his afterimages.
var ink := 0.0  ## 1 turns him into nothing but a shape.
var stiff := 1.0  ## Below 1 he does everything slowly.
var hip_add := Vector2.ZERO
var chest_add := Vector2.ZERO
var head_add := Vector2.ZERO
var look_add := 0.0

var _goal: Dictionary = POSES.stand
var _hip := Vector2(-38, -73)
var _hip_vel := Vector2.ZERO
var _chest := Vector2(34, -75)
var _chest_vel := Vector2.ZERO
var _rump := Vector2(-19, 2)
var _brisket := Vector2(23, 5)
var _hock := Vector2(-10, -21)
var _head := Vector2.ZERO  ## In the world, because it lags behind.
var _head_vel := Vector2.ZERO
var _look := 0.0
var _look_vel := 0.0
var _turned := 1.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _jaw := 0.0
var _ear := 0.0
var _ear_vel := 0.0
var _tail: Array[float] = [0.6, 0.6, 0.6, 0.6, 0.6, 0.6, 0.6]
var _feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  ## Front far, front near, back far, back near.
var _from: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _to: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _foot_t: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _fold := 1.0  ## Which way he faces. Goes through 0 while he turns round.
var _turning := 1.0
var _lag := Vector2.ZERO  ## His long hair, coming after him.
var _lag_vel := Vector2.ZERO
var _wave := 0.0
var _wave_t := 0.0
var _stride := 0.0
var _time := 0.0
var _blink := 2.0
var _flash := 0.0
var _tell := 0.0
var _tell_color := Color("#fff6c8")
var _was_vx := 0.0
var _here_at := Vector2.INF  ## Set while drawing an afterimage.
var _breath: Array[Dictionary] = []  ## You can see it when it is cold.
var _breath_wait := 0.0
var _ghosts: Array[Dictionary] = []
var _ghost_wait := 0.0

var rig := CanvasGroup.new()
var art := Node2D.new()
var over := Node2D.new()  ## Light on top of him.


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dog.gdshader")
	m.set_shader_parameter("coats", COATS)
	rig.material = m
	rig.fit_margin = 24.0
	rig.clear_margin = 24.0
	add_child(rig)
	rig.add_child(art)
	art.draw.connect(_draw_dog)
	add_child(over)
	over.draw.connect(_draw_over)
	for i in GHOSTS:
		_add_ghost()


## Puts him in a pose at once, without getting there.
func settle(name: String) -> void:
	pose(name)
	_fold = dir
	_turning = dir
	_hip = _goal.hip
	_chest = _goal.chest
	_rump = _goal.rump
	_brisket = _goal.brisket
	_hock = _goal.hock
	_look = _goal.look
	_turned = turned
	for i in _tail.size():
		_tail[i] = _goal.tail + _goal.get("curl", 0.0) * i
	for i in 4:
		_feet[i] = Vector2(_foot_home(i), _here().y)
		_to[i] = _feet[i]
		_foot_t[i] = 1.0
	_head = chest() + Vector2(_goal.head.x * dir, _goal.head.y)
	_head_vel = Vector2.ZERO


func pose(name: String) -> void:
	_goal = POSES[name]


# --------------------------------------------------------------------------- where things are

func _here() -> Vector2:
	return (global_position if _here_at == Vector2.INF else _here_at).round()


## From facing space to the world.
func spot(v: Vector2) -> Vector2:
	return _here() + Vector2(v.x * _fold, v.y - lift)


func hip() -> Vector2:
	return spot(_hip)


func chest() -> Vector2:
	return spot(_chest)


func belly() -> Vector2:
	return spot(_hip.lerp(_chest, 0.55) + Vector2(0, 12))


func head() -> Vector2:
	return _head


## Which way his nose points.
func ahead() -> float:
	return signf(_fold) * (1.0 if _turned >= 0.0 else -1.0)


func muzzle() -> Vector2:
	if absf(_turned) < 0.45:
		return _head + Vector2(0, 8)
	return _head + Vector2(ahead() * 36.0, 4.0).rotated(_look * ahead())


func eye() -> Vector2:
	if absf(_turned) < 0.45:
		return _head + Vector2(ahead() * 9.0, -3.0).rotated(_tilt)
	return _head + Vector2(ahead() * 18.0, -4.5).rotated(_look * ahead())


func buckle() -> Vector2:
	return _collar_at() + _across() * 13.0


func foot(i: int) -> Vector2:
	return _feet[i]


func root() -> Vector2:
	return spot(_hip + _rump)


# --------------------------------------------------------------------------- moving

func flash(amount: float) -> void:
	_flash = maxf(_flash, amount)


func glint(color := Color("#fff6c8")) -> void:
	_tell = 0.24
	_tell_color = color


func jolt(push: Vector2) -> void:
	_chest_vel += Vector2(push.x * _fold, push.y)
	_hip_vel += Vector2(push.x * _fold, push.y) * 0.5
	_head_vel += push * 1.6
	_lag_vel += push * 2.0


func _foot_home(i: int) -> float:
	var x: float = _goal.front if i < 2 else _goal.hind
	x += [7.0, -3.0, 7.0, -3.0][i]
	return _here().x + x * float(dir)


func step(dt: float) -> void:
	_time += dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	_tell -= dt
	_blink -= dt
	if _blink < 0.0:
		_blink = randf_range(1.6, 5.0)
	_turning = move_toward(_turning, dir, dt * 14.0)  # Never quite edge on. He isn't made of paper.
	_fold = signf(_turning + 0.001 * dir) * maxf(0.5, absf(_turning))
	var ease := 1.0 - pow(0.001, dt * 2.0 * stiff)
	_rump = _rump.lerp(_goal.rump, ease)
	_brisket = _brisket.lerp(_goal.brisket, ease)
	_hock = _hock.lerp(_goal.hock, ease)
	_jaw = lerpf(_jaw, jaw, 1.0 - pow(0.001, dt * 4.0))
	_turned = move_toward(_turned, turned, dt * 7.0 * stiff)

	# Breathing, a stride, trembling legs: all of it is something pulling at the two weights.
	var breath := sin(_time * 2.1) * 1.1
	var hip_to: Vector2 = _goal.hip + hip_add + Vector2(0, breath * 0.4)
	var chest_to: Vector2 = _goal.chest + chest_add + Vector2(0, breath)
	if gallop:
		_stride += dt * maxf(180.0, absf(vx)) / 152.0 * TAU
		hip_to += Vector2(sin(_stride) * 5.0, cos(_stride + 0.5) * 9.0)
		chest_to += Vector2(-sin(_stride) * 4.0, -cos(_stride + 0.2) * 9.0)
	if tremble > 0.0:
		hip_to += Vector2(sin(_time * 47.0) * 2.4, 6.0 + sin(_time * 39.0) * 2.0) * tremble
		chest_to += Vector2(sin(_time * 43.0 + 1.0) * 2.0, 8.0 + sin(_time * 53.0) * 2.4) * tremble
	if digging > 0.0:
		chest_to += Vector2(sin(_time * 21.0) * 2.0, sin(_time * 42.0) * 2.0) * digging
	var k := 170.0 * stiff
	var c := 17.0 * sqrt(stiff)
	_hip_vel += ((hip_to - _hip) * k - _hip_vel * c) * dt
	_hip += _hip_vel * dt
	_chest_vel += ((chest_to - _chest) * k - _chest_vel * c) * dt
	_chest += _chest_vel * dt

	# His head is heavy. It swings behind when he starts and forward when he stops.
	var push := (vx - _was_vx) / maxf(dt, 0.001)
	_was_vx = vx
	var g: Vector2 = _goal.head + head_add + Vector2(0, breath * 0.8)
	var head_to := chest() + Vector2(g.x * _fold, g.y)
	if turned < -0.45:  # Looking back over his shoulder.
		head_to = chest() + Vector2(-g.x * 0.15 * _fold, g.y - 3.0)
	elif turned < 0.45:
		head_to = chest() + Vector2(g.x * 0.72 * _fold, g.y - 2.0)
	if shaking > 0.0:
		head_to += Vector2(sin(_time * 44.0) * 6.0, cos(_time * 37.0) * 3.0) * shaking
	_head_vel += ((head_to - _head) * 210.0 * stiff - (_head_vel - Vector2(vx, 0)) * 19.0 * sqrt(stiff) - Vector2(clampf(push, -2500, 2500) * 0.12, 0)) * dt
	_head += _head_vel * dt
	var out := _head - chest()
	if out.length() > 58.0:
		_head = chest() + out.limit_length(58.0)
	_look_vel += ((_goal.look + look_add - _look) * 190.0 * stiff - _look_vel * 20.0 * sqrt(stiff)) * dt
	_look += _look_vel * dt
	_tilt_vel += ((tilt - _tilt) * 170.0 - _tilt_vel * 15.0) * dt
	_tilt += _tilt_vel * dt

	# Whatever is loose.
	var gust := (Game.wind_at(chest()) if is_inside_tree() and Game.player else Vector2.ZERO) * 0.02
	_ear_vel += ((ears * 1.15 - _ear) * 120.0 - _ear_vel * 9.0 - (_head_vel.y - _chest_vel.y) * 0.9 - _head_vel.x * ahead() * 0.35) * dt
	_ear = clampf(_ear + _ear_vel * dt, -1.6, 2.2)
	_lag_vel += (Vector2(-vx * 0.045, -_chest_vel.y * 0.03) + gust - _lag) * 150.0 * dt - _lag_vel * 9.0 * dt
	_lag += _lag_vel * dt
	_wave = lerpf(_wave, shaking, 1.0 - pow(0.001, dt * 3.0))
	_wave_t += dt * 46.0
	var base: float = _goal.tail + sin(_time * 1.3) * 0.05 - clampf(absf(vx) * 0.0016, 0.0, 0.6)
	base += sin(_time * (15.0 + 5.0 * wag)) * 0.62 * wag + sin(_wave_t * 0.7) * 0.5 * _wave
	for i in _tail.size():
		var lead: float = base if i == 0 else _tail[i - 1] + _goal.get("curl", -0.05 * (1.0 - wag))
		_tail[i] = lerpf(_tail[i], lead, 1.0 - pow(0.001, dt * (6.0 if i == 0 else 4.2 - i * 0.3) * stiff))
	_step_feet(dt)
	_breathe(dt)


## His breath hangs in the cold, once for every time he breathes out. Running and calling make it more.
func _breathe(dt: float) -> void:
	for b in _breath:
		b.t -= dt
		b.v = b.v.lerp(Vector2(-7, -9), 1.0 - pow(0.05, dt))
		b.p += b.v * dt
	_breath = _breath.filter(func(b: Dictionary) -> bool: return b.t > 0.0)
	_breath_wait -= dt * (3.0 if gallop or jaw > 0.45 else 1.0)
	if _breath_wait > 0.0 or (wet < 0.2 and jaw < 0.45) or shut > 0.9 and jaw < 0.3:
		return
	_breath_wait = 1.5 if fmod(_time, 3.0) < 2.4 else 0.12
	for i in 4:
		if _breath.size() < 26:
			_breath.append({"p": muzzle() + Vector2(ahead() * 5.0, 3.0), "v": Vector2.from_angle(_look * ahead() + randf_range(-0.3, 0.3)) * Vector2(ahead(), 1) * randf_range(18, 46) + Vector2(vx * 0.3, 0),
				"t": randf_range(0.7, 1.3), "r": randf_range(2.0, 4.0)})


func _step_feet(dt: float) -> void:
	var floor_y := _here().y
	for i in 4:
		var far_up := 3.0 if i % 2 == 0 else 0.0
		if gallop:
			var a := _stride + (0.45 if i % 2 == 0 else 0.0) + (PI * 0.92 if i >= 2 else 0.0)
			var was_down := _feet[i].y > floor_y - 1.0 - far_up
			var x: float = (_goal.front if i < 2 else _goal.hind) + cos(a) * (40.0 if i < 2 else 36.0)
			_feet[i] = Vector2(_here().x + x * _fold, floor_y - far_up - maxf(0.0, -sin(a)) * 24.0 - lift)
			_to[i] = Vector2(_feet[i].x, floor_y)
			_foot_t[i] = 1.0
			if not was_down and _feet[i].y > floor_y - 1.0 - far_up:
				_landed(i, 1.0)
			continue
		if i < 2 and _goal.has("up"):
			_feet[i] = _feet[i].lerp(Vector2(_foot_home(i), floor_y - _goal.up - far_up), 1.0 - pow(0.001, dt * 3.4))
			_to[i] = Vector2(_feet[i].x, floor_y)
			_foot_t[i] = 1.0
			continue
		if lift > 3.0:
			var hang := Vector2((_goal.front if i < 2 else _goal.hind) + (10.0 if i < 2 else -8.0), -8.0 - lift * 0.8)
			_feet[i] = _feet[i].lerp(_here() + Vector2(hang.x * _fold, hang.y), 1.0 - pow(0.001, dt * 3.0))
			_to[i] = Vector2(_feet[i].x, floor_y)
			_foot_t[i] = 1.0
			continue
		if digging > 0.3 and i < 2:  # Paw over paw.
			var a := _time * 21.0 + (PI if i == 0 else 0.0)
			_feet[i] = Vector2(_foot_home(i) + (cos(a) * 13.0 - 4.0) * float(dir), floor_y - far_up - maxf(0.0, sin(a)) * 12.0)
			_to[i] = Vector2(_feet[i].x, floor_y)
			continue
		var lead := clampf(vx * 0.13, -16, 16)
		var home := _foot_home(i) + lead
		if _foot_t[i] >= 1.0:
			_feet[i] = Vector2(_to[i].x, floor_y - far_up)
			# Feet that belong together never lift together: front left goes with back right.
			var partner: int = [3, 2, 1, 0][i]
			var others: Array = [1, 2] if i in [0, 3] else [0, 3]
			var free: bool = others.all(func(o: int) -> bool: return _foot_t[o] >= 0.55)
			if absf(_to[i].x - home) > (15.0 if absf(vx) > 6.0 else 6.0) and (free or absf(_to[i].x - home) > 60.0) and _foot_t[partner] >= 0.0:
				_from[i] = _feet[i]
				_to[i] = Vector2(home + signf(vx) * 11.0, floor_y)
				_foot_t[i] = 0.0
		else:
			var hurt := i == 1 and limp > 0.0
			var long := clampf(26.0 / maxf(30.0, absf(vx)), 0.1, 0.34) * (0.72 if hurt else 1.0)
			_foot_t[i] = minf(1.0, _foot_t[i] + dt / long)
			var f := _foot_t[i]
			_feet[i] = _from[i].lerp(_to[i], f)
			_feet[i].y = floor_y - far_up - sin(f * PI) * (15.0 if hurt else 11.0)
			if f >= 1.0:
				_landed(i, clampf(absf(vx) / 160.0, 0.25, 1.0))


## Every foot that comes down sends its weight up through him.
func _landed(i: int, hard: float) -> void:
	if i < 2:
		_chest_vel.y += 46.0 * hard
	else:
		_hip_vel.y += 40.0 * hard
	if i == 1 and limp > 0.0 and not gallop:  # The collar pulls with every step on this side.
		_head_vel.y -= 95.0 * limp
		_chest_vel.y += 38.0 * limp
	if _here_at == Vector2.INF and Game.player and absf(global_position.x - Game.player.global_position.x) < 460.0:
		Game.sfx_at("dog_step", _feet[i], -9.0 + 6.0 * hard, 0.12)
		if wet > 0.4:
			Game.fx.drops(Vector2(_feet[i].x, _here().y - 2.0), int(2 + 5 * hard), 0.45 + 0.6 * hard)
			if gallop:
				Game.fx.plume(Vector2(_feet[i].x, _here().y), 24.0 + 26.0 * hard, 4.0, 0.0, -signf(vx) * 0.5)
				Game.fx.spray(Vector2(_feet[i].x, _here().y - 3.0), Vector2(-signf(vx) * 120.0, -120.0), 4, 8.0)
		elif hard > 0.6:
			Game.fx.dust(_to[i], 4, Vector2(-vx * 0.1, -16))
			if gallop:
				Game.fx.smoke(_to[i], 1, 16.0, Color("#9d948f"), 14.0)


# --------------------------------------------------------------------------- afterimages

func _add_ghost() -> void:
	var group := CanvasGroup.new()
	group.top_level = true
	group.z_as_relative = false
	group.z_index = 4
	group.visible = false
	group.fit_margin = 24.0
	group.clear_margin = 24.0
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ghost.gdshader")
	group.material = m
	var node := Node2D.new()
	group.add_child(node)
	add_child(group)
	var g := {"group": group, "node": node, "t": 0.0, "at": Vector2.ZERO, "pose": {}}
	node.draw.connect(_draw_ghost.bind(g))
	_ghosts.append(g)


## Leaves a flat copy of this pose hanging in the air, at most once every so many seconds.
func leave_ghost(dt: float, every: float) -> void:
	_ghost_wait -= dt
	if _ghost_wait > 0.0:
		return
	_ghost_wait = every
	var g: Dictionary = _ghosts.pop_front()
	_ghosts.append(g)
	g.t = GHOST_LIFE
	g.at = global_position
	for key: String in POSE:
		var v: Variant = get(key)
		g.pose[key] = v.duplicate() if v is Array else v
	g.group.global_position = g.at
	g.group.visible = true
	g.node.queue_redraw()


func _draw_ghost(g: Dictionary) -> void:
	if g.pose.is_empty():
		return
	var now := {}
	for key: String in POSE:
		now[key] = get(key)
		set(key, g.pose[key])
	var was := art
	art = g.node
	_here_at = g.at
	_draw_dog()
	_here_at = Vector2.INF
	art = was
	for key: String in POSE:
		set(key, now[key])


## Draws him as he is now on something else, around (0, 0) between his feet. For his shadow.
func draw_on(on: Node2D) -> void:
	var was := art
	art = on
	_here_at = global_position
	_draw_dog()
	_here_at = Vector2.INF
	art = was


# --------------------------------------------------------------------------- drawing

func _process(dt: float) -> void:
	for g in _ghosts:
		if g.t > 0.0:
			g.t -= dt
			g.group.visible = g.t > 0.0
			(g.group.material as ShaderMaterial).set_shader_parameter("tint", Color(light, 0.5 * maxf(0.0, g.t / GHOST_LIFE)))
	var m: ShaderMaterial = rig.material
	m.set_shader_parameter("flash", Color("#fffbe6").lerp(Color("#1c2238"), ink))
	m.set_shader_parameter("flash_amount", maxf(minf(0.5, _flash), ink))
	m.set_shader_parameter("anchor", get_global_transform_with_canvas().origin.round())
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("lamp", lamp)
	rig.position = Game.rattle() if _flash > 0.0 else Vector2.ZERO
	art.queue_redraw()
	over.queue_redraw()


## Bends a painted part along a line of points. from and to say which stretch of the picture it is.
##   down     the picture runs from top to bottom, like a leg, instead of from left to right
##   line     where the bone lies across the picture
##   sway     how far the hair at the far edge is dragged along
## He never sinks into the ground. His fur spreads out on it instead.
func _strip(tex: Texture2D, pts: PackedVector2Array, along: PackedFloat32Array, down: bool, line: float, tone := 1.0, sway := Vector2.ZERO, wide := 1.0, ground := true) -> void:
	var size := tex.get_size()
	var across := size.x if down else size.y
	var side := signf(_fold) if _fold != 0.0 else 1.0
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var col := PackedColorArray()
	var n := pts.size()
	for i in n:
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var out := (Vector2(t.y, -t.x) if down else Vector2(-t.y, t.x)) * side
		var thin := lerpf(0.3, 1.0, absf(_fold)) if down else 1.0
		for j in 3:
			var q: float = [0.0, line, across][j]
			var p := pts[i] + out * (q - line) * wide * thin
			if j == 2 and not down or j == 0 and down:
				p += sway * (0.6 + 0.4 * sin(i * 1.7 + _time * 3.0))
			if ground:
				p.y = minf(p.y, _here().y - lift)
			v.append(p - _here())
			uv.append(Vector2(q, along[i]) / size if down else Vector2(along[i], q) / size)
			col.append(Color(tone, 1, 1))
		if i > 0:
			var b := i * 3
			idx.append_array([b - 3, b - 2, b, b - 2, b + 1, b, b - 2, b - 1, b + 1, b - 1, b + 2, b + 1])
	RenderingServer.canvas_item_add_triangle_array(art.get_canvas_item(), idx, v, col, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## A smooth line through a few joints, and where on the picture each of its points is.
static func _curve(joints: Array[Vector2], marks: Array[float], per := 4) -> Array:
	var pts := PackedVector2Array()
	var along := PackedFloat32Array()
	var n := joints.size()
	for i in n - 1:
		var a := joints[maxi(0, i - 1)]
		var d := joints[mini(n - 1, i + 2)]
		for s in per + (1 if i == n - 2 else 0):
			var f := float(s) / per
			pts.append(joints[i].cubic_interpolate(joints[i + 1], a, d, f))
			along.append(lerpf(marks[i], marks[i + 1], f))
	return [pts, along]


## Two bones between a and b, and where the joint between them goes.
static func _bend(a: Vector2, b: Vector2, bones: Vector2, way: float) -> Vector2:
	var d := b - a
	var l := clampf(d.length(), absf(bones.x - bones.y) + 1.0, bones.x + bones.y - 0.5)
	var c := clampf((bones.x * bones.x + l * l - bones.y * bones.y) / (2.0 * bones.x * l), -1.0, 1.0)
	return a + d.normalized().rotated(acos(c) * way) * bones.x


func _side() -> float:
	return signf(_fold) if _fold != 0.0 else 1.0


func _draw_dog() -> void:
	art.draw_set_transform(Vector2.ZERO)
	var s := _side()
	var along := (_chest - _hip).normalized()
	if not _goal.has("curl"):
		_draw_tail()
	_draw_hind(2, FAR)
	_draw_fore(0, FAR)
	# His body.
	var a := _hip + _rump
	var m := _hip.lerp(_chest, 0.5) + Vector2(-along.y, along.x) * 2.5
	var b := _chest + _brisket
	var joints: Array[Vector2] = [spot(a), hip(), spot(m), chest(), spot(b)]
	var body := _curve(joints, [3.0, 24.0, 62.0, 98.0, 129.0], 4)
	var pts: PackedVector2Array = body[0]
	if _wave > 0.02:  # The shake runs through him from his head to his tail.
		for i in pts.size():
			pts[i] += Vector2(cos(_wave_t - i * 0.7) * 1.5, sin(_wave_t - i * 0.7) * 3.4) * _wave
	_strip(TORSO, pts, body[1], false, 30.0, 1.0, _lag)
	_draw_neck()
	_draw_hind(3, 1.0)
	if _goal.has("curl"):
		_draw_tail()
	_draw_fore(1, 1.0)
	_draw_collar()
	_draw_head(s)


func _neck_line() -> Array:
	var d := (_chest - _hip).normalized()
	var a := spot(_chest + d * 2.0 + Vector2(0, -1))
	var b := _head + Vector2(ahead() * 3.0, 3.0)
	var mid := a.lerp(b, 0.5) + Vector2(_side() * 4.0, 1.0)
	var joints: Array[Vector2] = [a - Vector2(d.x * _fold, d.y) * 10.0, a, mid, b]
	return _curve(joints, [0.0, 12.0, 34.0, 58.0], 4)


func _draw_neck() -> void:
	var n := _neck_line()
	_strip(NECK, n[0], n[1], false, 28.0, 1.0, _lag * 0.8)


func _collar_at() -> Vector2:
	var p: PackedVector2Array = _neck_line()[0]
	return p[7]


## Across his neck, towards the throat.
func _across() -> Vector2:
	var p: PackedVector2Array = _neck_line()[0]
	var t := (p[9] - p[5]).normalized()
	return Vector2(-t.y, t.x) * _side()


func _draw_collar() -> void:
	var at := _collar_at()
	var down := _across()
	var turn := down.angle() - PI / 2.0
	if stage >= 4:  # A ring in his fur where it used to be.
		art.draw_set_transform(at - _here(), turn, Vector2(_side(), 1))
		art.draw_texture_rect_region(COLLAR, Rect2(-13, -24, 26, 56), Rect2(104, 0, 26, 56))
		art.draw_set_transform(Vector2.ZERO)
		return
	art.draw_set_transform(at - _here(), turn, Vector2(_side(), 1))
	if tug != Vector2.ZERO:
		art.draw_texture_rect_region(COLLAR, Rect2(-13, -24, 26, 56), Rect2(104, 0, 26, 56))
		art.draw_set_transform(at + tug - _here(), turn, Vector2(_side(), 1))
	art.draw_texture_rect_region(COLLAR, Rect2(-13, -24, 26, 56), Rect2(mini(stage, 3) * 26, 0, 26, 56))
	art.draw_set_transform(Vector2.ZERO)


func _draw_fore(i: int, tone: float) -> void:
	var d := (_chest - _hip).normalized()
	var a := spot(_chest + d * 1.0 + Vector2(-d.y, d.x) * 13.0 + Vector2(4.0 if i == 0 else -2.0, 0))
	var f := _feet[i]
	var wrist := f + Vector2(-2.0 * _side(), -10.0)
	var reach := FORE_BONES.x + FORE_BONES.y
	if a.distance_to(wrist) > reach:  # Too far to reach: the whole leg stretches a little and the foot comes along.
		wrist = a + (wrist - a).normalized() * minf(a.distance_to(wrist), reach * 1.12)
	var elbow := _bend(a, wrist, FORE_BONES, 1.0 * _side())
	var joints: Array[Vector2] = [a - (elbow - a).normalized() * 6.0, a, elbow, wrist, wrist + Vector2(0, 5)]
	var leg := _curve(joints, [2.0, 8.0, 36.0, 64.0, 70.0], 4)
	_strip(FORELEG, leg[0], leg[1], true, 19.0, tone, _lag * 0.5)
	_draw_paw(wrist + Vector2(2.0 * _side(), 10.0), tone)


func _draw_hind(i: int, tone: float) -> void:
	var d := (_chest - _hip).normalized()
	var a := spot(_hip + Vector2(-d.y, d.x) * 6.0 + Vector2(5.0 if i == 2 else -1.0, 0))
	var f := _feet[i]
	var hock := f + Vector2(_hock.x * _side(), _hock.y)
	var reach := HIND_BONES.x + HIND_BONES.y
	if a.distance_to(hock) > reach:
		hock = a + (hock - a).normalized() * minf(a.distance_to(hock), reach * 1.1)
	var knee := _bend(a, hock, HIND_BONES, -1.0 * _side())
	var toe := hock - Vector2(_hock.x * _side(), _hock.y)
	if _hock.x < -18.0:  # Folded under him: the foot comes out from below the thigh.
		var shin: Array[Vector2] = [hock + Vector2(4.0 * _side(), -3), toe + Vector2(-3.0 * _side(), -6)]
		var low := _curve(shin, [62.0, 86.0], 4)
		_strip(HINDLEG, low[0], low[1], true, 28.0, tone * 0.9)
		_draw_paw(toe, tone)
		knee = a + Vector2(27.0 * _side(), maxf(-4.0, minf(8.0, _here().y - 15.0 - a.y)))
		var thigh: Array[Vector2] = [a - Vector2(12.0 * _side(), 0), a, knee, knee + Vector2(7.0 * _side(), 2)]
		var top := _curve(thigh, [2.0, 14.0, 41.0, 48.0], 4)
		_strip(HINDLEG, top[0], top[1], true, 28.0, tone)
		return
	var joints: Array[Vector2] = [a - (knee - a).normalized() * 9.0, a, knee, hock, toe + Vector2(-3.0 * _side(), -7.0)]
	var leg := _curve(joints, [3.0, 13.0, 42.0, 68.0, 86.0], 4)
	_strip(HINDLEG, leg[0], leg[1], true, 28.0, tone, _lag * 0.4)
	_draw_paw(toe, tone)


func _draw_paw(at: Vector2, tone: float) -> void:
	var up := clampf((_here().y - at.y) * 0.03, 0.0, 0.9)  # A lifted paw hangs.
	art.draw_set_transform(at - _here() + Vector2(0, -8), up * _side(), Vector2(_side(), 1))
	art.draw_texture(PAW, Vector2(-11, -6), Color(tone, 1, 1))
	art.draw_set_transform(Vector2.ZERO)


func _draw_tail() -> void:
	var p := root()
	var joints := PackedVector2Array([p + Vector2(6.0 * _side(), 2)])
	var along := PackedFloat32Array([0.0])
	for i in _tail.size():
		joints.append(p)
		along.append(5.0 + i * 14.5)
		var a := _tail[i]
		p += Vector2(-cos(a) * _side() * lerpf(0.35, 1.0, absf(_fold)), sin(a)) * 11.0
		p.y = minf(p.y, _here().y - lift - 4.0)  # It lies on the ground when he sits.
	# It is painted running to the right, and it grows to the back.
	_fold = -_fold
	_strip(TAIL, joints, along, false, 12.0, 0.94, _lag * 0.6)
	_fold = -_fold


# --------------------------------------------------------------------------- his face

func _draw_head(s: float) -> void:
	var at := _head - _here()
	if absf(_turned) < 0.45:
		_draw_face(at, s)
		return
	var w := ahead()
	var turn := _look * w
	var squeeze := lerpf(0.72, 1.0, clampf((absf(_turned) - 0.45) / 0.3, 0.0, 1.0))
	var look_scale := Vector2(w * squeeze, 1)
	art.draw_set_transform(at, turn + (_tilt * 0.4), look_scale)
	# The far ear.
	_draw_ear(at, turn, look_scale, Vector2(13, -11), FAR, 0.12)
	# The jaw hangs below everything.
	var open := _jaw * 0.6
	art.draw_set_transform(at + (Vector2(14, 9) * look_scale).rotated(turn), turn + open * w, look_scale)
	art.draw_texture(JAW, Vector2(-4, -5))
	art.draw_set_transform(at, turn, look_scale)
	art.draw_texture(HEAD, Vector2(-13, -22))
	_draw_eye(Vector2(18.5, -4.0), true)
	_draw_ear(at, turn, look_scale, Vector2(7, -9), 1.0, 0.0)


func _draw_ear(at: Vector2, turn: float, sc: Vector2, root_at: Vector2, tone: float, more: float) -> void:
	# It always hangs down, whichever way his head points, unless he pricks it up.
	var swing := -turn * 0.75 - (_ear * 0.7 + more) * signf(sc.x)
	art.draw_set_transform(at + (root_at * sc).rotated(turn), turn + swing, Vector2(sc.x, 1.0 - 0.16 * maxf(0.0, _ear)))
	art.draw_texture(EAR, Vector2(-11, -4), Color(tone, 1, 1))
	art.draw_set_transform(at, turn, sc)


func _draw_face(at: Vector2, s: float) -> void:
	var off := clampf(_turned / 0.45, -1.0, 1.0)
	var squeeze := 1.0 - 0.14 * absf(off)
	for side: float in [-1.0, 1.0]:
		var up := _ear * 0.58
		art.draw_set_transform(at + Vector2(side * 14.0 * squeeze, -11.0 - 2.0 * maxf(0.0, _ear)).rotated(_tilt), _tilt - side * (0.28 + up), Vector2(side, 1.0 - 0.16 * maxf(0.0, _ear)))
		art.draw_texture(EAR, Vector2(-11, -4), Color(0.92, 1, 1))
	art.draw_set_transform(at, _tilt, Vector2(s * squeeze, 1))
	art.draw_texture(FACE, Vector2(-28, -24))
	for side: float in [-1.0, 1.0]:
		_draw_eye(Vector2(side * 9.0, -2.5), false)
	if _jaw > 0.15:  # Tongue out.
		art.draw_rect(Rect2(-3, 15, 6, 4.0 + 6.0 * _jaw), _coat("tongue", 0.6))
		art.draw_rect(Rect2(-0.5, 15, 1, 3.0 + 5.0 * _jaw), _coat("tongue", 0.4))
	art.draw_set_transform(Vector2.ZERO)


## One of his palettes, as the numbers the shader reads.
static func _coat(name: String, tone: float) -> Color:
	return Color(tone * 200.0 / 255.0, ["gold", "nose", "leather", "iron", "tongue", "rubber"].find(name) * 16.0 / 255.0, 0.0)


func _draw_eye(p: Vector2, side_on: bool) -> void:
	var closed := shut > 0.6 or (_blink < 0.12 and shut < 0.6)
	if closed:  # A soft curve.
		art.draw_line(p + Vector2(-2.6, 0.2), p + Vector2(0, 1.2), _coat("nose", 0.12), 1.2)
		art.draw_line(p + Vector2(0, 1.2), p + Vector2(2.6, 0.2), _coat("nose", 0.12), 1.2)
		return
	var tall := 5.0 - 1.6 * shut
	art.draw_rect(Rect2(p.x - 2.5, p.y - tall * 0.5 + 0.5, 5.0, tall - 1.0), _coat("nose", 0.05))
	art.draw_rect(Rect2(p.x - 1.5, p.y - tall * 0.5, 3.0, tall), _coat("nose", 0.05))
	art.draw_rect(Rect2(p.x - 0.8, p.y + 0.3, 2.4, 1.5), _coat("iron", 0.46))
	art.draw_rect(Rect2(p.x - (0.4 if side_on else 1.4), p.y - 2.0, 2.0, 1.6), _coat("nose", 1.0))
	if sad > 0.05:  # A brow that comes up in the middle.
		var inner := 1.0 if side_on or p.x < 0.0 else -1.0
		art.draw_line(p + Vector2(-3.4 * inner, -2.6), p + Vector2(2.0 * inner, -3.6 - 1.8 * sad), _coat("nose", 0.34), 1.2)


func _draw_over() -> void:
	over.draw_set_transform(-global_position)
	for b in _breath:
		var f: float = b.t / 1.3
		var r: float = roundf(b.r * (2.0 - f))
		var at: Vector2 = b.p.round()
		var c := Color(0.86, 0.92, 1.0, 0.2 * minf(1.0, f * 1.6))
		over.draw_rect(Rect2(at - Vector2(r, r * 0.6), Vector2(r * 2.0, r * 1.2)), c)
		over.draw_rect(Rect2(at - Vector2(r * 0.6, r), Vector2(r * 1.2, r * 2.0)), c)
	over.draw_set_transform(Vector2.ZERO)
	if _tell <= 0.0:
		return
	var p := eye() - global_position
	var r := 13.0 * sin(clampf(_tell / 0.24, 0.0, 1.0) * PI)
	over.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), _tell_color, 1.0)
	over.draw_line(p - Vector2(0, r), p + Vector2(0, r), _tell_color, 1.0)
	over.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color.WHITE)
	over.draw_texture_rect(GLOW, Rect2(p - Vector2(r, r) * 1.6, Vector2(r, r) * 3.2), false, Color(_tell_color, 0.6))
