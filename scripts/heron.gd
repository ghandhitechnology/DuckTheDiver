class_name Heron
extends Node2D
## The first real opponent. Patient, tall and very fast with its beak.
##
## The body is posed by physics: feet step when they fall behind, the head is on a spring, and
## every attack simply tells the head where to go. A yellow glint always comes before a strike.
## The neck is a chain of bones that finds its own way from the breast to the head (heron_neck.gd).
##
## One thing wrong with it: a second pair of legs, thin and withered. They hang from its belly, never touch
## the ground, and twitch when it is hurt. They are only there to be seen. Nothing hits them.

signal beaten
signal woke

enum S { SLEEP, WALK, PECK, TRIPLE, SWEEP, GUST, LEAP, HOP, REEL, STAGGER, CAUGHT, LEAVE, GONE, RAGE, RISE }

const MAX_HP := 700.0
const MAX_POISE := 130.0
const HIP := 47.0
const BONE := 27.0
const NECK := 58.0
const BEAK := 21.0
const WALK_SPEED := 74.0
const GHOSTS := 5
const GHOST_LIFE := 0.2
## Everything that makes up a pose, so that afterimages can draw an older one.
const POSE := ["dir", "lift", "_hip_h", "_lean", "_jolt", "_head", "_head_vel", "_beak_a", "_beak_gap", "_spread", "_flap",
	"_beat", "_sag", "_turn", "_face", "_feet", "_tell", "_limp", "_bend"]
const CALM := Color("#bfe9ff")
const FURY := Color("#ff5c38")
const GOLD := Color("#ffdf8a")
## What its strikes leave in the air. Never a true red: that belongs to the umbrella.
const AIR := Color("#cfe9f2")
const AIR_FURY := Color("#ffa764")
const LINKS := {S.PECK: S.SWEEP, S.TRIPLE: S.LEAP, S.SWEEP: S.PECK, S.GUST: S.LEAP, S.LEAP: S.SWEEP}

const id := "heron"
const title := "THE HERON"
const marks := [0.5]
## The windows of the plant, and the chimney the lightning will find.
const LAMPS := preload("res://art/bg_lamps.png")
const CHIMNEY := Vector2(891, 73)

@export var arena_left := 970.0
@export var arena_right := 1530.0
@export var asleep := true

var state := S.WALK
var phase := 0
var t := 0.0
var max_hp := MAX_HP
var max_poise := MAX_POISE
var hp := MAX_HP
var poise := MAX_POISE
var dir := -1
var vx := 0.0
var lift := 0.0  ## Height off the ground.
var lift_vel := 0.0

var _poise_wait := 0.0
var _rest := 1.0
var _last: Array[int] = []
var _strike_to := Vector2.ZERO
var _strike_from := Vector2.ZERO
var _peck_no := 0
var _close_for := 0.0
var _done_hit := false
var _gust := 0.0
var _finish_used := false
var _tell := 0.0
var _flash := 0.0
var _under := 0.0
var _angry := false
var _cornered := 0.0  ## Seconds spent pinned against the edge.
var _links := 0  ## Attacks run together since it last stood still.

# Pose
var _hip_h := HIP
var _hip_vel := 0.0
var _hip_goal := HIP
var _lean := 0.0
var _lean_goal := 0.0
var _jolt := Vector2.ZERO
var _head := Vector2.ZERO
var _head_vel := Vector2.ZERO
var _head_goal := Vector2.ZERO
var _head_locked := false
var _beak_a := 0.0
var _beak_goal := 0.0
var _beak_gap := 0.0
var _spread := 0.0
var _spread_goal := 0.0
var _flap := 0.0
var _flap_speed := 0.0
var _beat := 0.0  ## How wide the wings swing, from 0 to 1.
var _sag := 0.0  ## Off balance, its wings hang down into the mud.
var _bend := PackedFloat32Array()  ## The shape of the neck. See HeronNeck.
var _face := -1.0  ## Which side of its head you see.
var _perch := INF  ## Walking, the head waits here until the body has caught up.
var _feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _foot_from: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _foot_to: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _foot_t: Array[float] = [1.0, 1.0]
var _turn := -1.0
## The withered legs: hip, knee, heel and toes of one, then of the other. And where they were a moment ago.
var _limp: Array[Vector2] = []
var _limp_was: Array[Vector2] = []
var _twitch := 0.0
var _time := 0.0
var _prev_tip := Vector2.ZERO

# Effects
var _pose_at := Vector2.INF  ## Set while drawing an afterimage.
var _ghosts: Array[Dictionary] = []
var _ghost_wait := 0.0
var _plume_wait := 0.0
var _eye := Streamer.new()
var _tips: Array[Streamer] = [Streamer.new(), Streamer.new()]
var _wing_tips: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var stage: BossStage  ## The room fills this in.
var _trail: Fx.Swoosh  ## Behind the beak while it strikes.
var _short := false  ## You have seen it wake before.
var _breath := 1.0
var _over := Node2D.new()  ## Light drawn on top of the body.
var _glow: Texture2D = preload("res://art/glow.png")

@onready var rig: CanvasGroup = $Rig
@onready var art: Node2D = $Rig/Art

var _body: Texture2D = preload("res://art/heron_body.png")
var _wing: Texture2D = preload("res://art/heron_wing.png")
var _face_art: Texture2D = preload("res://art/heron_head.png")


func _ready() -> void:
	add_to_group("boss")
	add_to_group("hittable")
	add_to_group("wind")
	add_to_group("touchy")
	art.draw.connect(_draw_heron)
	add_child(_over)
	_over.draw.connect(_draw_light)
	for i in GHOSTS:
		_add_ghost()
	if asleep:
		state = S.SLEEP
	for i in 2:
		_feet[i] = global_position + Vector2(-5 + i * 10, 0)
		_foot_to[i] = _feet[i]
	_head = neck_base() + Vector2(dir * 8, -36)
	_prev_tip = beak_tip()
	_turn = dir
	_face = dir
	_hang_limp()
	_bend = HeronNeck.settle(_neck_from(), _skull(), dir, _lean, _beak_a)


# --------------------------------------------------------------------------- geometry

func _here() -> Vector2:
	return global_position if _pose_at == Vector2.INF else _pose_at


func hip() -> Vector2:
	return _here() + Vector2(0, -_hip_h - lift) + _jolt


func neck_base() -> Vector2:
	return hip() + Vector2(dir * 19, -11).rotated(_lean * dir)


func chest() -> Vector2:
	return hip() + Vector2(dir * 9, -3)


func beak_tip() -> Vector2:
	return _head + Vector2.from_angle(_beak_a) * BEAK


func weak_point() -> Vector2:
	return chest()


func phase_two() -> bool:
	return hp < MAX_HP * 0.5


func active() -> bool:
	return not state in [S.LEAVE, S.GONE]


func awake() -> bool:
	return not state in [S.SLEEP, S.RISE]


# What BossStage asks for.

func stage_look() -> Dictionary:
	return {"lamps": LAMPS, "tower": CHIMNEY}


func rain_top(x: float) -> float:
	if state == S.GONE:
		return INF
	var h := hip()
	if absf(x - _head.x) < 7.0:
		return _head.y - 6.0
	return h.y - 15.0 + pow((x - h.x) / 8.0, 2.0) if absf(x - h.x) < 27.0 else INF


func draw_shadow(on: Node2D) -> void:
	var was := art
	art = on
	_pose_at = global_position
	_draw_heron()
	on.draw_rect(Rect2((_eye_at() - global_position).round() - Vector2(1, 0), Vector2(2, 1)), Color(1, 0, 0))
	_pose_at = Vector2.INF
	art = was


func reward(duck: Duckling) -> void:
	duck.learn_long_thrust()


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if not active() or state == S.RISE:
		return Vector2.INF
	for c in [[_head, 9.0], [hip() + Vector2(dir * 10, -3), 14.0], [hip() + Vector2(-dir * 9, 0), 11.0],
			[_neck_mid(), 6.0], [_head.lerp(beak_tip(), 0.5), 5.0]]:
		if Game.seg_dist(c[0], a, b) < r + c[1]:
			return Geometry2D.get_closest_point_to_segment(c[0], a, b).lerp(c[0], 0.4)
	# Legs count too, or the duck could never fight from the ground.
	for f in _feet:
		if Geometry2D.segment_intersects_segment(a, b, f, hip()) != null or Game.seg_dist(f.lerp(hip(), 0.35), a, b) < r + 2.0:
			return Geometry2D.get_closest_point_to_segment(f.lerp(hip(), 0.35), a, b)
	return Vector2.INF


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(from: Vector2) -> Vector2:
	if not active():
		return Vector2.INF
	var best := _head
	for p in [chest(), _neck_mid()]:
		if p.distance_to(from) < best.distance_to(from):
			best = p
	return best


## Where it touches a circle. Its body and legs hurt. Its head and neck never do: those are there
## to be hit. The shapes are a little smaller than they look. Off balance, stuck in the mud or
## just taking off, it can't hurt anyone.
func touch_at(at: Vector2, r: float) -> Vector2:
	if state in [S.SLEEP, S.RISE, S.REEL, S.STAGGER, S.CAUGHT, S.LEAVE, S.GONE] or (state == S.LEAP and phase in [1, 2, 4]) \
			or (state == S.HOP and lift_vel > -90.0):
		return Vector2.INF
	for s in [[hip() + Vector2(dir * 10, -3), 9.0], [hip() + Vector2(-dir * 9, 0), 7.0]]:
		if at.distance_to(s[0]) < r + s[1]:
			return at.lerp(s[0], 0.5)
	for f in _feet:
		var p := Geometry2D.get_closest_point_to_segment(at, f, hip())
		if at.distance_to(p) < r + 1.0:
			return p
	return Vector2.INF


func touch_hit() -> Dictionary:
	return {"damage": 1, "force": 1.0, "strain": 0.0, "strike": false}


func touched(_answer: String) -> void:
	pass


func _neck_mid() -> Vector2:
	return neck_base().lerp(_head, 0.5)


func can_finish(from: Vector2) -> bool:
	return state == S.STAGGER and not _finish_used and t > 0.12 and \
			minf(from.distance_to(chest()), from.distance_to(_head)) < 62.0


# --------------------------------------------------------------------------- being hit

func take_hit(hit: Dictionary) -> void:
	if state == S.SLEEP:
		wake()
	var damage: float = hit.damage
	if state in [S.STAGGER, S.CAUGHT]:
		damage *= 1.35
	hp -= damage
	_flash = 0.62 if damage > 9.0 else 0.4
	_jolt += hit.dir * 3.5 * hit.power
	_twitch = minf(1.0, _twitch + 0.35 + damage * 0.03)
	_head_vel += hit.dir * 70.0 * hit.power
	if hit.kind != "finish":
		vx += hit.dir.x * 26.0 * hit.power
	Game.sfx("hit_big" if damage > 9.0 else "hit", -2.0 if damage > 9.0 else -4.0, 0.05, 1.0 + 0.25 * Game.player.flow)
	Game.fx.feathers(hit.at, hit.dir * 40.0, int(1 + minf(damage, 30.0) * 0.35))
	if hit.kind != "finish":
		Game.fx.blow(hit.at, hit.dir, damage / 13.0)
	elif damage < 25.0:
		Game.fx.finish_stab(hit.at, hit.dir)
	else:
		Game.fx.finish_burst(hit.at, hit.dir)
	if hp <= 0.0 and state != S.CAUGHT:
		_give_up()
		return
	if hit.kind == "ender" and state == S.WALK:  # The end of a chain rocks its head back.
		_head_vel += Vector2(-dir * 160.0, -130.0)
	_rest -= damage * 0.014  # The harder you press it, the sooner it answers.
	if state in [S.STAGGER, S.CAUGHT]:
		return
	_lose_balance(hit.poise)


func _lose_balance(amount: float) -> void:
	poise -= amount
	_poise_wait = 2.2
	if poise <= 0.0 and lift < 20.0:
		_go(S.STAGGER)
		_finish_used = false
		_beak_gap = 0.5
		Game.sfx("screech", 0.0)
		Game.slow(0.3, 0.45)
		Game.shake(0.35)
		Game.fx.ring(_head, 52.0)
		Game.fx.shock(_head, 170.0, 5.0)
		Game.fx.rays(_head, 11, 78.0, GOLD, 0.35)
		Game.fx.glow(_head, 90.0, GOLD, 0.4)
		Game.fx.feathers(chest(), Vector2(0, -40), 12)
		if stage:
			stage.hold(4.0)  # Nothing else may flash while the finishing move is open.


func begin_finish() -> void:
	_finish_used = true
	_go(S.CAUGHT)


func end_finish() -> void:
	vx = dir * -190.0
	poise = MAX_POISE
	_beak_gap = 0.6
	Game.sfx("screech", 2.0)
	if hp <= 0.0:
		_give_up()
	else:
		_go(S.HOP)
		lift_vel = 190.0


## Wakes at once, without the entrance.
func wake() -> void:
	if state != S.SLEEP:
		return
	_go(S.WALK)
	_rest = 1.1
	if stage:
		stage.darken()
	_scream()
	woke.emit()


## Wings up, and everything loose is blown away from it.
func _scream() -> void:
	_beak_gap = 0.9
	_spread_goal = 1.0
	_spread = maxf(_spread, 0.4)
	Game.sfx("screech", 1.0)
	Game.sfx("boom", -5.0)
	Game.shake(0.5)
	Game.slow(0.5, 0.45)
	Game.fx.shock(_head, 340.0, 8.0, 0.7)
	Game.fx.ring(_head, 80.0)
	Game.fx.ring(chest(), 150.0)
	Game.fx.rays(_head, 12, 130.0, Color("#ffd9a0"), 0.45)
	Game.fx.feathers(chest(), Vector2(0, -40), 24)
	Game.fx.plumes(global_position, 6, 24.0, 58.0)
	Game.fx.foam(global_position, 130.0, 1.0)
	for side: float in [-1.0, 1.0]:
		Game.fx.blade(chest(), Vector2(side, -0.1), 58.0, Color("#e8dcc0"), 330.0, 0.6)
		Game.fx.leaves(global_position + Vector2(side * 40.0, -8), Vector2(side * 170.0, -110.0), 9)
		Game.fx.spray(global_position + Vector2(side * 20.0, -4), Vector2(side * 210.0, -130.0), 14)
	Game.burst(chest(), 200.0, 1.6)
	get_tree().call_group("hud", "title_card", "THE HERON", "IT ONLY HUNTS WHAT IS LEFT BEHIND")


## The entrance. The light goes, the lamps of the plant go out, and its shadow stands up on the mist
## before the heron does. The second time it is over in a moment, and any button ends it.
func _begin_rise() -> void:
	if stage == null:
		wake()
		return
	_short = not stage.first_time()
	_go(S.RISE)
	_face_player()
	stage.prepare(1.1 if _short else 3.4)
	Game.sfx("stage_dark", -3.0, 0.0, 1.5 if _short else 1.0)
	woke.emit()


func _rise(dt: float) -> void:
	_slow_down(dt)
	var gap := _player_at().x - global_position.x
	if phase < 3 and absf(gap) < 105.0 and Game.player.velocity.x * gap < 0.0:
		Game.player.velocity.x = 0.0  # Nobody dares to go any closer.
	if _short and phase < 3 and t > 0.05 and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")
			or Input.is_action_just_pressed("umbrella") or Input.is_action_just_pressed("dash")):
		phase = 2
		t = 9.0
	match phase:
		0:  # Only an eye.
			_tucked()
			_ring_in(0.7)
			if t > 0.75 and t - dt <= 0.75 and not _short:
				_tell = 0.4
				Game.sfx("tell", -9.0, 0.0, 0.6)
			if t > (0.1 if _short else 1.4):
				stage.shadow(1.0, 0.7 if _short else 2.3)
				stage.look_at_point(global_position + Vector2(-30, -142.0 if not _short else -128.0))
				_next()
		1:  # It unfolds, and keeps unfolding.
			_hip_goal = HIP + 2.0
			_head_goal = neck_base() + Vector2(dir * 3.0, -44.0)
			_beak_goal = 0.1 if dir > 0 else PI - 0.1
			_ring_in(0.5)
			if t > (0.25 if _short else 1.7):
				Game.sfx("stage_wings", -4.0)
				_next()
		2:  # The wings close over the sun. Not a sound.
			_hip_goal = HIP + 3.0
			_spread_goal = 1.0
			_lean_goal = -0.42
			_head_goal = neck_base() + Vector2(-dir * 7.0, -46.0)
			_beak_goal = -0.5 if dir > 0 else PI + 0.5
			if t > (0.45 if _short else 1.35):
				stage.reveal(chest())
				stage.look_at_point(Vector2.INF)
				_scream()
				if _player_at().distance_to(chest()) < 150.0:
					Game.player.velocity += Vector2(signf(_player_at().x - global_position.x) * 190.0, -70.0)
				_next()
		3:
			_spread_goal = 1.0
			_flap_speed = 20.0
			_lean_goal = -0.3
			_head_goal = neck_base() + Vector2(dir * 6.0, -40.0 + sin(t * 60.0) * 1.5)
			_beak_goal = -0.25 if dir > 0 else PI + 0.25
			if t > (0.5 if _short else 0.95):
				_go(S.WALK)
				_rest = 0.45


## A slow ring runs out over the still water, every so many seconds.
func _ring_in(every: float) -> void:
	if fmod(t, every) < get_physics_process_delta_time():
		Game.fx.foam(global_position, 70.0, 1.5, Color("#8fb0b4"))
		get_tree().call_group("water", "poke", global_position.x, 16.0)


func _give_up() -> void:
	if state in [S.LEAVE, S.GONE]:
		return
	hp = 0.0
	_go(S.LEAVE)
	Game.slow(1.1, 0.22)
	Game.fx.silhouettes(0.16)
	Game.shake(0.7)
	Game.sfx("boom", 1.0)
	Game.fx.shock(chest(), 420.0, 10.0, 0.8)
	Game.fx.rays(chest(), 20, 230.0, GOLD, 0.7)
	Game.fx.glow(chest(), 210.0, GOLD, 0.9)
	Game.fx.ring(chest(), 90.0)
	Game.fx.ring(chest(), 210.0)
	Game.fx.plumes(global_position, 7, 26.0, 60.0)
	Game.fx.foam(global_position, 170.0, 1.4, GOLD)
	Game.fx.feathers(chest(), Vector2(0, -60), 30)
	Game.fx.feathers(chest(), Vector2(0, -110), 24, GOLD)
	beaten.emit()


# --------------------------------------------------------------------------- brain

func _go(s: S) -> void:
	state = s
	phase = 0
	t = 0.0
	_done_hit = false
	_head_locked = false
	_gust = 0.0


func _next() -> void:
	phase += 1
	t = 0.0


func _physics_process(dt: float) -> void:
	if state == S.GONE:
		return
	t += dt
	_time += dt
	_prev_tip = beak_tip()
	_poise_wait -= dt
	if _poise_wait < 0.0 and state != S.STAGGER:
		poise = minf(MAX_POISE, poise + dt * 11.0)
	_hip_goal = HIP
	_lean_goal = 0.0
	_spread_goal = 0.0
	_flap_speed = 0.0
	if state != S.STAGGER and state != S.CAUGHT:
		_beak_goal = _beak_aim(_player_at())

	var edge := minf(global_position.x - arena_left, arena_right - global_position.x)
	_cornered = _cornered + dt if edge < 75.0 and lift <= 0.0 else 0.0

	match state:
		S.SLEEP: _sleep()
		S.WALK: _walk(dt)
		S.PECK: _peck(dt)
		S.TRIPLE: _triple(dt)
		S.SWEEP: _sweep(dt)
		S.GUST: _gust_attack(dt)
		S.LEAP: _leap(dt)
		S.HOP: _hop(dt)
		S.REEL: _reel(dt)
		S.STAGGER: _stagger(dt)
		S.CAUGHT: _caught(dt)
		S.LEAVE: _leave(dt)
		S.RAGE: _rage(dt)
		S.RISE: _rise(dt)
	if _trail and not (state in [S.PECK, S.TRIPLE, S.SWEEP] and phase == 1) and not (state == S.LEAP and phase == 3):
		_trail.stop()
		_trail = null

	global_position.x += vx * dt
	if state != S.LEAVE:
		global_position.x = clampf(global_position.x, arena_left, arena_right)
	_pose(dt)


func _player_at() -> Vector2:
	return Game.player.center() if Game.player else global_position + Vector2(-100, 0)


func _beak_aim(at: Vector2) -> float:
	var a := (at - _head).angle()
	# Never bend the beak backwards into its own neck.
	var ahead := 0.0 if dir > 0 else PI
	return ahead + clampf(wrapf(a - ahead, -PI, PI), -0.9, 1.15) if dir > 0 else ahead + clampf(wrapf(a - ahead, -PI, PI), -1.15, 0.9)


func _face_player() -> void:
	var d := signf(_player_at().x - global_position.x)
	if d != 0.0 and int(d) != dir and absf(_player_at().x - global_position.x) > 8.0:
		dir = int(d)


func _slow_down(dt: float, amount := 420.0) -> void:
	vx = move_toward(vx, 0.0, amount * dt)


func _idle_head() -> void:
	_head_goal = neck_base() + Vector2(dir * (9.0 + sin(_time * 1.6) * 2.0), -37.0 + sin(_time * 2.3) * 1.5)


## Its head keeps level whatever the body does. Walking, it stays where it is until the body has
## passed underneath, and then goes ahead to the next place in one quick push.
func _bob() -> void:
	var level := global_position.y - HIP - 48.0 + sin(_time * 1.9) * 1.2
	_head_goal.y = lerpf(_head_goal.y, level, 0.8)
	var pace := smoothstep(25.0, 60.0, absf(vx))
	if pace <= 0.0:
		_perch = INF
		return
	var middle := global_position.x + dir * 27.0
	var way := signf(vx)
	if _perch == INF or absf(_perch - middle) > 17.0 or (_perch - middle) * way < -9.0:
		_perch = middle + way * 11.0
	# Quicker than its spring: there at once, and then really still.
	_head_goal.x = lerpf(_head_goal.x, _head.x + (_perch - _head.x) * 4.7 - _head_vel.x * 0.19, pace)


## Head on its back, asleep on its feet.
func _tucked() -> void:
	_hip_goal = HIP - 5.0
	_head_goal = neck_base() + Vector2(-dir * 8.0, -9.0 + sin(_time * 1.5) * 1.2)
	_beak_goal = 0.35 if dir > 0 else PI - 0.35


func _sleep() -> void:
	_tucked()
	if Game.player and absf(_player_at().x - global_position.x) < 150.0 and Game.player.hp > 0:
		_begin_rise()


func _walk(dt: float) -> void:
	_idle_head()
	if _cornered > 0.55 and state == S.WALK and Game.player.hp > 0:
		_leap_out()
		return
	if phase_two() and not _angry:
		_angry = true
		_go(S.RAGE)
		return
	_face_player()
	var d := absf(_player_at().x - global_position.x)
	var want := 0.0
	if d > 98.0:
		want = dir * WALK_SPEED
	elif d < 72.0:
		want = -dir * WALK_SPEED
	if phase_two():
		want *= 1.35
	vx = move_toward(vx, want, 340.0 * dt)
	_bob()
	_rest -= dt
	if _spread > 0.3 and t < 0.6:
		_spread_goal = 1.0
	# It hates having something under its belly.
	_under = _under + dt if d < 26.0 else maxf(0.0, _under - dt)
	if _under > 0.55:
		_under = 0.0
		_start_hop()
		return
	if Game.player.hp <= 0:
		return
	if _rest <= 0.0:
		_choose(d)


func _choose(d: float) -> void:
	var up := _player_at().y < global_position.y - 74.0
	var w := {S.PECK: 0.0, S.TRIPLE: 0.0, S.SWEEP: 0.0, S.GUST: 0.0, S.LEAP: 0.0}
	if d < 135.0:
		w[S.PECK] = 4.0
		w[S.TRIPLE] = 3.0 if phase_two() else 1.0
		w[S.SWEEP] = 0.0 if up else 2.2
		w[S.GUST] = 1.6 if up else 0.7
		w[S.LEAP] = 1.3 if phase_two() else 0.6
	else:
		w[S.GUST] = 1.6
		w[S.LEAP] = 2.2
	for s in w:
		if _last.count(s) >= 2:
			w[s] = 0.0
		elif s in _last:
			w[s] *= 0.55
	var total := 0.0
	for s in w:
		total += w[s]
	if total <= 0.0:
		_last.clear()
		return
	var roll := randf() * total
	for s in w:
		roll -= w[s]
		if roll <= 0.0:
			attack(s)
			return


func attack(s: int) -> void:
	_last.append(s)
	if _last.size() > 3:
		_last.pop_front()
	_peck_no = 0
	_face_player()
	_go(s as S)


func _finish_attack(rest := 0.45) -> void:
	var ended := state
	_go(S.WALK)
	# Hurt, it runs one attack straight into the next.
	if _angry and _links < 2 and LINKS.has(ended) and Game.player.hp > 0 and randf() < 0.6:
		var far := absf(_player_at().x - global_position.x) > 150.0
		_links += 1
		attack(S.LEAP if far and ended != S.LEAP else LINKS[ended])
		return
	_links = 0
	_rest = rest * (0.5 if phase_two() else 0.8) * randf_range(0.8, 1.25)


## Half beaten: it throws its wings up and screams, and the air shoves everything away.
func _rage(dt: float) -> void:
	_slow_down(dt)
	_spread_goal = 1.0
	_lean_goal = -0.4
	_head_goal = neck_base() + Vector2(-dir * 4.0, -46.0 + sin(t * 60.0) * 1.5)
	_beak_goal = -0.7 if dir > 0 else PI + 0.7
	if phase == 0 and t > 0.3:
		_next()
		_beak_gap = 0.9
		Game.sfx("screech", 2.0, 0.02, 0.9)
		Game.sfx("boom", 2.0)
		Game.shake(0.7)
		Game.slow(0.7, 0.45)
		if stage:  # It calls the storm, and the storm answers.
			stage.strike(_head - stage.corner + Vector2(-dir * 46.0, 60.0), 0.7)
			stage.hold(4.5)
			stage.gust(global_position.x, 1.0, 1.4)
			stage.gust(global_position.x, -1.0, 1.4)
			stage.air.blow_out(chest(), 380.0)
		else:
			Game.impact(0.08)
		Game.burst(chest(), 220.0, 2.4)
		Game.fx.ring(_head, 90.0)
		Game.fx.ring(_head, 190.0)
		Game.fx.rays(_head, 22, 260.0, FURY, 0.55)
		Game.fx.glow(_head, 150.0, FURY, 0.5)
		Game.fx.shock(_head, 380.0, 9.0, 0.7)
		Game.fx.plumes(global_position, 8, 26.0, 86.0)
		Game.fx.foam(global_position, 150.0, 1.0)
		Game.fx.feathers(chest(), Vector2(0, -50), 26)
		for side: float in [-1.0, 1.0]:
			Game.fx.blade(chest(), Vector2(side, -0.15), 62.0, Color("#d9e2e0"), 340.0, 0.6)
			Game.fx.spray(global_position + Vector2(side * 20.0, -4), Vector2(side * 230.0, -150.0), 14)
		if _player_at().distance_to(chest()) < 130.0:
			Game.player.velocity += Vector2(signf(_player_at().x - global_position.x) * 210.0, -90.0)
	elif phase == 1:
		_flap_speed = 20.0
		if fmod(t, 0.22) < dt:  # The scream comes in waves.
			Game.fx.shock(_head, 260.0, 5.0, 0.5)
			Game.fx.ring(_head, 84.0)
			Game.shake(0.12)
		if t > 0.8:
			attack(S.GUST)


## The warning before every strike.
func _glint() -> void:
	_tell = 0.22
	Game.sfx("tell", -5.0, 0.02)
	if state == S.LEAP:
		Game.fx.warn(global_position + Vector2(0, -8), Color("#ffd34d"), 0.26)
	else:
		Game.fx.warn(_eye_at())


## Attacks with the beak as it moved this step. Returns the player's answer.
func _beak_hits(force: float, strain: float, hit_dir := Vector2.ZERO, damage := 1) -> String:
	if _done_hit or Game.player == null:
		return ""
	var b := beak_tip()
	var a := _prev_tip if t > 0.012 else b  # Turning to strike is not yet a strike.
	if Game.player.touched_by(a, b, 3.0) == "" and Game.player.touched_by(_head, b, 3.0) == "":
		return ""
	var d := hit_dir if hit_dir != Vector2.ZERO else (b - neck_base()).normalized()
	var answer := Game.player.receive({"dir": d, "damage": damage, "force": force, "strain": strain, "at": b})
	if answer in ["none", "dodge"]:
		return ""
	_done_hit = true
	return answer


func _thrown_back() -> void:
	_go(S.REEL)
	_head_vel = Vector2(-dir * 420.0, -380.0)
	vx = -dir * 70.0
	_beak_gap = 0.5
	Game.fx.rays(beak_tip(), 8, 58.0, GOLD, 0.25)
	Game.fx.feathers(_head, Vector2(-dir * 90.0, -60.0), 5)
	_lose_balance(36.0)


# --------------------------------------------------------------------------- attacks

## Steps back while it winds up, so that something at its feet is in reach of the beak.
func _make_room(dt: float) -> void:
	var d := (_player_at().x - global_position.x) * dir
	var back := arena_left + 12.0 if dir > 0 else arena_right - 12.0
	if d < 58.0 and absf(global_position.x - back) > 14.0:
		vx = move_toward(vx, -dir * 150.0, 900.0 * dt)
	else:
		_slow_down(dt)


## One stab. Returns true when it is over.
func _stab_step(windup: float, dt: float) -> bool:
	match phase:
		0:
			_make_room(dt)
			_hip_goal = HIP - 4.0
			_lean_goal = -0.16
			var pull := clampf(t / windup, 0.0, 1.0)
			_head_goal = neck_base() + Vector2(-dir * 5.0 * pull, -30.0 - 7.0 * pull)
			if t > windup - 0.24 and _tell <= 0.0 and not _head_locked:
				_head_locked = true
				_glint()
			if t < windup - 0.03:
				_strike_to = _player_at() + Game.player.velocity * 0.075
			if t >= windup:
				var base := neck_base()
				_strike_to.y = minf(_strike_to.y, global_position.y - 2.0)
				var to := _strike_to - base
				if to.x * dir < 5.0:  # It can stab straight down, but not behind itself.
					to.x = 5.0 * dir
				to = to.limit_length(NECK + BEAK + 34.0)
				_strike_to = base + to
				_strike_from = _head
				_head_locked = false
				_done_hit = false
				vx = dir * maxf(0.0, to.length() - NECK - BEAK + 12.0) * 9.0
				Game.sfx("peck", -1.0)
				_trail = Game.fx.swoosh(9.0, air(), 0.2)
				_trail.add(_strike_from + Vector2.from_angle(_beak_a) * BEAK)
				_next()
		1:
			var f := clampf(t / 0.065, 0.0, 1.0)
			var aim := (_strike_to - neck_base()).normalized()
			_beak_a = aim.angle()
			_beak_goal = _beak_a
			_head = _strike_from.lerp(_strike_to - aim * BEAK, f)
			_head_goal = _head
			_head_vel = Vector2.ZERO
			_head_locked = true
			_lean_goal = 0.3
			_hip_goal = HIP - 11.0
			_leave_ghost(dt, 0.025)
			if _trail:
				_trail.add(beak_tip())
			var answer := _beak_hits(1.0, 0.36)
			if answer == "parry":
				_thrown_back()
				return false
			elif answer == "block":
				_head_locked = false
				_head_vel = Vector2(-dir * 230.0, -170.0)
				_lose_balance(7.0)
				phase = 3
				t = 0.0
			elif f >= 1.0:
				vx *= 0.3
				Game.fx.bend(_strike_from, beak_tip(), 6.0, 0.2)
				if beak_tip().y > global_position.y - 6.0:
					Game.fx.dust(beak_tip(), 7)
					Game.sfx("land", -4.0)
					Game.shake(0.14)
					var hole := Vector2(beak_tip().x, global_position.y)
					Game.fx.plume(hole, 58.0, 5.0)
					Game.fx.plume(hole + Vector2(dir * 9.0, 0), 34.0, 5.0, 0.03, dir)
					Game.fx.foam(hole, 44.0)
					Game.fx.chips(hole, 5, Vector2(dir * 40.0, -190.0))
					Game.fx.shock(beak_tip(), 60.0, 2.5, 0.25)
					get_tree().call_group("water", "splash", beak_tip().x, 0.7)
				_next()
		2:  # Beak in the mud. This is the moment to hit back.
			_slow_down(dt)
			_lean_goal = 0.3
			_hip_goal = HIP - 11.0
			_beak_goal = _beak_a
			if t > (0.42 if beak_tip().y > global_position.y - 9.0 else 0.14):
				_head_locked = false
				_next()
		3:
			_slow_down(dt)
			_idle_head()
			if t > 0.2:
				return true
	return false


func _peck(dt: float) -> void:
	if _stab_step(0.42 if phase_two() else 0.52, dt):
		_finish_attack(0.42)


func _triple(dt: float) -> void:
	# The last one comes late on purpose, to catch panic blocking.
	if _stab_step([0.46, 0.27, 0.62][_peck_no], dt):
		_peck_no += 1
		if _peck_no >= 3:
			_finish_attack(0.65)
		else:
			_face_player()
			phase = 0
			t = 0.0
			_head_locked = false
			_done_hit = false


func _sweep(dt: float) -> void:
	var floor_y := global_position.y - 8.0
	var ahead := 0.12 if dir > 0 else PI - 0.12
	match phase:
		0:
			_make_room(dt)
			_hip_goal = HIP - 15.0
			_lean_goal = 0.42
			_head_goal = Vector2(global_position.x + dir * 12.0, floor_y - 8.0)
			_beak_goal = ahead
			if t > 0.36 and not _head_locked:
				_head_locked = true
				_glint()
			if t > 0.58:
				_strike_from = _head
				_head_locked = true
				_done_hit = false
				Game.sfx("swing", 2.0)
				_trail = Game.fx.swoosh(12.0, air(), 0.3)
				_next()
		1:
			var f := clampf(t / 0.2, 0.0, 1.0)
			_hip_goal = HIP - 17.0
			_lean_goal = 0.5
			_beak_a = ahead
			_beak_goal = ahead
			vx = dir * 90.0
			_head = _strike_from.lerp(Vector2(global_position.x + dir * 84.0, floor_y), 1.0 - (1.0 - f) * (1.0 - f))
			_head_goal = _head
			_head_vel = Vector2.ZERO
			get_tree().call_group("water", "poke", beak_tip().x, -26.0)
			_leave_ghost(dt, 0.04)
			_plume_wait -= dt
			if _plume_wait <= 0.0:  # The beak ploughs up a wall of water.
				_plume_wait = 0.026
				Game.fx.plume(Vector2(beak_tip().x, global_position.y), 22.0 + 40.0 * f, 4.5, 0.0, dir)
				Game.fx.spray(Vector2(beak_tip().x, global_position.y - 4.0), Vector2(dir * 210.0, -120.0), 3, 4.0)
			if _trail:
				_trail.add(beak_tip() + Vector2(0, -3.0 - 5.0 * sin(f * PI)))
			var answer := _beak_hits(1.3, 0.4, Vector2(dir, 0))
			if answer == "parry":
				_thrown_back()
			elif answer == "block":
				_lose_balance(8.0)
			if state == S.SWEEP and f >= 1.0:
				Game.fx.bend(Vector2(_strike_from.x, floor_y), beak_tip(), 6.0, 0.24)
				Game.fx.blade(beak_tip() + Vector2(-dir * 24.0, -6.0), Vector2(dir, -0.2), 30.0, air(), 170.0, 0.32)
				Game.fx.foam(Vector2(beak_tip().x, global_position.y), 56.0)
				Game.fx.shock(beak_tip(), 80.0, 3.0, 0.3)
				_head_locked = false
				_next()
		2:
			_slow_down(dt)
			_hip_goal = HIP - 9.0
			_head_goal = Vector2(global_position.x + dir * 52.0, floor_y - 16.0)
			if t > 0.36:
				_finish_attack(0.42)


func _gust_attack(dt: float) -> void:
	_slow_down(dt)
	match phase:
		0:
			_spread_goal = 1.0
			_lean_goal = -0.42
			_head_goal = neck_base() + Vector2(-dir * 6.0, -42.0)
			if t > 0.34 and not _head_locked:
				_head_locked = true
				_glint()
				_head_locked = false
				phase = 1
		1:
			_spread_goal = 1.0
			_lean_goal = -0.42
			_head_goal = neck_base() + Vector2(-dir * 6.0, -42.0)
			if t > 0.6:
				_beak_gap = 1.2
				Game.sfx("screech", -3.0)
				Game.fx.shock(chest(), 280.0, 5.0, 0.6)
				Game.fx.plumes(global_position, 3, 20.0, 40.0)
				if stage:
					stage.gust(global_position.x, dir, 1.3)
				_next()
		2:
			# Ride this wind with an open umbrella and it carries you up to its head.
			_spread_goal = 1.0
			_lean_goal = -0.3
			_flap_speed = 17.0
			_gust = minf(1.0, _gust + dt * 5.0)
			_idle_head()
			if fmod(t, 0.36) < dt:
				Game.sfx("flap", 0.0)
				Game.burst(chest() + Vector2(dir * 60, 24), 100.0, 0.7, Vector2(dir, 0))
				Game.fx.blade(chest() + Vector2(dir * 6.0, 4.0), Vector2(dir, -0.22), 50.0, Color("#e4e8dc"), 300.0, 0.62)
				Game.fx.spray(global_position + Vector2(dir * 46.0, -4), Vector2(dir * 240.0, -110.0), 12, 34.0)
				if stage:
					stage.gust(global_position.x + dir * 20.0, dir, 0.9)
			if randf() < dt * 17.0:
				Game.fx.gale(chest() + Vector2(dir * randf_range(-10, 70), randf_range(-58, 44)), dir, randf_range(110, 230),
						Color("#d6dccb") if randf() < 0.6 else air())
			if randf() < dt * 26.0:
				Game.fx.feathers(chest() + Vector2(dir * 20, randf_range(-10, 30)), Vector2(dir * 190, -40), 1)
			if t > 1.35:
				_next()
		3:
			_gust = maxf(0.0, _gust - dt * 5.0)
			_idle_head()
			if t > 0.4:
				_finish_attack(0.35)


func wind_at(point: Vector2) -> Vector2:
	if _gust <= 0.0:
		return Vector2.ZERO
	var d := point - chest()
	if d.x * dir < 0.0 or absf(d.x) > 340.0 or absf(d.y) > 190.0:
		return Vector2.ZERO
	var fall := 1.0 - absf(d.x) / 420.0
	return Vector2(dir * 270.0, -175.0) * _gust * fall


func _leap(dt: float) -> void:
	match phase:
		0:
			_slow_down(dt)
			_hip_goal = HIP - 19.0
			_spread_goal = 0.7
			_idle_head()
			if t > 0.36:
				lift_vel = 330.0
				Game.sfx("flap", 3.0)
				Game.burst(global_position, 90.0, 1.3, Vector2.UP)
				Game.fx.smoke(global_position, 5, 46.0, Color("#8fa3a2"), 18.0)
				Game.fx.plumes(global_position, 3, 16.0, 56.0)
				Game.fx.foam(global_position, 80.0)
				Game.fx.shock(global_position, 110.0, 3.5, 0.35)
				for side: float in [-1.0, 1.0]:
					Game.fx.blade(chest() + Vector2(side * 20.0, 10.0), Vector2(side * 0.4, 1.0), 34.0, Color("#dfe6da"), 190.0, 0.36)
				_next()
		1:
			_spread_goal = 1.0
			_flap_speed = 19.0
			lift_vel += 520.0 * dt
			lift += lift_vel * dt
			_leave_ghost(dt, 0.07)
			_idle_head()
			if fmod(t, 0.33) < dt:
				Game.sfx("flap", -3.0)
			if lift > 250.0:
				_next()
		2:  # Above the screen. Its shadow shows where it will land.
			lift = 250.0
			lift_vel = 0.0
			var goal := clampf(_player_at().x + Game.player.velocity.x * 0.12, arena_left, arena_right)
			if t < 0.62:
				global_position.x = lerpf(global_position.x, goal, 1.0 - pow(0.002, dt * 1.6))
				_head = neck_base() + (_head - neck_base()).limit_length(NECK)
			if randf() < dt * 14.0:
				Game.fx.feathers(global_position + Vector2(randf_range(-18, 18), -190), Vector2(0, 20), 1)
			if t > 0.5 and not _head_locked:
				_head_locked = true
				_glint()
			if t > 0.78:
				_done_hit = false
				Game.sfx("dash", 2.0)
				Game.fx.lance(global_position + Vector2(0, -330), global_position, 6.0, air(), 0.3)
				Game.fx.bend(global_position + Vector2(0, -330), global_position, 9.0, 0.3)
				_trail = Game.fx.swoosh(15.0, air(), 0.26)
				_next()
		3:
			_spread_goal = 0.15
			lift = maxf(0.0, lift - 1500.0 * dt)
			_leave_ghost(dt, 0.022)
			if _trail:
				_trail.add(hip() + Vector2(0, -10))
			_hip_goal = HIP
			_beak_a = PI / 2.0
			_beak_goal = _beak_a
			_head = hip() + Vector2(dir * 8.0, 24.0)
			_head_goal = _head
			_head_vel = Vector2.ZERO
			var answer := _beak_hits(1.6, 0.6, Vector2.DOWN, 2)
			if answer == "parry":
				lift = 0.0
				_thrown_back()
				poise = 0.0
				_lose_balance(1.0)
				return
			elif answer == "block":
				_lose_balance(14.0)
			if lift <= 0.0:
				Game.sfx("hit_big", 0.0)
				Game.sfx("boom", 0.0)
				Game.shake(0.55)
				Game.kick += Vector2(0, 7)
				Game.fx.landing(global_position, 1.0, true, air())
				if stage:
					stage.gust(global_position.x, 1.0, 0.8)
					stage.gust(global_position.x, -1.0, 0.8)
				Game.burst(global_position, 110.0, 1.7, Vector2.UP)
				get_tree().call_group("water", "splash", global_position.x, 1.4)
				_hip_h = HIP - 16.0
				_next()
		4:  # Properly stuck.
			_beak_a = PI / 2.0
			_beak_goal = _beak_a
			_head_goal = global_position + Vector2(dir * 10.0, -BEAK + 6.0 + sin(t * 40.0) * 1.0)
			_hip_goal = HIP - 9.0
			_lean_goal = 0.5
			if t > 0.95:
				_head_locked = false
				_finish_attack(0.5)


func _start_hop() -> void:
	_go(S.HOP)
	lift_vel = 170.0
	vx = -dir * 210.0
	if global_position.x < arena_left + 40.0 or global_position.x > arena_right - 40.0:
		vx = -vx
	Game.sfx("flap", 2.0)
	Game.burst(global_position + Vector2(0, -20), 74.0, 1.0, Vector2(dir, 0))
	if Game.player.on_floor and absf(_player_at().x - global_position.x) < 44.0:
		Game.player.velocity.x += dir * 170.0


## It won't let itself be pinned. It springs over the duck, back to open water.
func _leap_out() -> void:
	_go(S.HOP)
	_cornered = 0.0
	lift_vel = 268.0
	vx = signf((arena_left + arena_right) * 0.5 - global_position.x) * 300.0
	Game.sfx("flap", 3.0)
	Game.fx.plumes(global_position, 3, 18.0, 48.0)
	Game.fx.foam(global_position, 70.0)
	Game.burst(global_position + Vector2(0, -10), 90.0, 1.2, Vector2.UP)
	Game.fx.dust(global_position, 10)


func _hop(dt: float) -> void:
	_spread_goal = 0.9
	_flap_speed = 18.0
	lift_vel -= 620.0 * dt
	lift = maxf(0.0, lift + lift_vel * dt)
	_leave_ghost(dt, 0.06)
	_idle_head()
	if lift <= 0.0 and t > 0.1:
		vx *= 0.2
		Game.fx.dust(global_position, 7)
		Game.fx.plumes(global_position, 2, 18.0, 40.0)
		Game.fx.foam(global_position, 60.0)
		get_tree().call_group("water", "splash", global_position.x, 0.7)
		_finish_attack(0.5)


func _reel(dt: float) -> void:
	_slow_down(dt, 130.0)
	_lean_goal = -0.36
	_spread_goal = 0.75
	_flap_speed = 9.0
	_head_goal = neck_base() + Vector2(-dir * 15.0, -30.0 + sin(t * 17.0) * 4.0)
	_beak_goal = (-0.6 if dir > 0 else PI + 0.6)
	if t > 0.85:
		_finish_attack(0.35)


func _stagger(dt: float) -> void:
	_slow_down(dt)
	lift = maxf(0.0, lift - 300.0 * dt)
	_hip_goal = HIP - 25.0
	_lean_goal = 0.3
	_spread_goal = 0.35
	_head_goal = Vector2(global_position.x + dir * (52.0 + sin(t * 5.0) * 3.0), global_position.y - 11.0)
	_beak_goal = (0.42 if dir > 0 else PI - 0.42)
	if t > 2.7:
		poise = MAX_POISE
		_start_hop()


func _caught(dt: float) -> void:
	_slow_down(dt)
	_hip_goal = HIP - 22.0
	_lean_goal = -0.2
	_spread_goal = 0.6
	_head_goal = neck_base() + Vector2(-dir * 8.0, -34.0 + sin(_time * 40.0) * 2.0)
	_beak_goal = (-0.8 if dir > 0 else PI + 0.8)


func _leave(dt: float) -> void:
	match phase:
		0:  # A long look at the small thing that beat it.
			_slow_down(dt)
			lift = maxf(0.0, lift - 260.0 * dt)
			_hip_goal = HIP - 14.0
			_lean_goal = 0.34
			_head_goal = neck_base() + Vector2(dir * 20.0, 12.0 + sin(t * 2.0) * 1.5)
			if t > 2.1:
				Game.sfx("flap", 2.0)
				lift_vel = 120.0
				_next()
		1:
			_spread_goal = 1.0
			_flap_speed = 15.0
			dir = 1
			lift_vel += 90.0 * dt
			lift += lift_vel * dt
			vx = move_toward(vx, 130.0, 100.0 * dt)
			if randf() < dt * 9.0:
				Game.fx.feathers(chest(), Vector2(-40, 20), 1, GOLD)
			_idle_head()
			if fmod(t, 0.42) < dt:
				Game.sfx("flap", -2.0 - t * 2.0)
				Game.burst(global_position, 80.0, 0.6, Vector2.DOWN)
			if t > 4.0:
				state = S.GONE
				visible = false


# --------------------------------------------------------------------------- pose

func _pose(dt: float) -> void:
	_tell -= dt
	_beak_gap -= dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	_hip_vel += ((_hip_goal + sin(_time * 2.0) * 0.8 - _hip_h) * 210.0 - _hip_vel * 19.0) * dt
	_hip_h += _hip_vel * dt
	_lean = lerpf(_lean, _lean_goal, 1.0 - pow(0.001, dt * 1.7))
	_jolt = _jolt.lerp(Vector2.ZERO, 1.0 - pow(0.001, dt * 2.0))
	_spread = lerpf(_spread, _spread_goal, 1.0 - pow(0.001, dt * 1.6))
	_flap += _flap_speed * dt
	_sag = lerpf(_sag, 1.0 if state == S.STAGGER else 0.0, 1.0 - exp(-dt * 6.0))
	_beat = lerpf(_beat, 1.0 if _flap_speed > 0.0 else 0.12, 1.0 - exp(-dt * 7.0))
	if not (_head_locked and phase > 0):
		_head_vel += ((_head_goal - _head) * 190.0 - _head_vel * 17.0) * dt
		_head += _head_vel * dt
		_beak_a = lerp_angle(_beak_a, _beak_goal, 1.0 - pow(0.001, dt * 2.2))
	var reach := _head - neck_base()
	if reach.length() > NECK + 10.0 and not _head_locked:
		_head = neck_base() + reach.limit_length(NECK + 10.0)

	# It turns round head first. The body comes after, once the head has crossed over.
	var over := smoothstep(-14.0, 12.0, (_head.x - hip().x) * dir)
	_turn = move_toward(_turn, dir, dt * (2.5 + 7.5 * over))
	var ahead := cos(_beak_a) * dir
	_face = move_toward(_face, dir if ahead > -0.05 else -dir, dt * 16.0)
	var coil := 0.0
	if state in [S.PECK, S.TRIPLE, S.SWEEP] and phase < 3:  # It folds up, and then it is as straight as a spear.
		coil = smoothstep(0.0, 0.3, t) if phase == 0 else -1.0 if phase == 1 or state != S.SWEEP else 0.0
	_bend = HeronNeck.step(_bend, dt, _neck_from(), _skull(), dir, _lean, _beak_a, coil)
	_swing_limp(dt)

	# A foot steps when the body has moved too far from it.
	for i in 2:
		if lift > 3.0:
			_feet[i] = _feet[i].lerp(hip() + Vector2(-dir * (8.0 + i * 5.0), BONE * 1.55), 1.0 - pow(0.001, dt * 2.0))
			_foot_to[i] = _feet[i]
			_foot_t[i] = 1.0
			continue
		var home := global_position + Vector2((i * 2 - 1) * 7.0 + clampf(vx * 0.13, -16, 16), 0.0)
		if _foot_t[i] >= 1.0:
			_feet[i] = Vector2(_foot_to[i].x, global_position.y)
			if absf(_feet[i].x - home.x) > 13.0 and _foot_t[1 - i] >= 0.6:
				_foot_from[i] = _feet[i]
				_foot_to[i] = home + Vector2(signf(vx) * 7.0, 0)
				_foot_t[i] = 0.0
		else:
			_foot_t[i] = minf(1.0, _foot_t[i] + dt / clampf(17.0 / maxf(30.0, absf(vx)), 0.07, 0.26))
			var f := _foot_t[i]
			_feet[i] = _foot_from[i].lerp(_foot_to[i], f) - Vector2(0, sin(f * PI) * 11.0)
			if f >= 1.0:
				get_tree().call_group("water", "poke", _feet[i].x, 22.0)
				if active() and absf(vx) > 40.0:
					Game.fx.drops(Vector2(_feet[i].x, global_position.y - 3.0), 3, 0.6)


# --------------------------------------------------------------------------- the withered legs

const LIMP_BONES: Array[float] = [10.0, 8.5, 3.5]


## Where each of them grows out of the breast, too far forward to be of any use.
func _limp_root(i: int) -> Vector2:
	return hip() + Vector2(_yaw() * (15.0 - i * 6.0), 6.0 + i * 2.0).rotated(_lean * dir)


func _hang_limp() -> void:
	_limp.clear()
	for i in 2:
		var p := _limp_root(i)
		_limp.append(p)
		for b in LIMP_BONES:
			p += Vector2(-dir * b * 0.2, b * 0.95)
			_limp.append(p)
	_limp_was = _limp.duplicate()


## They hang and swing like something on a string. Only the knees still remember which way they once bent.
func _swing_limp(dt: float) -> void:
	_twitch = maxf(0.0, _twitch - dt * 1.7)
	if _limp[0].distance_to(_limp_root(0)) > 90.0:  # Put down somewhere else.
		_hang_limp()
		return
	var low := global_position.y - 8.0 - lift * 0.4  # They never reach the ground.
	for i in 2:
		var at := i * 4
		_limp[at] = _limp_root(i)
		for k in range(1, 4):
			var n := at + k
			var v := (_limp[n] - _limp_was[n]) * exp(-2.3 * dt)
			_limp_was[n] = _limp[n]
			var pull := Vector2(0, 560.0)
			# Bent for good: the knee in front, the heel behind it, the toes curled up under.
			pull.x += dir * ([0.0, 210.0 - i * 90.0, -230.0, -240.0][k] as float)
			if _twitch > 0.0:
				pull += Vector2(sin(_time * 71.0 + n * 1.7), cos(_time * 57.0 + n * 2.3)) * 2600.0 * _twitch * (k / 3.0)
			_limp[n] += v + pull * dt * dt
		for turn in 5:
			for k in 3:
				var a := _limp[at + k]
				var d := _limp[at + k + 1] - a
				_limp[at + k + 1] = a + d / maxf(0.01, d.length()) * LIMP_BONES[k]
			for k in range(1, 4):
				_limp[at + k].y = minf(_limp[at + k].y, low - i * 2.0)


func _draw_limp(i: int, color: Color) -> void:
	var at := i * 4
	var knee := _limp[at + 1]
	var heel := _limp[at + 2]
	var foot := _limp[at + 3]
	art.draw_polyline(PackedVector2Array([_limp[at], knee.lerp(_limp[at], 0.25), knee.lerp(heel, 0.15)]), color, 2.0)
	art.draw_polyline(PackedVector2Array([knee, heel.lerp(knee, 0.3), heel.lerp(foot, 0.4), foot]), color, 1.0)
	art.draw_circle(knee, 1.5, color)
	var toes := (foot - heel).normalized()
	for a: float in [-0.9, 0.1, 1.0]:  # Curled up, like the feet of something that died in its egg.
		var mid := foot + toes.rotated(a) * 2.5
		art.draw_polyline(PackedVector2Array([foot, mid, mid + toes.rotated(a + 1.4 * dir) * 2.0]), color, 1.0)


# --------------------------------------------------------------------------- light

## Its colour. Calm in the first half, burning in the second.
func light() -> Color:
	return FURY if _angry else CALM


func air() -> Color:
	return AIR_FURY if _angry else AIR


## How much of a storm it brings, from 0 to 1.
func storm() -> float:
	return 1.0 if _angry and active() else 0.0


func _eye_at() -> Vector2:
	var along := Vector2.from_angle(_beak_a)
	return _head + along + Vector2(along.y, -along.x) * _face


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
func _leave_ghost(dt: float, every: float) -> void:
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
	g.pose._tell = 0.0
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
	_pose_at = g.at
	_draw_heron()
	_pose_at = Vector2.INF
	art = was
	for key: String in POSE:
		set(key, now[key])


func _shine(dt: float) -> void:
	for g in _ghosts:
		if g.t > 0.0:
			g.t -= dt
			g.group.visible = g.t > 0.0
			(g.group.material as ShaderMaterial).set_shader_parameter("tint", Color(air(), 0.55 * maxf(0.0, g.t / GHOST_LIFE)))
	_eye.tick(dt)
	if _angry and active():
		_eye.add(_eye_at())
	for i in 2:
		_tips[i].tick(dt)
		if lift > 12.0 and _spread > 0.5:
			_tips[i].add(_wing_tips[i])
	_over.queue_redraw()


func _draw_light() -> void:
	if Game.fx.flat_left > 0.0:
		return
	_over.draw_set_transform(-global_position)
	for s in _tips:
		s.draw(_over, 2.0, Color(1.0, 0.98, 0.9, 0.55))
	if _angry and active():  # Its eye burns and leaves a line of light behind.
		_eye.draw(_over, 5.0, Color(FURY, 0.75))
		_eye.draw(_over, 2.0, Color("#ffe2a0"))
		var e := _eye_at()
		var r := 13.0 + sin(_time * 17.0) * 1.5
		for i in 2:
			_over.draw_texture_rect(_glow, Rect2(e - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.34, 0.12))
			r *= 0.55
		var p := e.round()
		_over.draw_rect(Rect2(p - Vector2(2, 1), Vector2(5, 3)), Color("#ff3d1f"))
		_over.draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), Color("#fff3c8"))
		for side: float in [-1.0, 1.0]:  # A flicker of light to each side.
			_over.draw_line(p + Vector2(side * 3.0, 0.5), p + Vector2(side * (6.0 + 2.0 * sin(_time * 23.0)), 0.5), Color(1.0, 0.5, 0.25, 0.8), 1.0)
	if state == S.STAGGER and not _finish_used:  # Here. Now.
		var c := weak_point()
		var beat := 0.5 + 0.5 * sin(_time * 11.0)
		_over.draw_texture_rect(_glow, Rect2(c - Vector2(26, 26), Vector2(52, 52)), false, Color(1.0, 0.85, 0.45, 0.35 + 0.35 * beat))
		for i in 4:
			var d := Vector2.from_angle(PI / 4.0 + i * PI / 2.0 + _time * 1.6)
			var side := d.orthogonal() * 3.0
			var p := c + d * (17.0 + 4.0 * beat)
			_over.draw_line(p + side, p - d * 4.0, Color("#fff3c4"), 1.0)
			_over.draw_line(p - side, p - d * 4.0, Color("#fff3c4"), 1.0)


## How badly it is hurt, from 0 to 1.
func wear() -> float:
	return 1.0 - clampf(hp / MAX_HP, 0.0, 1.0)


## The fight shows: it loses feathers, its breath steams, and drops fall from its beak.
func _worn(dt: float) -> void:
	var w := wear()
	if not active() or not awake() or w < 0.3:
		return
	if randf() < dt * (w - 0.3) * 2.6:
		Game.fx.feathers(chest() + Vector2(-dir * 14.0, 0), Vector2(-dir * 20.0, 0), 1)
	_breath -= dt
	if _breath < 0.0 and w > 0.5:
		_breath = lerpf(1.5, 0.75, w)
		Game.fx.breath(beak_tip(), Vector2.from_angle(_beak_a) * 34.0, 2 + int(w > 0.8))


func _process(dt: float) -> void:
	_shine(dt)
	_worn(dt)
	var m := rig.material as ShaderMaterial
	var shape := Game.fx.flat_left > 0.0  # In the middle of the finishing move it is only a black shape.
	m.set_shader_parameter("flash", Color("#0b111c") if shape else Color("#cfeaf0"))
	m.set_shader_parameter("flash_amount", 1.0 if shape else minf(0.5, _flash))
	rig.position = Game.rattle() if _flash > 0.0 else Vector2.ZERO
	art.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# Shadow on the ground. During a leap this is the only warning of where it lands.
	if state != S.LEAP or not phase in [1, 2, 3]:
		return
	var f := 1.0 - lift / 320.0
	var w := 11.0 + 17.0 * f
	draw_rect(Rect2(-w, -6, w * 2, 2), Color(0.02, 0.05, 0.08, 0.7))
	draw_rect(Rect2(-w * 0.7, -7, w * 1.4, 4), Color(0.02, 0.05, 0.08, 0.7))
	if phase == 2:  # Marks close in on the spot as the moment comes, and the air above it begins to fall.
		var near := 1.0 - clampf(t / 0.78, 0.0, 1.0)
		var c := Color("#ffe27a") if t > 0.5 or fmod(t, 0.16) < 0.08 else Color("#ffb347")
		var dark := Color("#07101a")
		for side: float in [-1.0, 1.0]:
			var x := roundf(side * (16.0 + 70.0 * near))
			for k: Array in [[dark, 2.0], [c, 0.0]]:  # An arrow head that points inwards.
				var g: float = k[1]
				draw_colored_polygon(PackedVector2Array([Vector2(x - side * (2.0 + g), -10.0), Vector2(x + side * (11.0 + g), -18.0 - g), Vector2(x + side * (6.0 + g), -10.0), Vector2(x + side * (11.0 + g), -2.0 + g)]), k[0])
			for i in int(absf(x) / 8.0):
				draw_rect(Rect2(side * (i * 8.0 + 5.0) - 2.0, -5, 4, 1), Color(c, 0.8))
		for i in 7:
			var x := (i - 3) * 4.0 * (0.8 + near)
			var y := fposmod(_time * 330.0 + i * 47.0, 150.0) - 165.0
			draw_rect(Rect2(roundf(x), roundf(y), 1, 13.0 * (1.2 - near)), Color(c, 0.75 - 0.5 * near))
	if _tell > 0.0:
		draw_rect(Rect2(-w, -8, w * 2, 2), Color("#ffd34d"))


# --------------------------------------------------------------------------- drawing

## How hurt it must be for each long feather of a wing to be broken off. Above 1 it stays.
const LOST: Array[float] = [2.0, 2.0, 0.78, 2.0, 0.55, 2.0, 0.34, 2.0, 0.9, 0.66, 0.46, 2.0]
const LEG := Color("#c08a4a")
const LEG_BACK := Color("#7d5a3c")
const LIMP := Color("#b9a996")
const LIMP_BACK := Color("#857a78")
const NECK_LIT := Color("#a4bcc2")
const NECK_MID := Color("#7793a2")
const NECK_DARK := Color("#547084")
const NIGHT := Color("#1c2836")
const SLATE := Color("#2a3b4c")
const DUSK := Color("#3c5265")
## Its body as you see it from the front: circles from the tail to the breast. Along it, down, and how thick.
const ROUND: Array[Vector3] = [Vector3(-24, 3.5, 4.0), Vector3(-17, 1.5, 8.0), Vector3(-9, -0.5, 11.5), Vector3(0, -1.5, 14.0), Vector3(8, -2.5, 14.5), Vector3(14, -3.0, 12.0)]

var _ink := HeronInk.new()


## How much of its side you see: 1 facing right, -1 facing left, and near 0 on the way round.
func _yaw() -> float:
	return sin(_turn * PI / 2.0)


## Where the neck comes out of the breast. It goes round with the body, a little after the head.
func _neck_from() -> Vector2:
	return hip() + Vector2(_yaw() * 16.0, -8.5).rotated(_lean * dir)


## Where the neck meets the skull.
func _skull() -> Vector2:
	return _head - Vector2.from_angle(_beak_a) * 5.0


func _draw_heron() -> void:
	art.draw_set_transform(-_here())
	var yaw := _yaw()
	var open := smoothstep(0.02, 0.98, _spread)
	_draw_leg(0, LEG_BACK)
	for side: float in [-1.0, 1.0]:
		if side * yaw > 0.0 or yaw == 0.0:
			_draw_wing(side, open)
	_draw_limp(1, LIMP_BACK)
	_draw_leg(1, LEG)
	_draw_limp(0, LIMP)
	_draw_body(yaw, open)
	_draw_neck()
	_draw_head()
	for side: float in [-1.0, 1.0]:
		if side * yaw < 0.0:
			_draw_wing(side, open)


## Seen from the side it is painted. On its way round it is as round as a bird really is.
func _draw_body(yaw: float, open: float) -> void:
	var h := hip()
	var side := signf(yaw) if yaw != 0.0 else 1.0
	if absf(yaw) < 0.985:
		var deep := sqrt(1.0 - yaw * yaw)
		for tone: Array in [[DUSK, 0.0, 1.0], [NECK_DARK, -2.0, 0.88], [NECK_MID, -5.0, 0.62]]:
			for k in ROUND.size():
				var b: Vector3 = ROUND[k]
				var wide: float = b.z * (0.45 * absf(yaw) + 0.85 * deep) * tone[2]
				HeronInk.spot(art, h + Vector2(b.x * yaw, b.y + tone[1]).rotated(_lean * dir), Vector2(wide, b.z * tone[2]), tone[0])
	if absf(yaw) > 0.4:
		art.draw_set_transform(h - _here(), _lean * dir, Vector2(yaw, 1))
		var sure := smoothstep(0.4, 0.75, absf(yaw))
		art.draw_texture(_body, Vector2(-31, -18), Color(1, 1, 1, sure))
		if open < 0.3:
			art.draw_texture(_wing, Vector2(-32, -13), Color(1, 1, 1, sure * (1.0 - smoothstep(0.03, 0.3, open))))
		art.draw_set_transform(-_here())
	_draw_wounds(yaw)


## Ruffled places where the duck got through.
func _draw_wounds(yaw: float) -> void:
	var w := wear()
	if absf(yaw) < 0.4:
		return
	for i in 6:
		if w < 0.2 + i * 0.13:
			break
		var p: Vector2 = [Vector2(3, -9), Vector2(-9, -4), Vector2(11, -3), Vector2(-2, 3), Vector2(-17, 1), Vector2(6, 2)][i]
		# A small feather that stands up, over a dark gap where others are missing.
		var at := hip() + Vector2(p.x * yaw, p.y).rotated(_lean * dir)
		var way := signf(yaw)
		var back := (PI if yaw > 0.0 else 0.0) + _lean * dir
		_ink.feather(at + Vector2(way * 1.5, 0.5), back - 0.1 * way, 7.5, 2.4 * way, SLATE, NIGHT)
		_ink.feather(at, back + (0.5 + sin(_time * 3.0 + i * 2.0) * 0.1) * way, 6.0, 1.7 * way, NECK_DARK, NECK_LIT)
	_ink.put(art)


func _draw_leg(i: int, color: Color) -> void:
	var yaw := _yaw()
	var a := hip() + Vector2(-yaw * 1.0 + (i * 2 - 1) * 3.0, 7.0)
	var b := _feet[i]
	var d := b - a
	var side := signf(yaw) if yaw != 0.0 else 1.0
	if lift > 3.0 and d.y < absf(d.x) * 0.25:  # Falling, they stream out behind it and never fold up through its back.
		d = Vector2(-side, 0.25).normalized() * d.length()
	var l := clampf(d.length(), 4.0, BONE * 2.0 - (0.5 if lift <= 3.0 else 3.0))  # In the air they hang a little bent.
	b = a + d.normalized() * l
	var bend := acos(clampf(l * 0.5 / BONE, -1.0, 1.0))
	# Bird "knees" bend backwards. Seen from the front they don't bend at all.
	var straight := a.lerp(b, 0.5)
	var knee := straight + (a + d.normalized().rotated(bend * side) * BONE - straight) * absf(yaw)
	var up := (a - knee).normalized()
	var down := (b - knee).normalized()
	var dark := color.darkened(0.25)
	HeronInk.ribbon(art, PackedVector2Array([a - Vector2(0, 3), a.lerp(knee, 0.45), knee + up * 5.0, knee + up * 1.0 + down * 0.6]), PackedFloat32Array([3.4, 2.1, 1.6, 2.2]), dark)
	HeronInk.ribbon(art, PackedVector2Array([knee + up * 1.6, knee + (up + down) * 0.3, knee + down * 1.8, knee + down * 5.0, b.lerp(knee, 0.4), b + Vector2(0, -0.5)]),
			PackedFloat32Array([1.7, 2.2, 2.0, 1.4, 1.1, 1.3]), color)
	# Long toes. Lifted, they hang.
	var raised := 1.0 if lift > 3.0 else clampf((_here().y - b.y) / 9.0, 0.0, 1.0)
	for toe: Array in [[8.5, 0.0, 0.7], [6.0, -1.6, 0.9], [-4.5, 0.0, 0.5]]:
		var out: float = toe[0] * lerpf(0.45, 1.0, absf(yaw)) * side
		var tip := Vector2(out, toe[1]).rotated(raised * toe[2] * (1.0 if out > 0.0 else -1.0))
		art.draw_polyline(PackedVector2Array([b + Vector2(0, -0.6), b + tip * 0.3 + Vector2(0, -1.3), b + tip * 0.65 + Vector2(0, -0.9), b + tip]), color, 1.3)


func _draw_neck() -> void:
	var line := HeronNeck.line(_bend, _neck_from(), _skull())
	var radii := PackedFloat32Array()
	var late := PackedFloat32Array()
	var n := line.size() - 1
	for i in n + 1:
		var f := float(i) / n
		radii.append(lerpf(6.2, 2.9, sqrt(f)) + 3.4 * (1.0 - smoothstep(0.0, 0.2, f)))  # It grows out of the breast.
		late.append(radii[i] * minf(1.0, i / 3.0))
	HeronInk.ribbon(art, line, radii, NECK_DARK)
	HeronInk.ribbon(art, line, radii, NECK_MID, Vector2(0.5, -0.9), 0.66)
	HeronInk.ribbon(art, line, late, NECK_LIT, Vector2(1.0, -1.6), 0.26)
	# Loose plumes on its breast. They lie along the neck, and hang as far as they can.
	var yaw := _yaw()
	for k in 4:
		var p := line[1].lerp(line[3], k * 0.25) + Vector2(yaw * (2.5 - k * 0.3), 1.5)
		var back := (line[k / 2] - line[2 + k / 2]).normalized()
		var hang := (back + Vector2(-vx * 0.0012 + sin(_time * 3.0 + k) * 0.1, 0.75)).normalized() * (8.0 + (k % 2) * 3.0 + k)
		var color := NECK_MID if k % 2 else NECK_LIT
		var bow := Vector2(yaw * 1.2, 0)
		art.draw_polyline(PackedVector2Array([p, p + hang * 0.3 + bow * 0.8, p + hang * 0.65 + bow]), color, 2.0)
		art.draw_polyline(PackedVector2Array([p + hang * 0.6 + bow, p + hang * 0.85 + bow * 0.5, p + hang]), color, 1.0)


func _draw_head() -> void:
	var along := Vector2.from_angle(_beak_a)
	var wide := signf(_face if _face != 0.0 else float(dir)) * maxf(0.6, absf(_face))
	var up := Vector2(along.y, -along.x) * wide
	# Crest feathers trail behind.
	for k in 2:
		var s := _head - along * 5.0 + up * (3.0 - k * 2.0)
		var drag := Vector2(-dir * 2.0 - _head_vel.x * 0.012, 3.0 + k * 3.0 + sin(_time * 4.0 + k) - _head_vel.y * 0.01).limit_length(12.0)
		var e := s - along * (15.0 - k * 4.0) + drag
		var bow := up * 1.2 - drag * 0.22
		art.draw_polyline(PackedVector2Array([s, s.lerp(e, 0.25) + bow * 0.7, s.lerp(e, 0.5) + bow]), NIGHT, 2.4 - k)
		art.draw_polyline(PackedVector2Array([s.lerp(e, 0.45) + bow, s.lerp(e, 0.75) + bow * 0.7, e]), NIGHT, 1.0)
	var gap := 0.34 if _beak_gap > 0.0 else 0.0
	for half in 2:
		var s := -1.0 if half == 0 else 1.0
		var d := along.rotated(gap * 0.5 * s * signf(wide))
		var root := _head + along * 4.0 + up * (1.3 if half == 0 else -1.0)
		var tip := _head + along * 5.0 + d * (BEAK - 5.6)
		var color := Color("#f0b04a") if half == 0 else Color("#b9762f")
		var bow := up * (0.35 if half == 0 else -0.1)
		HeronInk.ribbon(art, PackedVector2Array([root, root.lerp(tip, 0.25) + bow * 0.75, root.lerp(tip, 0.6) + bow * 0.9, tip]),
				PackedFloat32Array([2.0, 1.75, 1.15, 0.55] if half == 0 else [1.5, 1.35, 0.95, 0.55]), color)
	art.draw_set_transform(_head - _here(), _beak_a if wide > 0.0 else _beak_a - PI, Vector2(wide, 1))
	art.draw_texture(_face_art, Vector2(-11, -6))
	if state in [S.STAGGER, S.CAUGHT]:
		art.draw_rect(Rect2(-1, -2, 3, 1), Color("#1a1016"))
	art.draw_set_transform(-_here())
	if _tell > 0.0:  # The glint.
		var p := _head + along * 1.0 + up * 1.0
		var r := 11.0 * sin(clampf(_tell / 0.22, 0.0, 1.0) * PI)
		art.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color("#fff6c8"), 1.0)
		art.draw_line(p - Vector2(0, r), p + Vector2(0, r), Color("#fff6c8"), 1.0)
		art.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color("#ffffff"))


## A wing on one side of the picture. The one nearer to you lies folded along its back and opens upwards,
## elbow first. The far one comes out from behind the breast. All of it is one arm with a fan of feathers
## on it: long ones, a row that covers their roots, and small ones along the bone.
func _draw_wing(side: float, open: float) -> void:
	var yaw := _yaw()
	var near := 0.5 - 0.5 * side * yaw  # 1 lies at its back, 0 is the far one in front.
	if open < 0.02:
		return
	var beat := sin(_flap) * _beat
	var lag := sin(_flap - 0.6) * _beat
	var late := sin(_flap - 1.1) * _beat
	# Angles go up from straight out, so the same numbers serve both sides.
	var arm := lerpf(lerpf(0.5, 0.06, near), lerpf(0.98, 0.66, near) + beat * 0.42, open)
	var fore := lerpf(lerpf(0.9, 2.95, near), lerpf(1.2, 1.12, near) + lag * 0.5, open)
	var hand := lerpf(lerpf(0.1, -0.24, near), lerpf(0.9, 0.62, near) + late * 0.62, open)
	var size := lerpf(lerpf(0.34, 0.9, near), 1.0, open)
	arm -= _sag * lerpf(0.5, 0.1, near)
	fore -= _sag * lerpf(0.9, 0.95, near)
	hand -= _sag * 0.75
	var root := hip() + Vector2(yaw * lerpf(5.0, 1.0, near) + side * 5.0 * sqrt(maxf(0.0, 1.0 - yaw * yaw)), -8.0).rotated(_lean * dir)
	var out := func(a: float) -> Vector2: return Vector2(cos(a) * side, -sin(a))
	var elbow: Vector2 = root + out.call(arm) * 21.0 * size
	var wrist: Vector2 = elbow + out.call(fore) * 20.0 * size
	var tip: Vector2 = wrist + out.call(hand) * 11.0 * size
	var bone := HeronInk.curve([root, elbow, wrist, tip] as Array[Vector2], [6.0, 4.2, 3.4, 1.8] as Array[float], 3)
	var line: PackedVector2Array = bone[0]
	var low := lerpf(lerpf(-1.75, -0.36, near), -1.42 - beat * 0.1, open)
	var high := lerpf(lerpf(-1.05, -0.2, near), lerpf(0.8, 0.74, near) + late * 0.75, open) - _sag * 0.65
	var torn := wear()
	var tones: Array[Color] = [NIGHT, SLATE, DUSK, NECK_DARK]
	if near > 0.5 and open > 0.2:  # Closing, it goes into the shade.
		tones = [SLATE, DUSK, NECK_DARK, NECK_MID]
	var on := (line.size() - 1) as float
	for i in 12:
		var f := i / 11.0
		var at := lerpf(0.26, 1.0, f) * on
		var p := line[int(at)].lerp(line[mini(int(at) + 1, line.size() - 1)], fmod(at, 1.0))
		var a := lerpf(low, high, pow(f, 1.45)) + sin(_time * 2.2 + i * 1.9) * 0.012
		var long := lerpf(lerpf(9.0, 20.0, smoothstep(0.1, 0.8, open)), 38.0, smoothstep(0.0, 0.9, f)) * (1.0 - 0.1 * smoothstep(0.9, 1.0, f)) * size
		if torn > LOST[i] + (0.08 if near < 0.5 else 0.0):  # Broken off in this fight.
			long *= 0.5
			a += 0.12
		var angle := -a if side > 0.0 else PI + a
		var wide := lerpf(5.4, 4.2, f) * lerpf(0.75, 1.0, open)
		_ink.feather(p, angle, long, wide * side, tones[0], tones[0])
		_ink.feather(p + Vector2(0, -0.9), angle, long * 0.955, wide * 0.74 * side, tones[1], tones[1 + i % 2] if f < 0.6 else tones[1])
		if i == 11 and _pose_at == Vector2.INF:
			_wing_tips[0 if near < 0.5 else 1] = p + Vector2.from_angle(angle) * long
	for row in 2:  # The feathers that cover their roots, and the small ones above those.
		for i in 9:
			var f := (i + 0.5 * row) / 9.0
			var at := lerpf(0.1, 0.97, f) * on
			var p := line[int(at)].lerp(line[mini(int(at) + 1, line.size() - 1)], fmod(at, 1.0))
			var a := lerpf(low, high, pow(f, 1.3)) + 0.1
			var long := lerpf(13.0, 17.0, f) * (1.0 - 0.38 * row) * size
			var angle := -a if side > 0.0 else PI + a
			_ink.feather(p, angle, long, 4.6 * side, tones[1], tones[1 + row])
			_ink.feather(p + Vector2(0, -0.8), angle, long * 0.9, 3.5 * side, tones[2], tones[2 + row])
	_ink.put(art)
	HeronInk.ribbon(art, line, bone[1], tones[2], Vector2.ZERO, lerpf(0.6, 0.86, open))
	HeronInk.ribbon(art, line, bone[1], tones[3], Vector2(0.3, -1.3), lerpf(0.3, 0.42, open))
