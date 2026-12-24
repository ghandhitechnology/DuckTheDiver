class_name StopDogBody
extends Node2D
## What The Good Boy looks like, and how he moves. good_boy.gd only says what he would like to do.
##
## There are no animation frames and no pictures of him. His hips and his chest are two weights on
## springs, his feet step when they fall behind, and he is drawn around whatever line that makes, as
## plainly as the duck: one soft shape, a shade of it underneath, and a dot for an eye. Everything he
## feels has to come from how he holds himself. The ears and the tail come after everything else.
##
## Poses are written in "facing space": x is forwards, y is down, and (0, 0) is the ground under him.

const FUR := Color("#d9bb88")
const SHADE := Color("#a67e52")  ## Under him, his far legs and his ears.
const DARK := Color("#10181f")  ## His eye and his nose.
const PINK := Color("#d98078")
const LEATHER := Color("#3f7583")
const BRASS := Color("#f0d9a0")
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

var _warmth := 0.0  ## The light around him. It sinks when he is in pain and grows when he hopes.
var rig := CanvasGroup.new()
var art := Node2D.new()
var over := Node2D.new()  ## Light on top of him.


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dog.gdshader")
	rig.material = m
	rig.fit_margin = 34.0
	rig.clear_margin = 34.0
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
		return _head + Vector2(ahead() * 9.0, -3.5).rotated(_tilt)
	return _head + Vector2(ahead() * 17.5, -5.5).rotated(_look * ahead())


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
	_warmth = lerpf(_warmth, (1.0 - 0.5 * sad) * (1.0 - ink), 1.0 - pow(0.05, dt))
	var m: ShaderMaterial = rig.material
	m.set_shader_parameter("flash", Color("#fffbe6").lerp(Color("#1c2238"), ink))
	m.set_shader_parameter("flash_amount", maxf(minf(0.5, _flash), ink))
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("glow", _warmth * (1.0 + 0.07 * sin(_time * 1.7)))
	m.set_shader_parameter("lamp", lamp)
	rig.position = Game.rattle() if _flash > 0.0 else Vector2.ZERO
	art.queue_redraw()
	over.queue_redraw()


## A soft limb around a line of points, as thick as radii says, with round ends. up lifts it a few pixels.
## He never sinks into the ground. He spreads out on it instead.
func _ribbon(pts: PackedVector2Array, radii: PackedFloat32Array, color: Color, up := 0.0) -> void:
	var v := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := pts.size()
	for i in n:
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-t.y, t.x) * radii[i]
		v.append(pts[i] + side)
		v.append(pts[i] - side)
		if i > 0:
			var b := i * 2
			idx.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	for end: int in [0, n - 1]:
		var hub := v.size()
		v.append(pts[end])
		for k in 17:
			v.append(pts[end] + Vector2.from_angle(k * TAU / 16.0) * radii[end])
			if k > 0:
				idx.append_array([hub, hub + k, hub + k + 1])
	var low := _here().y - lift
	for k in v.size():
		v[k] = Vector2(v[k].x, minf(v[k].y, low) - up) - _here()
	RenderingServer.canvas_item_add_triangle_array(art.get_canvas_item(), idx, v, PackedColorArray([color]))


func _limb(joints: Array[Vector2], radii: Array[float], color: Color, up := 0.0) -> void:
	var c := _curve(joints, radii)
	_ribbon(c[0], c[1], color, up)


## A smooth line through a few joints, and how thick it is at each of its points.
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
	var curled: bool = _goal.has("curl")
	if not curled:
		_draw_tail()
	for limb: Array in [_hind(2), _fore(0)]:
		for part: Array in limb:
			_limb(part[0], part[1], SHADE)
	# His body. The shake runs through it from his head to his tail.
	var along := (_chest - _hip).normalized()
	var mid := _hip.lerp(_chest, 0.5) + Vector2(-along.y, along.x) * 4.0
	var back: Array[Vector2] = [spot(_hip + _rump * 0.35), hip(), spot(mid) + _lag * 0.5, chest(), spot(_chest + _brisket * 0.35)]
	var body := _curve(back, [18.0, 22.0, 20.0, 24.0, 20.0])
	var pts: PackedVector2Array = body[0]
	if _wave > 0.02:
		for i in pts.size():
			pts[i] += Vector2(cos(_wave_t - i * 0.7) * 1.5, sin(_wave_t - i * 0.7) * 3.4) * _wave
	var neck := _neck_line()
	var near := _hind(3) + _fore(1)
	# The same shapes twice. The second time a little higher, which leaves a thin shadow under him.
	for pass_no in 2:
		var color := SHADE if pass_no == 0 else FUR
		var up := 3.0 * pass_no
		_ribbon(pts, body[1], color, up)
		_ribbon(neck[0], neck[1], color, up)
		for part: Array in near:
			_limb(part[0], part[1], color, up * 0.7)
	if curled:
		_draw_tail()
	_draw_collar()
	if absf(_turned) < 0.45:
		_draw_face()
	else:
		_draw_head()


func _neck_line() -> Array:
	var d := (_chest - _hip).normalized()
	var a := spot(_chest + d * 2.0 + Vector2(0, -1))
	var b := _head + Vector2(ahead() * 3.0, 3.0)
	var mid := a.lerp(b, 0.5) + Vector2(_side() * 4.0, 1.0)
	var joints: Array[Vector2] = [a - Vector2(d.x * _fold, d.y) * 10.0, a, mid, b]
	return _curve(joints, [20.0, 18.0, 14.5, 12.0])


func _collar_at() -> Vector2:
	var p: PackedVector2Array = _neck_line()[0]
	return p[7]


## Across his neck, towards the throat.
func _across() -> Vector2:
	var p: PackedVector2Array = _neck_line()[0]
	var t := (p[9] - p[5]).normalized()
	return Vector2(-t.y, t.x) * _side()


## A box around p, turned so that its height runs along down.
func _plate(p: Vector2, down: Vector2, size: Vector2, color: Color) -> void:
	var x := down.orthogonal() * size.x * 0.5
	var y := down * size.y * 0.5
	art.draw_colored_polygon(PackedVector2Array([p - x - y, p + x - y, p + x + y, p - x + y]), color)


## A strap that has become too small, and the buckle that holds it shut. It breaks a little more in each stage.
func _draw_collar() -> void:
	var at := _collar_at() - _here()
	var down := _across()
	if stage >= 4 or tug != Vector2.ZERO:  # The mark it left.
		_plate(at - down * 1.5, down, Vector2(5, 29), SHADE)
		if stage >= 4:
			return
	at += tug
	_plate(at - down * 1.5, down, Vector2(6, 30), LEATHER)
	for i in mini(stage, 3):  # Cracks.
		_plate(at + down * [2.0, -5.0, 7.0][i], down.rotated(0.5), Vector2(8, [1.4, 1.4, 4.0][i]), SHADE)
	var b := at + down * (13.0 + (4.0 if stage >= 3 else 0.0))
	art.draw_circle(b, 6.6, DARK)
	art.draw_circle(b, 5.4, BRASS)
	art.draw_circle(b, 3.4, LEATHER)
	var pin := down.rotated([0.0, 0.0, 0.5, 1.1][mini(stage, 3)])
	_plate(b, pin, Vector2(2, 9), BRASS)
	if stage >= 2:  # It has begun to open.
		_plate(b + down.rotated(-0.9) * 4.6, down.rotated(-0.9), Vector2(3, 5), DARK)


## A leg is a few joints and how thick it is at each. The paw is just a rounder end.
func _paw(at: Vector2) -> Array:
	var up := clampf((_here().y - at.y) * 0.03, 0.0, 0.9) * _side()  # A lifted paw hangs.
	var heel := at + Vector2(0, -5.0)
	var toes: Array[Vector2] = [heel, heel + Vector2(6.5 * _side(), 0.8).rotated(up)]
	return [toes, [5.4, 4.8] as Array[float]]


func _fore(i: int) -> Array:
	var d := (_chest - _hip).normalized()
	var a := spot(_chest + d * 1.0 + Vector2(-d.y, d.x) * 11.0 + Vector2(5.0 if i == 0 else -2.0, 0))
	var f := _feet[i]
	var wrist := f + Vector2(-2.0 * _side(), -10.0)
	var reach := FORE_BONES.x + FORE_BONES.y
	if a.distance_to(wrist) > reach:  # Too far to reach: the whole leg stretches a little and the foot comes along.
		wrist = a + (wrist - a).normalized() * minf(a.distance_to(wrist), reach * 1.12)
	var elbow := _bend(a, wrist, FORE_BONES, 1.0 * _side())
	var foot_at := wrist + Vector2(2.0 * _side(), 10.0)
	var leg: Array[Vector2] = [a, elbow, wrist, foot_at + Vector2(0, -5)]
	return [[leg, [12.0, 7.4, 5.8, 5.4] as Array[float]], _paw(foot_at)]


func _hind(i: int) -> Array:
	var d := (_chest - _hip).normalized()
	var a := spot(_hip + Vector2(-d.y, d.x) * 4.0 + Vector2(6.0 if i == 2 else -1.0, 0))
	var f := _feet[i]
	var hock := f + Vector2(_hock.x * _side(), _hock.y)
	var reach := HIND_BONES.x + HIND_BONES.y
	if a.distance_to(hock) > reach:
		hock = a + (hock - a).normalized() * minf(a.distance_to(hock), reach * 1.1)
	var toe := hock - Vector2(_hock.x * _side(), _hock.y)
	if _hock.x < -18.0:  # Folded under him: only his thigh and his foot are to be seen.
		var knee := a + Vector2(20.0 * _side(), maxf(-4.0, minf(8.0, _here().y - 15.0 - a.y)))
		var thigh: Array[Vector2] = [a, knee]
		var shin: Array[Vector2] = [hock + Vector2(4.0 * _side(), 0), toe + Vector2(-2.0 * _side(), -5)]
		return [[thigh, [18.0, 13.0] as Array[float]], [shin, [6.0, 5.4] as Array[float]], _paw(toe)]
	var bend := _bend(a, hock, HIND_BONES, -1.0 * _side())
	var leg: Array[Vector2] = [a, bend, hock, toe + Vector2(-1.0 * _side(), -5.0)]
	return [[leg, [18.0, 11.0, 5.8, 5.4] as Array[float]], _paw(toe)]


func _draw_tail() -> void:
	var p := root()
	var joints: Array[Vector2] = [p + Vector2(8.0 * _side(), 4)]
	var radii: Array[float] = [6.0]
	for i in _tail.size():
		joints.append(p)
		radii.append([6.0, 6.6, 7.4, 7.6, 7.0, 5.4, 2.6][i])
		var a := _tail[i]
		p += Vector2(-cos(a) * _side() * lerpf(0.35, 1.0, absf(_fold)), sin(a)) * 10.0
		p.y = minf(p.y, _here().y - lift - 5.0)  # It lies on the ground when he sits.
	_limb(joints, radii, SHADE)
	_limb(joints, radii, FUR, 2.0)


# --------------------------------------------------------------------------- his face

## From the side: a round head, a snout, a nose and one ear.
func _draw_head() -> void:
	var w := ahead()
	var turn := _look * w + _tilt * 0.4
	var squeeze := lerpf(0.72, 1.0, clampf((absf(_turned) - 0.45) / 0.3, 0.0, 1.0))
	var on_head := func(v: Vector2) -> Vector2: return _head + Vector2(v.x * w * squeeze, v.y).rotated(turn)
	if _jaw > 0.08:
		var hinge: Vector2 = on_head.call(Vector2(13, 5))
		var open := _look * w + _jaw * 0.75 * w
		var jawline: Array[Vector2] = [hinge, hinge + Vector2(16.0 * w * squeeze, 2.0).rotated(open)]
		_limb(jawline, [6.0, 4.2], SHADE)
		if _jaw > 0.25:
			var tongue: Array[Vector2] = [hinge + Vector2(4.0 * w, -2.0), hinge + Vector2(17.0 * w * squeeze, -1.0).rotated(open)]
			_limb(tongue, [2.6, 2.6], PINK)
	var skull: Array[Vector2] = [on_head.call(Vector2(3, -2)), on_head.call(Vector2(9, -3))]
	var snout: Array[Vector2] = [on_head.call(Vector2(11, -0.5)), on_head.call(Vector2(30, 1.5))]
	_limb(skull, [14.0, 13.0], SHADE)
	_limb(snout, [10.0, 7.2], SHADE)
	_limb(skull, [14.0, 13.0], FUR, 2.0)
	_limb(snout, [10.0, 7.2], FUR, 2.0)
	art.draw_circle((on_head.call(Vector2(36, -4.5)) - _here()).round(), 3.6, DARK)
	_draw_eye(on_head.call(Vector2(18, -7)))
	_draw_ear(on_head.call(Vector2(1, -10)), w)


## Looking at you: the same round head, two dots, and an ear on each side.
func _draw_face() -> void:
	var squeeze := 1.0 - 0.14 * clampf(absf(_turned) / 0.45, 0.0, 1.0)
	var on_head := func(v: Vector2) -> Vector2: return _head + Vector2(v.x * squeeze, v.y).rotated(_tilt)
	var skull: Array[Vector2] = [on_head.call(Vector2(0, -5)), on_head.call(Vector2(0, 5))]
	if smiles():
		var tongue: Array[Vector2] = [on_head.call(Vector2(0, 14)), on_head.call(Vector2(0, 16 + 5.0 * _jaw))]
		_limb(tongue, [4.0, 4.0], PINK)
	_limb(skull, [17.0, 15.0], SHADE)
	_limb(skull, [17.0, 15.0], FUR, 2.0)
	var nose: Array[Vector2] = [on_head.call(Vector2(-2, 5)), on_head.call(Vector2(2, 5))]
	_limb(nose, [3.4, 3.4], DARK)
	for side: float in [-1.0, 1.0]:
		_draw_eye(on_head.call(Vector2(side * 7.0, -3)), -side)
		_draw_ear(on_head.call(Vector2(side * 17.0, -11)), side, 0.2)


## Hangs from p and flops about. way is forwards, or out to the side when he looks at you.
func _draw_ear(p: Vector2, way: float, out := 0.0) -> void:
	var a := PI / 2.0 - way * (_ear * 0.5 + out)
	var tip := a - way * clampf(_ear_vel * 0.05, -0.7, 0.7) + way * out * 0.8
	var mid := p + Vector2.from_angle(a) * 10.0
	var flap: Array[Vector2] = [p + Vector2(0, -1.0 - 2.0 * clampf(_ear, 0.0, 1.0)), mid, mid + Vector2.from_angle(tip) * 9.0]
	_limb(flap, [4.6, 7.0, 5.4], SHADE)


## The corners of his mouth only go up when he isn't sad. In pain he pants, but he never smiles.
func smiles() -> bool:
	return _jaw > 0.25 and sad < 0.35


## One dot, like the duck's. in_way is where his nose is, seen from this eye. When he is sad the dot
## slopes down to the outside. Tired it is half as tall, glad it is a little arch, and shut it is a line.
func _draw_eye(at: Vector2, in_way := 0.0) -> void:
	var p := (at - _here()).round()
	if in_way == 0.0:
		in_way = ahead()
	if shut > 0.6 or (_blink < 0.12 and shut < 0.6):
		art.draw_rect(Rect2(p + Vector2(-3, 1), Vector2(6, 1)), DARK)
	elif shut > 0.25 and sad < 0.2:
		art.draw_rect(Rect2(p + Vector2(-2, -1), Vector2(4, 1)), DARK)
		art.draw_rect(Rect2(p + Vector2(-3, 0), Vector2(1, 2)), DARK)
		art.draw_rect(Rect2(p + Vector2(2, 0), Vector2(1, 2)), DARK)
	else:
		var top := -3.0 if shut < 0.25 else 0.0
		art.draw_rect(Rect2(p + Vector2(-1, top), Vector2(2, 3.0 - top)), DARK)
		art.draw_rect(Rect2(p + Vector2(-2, top + 1.0), Vector2(4, 1.0 - top)), DARK)
		if sad > 0.35 and shut < 0.25:
			art.draw_rect(Rect2(p + Vector2(0.0 if in_way > 0.0 else -2.0, top), Vector2(2, 1)), DARK)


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
