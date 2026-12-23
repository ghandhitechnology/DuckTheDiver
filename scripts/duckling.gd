class_name Duckling
extends CharacterBody2D
## The hero, stage one: tiny, light and stubborn.

signal learned(text: String)
signal died

enum S { FREE, JAB, UP_STAB, DOWN_STAB, COIL, LUNGE, SPIN, SNAP, FLIPBACK, DASH, DIVE, HURT, EAT, FINISH, REST, DEAD }

# --- Movement
const RUN := 122.0
const ACCEL := 1500.0
const AIR_ACCEL := 880.0
const STOP := 1700.0
const JUMP := 322.0
const GRAVITY_UP := 980.0
const GRAVITY_DOWN := 1180.0
const MAX_FALL := 400.0
const COYOTE := 0.09
const BUFFER := 0.13
const DASH_SPEED := 345.0
const DASH_TIME := 0.15
const DIVE_START := 250.0
const DIVE_ACCEL := 1500.0
const DIVE_MAX := 640.0
const SHIELD_WALK := 0.5

# --- Combat
const MAX_HP := 5
const MAX_FOOD := 10
const HEAL_COST := 3
const COIL_TIME := 0.34

## Attack timings: [wind-up, active, recovery, damage, balance damage, reach]
const JABS := [
	[0.045, 0.085, 0.13, 4.0, 5.0, 9.0],
	[0.045, 0.085, 0.13, 4.0, 5.0, 9.0],
	[0.09, 0.10, 0.22, 8.0, 12.0, 15.0],
]

@export var spawn_facing := 1

var state := S.FREE
var state_t := 0.0
var facing := 1
var hp := MAX_HP
var food := 4
var knows_long_thrust := false
var respawn_at := Vector2.ZERO

var ix := 0.0
var iy := 0.0
var on_floor := false
var coyote := 0.0
var jump_buf := 0.0
var attack_buf := 0.0
var open_buf := 0.0
var dash_buf := 0.0
var dash_wait := 0.0
var air_dash := true
var bloom_jump := true
var iframes := 0.0
var invuln := 0.0
var combo := 0
var combo_wait := 0.0
var coil := 0.0
var last_wind := Vector2.ZERO
var prey: Node2D

var _hit_ids := {}
var _tick := 0.0
var _phase := 0
var _fall_speed := 0.0
var _snap_power := 0
var _snap_sharp := false
var _lunge_burst := false
var _jumping := false
var _since_parry := 9.0
var _braking := false  ## Opened out of a dive: stay overhead until Down is let go.

# Looks
var _squash := Vector2.ONE
var _squash_vel := Vector2.ZERO
var _head := Vector2.ZERO
var _head_vel := Vector2.ZERO
var _swing := 0.0
var _swing_vel := 0.0
var _walk := 0.0
var _blink := 2.0
var _flash := 0.0
var _hand := Vector2(-1, -9)
var _beak_open := 0.0
var _step_side := 0
var _ghosts: Array[Dictionary] = []

@onready var rig: CanvasGroup = $Rig
@onready var back: Node2D = $Rig/Back
@onready var umbrella: Umbrella = $Rig/Umbrella
@onready var front: Node2D = $Rig/Front

var _tex := {}


func _ready() -> void:
	Game.player = self
	add_to_group("player")
	facing = spawn_facing
	respawn_at = global_position
	for n in ["head", "head_blink", "beak", "beak_open", "body", "wing", "foot"]:
		_tex[n] = load("res://art/duck_%s.png" % n)
	back.draw.connect(_draw_back)
	front.draw.connect(_draw_front)
	umbrella.bloomed.connect(_on_bloom)
	umbrella.flipped_out.connect(_on_flipped_out)
	rig.scale.x = facing


# --------------------------------------------------------------------------- geometry

func center() -> Vector2:
	return global_position + Vector2(0, -10)


func hand() -> Vector2:
	return global_position + Vector2(_hand.x * facing, _hand.y)


func to_world_dir(v: Vector2) -> Vector2:
	return Vector2(v.x * facing, v.y)


func aim_dir() -> Vector2:
	return to_world_dir(Vector2.from_angle(umbrella.angle))


func canopy_center() -> Vector2:
	return hand() + to_world_dir(umbrella.canopy_center())


func tip() -> Vector2:
	return hand() + to_world_dir(umbrella.tip())


## What a moving attack from a to b would touch: "canopy", "body" or "".
func touched_by(a: Vector2, b: Vector2, r: float) -> String:
	if umbrella.is_shield():
		var c := canopy_center() + aim_dir() * 4.0
		var side := aim_dir().orthogonal() * umbrella.canopy_radius()
		for k in 5:
			var p := c + side * (k * 0.5 - 1.0)
			if Game.seg_dist(p, a, b) < r + 4.0:
				return "canopy"
	if Game.seg_dist(center(), a, b) < r + 6.5 or Game.seg_dist(center() + Vector2(2 * facing, -8), a, b) < r + 4.5:
		return "body"
	return ""


# --------------------------------------------------------------------------- main loop

func _physics_process(dt: float) -> void:
	_read_input(dt)
	on_floor = is_on_floor()
	if on_floor:
		coyote = COYOTE
		air_dash = true
		bloom_jump = true
	else:
		coyote -= dt
	state_t += dt
	umbrella.extend = move_toward(umbrella.extend, 0.0, dt * 130.0)
	umbrella.coil = 0.0
	umbrella.stiff_aim = 900.0

	match state:
		S.FREE: _free(dt)
		S.JAB: _jab(dt)
		S.UP_STAB: _up_stab(dt)
		S.DOWN_STAB: _down_stab(dt)
		S.COIL: _coil(dt)
		S.LUNGE: _lunge(dt)
		S.SPIN: _spin(dt)
		S.SNAP: _snap(dt)
		S.FLIPBACK: _flipback(dt)
		S.DASH: _dash(dt)
		S.DIVE: _dive(dt)
		S.HURT: _hurt(dt)
		S.EAT: _eat(dt)
		S.FINISH: _finish(dt)
		S.REST: _rest(dt)
		S.DEAD: _dead(dt)

	_air(dt)
	_fall_speed = velocity.y
	var was_on_floor := on_floor
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		_land()
	umbrella.step(dt)


func _read_input(dt: float) -> void:
	var locked := state == S.DEAD
	ix = 0.0 if locked else signf(_dead_zone(Input.get_axis("move_left", "move_right")))
	iy = 0.0 if locked else signf(_dead_zone(Input.get_axis("aim_up", "aim_down")))
	jump_buf = BUFFER if Input.is_action_just_pressed("jump") else jump_buf - dt
	attack_buf = BUFFER if Input.is_action_just_pressed("attack") else attack_buf - dt
	open_buf = BUFFER if Input.is_action_just_pressed("umbrella") else open_buf - dt
	dash_buf = BUFFER if Input.is_action_just_pressed("dash") else dash_buf - dt
	dash_wait -= dt
	iframes -= dt
	invuln -= dt
	combo_wait -= dt
	if combo_wait < 0.0:
		combo = 0


func _dead_zone(v: float) -> float:
	return v if absf(v) > 0.35 else 0.0


func go(s: S) -> void:
	state = s
	state_t = 0.0
	_phase = 0
	_tick = 0.0
	_hit_ids.clear()


func face(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	rig.scale.x = facing
	# Keep the umbrella where it is in the world, so it swings round to follow.
	umbrella.angle = wrapf(PI - umbrella.angle, -PI, PI)
	umbrella.angle_vel = -umbrella.angle_vel
	_hand.x = -_hand.x


# --------------------------------------------------------------------------- free movement

func _free(dt: float) -> void:
	var open := umbrella.open > 0.35 and not umbrella.flipped
	if ix != 0.0 and not (on_floor and open):
		face(int(ix))
	_walk_control(dt, SHIELD_WALK if (open and on_floor) else 1.0)
	_umbrella_control()
	_aim_free()
	_try_jump()

	if state != S.FREE:
		return
	if dash_buf > 0.0 and _try_dash():
		return
	if attack_buf > 0.0:
		_start_attack()
		return
	if on_floor and Input.is_action_pressed("eat") and food >= HEAL_COST and hp < MAX_HP and not open:
		go(S.EAT)


func _walk_control(dt: float, scale := 1.0) -> void:
	var goal := ix * RUN * scale
	if on_floor:
		velocity.x = move_toward(velocity.x, goal, (ACCEL if ix != 0.0 else STOP) * dt)
	elif umbrella.area() < 0.3:
		velocity.x = move_toward(velocity.x, goal, (AIR_ACCEL if ix != 0.0 else 420.0) * dt)
	elif ix == 0.0:  # Let go and the glide settles into a hover.
		velocity.x = move_toward(velocity.x, 0.0, 90.0 * dt)
	elif velocity.x * ix < 60.0:
		velocity.x += ix * 320.0 * dt


func _umbrella_control() -> void:
	if umbrella.flipped:
		if open_buf > 0.0:
			open_buf = 0.0
			go(S.FLIPBACK)
		return
	var held := Input.is_action_pressed("umbrella")
	if open_buf > 0.0 and held:
		open_buf = 0.0
		umbrella.press_open()
		if not on_floor and iy > 0.0:
			umbrella.angle = PI / 2.0
			umbrella.angle_vel = 0.0
	elif held and not umbrella.wants_open:
		umbrella.press_open()
	elif not held and umbrella.wants_open:
		umbrella.release()
		if umbrella.tension > 0:
			_snap_power = umbrella.tension
			_snap_sharp = _since_parry < 0.9
			umbrella.tension = 0
			go(S.SNAP)
		else:
			Game.sfx("close", -8.0)


func _aim_free() -> void:
	var a := -125.0
	if iy <= 0.0 or on_floor:
		_braking = false
	if umbrella.wants_open:
		umbrella.stiff_aim = 1500.0
		if on_floor:
			a = -14.0
			if iy < 0.0:
				a = -90.0 if ix == 0.0 else -52.0
		elif iy > 0.0 and not _braking:
			a = 90.0
		else:
			a = -90.0
			if ix != 0.0:
				a = -62.0 if int(ix) == facing else -118.0
	elif umbrella.flipped:
		a = -70.0
	elif not on_floor:
		a = -140.0 if velocity.y < 0.0 else -112.0
	elif absf(velocity.x) > 30.0:
		a = -146.0 + sin(_walk * 2.0) * 5.0
	umbrella.aim = deg_to_rad(a)


func _try_jump() -> void:
	if jump_buf > 0.0 and coyote > 0.0:
		if on_floor and iy > 0.0 and _on_one_way():
			position.y += 2.0
			jump_buf = 0.0
			return
		jump_buf = 0.0
		coyote = 0.0
		velocity.y = -JUMP
		_jumping = true
		_squash_vel += Vector2(-5.0, 8.0)
		Game.sfx("jump", -7.0)
		Game.fx.dust(global_position, 4)


func _on_one_way() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c is Solid and c.one_way:
			return true
	return false


func _try_dash() -> bool:
	if dash_wait > 0.0 or (not on_floor and not air_dash):
		return false
	dash_buf = 0.0
	umbrella.release()
	if not on_floor and iy > 0.0:
		go(S.DIVE)
		velocity = Vector2(ix * 70.0, DIVE_START)
		umbrella.angle = PI / 2.0
		umbrella.aim = PI / 2.0
		Game.sfx("dash", -4.0)
		return true
	if ix != 0.0:
		face(int(ix))
	air_dash = false
	dash_wait = 0.42
	iframes = DASH_TIME + 0.03
	velocity = Vector2(facing * DASH_SPEED, 0.0)
	_squash = Vector2(1.35, 0.7)
	Game.sfx("dash", -3.0)
	Game.fx.dust(global_position, 6, Vector2(-facing * 70, -20))
	go(S.DASH)
	return true


# --------------------------------------------------------------------------- air

func _air(dt: float) -> void:
	var g := GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
	if state == S.DASH or state == S.FINISH or state == S.REST:
		g = 0.0
	elif state == S.DIVE:
		g = DIVE_ACCEL
	elif not on_floor and absf(velocity.y) < 45.0 and Input.is_action_pressed("jump") and umbrella.area() < 0.3:
		g *= 0.55  # A little float at the top of a held jump.
	if state in [S.FREE, S.JAB, S.UP_STAB] and velocity.y < -120.0 and not Input.is_action_pressed("jump") and _jumping:
		velocity.y *= pow(0.0006, dt * 4.0)
	velocity.y += g * dt

	last_wind = Game.wind_at(center())
	umbrella.air_load = 0.0
	if state in [S.FINISH, S.REST, S.DASH]:
		return
	if umbrella.open > 0.12 and (not on_floor or last_wind != Vector2.ZERO):
		# Kicking upwards off a bloom, the canopy must not act as a brake.
		var ease := 1.0
		if velocity.y < 0.0 and last_wind == Vector2.ZERO:
			ease = 0.03 if aim_dir().y > 0.3 else 0.4
		velocity = umbrella.catch_air(velocity, last_wind, aim_dir(), dt, ease)
	if last_wind != Vector2.ZERO:  # A tiny body catches some wind too.
		var rel := last_wind - velocity
		velocity += rel - rel / (1.0 + 0.0042 * rel.length() * dt)
	var cap := DIVE_MAX if state == S.DIVE else MAX_FALL
	if velocity.y > cap:
		velocity.y = maxf(cap, velocity.y - 3000.0 * dt)
	_jumping = velocity.y < 0.0 and _jumping



func _land() -> void:
	var hard := clampf(_fall_speed / MAX_FALL, 0.0, 1.5)
	_squash = Vector2(1.0 + 0.35 * hard, 1.0 - 0.3 * hard)
	if state == S.DIVE:
		_dive_impact()
	elif hard > 0.25:
		Game.sfx("land", -10.0 + hard * 5.0)
		Game.fx.dust(global_position, int(3 + hard * 5))
	Game.burst(global_position, 16.0 + 14.0 * hard, 0.35 * hard, Vector2.DOWN)


func _on_bloom(strength: float) -> void:
	var dir := aim_dir()
	var at := canopy_center() + dir * 6.0
	var reach := 21.0 + 9.0 * strength
	var in_air := not on_floor
	Game.sfx("bloom_big" if strength > 1.45 else "bloom", -3.0 + minf(strength, 2.0) * 2.0)
	Game.burst(at, 34.0 + 20.0 * strength, strength, dir)
	Game.fx.bloom_ring(at, dir, reach, strength)
	_squash_vel += Vector2(6.0, -7.0) * strength
	var landed := false
	for foe in get_tree().get_nodes_in_group("hittable"):
		var p: Vector2 = foe.hit_circle(at, reach)
		if p != Vector2.INF:
			landed = true
			foe.take_hit({"damage": 2.0 * strength * strength, "poise": 9.0 * strength,
				"at": p, "dir": dir, "power": strength, "kind": "bloom"})
	if landed:
		Game.hitstop(0.03 + 0.03 * strength)
		Game.shake(0.12 * strength)
	if in_air and dir.y > 0.6:
		if bloom_jump or landed:
			velocity.y = -JUMP * clampf(0.92 * strength, 0.8, 1.35)
			bloom_jump = false
			_jumping = false
			Game.fx.dust(at + Vector2(0, 8), 6)
	else:
		# Push back along where it is aimed, not where it happens to be mid-swing.
		velocity -= to_world_dir(Vector2.from_angle(umbrella.aim)) * (55.0 if in_air else 40.0) * strength


func _on_flipped_out() -> void:
	Game.sfx("invert", 0.0)
	Game.shake(0.25)
	Game.fx.sparks(canopy_center(), aim_dir(), 8, Color("#fff2b0"))


# --------------------------------------------------------------------------- attacks

func _start_attack() -> void:
	attack_buf = 0.0
	if umbrella.flipped:
		go(S.FLIPBACK)
		return
	for foe in get_tree().get_nodes_in_group("hittable"):
		if foe.has_method("can_finish") and foe.can_finish(center()):
			_begin_finish(foe)
			return
	if umbrella.is_shield() and umbrella.wants_open:
		go(S.SPIN)
		return
	umbrella.release()
	if iy < 0.0:
		go(S.UP_STAB)
	elif iy > 0.0 and not on_floor:
		go(S.DOWN_STAB)
	else:
		if ix != 0.0:
			face(int(ix))
		go(S.JAB)
	Game.sfx("swing", -7.0 + combo)


## Hits everything along the umbrella once. Returns true if something was hit.
func _strike(damage: float, poise: float, radius: float, dir: Vector2, kind := "stab", power := 1.0) -> bool:
	var any := false
	var a := hand() + aim_dir() * 4.0
	var b := tip()
	for foe in get_tree().get_nodes_in_group("hittable"):
		if _hit_ids.has(foe):
			continue
		var p: Vector2 = foe.hit_segment(a, b, radius)
		if p == Vector2.INF:
			continue
		_hit_ids[foe] = true
		any = true
		foe.take_hit({"damage": damage, "poise": poise, "at": p, "dir": dir, "power": power, "kind": kind})
	if any:
		umbrella.jolt(5.0)
	return any


func _jab(dt: float) -> void:
	var j: Array = JABS[combo]
	var wind: float = j[0]
	var active: float = j[1]
	var recover: float = j[2]
	var reach: float = j[5]
	if combo == 2 and knows_long_thrust:
		reach += 13.0
	_walk_control(dt, 0.35 if on_floor else 0.9)
	umbrella.stiff_aim = 6000.0
	var lift := -16.0 if iy < 0.0 else 0.0
	if state_t < wind:
		umbrella.aim = deg_to_rad([-42.0, 34.0, -8.0][combo] + lift)
		umbrella.extend = -7.0
	elif state_t < wind + active:
		if _phase == 0:
			_phase = 1
			velocity.x += facing * [46.0, 46.0, 175.0][combo]
			umbrella.angle_vel = 0.0
			Game.fx.stab(self, [7.0, -7.0, 0.0][combo] + lift, reach + 26.0, combo == 2)
			if combo == 2:
				Game.sfx("swing", -2.0)
		umbrella.aim = deg_to_rad([7.0, -7.0, 0.0][combo] + lift)
		umbrella.angle = lerp_angle(umbrella.angle, umbrella.aim, 1.0 - pow(0.001, dt * 28.0))
		umbrella.extend = move_toward(umbrella.extend, reach, dt * 620.0)
		if _strike(j[3], j[4], 8.0, Vector2(facing, 0), "stab", 0.7 + combo * 0.3):
			Game.hitstop([0.035, 0.035, 0.075][combo])
			Game.shake([0.08, 0.08, 0.2][combo])
			velocity.x = -facing * [35.0, 35.0, 70.0][combo]
	else:
		umbrella.aim = deg_to_rad([10.0, -10.0, 0.0][combo] + lift)
		# Holding the button squeezes the spring for a coil shot.
		if Input.is_action_pressed("attack") and state_t > wind + active + 0.07:
			combo = 0
			go(S.COIL)
			return
		var done := state_t - wind - active
		if done > 0.03 and _cancel():
			return
		if done > recover * 0.35 and attack_buf > 0.0:
			combo = (combo + 1) % 3
			combo_wait = 0.5
			_start_attack()
			return
		if done > recover:
			combo = (combo + 1) % 3
			combo_wait = 0.3
			go(S.FREE)


## Lets a quick player leave an attack early to defend or move.
func _cancel() -> bool:
	if open_buf > 0.0:
		go(S.FREE)
		return true
	if dash_buf > 0.0 and _try_dash():
		return true
	if jump_buf > 0.0 and coyote > 0.0:
		go(S.FREE)
		return true
	return false


func _up_stab(dt: float) -> void:
	_walk_control(dt, 0.8)
	umbrella.stiff_aim = 6000.0
	umbrella.aim = deg_to_rad(-88.0)
	if state_t < 0.05:
		umbrella.extend = -6.0
	elif state_t < 0.15:
		if _phase == 0:
			_phase = 1
			Game.fx.stab(self, -88.0, 38.0, false)
		umbrella.extend = move_toward(umbrella.extend, 11.0, dt * 620.0)
		if _strike(5.0, 6.0, 9.0, Vector2.UP):
			Game.hitstop(0.04)
			Game.shake(0.1)
	elif _cancel():
		return
	elif state_t > 0.27 or (attack_buf > 0.0 and state_t > 0.2):
		go(S.FREE)


func _down_stab(dt: float) -> void:
	_walk_control(dt)
	umbrella.stiff_aim = 9000.0
	umbrella.aim = PI / 2.0
	umbrella.angle = lerp_angle(umbrella.angle, PI / 2.0, 1.0 - pow(0.001, dt * 20.0))
	if state_t < 0.3:
		umbrella.extend = move_toward(umbrella.extend, 5.0, dt * 500.0)
		if _phase == 0 and state_t > 0.03:
			_phase = 1
			Game.fx.stab(self, 90.0, 30.0, false)
		if state_t > 0.03 and _strike(4.0, 5.0, 10.0, Vector2.DOWN):
			_bounce(1.0)
			Game.hitstop(0.045)
			Game.shake(0.12)
			go(S.FREE)
			return
	if on_floor or state_t > 0.38 or (state_t > 0.12 and _cancel()):
		if state == S.DOWN_STAB:
			go(S.FREE)


func _bounce(strength: float) -> void:
	velocity.y = -290.0 * strength
	_jumping = false
	air_dash = true
	bloom_jump = true
	_squash_vel += Vector2(-4.0, 7.0)


func _coil(dt: float) -> void:
	_walk_control(dt, 0.4)
	if ix != 0.0:
		face(int(ix))
	coil = minf(1.0, state_t / COIL_TIME)
	umbrella.coil = coil
	umbrella.stiff_aim = 3000.0
	umbrella.aim = deg_to_rad((-22.0 if iy < 0.0 else 0.0) + randf_range(-3.0, 3.0) * coil)
	umbrella.extend = -9.0 * coil
	if coil >= 1.0 and _phase == 0:
		_phase = 1
		_flash = 0.7
		Game.sfx("tell", -4.0)
		Game.fx.sparks(tip(), Vector2.UP, 5, Color("#fff2b0"))
	if dash_buf > 0.0 and _try_dash():
		return
	_try_jump()
	if not Input.is_action_pressed("attack"):
		if coil >= 1.0:
			_lunge_burst = food > 0
			if _lunge_burst:
				food -= 1
			go(S.LUNGE)
			Game.sfx("dash", 0.0)
			Game.fx.stab(self, rad_to_deg(umbrella.aim), 52.0, true)
		else:
			go(S.FREE)


func _lunge(dt: float) -> void:
	umbrella.stiff_aim = 6000.0
	if state_t < 0.13:
		velocity = to_world_dir(Vector2.from_angle(umbrella.aim)) * 430.0
		umbrella.extend = move_toward(umbrella.extend, 12.0, dt * 800.0)
		_ghost(dt)
		if _strike(8.0, 10.0, 9.0, Vector2(facing, 0), "stab", 1.2):
			Game.hitstop(0.06)
			state_t = 0.13
	elif _phase == 0:
		_phase = 1
		if _lunge_burst:
			umbrella.open = 0.3
			umbrella.open_vel = 24.0
			umbrella.wants_open = true
			var at := tip()
			Game.sfx("bloom_big", 1.0)
			Game.fx.bloom_ring(at, aim_dir(), 42.0, 1.8)
			Game.burst(at, 80.0, 2.0, aim_dir())
			Game.shake(0.4)
			for foe in get_tree().get_nodes_in_group("hittable"):
				var p: Vector2 = foe.hit_circle(at, 34.0)
				if p != Vector2.INF:
					Game.hitstop(0.1)
					foe.take_hit({"damage": 15.0, "poise": 30.0, "at": p, "dir": Vector2(facing, -0.3), "power": 2.0, "kind": "burst"})
			velocity = Vector2(-facing * 200.0, -130.0)
		else:
			velocity.x *= 0.3
	else:
		_walk_control(dt, 0.3)
		if state_t > 0.32:
			umbrella.wants_open = false
		if state_t > 0.42 or (state_t > 0.24 and _cancel()):
			umbrella.wants_open = Input.is_action_pressed("umbrella")
			if state == S.LUNGE:
				go(S.FREE)


func _spin(dt: float) -> void:
	umbrella.spin_vel = 36.0
	umbrella.stiff_aim = 1800.0
	umbrella.aim = deg_to_rad(-20.0 if on_floor else -62.0)
	if iy > 0.0 and not on_floor:
		umbrella.aim = PI / 2.0
	velocity.x = move_toward(velocity.x, facing * 84.0 if ix == 0.0 else ix * 104.0, 900.0 * dt)
	if not on_floor and velocity.y > 28.0:
		velocity.y = move_toward(velocity.y, 28.0, 3000.0 * dt)
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.105
		_hit_ids.clear()
		Game.sfx("swing", -9.0, 0.15)
		var at := canopy_center()
		Game.burst(at, 34.0, 0.45, Vector2.ZERO)
		Game.fx.whirl(at, umbrella.canopy_radius() + 5.0)
		for foe in get_tree().get_nodes_in_group("hittable"):
			var p: Vector2 = foe.hit_circle(at, 21.0)
			if p != Vector2.INF:
				foe.take_hit({"damage": 2.5, "poise": 4.5, "at": p, "dir": Vector2(facing, -0.2), "power": 0.5, "kind": "spin"})
				Game.hitstop(0.018)
				Game.shake(0.05)
	var held := Input.is_action_pressed("attack")
	if state_t > 0.95 or (state_t > 0.42 and not held) or not Input.is_action_pressed("umbrella"):
		attack_buf = 0.0
		go(S.FREE)


func _snap(dt: float) -> void:
	_walk_control(dt, 0.2)
	umbrella.stiff_aim = 9000.0
	if _phase == 0:
		_phase = 1
		var power := _snap_power * (1.5 if _snap_sharp else 1.0)
		# Swing at whatever is closest, so a parried head gets hit even when it is up high.
		var aim_at := Vector2(facing, -0.1)
		var best := 78.0
		for foe in get_tree().get_nodes_in_group("hittable"):
			var p: Vector2 = foe.nearest_point(center())
			if p.distance_to(center()) < best:
				best = p.distance_to(center())
				aim_at = (p - center()).normalized()
		if absf(aim_at.x) > 0.2:
			face(int(signf(aim_at.x)))
		umbrella.aim = Vector2(aim_at.x * facing, aim_at.y).angle()
		umbrella.angle = umbrella.aim
		umbrella.open_vel = -26.0
		velocity = Vector2(aim_at.x * 210.0, minf(velocity.y, aim_at.y * 120.0))
		Game.sfx("close", 2.0)
		Game.sfx("hit_big" if power > 2.0 else "swing", -5.0)
		Game.fx.snap(center() + aim_at * 14.0, aim_at, 26.0 + 9.0 * power, power)
		Game.burst(center() + aim_at * 24.0, 40.0 + 12.0 * power, 0.5 * power, aim_at)
		for foe in get_tree().get_nodes_in_group("hittable"):
			var p: Vector2 = foe.hit_circle(center() + aim_at * 30.0, 24.0 + 4.0 * power)
			if p != Vector2.INF:
				Game.hitstop(0.05 + 0.025 * power)
				Game.shake(0.12 * power)
				foe.take_hit({"damage": 5.5 * power, "poise": 9.0 * power, "at": p, "dir": aim_at, "power": power * 0.6, "kind": "snap"})
	umbrella.extend = 8.0
	if state_t > 0.24 or (state_t > 0.1 and _cancel()):
		if state == S.SNAP:
			go(S.FREE)


func _flipback(dt: float) -> void:
	_walk_control(dt, 0.3)
	umbrella.stiff_aim = 9000.0
	if state_t < 0.1:
		umbrella.aim = deg_to_rad(-160.0)
	elif _phase == 0:
		_phase = 1
		umbrella.unflip()
		umbrella.angle = deg_to_rad(-60.0)
		umbrella.aim = deg_to_rad(4.0)
		velocity.x = facing * 150.0
		var at := center() + Vector2(facing * 24.0, -6.0)
		Game.sfx("bloom_big", 2.0)
		Game.fx.snap(center(), Vector2(facing, -0.15), 52.0, 3.4)
		Game.burst(at, 90.0, 1.8, Vector2(facing, -0.2))
		for foe in get_tree().get_nodes_in_group("hittable"):
			var p: Vector2 = foe.hit_circle(at, 34.0)
			if p != Vector2.INF:
				Game.hitstop(0.12)
				Game.shake(0.45)
				foe.take_hit({"damage": 14.0, "poise": 32.0, "at": p, "dir": Vector2(facing, -0.3), "power": 2.0, "kind": "flipback"})
	elif state_t > 0.34:
		go(S.FREE)


func _dash(dt: float) -> void:
	velocity = Vector2(facing * DASH_SPEED, 0.0)
	umbrella.aim = deg_to_rad(-172.0)
	umbrella.stiff_aim = 4000.0
	_ghost(dt)
	if state_t > DASH_TIME:
		velocity.x = facing * RUN * 1.15
		go(S.FREE)


func _dive(dt: float) -> void:
	velocity.x = move_toward(velocity.x, ix * 90.0, 500.0 * dt)
	umbrella.aim = PI / 2.0
	umbrella.stiff_aim = 9000.0
	umbrella.extend = 4.0
	_ghost(dt)
	if open_buf > 0.0:
		# Swing it overhead. The rushing air does the rest.
		open_buf = 0.0
		umbrella.angle = -PI / 2.0
		umbrella.aim = -PI / 2.0
		umbrella.angle_vel = 0.0
		umbrella.press_open()
		umbrella.open = maxf(umbrella.open, 0.14)
		_braking = true
		go(S.FREE)
		return
	if _strike(8.0, 14.0, 11.0, Vector2.DOWN, "stab", 1.4):
		_bounce(1.12)
		Game.hitstop(0.08)
		Game.shake(0.25)
		go(S.FREE)


func _dive_impact() -> void:
	Game.sfx("hit_big", -2.0)
	Game.shake(0.3)
	Game.fx.dust(global_position, 14)
	Game.fx.bloom_ring(global_position, Vector2.UP, 34.0, 1.0)
	Game.burst(global_position, 70.0, 1.4, Vector2.UP)
	for foe in get_tree().get_nodes_in_group("hittable"):
		var p: Vector2 = foe.hit_circle(global_position + Vector2(0, -6), 30.0)
		if p != Vector2.INF and not _hit_ids.has(foe):
			foe.take_hit({"damage": 5.0, "poise": 14.0, "at": p, "dir": Vector2.UP, "power": 1.2, "kind": "shock"})
	velocity = Vector2.ZERO
	go(S.FREE)


func _begin_finish(foe: Node2D) -> void:
	prey = foe
	go(S.FINISH)
	umbrella.release()
	invuln = 1.6
	foe.begin_finish()
	Game.sfx("dash", 0.0)


func _finish(_dt: float) -> void:
	var weak: Vector2 = prey.weak_point()
	var dir := signf(weak.x - global_position.x)
	umbrella.stiff_aim = 9000.0
	if _phase == 0:
		# Leap in.
		if dir != 0.0:
			face(int(dir))
		var goal := weak + Vector2(-facing * 27.0, 9.0)
		var left := maxf(0.02, 0.17 - state_t)
		velocity = (goal - global_position) / left * 0.6
		umbrella.aim = deg_to_rad(-6.0)
		umbrella.extend = -8.0
		if state_t > 0.17:
			_phase = 1
			velocity = Vector2.ZERO
			umbrella.extend = 13.0
			Game.sfx("hit_big", 1.0)
			Game.hitstop(0.16)
			Game.shake(0.3)
			Game.fx.stab(self, -6.0, 46.0, true)
			prey.take_hit({"damage": 12.0, "poise": 0.0, "at": weak, "dir": Vector2(facing, 0), "power": 1.0, "kind": "finish"})
	elif _phase == 1:
		velocity = Vector2.ZERO
		umbrella.extend = 13.0
		umbrella.coil = 1.0
		umbrella.aim = deg_to_rad(-6.0 + randf_range(-4.0, 4.0))
		if state_t > 0.46:
			_phase = 2
			umbrella.open = 0.3
			umbrella.open_vel = 30.0
			umbrella.wants_open = true
			Game.hitstop(0.14)
			Game.slow(0.45, 0.35)
			Game.shake(0.8)
			Game.sfx("bloom_big", 4.0)
			Game.sfx("parry", -3.0)
			Game.fx.bloom_ring(weak, Vector2(facing, 0), 70.0, 3.0)
			Game.fx.feathers(weak, Vector2(facing * 60, -90), 34)
			Game.burst(weak, 170.0, 3.0, Vector2(facing, -0.3))
			prey.take_hit({"damage": 34.0, "poise": 0.0, "at": weak, "dir": Vector2(facing, -0.4), "power": 3.0, "kind": "finish"})
			prey.end_finish()
			velocity = Vector2(-facing * 170.0, -250.0)
	else:
		velocity.y += GRAVITY_UP * _dt
		if state_t > 0.72:
			umbrella.wants_open = Input.is_action_pressed("umbrella")
			go(S.FREE)


# --------------------------------------------------------------------------- being hit

## Called by anything that attacks the duck.
## attack: dir (Vector2), damage (int), force (float), strain (float), at (Vector2)
## Returns "none", "dodge", "parry", "block" or "hit".
func receive(attack: Dictionary) -> String:
	if state == S.DEAD or state == S.FINISH or state == S.REST or invuln > 0.0:
		return "none"
	if iframes > 0.0:
		return "dodge"
	var dir: Vector2 = attack.dir.normalized()
	var force: float = attack.force
	if umbrella.is_shield() or umbrella.is_expanding():
		if aim_dir().dot(-dir) > 0.1:
			if umbrella.is_expanding():
				_parry(attack)
				return "parry"
			var gave_way := umbrella.absorb(force, attack.strain)
			velocity += Vector2(signf(dir.x) * 150.0, minf(0.0, dir.y * 60.0)) * force
			if on_floor:
				velocity.y = 0.0
			Game.sfx("block", 0.0)
			Game.hitstop(0.045)
			Game.shake(0.14 * force)
			Game.fx.sparks(attack.at, -dir, 6, Color("#ffd98a"))
			invuln = 0.12 if not gave_way else 0.35
			return "block"
	_take_damage(attack.damage, dir)
	return "hit"


func _parry(attack: Dictionary) -> void:
	umbrella.perfect()
	_since_parry = 0.0
	invuln = 0.4
	air_dash = true
	bloom_jump = true
	if not on_floor:
		velocity.y = minf(velocity.y, -120.0)
	_flash = 0.6
	Game.sfx("parry", 2.0, 0.02)
	Game.hitstop(0.12)
	Game.slow(0.24, 0.4)
	Game.shake(0.35)
	Game.fx.parry(attack.at)
	Game.burst(attack.at, 80.0, 1.6, aim_dir())


func _take_damage(amount: int, dir: Vector2) -> void:
	hp -= amount
	invuln = 1.15
	_flash = 1.0
	umbrella.release()
	umbrella.tension = 0
	velocity = Vector2((signf(dir.x) if dir.x != 0.0 else -facing) * 185.0, -185.0)
	_jumping = false
	_beak_open = 0.35
	Game.sfx("hurt", 0.0)
	Game.hitstop(0.13)
	Game.shake(0.5)
	Game.fx.feathers(center(), Vector2(velocity.x * 0.3, -60), 9, Color("#f8cc46"))
	if hp <= 0:
		go(S.DEAD)
		Game.slow(0.7, 0.3)
		died.emit()
	else:
		go(S.HURT)


func _hurt(_dt: float) -> void:
	umbrella.aim = deg_to_rad(-150.0)
	if state_t > 0.26:
		go(S.FREE)


func _eat(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, STOP * dt)
	umbrella.aim = deg_to_rad(-125.0)
	if not Input.is_action_pressed("eat") or not on_floor or dash_buf > 0.0:
		go(S.FREE)
		return
	_beak_open = 0.1 if fmod(state_t, 0.22) < 0.11 else 0.0
	if state_t > 0.75:
		food -= HEAL_COST
		hp = mini(MAX_HP, hp + 1)
		Game.sfx("heal", -3.0)
		Game.fx.sparks(center(), Vector2.UP, 10, Color("#ffe994"))
		go(S.FREE)


func rest() -> void:
	if state != S.FREE:
		return
	umbrella.release()
	respawn_at = global_position
	go(S.REST)


func _rest(_dt: float) -> void:
	velocity = Vector2.ZERO
	umbrella.aim = deg_to_rad(-168.0)
	if _phase == 0 and state_t > 0.5:
		_phase = 1
		hp = MAX_HP
		umbrella.stress = 0.0
		if umbrella.flipped:
			umbrella.unflip()
		Game.sfx("heal", -3.0)
	if state_t > 0.8 and (ix != 0.0 or jump_buf > 0.0 or attack_buf > 0.0):
		go(S.FREE)


func _dead(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 260.0 * dt)
	umbrella.aim = deg_to_rad(-185.0)


func revive() -> void:
	global_position = respawn_at
	velocity = Vector2.ZERO
	hp = MAX_HP
	food = 0  # That day's food is gone. The map and the moves are not.
	invuln = 1.0
	if umbrella.flipped:
		umbrella.unflip()
	go(S.FREE)


func feed(amount: int) -> void:
	food = mini(MAX_FOOD, food + amount)
	_beak_open = 0.14
	_squash_vel += Vector2(3.0, -4.0)
	Game.sfx("eat", -4.0, 0.1)


func learn_long_thrust() -> void:
	knows_long_thrust = true
	learned.emit("LONG THRUST")


# --------------------------------------------------------------------------- looks

func _ghost(dt: float) -> void:
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.028
		_ghosts.append({"p": global_position, "f": facing, "t": 0.16})


func _process(dt: float) -> void:
	_since_parry += dt
	var speed := absf(velocity.x)
	var before := _walk
	if on_floor and speed > 8.0:
		_walk += dt * speed * 0.15
		if int(_walk / PI) != int(before / PI):
			_step_side = 1 - _step_side
			Game.sfx("step", -6.0, 0.2)
			if speed > 90.0:
				Game.fx.dust(global_position, 1)
	else:
		_walk = lerpf(_walk, roundf(_walk / PI) * PI, minf(1.0, dt * 12.0))

	# The body squashes, the head trails and the whole duck swings under an open canopy.
	_squash_vel += ((Vector2.ONE - _squash) * 520.0 - _squash_vel * 24.0) * dt
	_squash += _squash_vel * dt
	_squash = _squash.clamp(Vector2(0.6, 0.6), Vector2(1.5, 1.5))
	var pull := Vector2(-velocity.x * facing * 0.012, -clampf(velocity.y, -300, 300) * 0.009)
	_head_vel += ((pull - _head) * 420.0 - _head_vel * 26.0) * dt
	_head += _head_vel * dt
	var hang := 0.0
	if not on_floor and umbrella.area() > 0.4 and umbrella.aim < 0.0:
		hang = clampf(velocity.x * facing * -0.0036, -0.7, 0.7)
	elif state == S.DASH or state == S.LUNGE:
		hang = 0.45
	elif state == S.DIVE:
		hang = 1.5
	elif on_floor:
		hang = clampf(velocity.x * facing * 0.0011, -0.15, 0.15)
	_swing_vel += ((hang - _swing) * 190.0 - _swing_vel * 13.0) * dt
	_swing += _swing_vel * dt

	var n := Vector2.from_angle(umbrella.angle)
	var goal := Vector2(1, -9) + n * Vector2(5.5, 5.0)
	if state == S.FREE and not umbrella.wants_open and on_floor:
		goal = Vector2(-1, -9)
	_hand = _hand.lerp(goal, 1.0 - pow(0.0001, dt * 4.0))
	umbrella.position = _hand

	_blink -= dt
	if _blink < -0.12:
		_blink = randf_range(1.2, 4.5)
	_beak_open -= dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	var m: ShaderMaterial = rig.material
	m.set_shader_parameter("flash_amount", _flash)
	var blinking := invuln > 0.0 and invuln < 1.05 and hp > 0 and state != S.FINISH and _since_parry > 0.6
	m.set_shader_parameter("fade", 0.45 if blinking and fmod(invuln, 0.12) < 0.06 else 1.0)
	for g in _ghosts:
		g.t -= dt
	_ghosts = _ghosts.filter(func(g): return g.t > 0.0)
	back.queue_redraw()
	front.queue_redraw()
	umbrella.queue_redraw()
	queue_redraw()


func _draw() -> void:
	for g in _ghosts:
		var a: float = g.t / 0.16
		draw_set_transform(g.p - global_position, 0.0, Vector2(g.f, 1))
		draw_texture(_tex.body, Vector2(-8, -14), Color(1.0, 0.75, 0.35, a * 0.4))
		draw_texture(_tex.head, Vector2(-1, -23), Color(1.0, 0.75, 0.35, a * 0.4))


func _part(node: Node2D, tex: Texture2D, at: Vector2, pivot: Vector2, rot := 0.0, scl := Vector2.ONE) -> void:
	node.draw_set_transform(at, rot, scl)
	node.draw_texture(tex, -pivot)


func _pose() -> Dictionary:
	var bob := absf(sin(_walk)) * (1.4 if on_floor else 0.0)
	var low := 0.0
	var turn := _swing + sin(_walk) * 0.07
	if state == S.REST:
		low = 3.0
	if state == S.DEAD:
		turn = -1.5 if on_floor else _swing + state_t * -6.0
		low = 2.0
	return {"at": Vector2(0, -8.0 - bob + low), "turn": turn}


func _draw_back() -> void:
	var p := _pose()
	var foot: Texture2D = _tex.foot
	if state != S.REST:
		for side in 2:
			var ph := _walk + side * PI
			var at := Vector2(-3.0 + side * 4.0, -3.0)
			var rot := 0.0
			if on_floor:
				at += Vector2(cos(ph) * minf(absf(velocity.x) * 0.045, 4.5), -maxf(0.0, sin(ph)) * minf(absf(velocity.x) * 0.03, 3.0))
			else:
				var pivot: Vector2 = p.at
				at = pivot + (at + Vector2(-1, 1 + side) - pivot).rotated(p.turn)
				rot = p.turn + 0.5
			if state != S.DEAD:
				_part(back, foot, at.round(), Vector2(1, 0), rot)
	var breathe := sin(Time.get_ticks_msec() * 0.004) * 0.025
	_part(back, _tex.body, p.at, Vector2(8, 6), p.turn, _squash * Vector2(1.0 - breathe, 1.0 + breathe))


func _draw_front() -> void:
	var p := _pose()
	var at: Vector2 = p.at
	var turn: float = p.turn
	var up := Vector2(0, -1).rotated(turn)
	var ahead := Vector2(1, 0).rotated(turn)
	var head: Vector2 = at + up * (10.0 * _squash.y) + ahead * 4.0 + _head
	var nod := turn * 0.45 + _head.y * 0.05
	if state == S.REST:
		head += Vector2(-1, 4)
		nod = 0.2
	var shut := _blink < 0.0 or state in [S.REST, S.DEAD, S.HURT] or (state == S.EAT)
	_part(front, _tex.head_blink if shut else _tex.head, head.round(), Vector2(5, 5), nod)
	var open_beak := _beak_open > 0.0
	_part(front, _tex.beak_open if open_beak else _tex.beak, (head + Vector2(5, 0).rotated(nod)).round(), Vector2(0, 0), nod)
	# The wing holds the umbrella.
	var shoulder := at + ahead * -1.0 + up * 2.0
	var reach := _hand - shoulder
	_part(front, _tex.wing, shoulder, Vector2(1, 2), reach.angle(), Vector2(clampf(reach.length() / 7.0, 0.7, 1.25), 1.0))
