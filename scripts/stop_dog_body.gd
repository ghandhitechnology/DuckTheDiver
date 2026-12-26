class_name StopDogBody
extends Node2D
## What The Good Boy looks like, and how he moves. good_boy.gd only says what he would like to do.
##
## There are no animation frames and no pictures of him. His hips and his chest are two weights on
## springs, his feet step when they fall behind, and he is drawn around whatever line that makes, as
## plainly as the duck: one soft shape, a shade of it underneath, and a dot for an eye. Everything he
## feels has to come from how he holds himself. The ears and the tail come after everything else.
##
## Nothing here may jump, not even when he turns round: he turns towards you and past you, head first.
## So every side is a number between -1 and 1 and never just left or right. See DogPicture for the rest.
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
		"front": 77.0, "hind": -46.0, "hock": Vector2(-8, -23), "head": Vector2(30, -20), "look": -0.12, "tail": -0.7},
	"run": {"hip": Vector2(-42, -68), "chest": Vector2(38, -70), "rump": Vector2(-20, 0), "brisket": Vector2(24, 2),
		"front": 42.0, "hind": -42.0, "hock": Vector2(-14, -18), "head": Vector2(35, -16), "look": 0.0, "tail": -0.1},
	"plant": {"hip": Vector2(-40, -62), "chest": Vector2(36, -62), "rump": Vector2(-19, 4), "brisket": Vector2(23, 5),
		"front": 50.0, "hind": -56.0, "hock": Vector2(-12, -20), "head": Vector2(31, -12), "look": 0.25, "tail": 0.7},
	"dig": {"hip": Vector2(-38, -78), "chest": Vector2(36, -44), "rump": Vector2(-19, -3), "brisket": Vector2(20, 11),
		"front": 64.0, "hind": -48.0, "hock": Vector2(-9, -22), "head": Vector2(33, 4), "look": 0.75, "tail": -0.5},
	"howl": {"hip": Vector2(-34, -29), "chest": Vector2(10, -79), "rump": Vector2(-15, 14), "brisket": Vector2(14, -14),
		"front": 24.0, "hind": -4.0, "hock": Vector2(-24, -5), "head": Vector2(10, -38), "look": -1.05, "tail": 0.5},
	"rear": {"hip": Vector2(-30, -58), "chest": Vector2(22, -106), "rump": Vector2(-14, 12), "brisket": Vector2(15, -14),
		"front": 77.0, "hind": -38.0, "hock": Vector2(-13, -19), "head": Vector2(20, -25), "look": 0.12, "tail": -0.6, "up": 113.0},
	"down": {"hip": Vector2(-42, -23), "chest": Vector2(30, -27), "rump": Vector2(-19, 5), "brisket": Vector2(22, 5),
		"front": 72.0, "hind": -14.0, "hock": Vector2(-24, -5), "head": Vector2(37, 6), "look": 0.18, "tail": 0.25},
	"asleep": {"hip": Vector2(-38, -23), "chest": Vector2(30, -25), "rump": Vector2(-19, 5), "brisket": Vector2(20, 6),
		"front": 50.0, "hind": -8.0, "hock": Vector2(-24, -5), "head": Vector2(32, -12), "look": 0.05, "tail": 0.5, "curl": 0.62},
	"lie": {"hip": Vector2(-42, -24), "chest": Vector2(30, -31), "rump": Vector2(-19, 5), "brisket": Vector2(22, 6),
		"front": 70.0, "hind": -14.0, "hock": Vector2(-24, -5), "head": Vector2(30, -20), "look": 0.1, "tail": 0.22},
}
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
var _fold := 1.0  ## Which way he faces: 1 right, -1 left. 0 is towards you, half way round.
var _turning := 1.0
var _nose_first := 1.0  ## The same for his head, which goes ahead of the rest.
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
var _breath: Array[Dictionary] = []  ## You can see it when it is cold.
var _breath_wait := 0.0
var _ghosts: Array[Dictionary] = []
var _ghost_wait := 0.0

var _warmth := 0.0  ## The light around him. It sinks when he is in pain and grows when he hopes.
var rig := CanvasGroup.new()
var art := Node2D.new()
var picture := DogPicture.new()
var over := Node2D.new()  ## Light on top of him.


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dog.gdshader")
	rig.material = m
	rig.fit_margin = 34.0
	rig.clear_margin = 34.0
	add_child(rig)
	rig.add_child(art)
	add_child(picture)
	picture.marks.draw.connect(_draw_marks)
	art.draw.connect(func(): picture.put(art, _here() - global_position - Vector2(0, lift)))
	add_child(over)
	over.draw.connect(_draw_over)
	for i in GHOSTS:
		_add_ghost()


## Puts him in a pose at once, without getting there.
func settle(name: String) -> void:
	pose(name)
	_fold = dir
	_turning = dir
	_nose_first = dir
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
	return global_position.round()


## From facing space to the world.
func spot(v: Vector2) -> Vector2:
	return _here() + Vector2(v.x * _fold, v.y - lift)


func hip() -> Vector2:
	return spot(_hip)


func chest() -> Vector2:
	return spot(_chest_up())


## His chest, and while he turns round he lifts it off his front legs.
func _chest_up() -> Vector2:
	return _chest + Vector2(0, minf(0.0, _hip.y - _chest.y) * (1.0 - absf(_fold)))


func belly() -> Vector2:
	return spot(_hip.lerp(_chest, 0.55) + Vector2(0, 12))


func head() -> Vector2:
	return _head


## Which way his nose points: 1 right, 0 at you, -1 left.
func ahead() -> float:
	return sin(clampf(sin(_nose_first * PI / 2.0) * _turned, -1.0, 1.0) * PI / 2.0)


## A place on his head. v is how it looks from the side, front is where it is when he looks at you.
func on_head(v: Vector2, front: Vector2) -> Vector2:
	var s := ahead()
	var side := absf(s)
	var facing := sqrt(maxf(0.0, 1.0 - s * s))
	var p := Vector2(v.x * s + front.x * facing, lerpf(front.y + _look * 5.0, v.y, side))
	return _head + p.rotated(_look * s + _tilt * lerpf(1.0, 0.4, side))


func muzzle() -> Vector2:
	return on_head(Vector2(36, 4), Vector2(0, 8))


func eye() -> Vector2:
	return on_head(Vector2(17.5, -5.5), Vector2(0, -3.5))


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
	return _here().x + x * _fold + _apart(i)


## Seen from the front, his legs stand beside each other.
func _apart(i: int) -> float:
	return (1.0 - absf(_fold)) * (10.0 if i % 2 else -10.0)


func step(dt: float) -> void:
	_time += dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	_tell -= dt
	_blink -= dt
	if _blink < 0.0:
		_blink = randf_range(1.6, 5.0)
	_turning = move_toward(_turning, dir, dt * 9.0)
	_nose_first = move_toward(_nose_first, dir, dt * 13.0)
	_fold = sin(_turning * PI / 2.0)
	var round := 1.0 - absf(_fold)  # 1 when he is half way through turning.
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
	hip_to.y += 3.0 * round
	chest_to.y -= 5.0 * round  # He takes the weight off his front legs.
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
	var reach := lerpf(0.72, 1.0, _turned) if _turned > 0.0 else lerpf(0.72, -0.15, -_turned)  # Back over his shoulder.
	var head_to := chest() + Vector2(g.x * reach * sin(_nose_first * PI / 2.0), g.y - 2.0 * (1.0 - _turned))
	if shaking > 0.0:
		head_to += Vector2(sin(_time * 44.0) * 6.0, cos(_time * 37.0) * 3.0) * shaking
	var tight := 1.0 + 3.0 * round
	_head_vel += ((head_to - _head) * 210.0 * tight * stiff - (_head_vel - Vector2(vx, 0)) * 19.0 * sqrt(tight * stiff) - Vector2(clampf(push, -2500, 2500) * 0.12, 0)) * dt
	_head += _head_vel * dt
	var out := _head - chest()
	var most := lerpf(58.0, 40.0, round)
	if out.length() > most:
		_head = chest() + out.limit_length(most)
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
		if _turning != dir and lift <= 3.0 and not gallop and not (i < 2 and _goal.has("up")):  # Small quick steps, round and under him.
			var k := absf(sin(_turning * PI + (0.0 if i in [0, 3] else PI / 2.0)))
			_feet[i] = _set_down(_feet[i], Vector2(_foot_home(i), floor_y - far_up - k * 6.0), dt)
			_to[i] = Vector2(_feet[i].x, floor_y)
			_foot_t[i] = 1.0
			continue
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
			var up_to := Vector2(_foot_home(i), floor_y - _goal.up - far_up)
			var way := clampf((floor_y - _feet[i].y) / _goal.up, 0.0, 1.0)  # Up past his chest, not through it.
			_feet[i] = _feet[i].lerp(up_to + Vector2(sin(way * PI) * 26.0 * _fold, 0), 1.0 - pow(0.001, dt * 2.6))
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
			_feet[i] = _set_down(_feet[i], Vector2(_to[i].x, floor_y - far_up), dt)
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
			_feet[i].y = lerpf(_from[i].y, floor_y - far_up, f) - sin(f * PI) * (15.0 if hurt else 11.0)
			if f >= 1.0:
				_landed(i, clampf(absf(vx) / 160.0, 0.25, 1.0))


## A foot that has been somewhere else comes down quickly, but it doesn't jump.
static func _set_down(from: Vector2, to: Vector2, dt: float) -> Vector2:
	return to if from.distance_to(to) < 3.0 else from.lerp(to, 1.0 - pow(0.001, dt * 3.0))


## Every foot that comes down sends its weight up through him.
func _landed(i: int, hard: float) -> void:
	if i < 2:
		_chest_vel.y += 46.0 * hard
	else:
		_hip_vel.y += 40.0 * hard
	if i == 1 and limp > 0.0 and not gallop:  # The collar pulls with every step on this side.
		_head_vel.y -= 95.0 * limp
		_chest_vel.y += 38.0 * limp
	if Game.player and absf(global_position.x - Game.player.global_position.x) < 460.0:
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
	var g := {"group": group, "node": node, "t": 0.0, "picture": DogPicture.new()}
	add_child(g.picture)
	node.draw.connect(func(): g.picture.put(node))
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
	_lines()
	g.picture.copy(picture)
	g.picture.take(Vector2.ZERO, Vector2.UP, Vector2.ZERO, true, lift)
	g.group.global_position = _here() - Vector2(0, lift)
	g.group.visible = true


## Shows him as he is now on something else, around (0, 0) between his feet. For his shadow.
func draw_on(on: Node2D) -> void:
	on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # It may be drawn much bigger.
	_take_picture()
	picture.put(on, Vector2(0, -lift))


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
	_take_picture()
	art.queue_redraw()
	over.queue_redraw()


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


## Two bones between a and b, and where the joint between them goes. way is 1 or -1, and 0 is straight.
static func _bend(a: Vector2, b: Vector2, bones: Vector2, way: float) -> Vector2:
	var d := b - a
	var l := clampf(d.length(), absf(bones.x - bones.y) + 1.0, bones.x + bones.y - 0.5)
	var c := clampf((bones.x * bones.x + l * l - bones.y * bones.y) / (2.0 * bones.x * l), -1.0, 1.0)
	var knee := a + d.normalized().rotated(acos(c) * way) * bones.x
	# With b almost on top of a, any direction would do. Then it hangs down, so that it can't flick about.
	return (a + Vector2(0, bones.x * 0.5)).lerp(knee, smoothstep(3.0, 26.0, d.length()))


func _take_picture() -> void:
	_lines()
	var at := _collar_at()
	picture.take(at - _here() + Vector2(0, lift), _neck_way(), tug, stage < 4, lift, _leaning(), smoothstep(0.3, 0.8, 1.0 - absf(_fold)))


func _add(joints: Array[Vector2], radii: Array[float], what: int, blend := 0.0, per := 3) -> void:
	var c := _curve(joints, radii, per)
	var pts: PackedVector2Array = c[0]
	var origin := _here() - Vector2(0, lift)
	for i in pts.size():
		pts[i] -= origin
	picture.add(pts, c[1], what, blend)


## All of him, as lines. His back has to come first and his neck second.
func _lines() -> void:
	picture.clear()
	var up := _chest_up()
	var along := (up - _hip).normalized()
	var mid := _hip.lerp(up, 0.5) + Vector2(-along.y, along.x) * 1.5
	var back: Array[Vector2] = [spot(_hip + _rump * 0.35), hip(), spot(mid) + _lag * 0.4, chest(), spot(up + _brisket * 0.35)]
	if _wave > 0.02:  # The shake runs through him from his head to his tail.
		for i in back.size():
			back[i] += Vector2(cos(_wave_t - i * 2.1) * 1.5, sin(_wave_t - i * 2.1) * 3.4) * _wave
	_add(back, [18.5, 21.5, 21.0, 23.5, 20.0], DogPicture.BACK)
	var neck := _neck_line()
	var pts: PackedVector2Array = neck[0]
	var origin := _here() - Vector2(0, lift)
	for i in pts.size():
		pts[i] -= origin
	picture.add(pts, neck[1], DogPicture.NEAR, 12.0)
	_add_tail()
	for i in 4:
		var leg := _fore(i) if i < 2 else _hind(i)
		_add(leg[0], leg[1], DogPicture.NEAR if i % 2 else DogPicture.FAR, _leg_blend(i))
	_add_head()


func _neck_line() -> Array:
	var up := _chest_up()
	var d := (up - _hip).normalized()
	var a := spot(up + d * 2.0 + Vector2(0, -1))
	var b := _head + Vector2(ahead() * 3.0, 3.0)
	var mid := a.lerp(b, 0.5) + Vector2(_fold * 4.0, 1.0)
	var joints: Array[Vector2] = [a - Vector2(d.x * _fold, d.y) * 10.0, a, mid, b]
	return _curve(joints, [20.0, 18.0, 14.5, 12.0])


func _collar_at() -> Vector2:
	var p: PackedVector2Array = _neck_line()[0]
	return p[7]


## From his chest to his head, where the collar is.
func _neck_way() -> Vector2:
	var p: PackedVector2Array = _neck_line()[0]
	return (p[9] - p[5]).normalized()


## Across his neck, towards the throat. From the front the throat is in the middle.
func _across() -> Vector2:
	var t := _neck_way()
	return Vector2(-t.y, t.x) * _fold - t * 0.5 * (1.0 - absf(_fold))


## A leg is a few joints and how thick it is at each. It ends in a rounder paw, which hangs when it is lifted.
func _with_paw(leg: Array[Vector2], radii: Array[float], foot_at: Vector2) -> Array:
	var up := clampf((_here().y - foot_at.y) * 0.03, 0.0, 0.9) * _fold
	var heel := foot_at + Vector2(0, -5.2)
	leg.append(heel)
	leg.append(heel + Vector2(7.0 * _fold, 0.6).rotated(up))
	radii.append_array([5.6, 5.0])
	return [leg, radii]


## Legs grow out of him softly. In a bow even more, and when he leans on something hardly at all.
func _leg_blend(i: int) -> float:
	return 15.0 if i >= 2 else 15.0 + 6.0 * _crouch() - 10.0 * _leaning()


## Are his front paws up on something?
func _leaning() -> float:
	return clampf((_here().y - lift - _feet[1].y) / 50.0 - 0.6, 0.0, 1.0) if lift < 3.0 else 0.0


## How close his chest is to the ground, from 0 to 1.
func _crouch() -> float:
	return smoothstep(-58.0, -36.0, _chest_up().y) * (1.0 - smoothstep(4.0, 14.0, lift))


func _fore(i: int) -> Array:
	var up := _chest_up()
	var d := (up - _hip).normalized()
	var a := spot(up + d * 1.0 + Vector2(-d.y, d.x) * 10.0 + Vector2(5.0 if i == 0 else -2.0, 0)) + Vector2(_apart(i) * 0.8, 0)
	var wrist := _feet[i] + Vector2(-2.0 * _fold, -10.0)
	var reach := FORE_BONES.x + FORE_BONES.y
	if a.distance_to(wrist) > reach:  # Too far to reach: the whole leg stretches a little and the foot comes along.
		wrist = a + (wrist - a).normalized() * minf(a.distance_to(wrist), reach * 1.12)
	var elbow := _bend(a, wrist, FORE_BONES, _fold)
	# In a bow his elbow lies on the ground, and his belly runs down to it.
	var low := _crouch() * smoothstep(0.4, 0.9, absf(_fold))
	var side := signf(_fold)
	var back := minf(a.x * side, elbow.x * side) * side - 9.0 * side
	elbow = elbow.lerp(Vector2(back, minf(elbow.y, _here().y - lift - 9.5)), low)
	var leg: Array[Vector2] = [a, elbow, wrist]
	return _with_paw(leg, [lerpf(12.0, 15.0, low), lerpf(7.8, 9.5, low), 5.9], wrist + Vector2(2.0 * _fold, 10.0))


func _hind(i: int) -> Array:
	var d := (_chest_up() - _hip).normalized()
	var a := spot(_hip + Vector2(-d.y, d.x) * 4.0 + Vector2(6.0 if i == 2 else -1.0, 0)) + Vector2(_apart(i) * 0.8, 0)
	var hock := _feet[i] + Vector2(_hock.x * _fold, _hock.y)
	var reach := HIND_BONES.x + HIND_BONES.y
	if a.distance_to(hock) > reach:
		hock = a + (hock - a).normalized() * minf(a.distance_to(hock), reach * 1.1)
	var toe := hock - Vector2(_hock.x * _fold, _hock.y)
	var knee := _bend(a, hock, HIND_BONES, -_fold)
	# Folded under him, his knee comes forward along the ground.
	var folded := smoothstep(-13.0, -21.0, _hock.x)
	var low := a + Vector2(20.0 * _fold, clampf(_here().y - lift - 15.0 - a.y, -4.0, 8.0))
	knee = knee.lerp(low, folded)
	var leg: Array[Vector2] = [a, knee, hock]
	return _with_paw(leg, [18.0, lerpf(11.0, 13.0, folded), 6.2], toe)


func _add_tail() -> void:
	var p := root()
	var joints: Array[Vector2] = [p + Vector2(10.0 * _fold, 3)]
	var radii: Array[float] = [8.0]
	for i in _tail.size():
		joints.append(p)
		radii.append([7.0, 6.8, 7.4, 7.6, 7.0, 5.6, 3.0][i])
		var a := _tail[i]
		p += Vector2(-cos(a) * _fold, sin(a)) * 10.0
		p.y = minf(p.y, _here().y - lift - 5.0)  # It lies on the ground when he sits.
	_add(joints, radii, DogPicture.CURL if _goal.has("curl") else DogPicture.NEAR, 20.0, 2)


# --------------------------------------------------------------------------- his face

## A round head with a snout, a jaw and two ears. It turns like a ball, so there is no moment when the
## side of his face becomes the front of it.
func _add_head() -> void:
	var s := ahead()
	var side := absf(s)
	var facing := sqrt(maxf(0.0, 1.0 - s * s))
	if _jaw > 0.08:
		var turn := _look * s
		var open := _jaw * 0.75
		var hinge := on_head(Vector2(13, 5), Vector2(0, 6))
		var drop := func(long: float, y: float) -> Vector2:
			var v := Vector2(long, y).rotated(open)
			return hinge + Vector2(v.x * s, v.y).rotated(turn)
		var jawline: Array[Vector2] = [hinge, drop.call(16.0, 2.0)]
		_add(jawline, [6.0, 4.2], DogPicture.JAW)
		if _jaw > 0.25 and (smiles() or side > 0.6):
			var tongue: Array[Vector2] = [drop.call(4.0, -2.0), drop.call(17.0, -1.0) + Vector2(0, 5.0 * facing)]
			_add(tongue, [2.6, lerpf(4.0, 2.6, side)], DogPicture.TONGUE)
	var skull: Array[Vector2] = [on_head(Vector2(3, -4), Vector2(0, -7)), on_head(Vector2(9, -5), Vector2(0, 3))]
	_add(skull, [lerpf(17.0, 14.0, side), lerpf(15.0, 13.0, side)], DogPicture.HEAD)
	var snout: Array[Vector2] = [on_head(Vector2(11, -2.5), Vector2(0, 3)), on_head(Vector2(30, -0.5), Vector2(0, 5))]
	_add(snout, [10.0, lerpf(9.0, 7.2, side)], DogPicture.HEAD, 9.0)
	for l: float in [-1.0, 1.0]:  # His two sides. The one with the bigger near is closer to you.
		var near := -l * s
		var p := on_head(Vector2(1, -10), Vector2(l * 17.0, -11))
		var out := 0.2 * l * facing
		var way := l * facing + s
		var a := PI / 2.0 - way * _ear * 0.5 - out
		var tip := a - way * clampf(_ear_vel * 0.05, -0.7, 0.7) + out * 0.8
		var mid := p + Vector2.from_angle(a) * 10.0
		var flap: Array[Vector2] = [p + Vector2(0, -1.0 - 2.0 * clampf(_ear, 0.0, 1.0)), mid, mid + Vector2.from_angle(tip) * 9.0]
		_add(flap, [4.6, 7.0, 5.4], DogPicture.EAR if near > -0.35 else DogPicture.BACK_EAR)


## His nose, his eyes and what is left of the buckle. Around (0, 0) between his feet.
func _draw_marks() -> void:
	var on := picture.marks
	var origin := _here() - Vector2(0, lift)
	on.draw_set_transform(Vector2.ZERO)
	_draw_buckle(on, origin)
	var s := ahead()
	var facing := sqrt(maxf(0.0, 1.0 - s * s))
	var nose := (on_head(Vector2(36, -6.5), Vector2(0, 4)) - origin).round()
	for k: float in [-2.0, 0.0, 2.0]:
		on.draw_circle(nose + Vector2(k * facing, 0), 3.5, DARK)
	for l: float in [-1.0, 1.0]:
		if 18.0 * facing - 7.0 * l * s > 2.0:  # Only what isn't on the far side of his head.
			_draw_eye(on, on_head(Vector2(18, -9), Vector2(l * 7.0, -5)) - origin, s - l * facing)


## The buckle that holds it shut. It breaks a little more in each stage, and it swings as he moves.
func _draw_buckle(on: Node2D, origin: Vector2) -> void:
	if stage >= 4:
		return
	var down := _across()
	var at := _collar_at() - origin + tug
	for i in mini(stage, 3):  # Cracks.
		on.draw_circle(at + down * [2.0, -5.0, 7.0][i], [1.2, 1.2, 1.8][i], SHADE)
	var b := at + down * (13.0 + (4.0 if stage >= 3 else 0.0))
	on.draw_circle(b, 6.6, DARK)
	on.draw_circle(b, 5.4, BRASS)
	on.draw_circle(b, 3.4, LEATHER)
	var pin := down.rotated([0.0, 0.0, 0.5, 1.1][mini(stage, 3)]).normalized() * 3.6
	for k in 7:
		on.draw_circle(b + pin * (k / 3.0 - 1.0), 1.0, BRASS)
	if stage >= 2:  # It has begun to open.
		for k in 4:
			on.draw_circle(b + down.normalized().rotated(-0.9) * (3.4 + k), 1.5, DARK)


## The corners of his mouth only go up when he isn't sad. In pain he pants, but he never smiles.
func smiles() -> bool:
	return _jaw > 0.25 and sad < 0.35


## One dot, like the duck's. in_way is where his nose is, seen from this eye. When he is sad the dot
## slopes down to the outside. Tired it is half as tall, glad it is a little arch, and shut it is a line.
func _draw_eye(on: Node2D, at: Vector2, in_way: float) -> void:
	var p := at.round()
	if shut > 0.6 or (_blink < 0.12 and shut < 0.6):
		on.draw_rect(Rect2(p + Vector2(-3, 1), Vector2(6, 1)), DARK)
	elif shut > 0.25 and sad < 0.2:
		on.draw_rect(Rect2(p + Vector2(-2, -1), Vector2(4, 1)), DARK)
		on.draw_rect(Rect2(p + Vector2(-3, 0), Vector2(1, 2)), DARK)
		on.draw_rect(Rect2(p + Vector2(2, 0), Vector2(1, 2)), DARK)
	else:
		var top := -3.0 if shut < 0.25 else 0.0
		on.draw_rect(Rect2(p + Vector2(-1, top), Vector2(2, 3.0 - top)), DARK)
		on.draw_rect(Rect2(p + Vector2(-2, top + 1.0), Vector2(4, 1.0 - top)), DARK)
		if sad > 0.35 and shut < 0.25:
			on.draw_rect(Rect2(p + Vector2(0.0 if in_way > 0.0 else -2.0, top), Vector2(2, 1)), DARK)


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
