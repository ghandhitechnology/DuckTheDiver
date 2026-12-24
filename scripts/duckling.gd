class_name Duckling
extends CharacterBody2D
## The hero: tiny, light and stubborn. `grown` turns on stage two, half grown: longer legs, a longer
## neck and a longer reach, but the same body to squeeze through gaps with.

signal learned(text: String, how: String)
signal died

enum S { FREE, SWING, THRUST, DOWN_STAB, COIL, LUNGE, SPIN, SNAP, FLIPBACK, DASH, DIVE, HURT, EAT, FINISH, REST, DEAD, TUG, GROW }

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
const RAIN_WALK := 0.74  ## The same with the umbrella overhead, where it catches less air.

# --- Combat
const MAX_HP := 5
const MAX_FOOD := 10
const HEAL_COST := 3
## Everything that goes along from room to room and into a saved game.
const CARRIED := ["hp", "food", "knows_long_thrust", "knows_tug", "grown"]
const COIL_TIME := 0.34

# --- Half grown. Everything else stays the way it was.
const GROWN_JUMP := 343.0
const GROWN_LIFT := 2.4  ## The umbrella finally has somebody the right size under it,
const GROWN_SLIP := 0.0098  ## and longer glides are what comes of it.
const GROWN_REACH := 2.0  ## Longer shaft in every swing and thrust. The wing adds a little more.
const GROWN_TALL := 2.6  ## How much higher the body sits on its new legs.
const GROW_TIME := 4.4

# --- Tug
const TUG_LENGTH := 25.0  ## From the wing to what the handle holds.
const TUG_RISE := 3.6  ## How quickly a steady pull builds up.
const TUG_YANK := 1.5  ## A jerk is worth this much more time than a steady pull.
const TUG_LEASH := 90.0  ## Further away than this it slips off.

## Every swing starts from wherever the last move left the umbrella, so linked swings are one
## unbroken motion.
##   from, to: degrees, 0 is forwards and -90 is up. `from` is only used if the umbrella is in
##             a place the swing can't start from.
##   way:      1 swings over the top and down, -1 swings low and up.
##   time:     seconds. The next swing can start after about 60% of it.
##   step:     how fast it carries the duck forwards.
const FALL := {"from": -128.0, "to": 66.0, "way": 1.0, "time": 0.21, "step": 165.0, "reach": 9.0,
	"damage": 4.0, "poise": 2.0, "power": 0.7, "stop": 0.028, "dir": Vector2(0.9, 0.35)}
const RISE := {"from": 70.0, "to": -136.0, "way": -1.0, "time": 0.21, "step": 165.0, "reach": 9.0,
	"damage": 4.0, "poise": 2.0, "power": 0.8, "stop": 0.028, "dir": Vector2(0.8, -0.6)}
## A somersault with the umbrella held out like the spoke of a wheel. Hits twice.
const WHEEL := {"from": -136.0, "to": 40.0, "way": 1.0, "time": 0.36, "step": 200.0, "reach": 10.0,
	"damage": 4.0, "poise": 2.5, "power": 0.9, "stop": 0.022, "dir": Vector2(1.0, -0.2), "wheel": true, "link": 0.76}
## Out of a dash: a low sweep that keeps all the speed.
const DASH_CUT := {"from": 176.0, "to": -62.0, "way": -1.0, "time": 0.24, "step": 290.0, "reach": 12.0,
	"damage": 6.0, "poise": 5.0, "power": 1.1, "stop": 0.04, "dir": Vector2(1.0, -0.3)}
## Up + Attack: a rising swing that takes the duck with it.
const LEAP_CUT := {"from": 100.0, "to": -112.0, "way": -1.0, "time": 0.27, "step": 70.0, "reach": 12.0,
	"damage": 5.0, "poise": 4.0, "power": 1.0, "stop": 0.035, "dir": Vector2(0.3, -1.0)}
const THRUST_TIME := 0.33
const LINK := 0.58  ## How much of a swing must play before the next one may start.

const ARM := 21.0  ## Attacks stop this far from what they hit.
const TOUCH_GRACE := 0.05  ## Brushing past an animal for less than this does nothing.

const SWIM := 62.0
const FLOAT_DEPTH := 7.0  ## How deep a floating duck sits.
const BOAT_DEPTH := -6.0

const BURN_FOOD := 1.25  ## Seeds a second that black rain and smog cost,
const BURN_EGG := 0.5  ## and eggs a second once there are none left.

const FLOAT_TIME := 1.1  ## Seconds of slow falling that air attacks can spend per jump.

@export var spawn_facing := 1

var state := S.FREE
var state_t := 0.0
var facing := 1
var hp := MAX_HP
var food := 4
var knows_long_thrust := false
var knows_tug := false
var grown := false:  ## Stage two: half grown.
	set(v):
		grown = v
		if is_node_ready():
			_fit()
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
var combo := 0  ## Which swing comes next.
var combo_wait := 0.0
var flow := 0.0  ## 0 to 1. Grows while you keep the fight moving. Makes swings and feet faster.
var sharp := 0.0  ## Seconds left in which a perfect dodge makes the next hit count for more.
var coil := 0.0
var last_wind := Vector2.ZERO
var prey: Node2D

# The tug
var _tugged: Node2D  ## What the umbrella's handle is hooked on.
var _tug_way := 1  ## Which side the duck pulls to.
var _tug_old_ix := 0  ## A direction that was already held when it hooked on.
var _tug_for := 0.0  ## Seconds it really pulled. Things that held on for long let go harder.
var _tug_air := 0.0
var _tug_noise := 0.0
var _was_ix := 0
var pull := 0.0  ## 0 to 1: how hard it is pulling.
var yank := 0.0  ## 1 right after a jerk, then it fades.

var dreaming := false  ## Asleep until something else ends the dream.
var waking := 0.0  ## 0 to 1 while it grows: legs that are suddenly too long.

var _hit_ids := {}
var _tick := 0.0
var _phase := 0
var _fall_speed := 0.0
var _snap_power := 0
var _snap_sharp := false
var _cut := FALL
var _u := 0.0  ## How far through the swing, 0 to 1.
var _turn_from := 0.0
var _turn := 0.0
var _dip := 0.0  ## Degrees the thrust points down.
var _whip := 0.0  ## Part of the swing spent whipping back to where it can start.
var _hit_landed := false
var _slipped := false
var _float_left := FLOAT_TIME
var _can_leap := true
var _flow_wait := 0.0
var _floor_y := 0.0
var _lunge_burst := false
var _jumping := false
var _since_parry := 9.0
var _safe := 0.0  ## Seconds in which touching an animal does nothing, after bouncing off it and so on.
var _touch_for := 0.0
var _braking := false  ## Opened out of a dive: stay overhead until Down is let go.

# Water, poison and the black rain (swamp_room.gd sets the last two)
var afloat := false
var rained_on := false  ## It rains here, or will in a moment: an open umbrella goes up by itself.
var burning := 0  ## 1 is rain on its back, 2 is smog. Food goes first, then eggs.
var spring := 1.0  ## Set by whatever you bounce off, for the next bounce only.
var boating := false  ## Sitting in the upside-down umbrella.
var sick := 0.0  ## 0 to 1, for looks: how poisoned it is right now.
var _toxin := 0.0  ## Every time this reaches 1 it costs a seed, or an egg if there are none.
var _water: Sewer
var _wade_off := 0.0  ## After a jump the water lets go for a moment.

# Looks. The body itself is in duck_body.gd.
var _flash := 0.0
var _drift := 0.0
var _hurt_for := 0.0  ## Seconds left of flickering after being hit.
var _hand := Vector2(-1, -9)
var _ghosts: Array[Dictionary] = []

@onready var rig: CanvasGroup = $Rig
@onready var body: DuckBody = $Rig/Back
@onready var umbrella: Umbrella = $Rig/Umbrella

var trail := Trail.new()
var aura := FriendGlow.new(func() -> Array: return [[center(), 46.0 if grown else 40.0]])
var box := CounterBox.new()  ## Feels radiation, and clicks once the duck has found the counter.


func _ready() -> void:
	Game.player = self
	add_to_group("player")
	facing = spawn_facing
	respawn_at = global_position
	body.setup(self, $Rig/Front)
	add_child(trail)
	box.duck = self
	add_child(box)
	add_child(aura)
	var inside := Node2D.new()
	rig.add_child(inside)
	rig.move_child(inside, 0)
	inside.draw.connect(func(): inside.draw_set_transform(_hand); umbrella.draw_far_side(inside))
	umbrella.draw.connect(inside.queue_redraw)
	umbrella.bloomed.connect(_on_bloom)
	umbrella.flipped_out.connect(_on_flipped_out)
	rig.scale.x = facing
	_fit()


## Everything that depends on how grown it is.
func _fit() -> void:
	umbrella.lift = GROWN_LIFT if grown else Umbrella.LIFT
	umbrella.slip = GROWN_SLIP if grown else Umbrella.SLIP
	body.grow_to(1.0 if grown else 0.0, state != S.GROW)


func max_hp() -> int:
	return MAX_HP + (1 if grown else 0)


func jump_speed() -> float:
	return GROWN_JUMP if grown else JUMP


## How much higher the body sits than a duckling's.
func tall() -> float:
	return GROWN_TALL if grown else 0.0


# --------------------------------------------------------------------------- geometry

func center() -> Vector2:
	return global_position + Vector2(0, -10.0 - tall())


## Where the wing holds the umbrella, in facing space.
func hand_offset() -> Vector2:
	return _hand


func hand() -> Vector2:
	return global_position + Vector2(_hand.x * facing, _hand.y)


## How far its head has to come down to fit under a low ceiling. The body that bumps into things
## stayed as small as it was, so growing never closes a way.
func headroom_missing() -> float:
	if not grown or not on_floor:
		return 0.0
	var from := global_position + Vector2(facing * 2.0, -12.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, -15.0), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.collider.is_in_group("one_way") or (hit.collider is Solid and hit.collider.one_way):
		return 0.0
	return 15.0 - (from.y - hit.position.y)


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
	if Game.seg_dist(center(), a, b) < r + 6.5 or Game.seg_dist(center() + Vector2(2 * facing, -8.0 - tall()), a, b) < r + 4.5:
		return "body"
	return ""


# --------------------------------------------------------------------------- main loop

func _physics_process(dt: float) -> void:
	_read_input(dt)
	on_floor = is_on_floor()
	_feel_water(dt)
	if afloat:
		on_floor = true
	if on_floor:
		coyote = COYOTE
		_refresh_air()
	else:
		coyote -= dt
	state_t += dt
	sharp -= dt
	_flow_wait -= dt
	if _flow_wait < 0.0:
		flow = move_toward(flow, 0.0, dt * 0.3)
	umbrella.extend = move_toward(umbrella.extend, 0.0, dt * 130.0)
	umbrella.coil = 0.0
	umbrella.stiff_aim = 900.0

	match state:
		S.FREE: _free(dt)
		S.SWING: _swing(dt)
		S.THRUST: _thrust(dt)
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
		S.TUG: _tug(dt)
		S.GROW: _grow(dt)

	_air(dt)
	_fall_speed = velocity.y
	var was_on_floor := on_floor
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		_land()
	umbrella.step(dt)
	_hold_umbrella(dt)
	if _leaves_trail():
		trail.add(hand() + aim_dir() * 9.0, tip(), clampf(flow + (0.6 if sharp > 0.0 else 0.0), 0.0, 1.0))
	else:
		trail.cut()
	_feel_touch(dt)


func _read_input(dt: float) -> void:
	var locked := state == S.DEAD
	ix = 0.0 if locked else signf(_dead_zone(Input.get_axis("move_left", "move_right")))
	iy = 0.0 if locked else signf(_dead_zone(Input.get_axis("aim_up", "aim_down")))
	jump_buf = BUFFER if Input.is_action_just_pressed("jump") else jump_buf - dt
	attack_buf = BUFFER * 1.6 if Input.is_action_just_pressed("attack") else attack_buf - dt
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


func _refresh_air() -> void:
	air_dash = true
	bloom_jump = true
	_can_leap = true
	_float_left = FLOAT_TIME


## Rewards anything that keeps the fight moving.
func gain_flow(amount: float) -> void:
	flow = minf(1.0, flow + amount)
	_flow_wait = 1.5


func go(s: S) -> void:
	if state == S.TUG and s != S.TUG:
		_unhook(false)  # Whatever ends it, it always lets go.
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
	var overhead := open and on_floor and umbrella_goes_up()
	if ix != 0.0 and (boating or overhead or not (on_floor and open)):
		face(int(ix))
	_walk_control(dt, 1.0 if not (open and on_floor) else RAIN_WALK if overhead else SHIELD_WALK)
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
	if on_floor and Input.is_action_pressed("eat") and food >= HEAL_COST and hp < max_hp() and not open:
		go(S.EAT)


## Floating, drifting with the current, and whatever is in the water.
func _feel_water(dt: float) -> void:
	_wade_off -= dt
	var was := afloat
	afloat = false
	_water = null
	var foul := 0.0
	var at := global_position
	for w: Sewer in get_tree().get_nodes_in_group("sewer"):
		if not w.contains(at.x):
			continue
		var under := at.y - w.surface_at(at.x)
		if under > (-13.0 if boating else 1.0) and at.y < w.global_position.y + w.depth + 6.0:
			if w.deep and _wade_off <= 0.0:
				afloat = true
				_water = w
			if w.toxic and not boating:
				foul = maxf(foul, 1.5 if under > 3.0 else 0.8)
	for g: Gas in get_tree().get_nodes_in_group("gas"):
		foul = maxf(foul, g.thickness(center()) * 1.1)
	if burning > 0:
		foul = maxf(foul, 0.85)
	if burning > 0 and not state in [S.DEAD, S.REST]:
		sicken(dt * (BURN_FOOD if food > 0 else BURN_EGG))
	elif foul > 0.25 and not state in [S.DEAD, S.REST]:
		sicken(foul * dt)
	else:
		_toxin = maxf(0.0, _toxin - dt * 0.5)
	sick = move_toward(sick, clampf(foul, 0.0, 1.0), dt * (3.0 if foul > sick else 0.9))

	if boating and (not umbrella.wants_open or umbrella.flipped or (not afloat and _wade_off > 0.0)):
		boating = false
	elif not boating and afloat and umbrella.wants_open and umbrella.open > 0.4 and aim_dir().y > 0.75:
		boating = true
		_water.splash(at.x, 0.6)
	umbrella.boat = boating
	if afloat and not was and state == S.DIVE:
		go(S.FREE)


## Poison eats the food first, one seed at a time. An empty stomach costs an egg instead.
func sicken(amount: float) -> void:
	_toxin += amount
	if randf() < amount * 9.0:
		Game.fx.fumes(center(), 1)
	if _toxin < 1.0:
		return
	_toxin -= 1.0
	Game.fx.fumes(center(), 9)
	body.squash_vel += Vector2(5.0, -6.0)
	body.beak_open = 0.2
	Game.sfx("sizzle", -3.0, 0.08)
	if food > 0:
		food -= 1
		return
	hp -= 1
	_flash = 1.0
	_hurt_for = 0.8
	flow = 0.0
	Game.sfx("hurt", 0.0)
	Game.shake(0.3)
	if hp <= 0:
		umbrella.release()
		go(S.DEAD)
		Game.slow(0.7, 0.3)
		died.emit()


func _walk_control(dt: float, scale := 1.0) -> void:
	if afloat:
		var pull := _water.pull_at(global_position.x) * (1.0 if boating or _water.surge > 0.0 else 0.6)
		velocity.x = move_toward(velocity.x, pull + ix * SWIM * (0.8 if boating else 1.0), (260.0 + absf(pull) * 2.0) * dt)
		return
	var run := RUN * (1.0 + 0.14 * flow)
	var goal := ix * run * scale
	var fast := absf(velocity.x) > run and velocity.x * ix > 0.0
	if on_floor:
		var rate := ACCEL if ix != 0.0 else STOP
		velocity.x = move_toward(velocity.x, goal, (620.0 if fast else rate) * dt)
	elif umbrella.area() < 0.3:
		# Speed from a dash or a lunge carries on through the air.
		var rate := AIR_ACCEL if ix != 0.0 else 420.0
		velocity.x = move_toward(velocity.x, goal, (170.0 if fast else rate) * dt)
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
		if (afloat or not on_floor) and iy > 0.0:
			umbrella.angle = PI / 2.0
			umbrella.angle_vel = 0.0
	elif held and not umbrella.wants_open:
		umbrella.press_open()
	elif not held and umbrella.wants_open:
		umbrella.release()
		if umbrella.tension > 0:
			_let_go()
		else:
			Game.sfx("close", -8.0)


## Slams the umbrella shut with everything it has stored.
func _let_go() -> void:
	umbrella.release()
	_snap_power = umbrella.tension
	_snap_sharp = _since_parry < 0.9
	umbrella.tension = 0
	go(S.SNAP)


func _aim_free() -> void:
	var a := -125.0
	if iy <= 0.0 or on_floor:
		_braking = false
	if umbrella.wants_open:
		umbrella.stiff_aim = 1500.0 if umbrella.open > 0.7 else 7000.0
		if boating or (afloat and iy > 0.0):
			a = 90.0 + sin(_drift * 1.7) * 4.0
		elif on_floor:
			a = -14.0
			if umbrella_goes_up():
				umbrella.aim = deg_to_rad(-90.0 if ix == 0.0 else -83.0)
				return
			var warm := last_wind.y < -150.0 and absf(last_wind.x) < 40.0  # Standing on a grate, it reaches up.
			if iy < 0.0 or (warm and ix == 0.0):
				a = -90.0 if ix == 0.0 else -52.0
		elif iy > 0.0 and not _braking:
			a = 90.0
		else:
			a = -90.0
			if ix != 0.0:
				a = -74.0 if int(ix) == facing else -106.0
	elif umbrella.flipped:
		a = -70.0
	elif not on_floor:
		a = -140.0 if velocity.y < 0.0 else -112.0
	elif absf(velocity.x) > 30.0:
		a = -146.0 + sin(body.walk * 2.0) * 5.0
	umbrella.aim = deg_to_rad(a)


## In the rain you hold it over your head, unless something is about to charge at you.
func umbrella_goes_up() -> bool:
	if not rained_on or umbrella.flipped or boating:
		return false
	for foe in get_tree().get_nodes_in_group("touchy"):
		if foe.touch_hit().strike and absf(foe.global_position.y - global_position.y) < 60.0:
			var away: float = (foe.global_position.x - global_position.x) * facing
			if away > -10.0 and away < 120.0:
				return false
	return true


## True while the open umbrella is really over it. Held forwards, it leaves the back wet.
func under_umbrella() -> bool:
	return umbrella.open > 0.5 and not umbrella.flipped and not boating and aim_dir().y < -0.8


func _try_jump() -> void:
	if jump_buf > 0.0 and coyote > 0.0:
		if on_floor and iy > 0.0 and _on_one_way():
			position.y += 2.0
			jump_buf = 0.0
			return
		jump_buf = 0.0
		coyote = 0.0
		if afloat:
			_wade_off = 0.25
			_water.splash(global_position.x, 0.8)
			afloat = false
		velocity.y = -jump_speed()
		_jumping = true
		body.squash_vel += Vector2(-5.0, 8.0)
		Game.sfx("jump", -7.0)
		Game.fx.dust(global_position, 4)


func _on_one_way() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if (c is Solid and c.one_way) or (c is Node and c.is_in_group("one_way")):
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
	dash_wait = 0.34
	iframes = DASH_TIME + 0.03
	_safe = DASH_TIME + 0.08
	_slipped = false
	velocity = Vector2(facing * DASH_SPEED, 0.0)
	body.squash = Vector2(1.35, 0.7)
	Game.sfx("dash", -3.0)
	Game.noise(global_position, 170.0)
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
	if state == S.FREE and velocity.y < -120.0 and not Input.is_action_pressed("jump") and _jumping:
		velocity.y *= pow(0.0006, dt * 4.0)
	if not on_floor and velocity.y > -50.0 and _float_left > 0.0 and state in [S.SWING, S.THRUST]:
		_float_left -= dt  # Fighting in the air holds you there for a while.
		g *= 0.16
		velocity.y = minf(velocity.y, lerpf(velocity.y, 24.0, 1.0 - pow(0.001, dt * 3.0)))
	if afloat and state != S.DASH:
		var under := global_position.y - _water.surface_at(global_position.x)
		g = clampf(((BOAT_DEPTH if boating else FLOAT_DEPTH + tall()) - under) * 190.0 - velocity.y * 13.0, -1900.0, 1300.0)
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
	body.squash = Vector2(1.0 + 0.35 * hard, 1.0 - 0.3 * hard)
	if state == S.DIVE:
		_dive_impact()
	elif hard > 0.25:
		Game.sfx("land", -10.0 + hard * 5.0)
		Game.noise(global_position, 100.0 + 90.0 * hard)
		Game.fx.dust(global_position, int(3 + hard * 5))
	Game.burst(global_position, 16.0 + 14.0 * hard, 0.35 * hard, Vector2.DOWN)


func _on_bloom(strength: float) -> void:
	var dir := aim_dir()
	var at := canopy_center() + dir * 6.0
	var reach := 21.0 + 9.0 * strength
	var in_air := not on_floor
	Game.sfx("bloom_big" if strength > 1.45 else "bloom", -3.0 + minf(strength, 2.0) * 2.0)
	Game.burst(at, 34.0 + 20.0 * strength, strength, dir)
	Game.noise(at, 34.0)  # Cloth and air. You can open it near something that listens.
	Game.fx.bloom_ring(at, dir, reach, strength)
	body.squash_vel += Vector2(6.0, -7.0) * strength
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
			velocity.y = -jump_speed() * clampf(0.92 * strength, 0.8, 1.35)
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
	if umbrella.tension > 0 and umbrella.wants_open:
		_let_go()
		return
	if umbrella.is_shield() and umbrella.wants_open:
		go(S.SPIN)
		return
	var from_dash := state == S.DASH
	if ix != 0.0 and not from_dash:
		face(int(ix))
	umbrella.release()
	if iy > 0.0 and not on_floor:
		Game.sfx("swing", -6.0)
		go(S.DOWN_STAB)
	elif from_dash:
		combo = 1
		_begin_swing(DASH_CUT)
	elif iy < 0.0:
		combo = 2
		_begin_swing(LEAP_CUT if _can_leap else RISE)
		if _can_leap:
			_can_leap = false
			velocity.y = -285.0
			_jumping = false
			Game.fx.dust(global_position, 5)
	else:
		if combo == 3:
			go(S.THRUST)
			Game.sfx("swing", -4.0, 0.03, 0.8)
		else:
			_begin_swing([FALL, RISE, WHEEL][combo])
		combo = (combo + 1) % 4
	combo_wait = 0.75


func _begin_swing(kind: Dictionary) -> void:
	go(S.SWING)
	_cut = kind
	_u = 0.0
	_whip = 0.0
	_hit_landed = false
	_turn_from = umbrella.angle
	if kind == DASH_CUT:  # This one is meant to go right through.
		_safe = 0.34
	_turn = _way_round(_turn_from, deg_to_rad(kind.to), kind.way)
	if absf(_turn) < 2.3 or absf(_turn) > 5.3:
		_whip = 0.26
		_turn = _way_round(deg_to_rad(kind.from), deg_to_rad(kind.to), kind.way)
	if kind.has("wheel"):
		_turn += TAU * kind.way
		body.flip(1.0, 0.32)
		if on_floor:
			velocity.y = -118.0 if _target().y < 0.0 or _target().x > 60.0 else -70.0
			_jumping = false
	Game.noise(global_position, 200.0)
	# Each swing in a chain sounds a little higher than the last.
	Game.sfx("cut" if not kind.has("wheel") else "wheel", -7.0, 0.04, 0.92 + 0.09 * combo + 0.12 * flow)


static func _way_round(a: float, b: float, way: float) -> float:
	return wrapf(b - a, 0.0, TAU) if way > 0.0 else -wrapf(a - b, 0.0, TAU)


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


func _swing(dt: float) -> void:
	_u += dt * (1.0 + 0.25 * flow) / (_cut.time * (1.0 + _whip))
	_carry_forward(dt, _cut.step)
	var at: float
	var part := _u  # The swing itself, without the whip back.
	if _u < _whip:
		at = lerp_angle(_turn_from, deg_to_rad(_cut.from), smoothstep(0.0, 1.0, _u / _whip))
		part = 0.0
	else:
		part = clampf((_u - _whip) / (1.0 - _whip), 0.0, 1.0)
		var start := deg_to_rad(_cut.from) if _whip > 0.0 else _turn_from
		at = start + _turn * _ease(part, _cut.has("wheel"))
	umbrella.drive(at, dt)
	umbrella.extend = (_cut.reach + (GROWN_REACH if grown else 0.0)) * sqrt(sin(clampf(part * 1.05, 0.0, 1.0) * PI)) if part > 0.0 else 0.0

	if _cut.has("wheel") and part > 0.5 and _phase == 0:
		_phase = 1  # Second time round.
		_hit_ids.clear()
	if part > 0.06 and part < 0.9:
		var bonus := 1.7 if sharp > 0.0 else 1.0
		if _strike(_cut.damage * bonus, _cut.poise * bonus, 8.5, to_world_dir(_cut.dir).normalized(), "swing", _cut.power * bonus):
			_on_swing_hit(_cut.stop * (2.2 if bonus > 1.0 else 1.0), _cut.power * bonus)
			sharp = 0.0

	# You can always defend. Moving on needs the swing to have connected or be mostly done.
	if _cancel(_hit_landed or part > 0.45):
		return
	if attack_buf > 0.0 and part > _cut.get("link", LINK):
		_start_attack()
		return
	if _u >= 1.0:
		combo_wait = 0.42
		if Input.is_action_pressed("attack"):  # Holding squeezes the spring for a coil shot.
			combo = 0
			go(S.COIL)
		else:
			go(S.FREE)


## Fast through the middle with a long, soft end that the next swing can grow out of.
static func _ease(u: float, wheel := false) -> float:
	if wheel:
		return lerpf(u, 1.0 - pow(1.0 - u, 2.0), 0.5)
	return 1.0 - pow(1.0 - pow(u, 1.5), 2.6)


func _on_swing_hit(stop: float, power: float) -> void:
	_hit_landed = true
	# Landing a hit gives you your dash back, and keeps you up if you are in the air.
	dash_wait = 0.0
	air_dash = true
	if not on_floor and _float_left > 0.0:
		velocity.y = minf(velocity.y, -46.0)
	gain_flow(0.07)
	Game.hitstop(stop)
	Game.kick += aim_dir() * (1.2 + 1.6 * power)
	Game.shake(0.05 * power)


## The closest thing in front to hit, seen from the duck: x is how far ahead, y how far below.
func _target() -> Vector2:
	var best := Vector2(999.0, 0.0)
	for foe in get_tree().get_nodes_in_group("hittable"):
		var p: Vector2 = foe.nearest_point(center())
		if p != Vector2.INF and absf(p.y - center().y) < 90.0:
			var d := (p.x - global_position.x) * facing
			if d > -12.0 and d < best.x:
				best = Vector2(d, p.y - center().y)
	return best


## Attacks close the gap to what they are aimed at, then hold you at arm's length.
func _carry_forward(dt: float, step: float) -> void:
	var gap := _target().x
	var goal := step * (1.0 if gap < 100.0 else 0.45)
	if ix * facing > 0.0:
		goal = maxf(step, RUN * 0.9)
	elif ix * facing < 0.0:  # Backing off while still swinging forwards.
		goal = -RUN * 0.6
	if _cut != DASH_CUT and ix * facing >= 0.0:
		goal = _hold_back(goal, gap)
	var rate := 700.0 if velocity.x * facing > goal and goal > 0.0 else 1500.0
	velocity.x = move_toward(velocity.x, goal * facing, rate * dt)
	if _cut != DASH_CUT:
		velocity.x = facing * _hold_back(velocity.x * facing, gap)


## Brakes before an attack would run the duck into its target. Far too close, it steps back to
## arm's length, and once it is past the target nothing holds it.
func _hold_back(speed: float, gap: float) -> float:
	if gap < 3.0:
		return speed
	if gap < 13.0:
		return minf(speed, -85.0)
	return minf(speed, maxf(0.0, (gap - ARM - tall()) * 14.0))


## The end of a chain: a long lunge on the point, and the canopy pops open against the target.
func _thrust(dt: float) -> void:
	_u += dt * (1.0 + 0.25 * flow) / THRUST_TIME
	umbrella.stiff_aim = 9000.0
	var lift := -20.0 if iy < 0.0 else _dip
	umbrella.aim = deg_to_rad(lift)
	if _phase == 0:
		if state_t <= dt * 1.5:
			_u = 0.0
			_hit_landed = false
			_turn_from = umbrella.angle
			# Something small and low: point down at it.
			var low := _target()
			_dip = clampf(rad_to_deg(low.angle()), 0.0, 48.0) if low.x < 90.0 and low.x > 0.0 else 0.0
		umbrella.drive(lerp_angle(_turn_from, deg_to_rad(lift), smoothstep(0.0, 0.26, _u)), dt)
		umbrella.extend = -9.0 * smoothstep(0.0, 0.24, _u)
		velocity.x = move_toward(velocity.x, facing * 20.0, 1300.0 * dt)
		if _u > 0.26:
			_phase = 1
			umbrella.angle_vel = 0.0
			velocity.x = facing * 390.0
			if not on_floor:
				velocity.y = minf(velocity.y, -20.0)
			Game.sfx("dash", -4.0, 0.03, 1.15)
			Game.fx.stab(self, lift, 46.0 + (13.0 if knows_long_thrust else 0.0), true)
	else:
		umbrella.extend = move_toward(umbrella.extend, 16.0 + (13.0 if knows_long_thrust else 0.0) + (GROWN_REACH if grown else 0.0), dt * 900.0) if _u < 0.75 else umbrella.extend
		velocity.x = move_toward(velocity.x, facing * (60.0 if _hit_landed else 90.0), 1500.0 * dt)
		velocity.x = facing * _hold_back(velocity.x * facing, _target().x)
		if _u < 0.6:
			_ghost(dt)
		if _u < 0.7 and not _hit_landed:
			var bonus := 1.6 if sharp > 0.0 else 1.0
			if _strike(10.0 * bonus, 7.0 * bonus, 9.0, Vector2(facing, -0.15), "ender", 1.5 * bonus):
				sharp = 0.0
				_on_swing_hit(0.075, 1.6 * bonus)
				gain_flow(0.08)
				velocity.x = facing * 70.0
				umbrella.pop()
				Game.shake(0.22)
				Game.sfx("bloom", 0.0, 0.03, 1.2)
				Game.fx.bloom_ring(tip(), aim_dir(), 34.0, 1.3)
				Game.burst(tip(), 60.0, 1.3, aim_dir())
	if _cancel(_hit_landed or _u > 0.6):
		return
	if attack_buf > 0.0 and _u > 0.72:
		_start_attack()
	elif _u >= 1.0:
		if Input.is_action_pressed("attack"):
			go(S.COIL)
		else:
			go(S.FREE)


## Leaves an attack early to defend or move. Defending is always allowed.
func _cancel(may_jump := true) -> bool:
	if open_buf > 0.0:
		go(S.FREE)
		return true
	if dash_buf > 0.0 and _try_dash():
		return true
	if may_jump and jump_buf > 0.0 and coyote > 0.0:
		go(S.FREE)
		_try_jump()
		return true
	return false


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
			gain_flow(0.1)
			Game.hitstop(0.04)
			Game.kick += Vector2(0, 2.5)
			go(S.FREE)
			return
	if on_floor or state_t > 0.38 or (state_t > 0.12 and _cancel()):
		if state == S.DOWN_STAB:
			go(S.FREE)


func _bounce(strength: float) -> void:
	velocity.y = -290.0 * strength * spring
	spring = 1.0
	_safe = 0.3
	_jumping = false
	_refresh_air()
	combo = 2  # Straight into the wheel, if you want it.
	combo_wait = 0.9
	body.squash_vel += Vector2(-4.0, 7.0)
	body.flip(1.0, 0.42)


func _coil(dt: float) -> void:
	_walk_control(dt, 0.65)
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
			umbrella.open_vel = 19.0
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
				gain_flow(0.03)
				Game.hitstop(0.018)
				Game.shake(0.05)
	if state_t > 0.12 and dash_buf > 0.0 and _try_dash():
		return
	_try_jump()
	combo = 2
	combo_wait = 0.6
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
		_safe = 0.35
		# Swing at whatever is closest, so a parried head gets hit even when it is up high.
		var aim_at := Vector2(facing, -0.1)
		var best := 104.0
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
		# Zip across the gap, then tumble through.
		var rush := clampf((best - 24.0) / 0.1, 190.0, 460.0) if best < 104.0 else 210.0
		velocity = Vector2(aim_at.x * rush, minf(velocity.y, aim_at.y * 130.0))
		_ghost(1.0)
		body.flip(1.0, 0.34)
		combo = 1
		combo_wait = 0.9
		Game.sfx("close", 2.0)
		Game.sfx("hit_big" if power > 2.0 else "swing", -5.0)
		Game.fx.snap(center() + aim_at * 14.0, aim_at, 26.0 + 9.0 * power, power)
		Game.burst(center() + aim_at * 24.0, 40.0 + 12.0 * power, 0.5 * power, aim_at)
		for foe in get_tree().get_nodes_in_group("hittable"):
			var p: Vector2 = foe.hit_circle(center() + aim_at * 30.0, 24.0 + 4.0 * power)
			if p != Vector2.INF:
				Game.hitstop(0.04 + 0.022 * power)
				Game.shake(0.09 * power)
				Game.kick += aim_at * (2.0 + power)
				gain_flow(0.08 * power)
				_float_left = FLOAT_TIME
				foe.take_hit({"damage": 5.5 * power, "poise": 9.0 * power, "at": p, "dir": aim_at, "power": power * 0.6, "kind": "snap"})
	umbrella.extend = 8.0
	if state_t > 0.09 and attack_buf > 0.0:
		_start_attack()
	elif state_t > 0.24 or (state_t > 0.07 and _cancel()):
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
	if attack_buf > 0.0 and state_t > 0.03:
		velocity.x = facing * DASH_SPEED * 0.95
		iframes = maxf(iframes, 0.1)
		_start_attack()
	elif jump_buf > 0.0 and coyote > 0.0:  # A long, low leap.
		velocity.x = facing * 262.0
		go(S.FREE)
		_try_jump()
	elif open_buf > 0.0 or state_t > DASH_TIME:
		velocity.x = facing * 235.0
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
	velocity = Vector2(ix * RUN * 1.3, 0.0)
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
		var goal := weak + Vector2(-facing * (27.0 + tall()), 9.0 + tall())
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
			Game.fx.cut_mark(weak, Vector2(facing, 0), 34.0)
			prey.take_hit({"damage": 12.0, "poise": 0.0, "at": weak, "dir": Vector2(facing, 0), "power": 1.0, "kind": "finish"})
	elif _phase == 1:
		velocity = Vector2.ZERO
		umbrella.extend = 13.0
		umbrella.coil = 1.0
		umbrella.aim = deg_to_rad(-6.0 + randf_range(-4.0, 4.0))
		if state_t > 0.46:
			_phase = 2
			umbrella.open = 0.3
			umbrella.open_vel = 19.0  # Any faster and it would turn inside out.
			umbrella.wants_open = true
			Game.hitstop(0.14)
			Game.slow(0.45, 0.35)
			Game.shake(0.8)
			Game.sfx("bloom_big", 4.0)
			Game.sfx("parry", -3.0)
			Game.sfx("boom", 0.0)
			Game.impact(0.07)
			Game.fx.shock(weak, 330.0, 9.0, 0.6)
			Game.fx.rays(weak, 18, 170.0, Color("#ffe9b0"), 0.45)
			Game.fx.bloom_ring(weak, Vector2(facing, 0), 70.0, 3.0)
			Game.fx.feathers(weak, Vector2(facing * 60, -90), 34)
			Game.burst(weak, 170.0, 3.0, Vector2(facing, -0.3))
			prey.take_hit({"damage": 34.0, "poise": 0.0, "at": weak, "dir": Vector2(facing, -0.4), "power": 3.0, "kind": "finish"})
			prey.end_finish()
			velocity = Vector2(-facing * 170.0, -250.0)
			body.flip(-1.0, 0.5)  # The blast throws it into a backflip.
			gain_flow(0.3)
			_refresh_air()
	else:
		velocity.y += GRAVITY_UP * _dt
		if state_t > 0.66:
			umbrella.wants_open = Input.is_action_pressed("umbrella")
			go(S.FREE)


# --------------------------------------------------------------------------- being hit

## Called by anything that attacks the duck.
## attack: dir (Vector2), damage (int), force (float), strain (float), at (Vector2)
## Returns "none", "dodge", "parry", "block" or "hit".
func receive(attack: Dictionary) -> String:
	if state == S.DEAD or state == S.FINISH or state == S.REST or state == S.GROW or invuln > 0.0:
		return "none"
	if iframes > 0.0:
		_slip(attack.at)
		return "dodge"
	var dir: Vector2 = attack.dir.normalized()
	var force: float = attack.force
	if umbrella.is_shield() or umbrella.is_expanding():
		# While it is still opening it counts as facing where you point it, not where the
		# last swing happened to leave it.
		var pointed := to_world_dir(Vector2.from_angle(umbrella.aim))
		if aim_dir().dot(-dir) > 0.1 or (umbrella.is_expanding() and pointed.dot(-dir) > 0.0):
			if umbrella.is_expanding():
				umbrella.angle = lerp_angle(umbrella.angle, umbrella.aim, 0.8)
				_parry(attack)
				return "parry"
			var gave_way := umbrella.absorb(force, attack.strain)
			velocity += Vector2(signf(dir.x) * 150.0, minf(0.0, dir.y * 60.0)) * force
			if on_floor:
				velocity.y = 0.0
			Game.sfx("block", 0.0)
			Game.hitstop(0.03)
			Game.kick += dir * 3.0 * force
			Game.shake(0.08 * force)
			Game.fx.sparks(attack.at, -dir, 6, Color("#ffd98a"))
			invuln = 0.12 if not gave_way else 0.35
			_safe = 0.35
			return "block"
	_take_damage(attack.damage, dir)
	return "hit"


## Touching an animal hurts, whatever it is doing. This one rule covers mobs and bosses alike:
## anything in the group "touchy" needs
##   touch_at(at, r)   where it touches that circle, or Vector2.INF
##   touch_hit()       damage, force and strain, and strike: true while it charges. A charge can be
##                     parried, blocked and dodged like any other attack. dir is only needed when
##                     the hit does not come from the side.
##   touched(answer)   what came of it
## Dashing through, bouncing off and striking home are safe, and so is an animal that has lost
## its balance. An open umbrella pushes you away instead.
func _feel_touch(dt: float) -> void:
	_safe -= dt
	var near := false
	for foe in get_tree().get_nodes_in_group("touchy"):
		var at: Vector2 = foe.touch_at(center(), 5.0)
		var on_canopy := false
		if at == Vector2.INF and umbrella.is_shield():
			at = foe.touch_at(canopy_center(), umbrella.canopy_radius() * 0.55)
			on_canopy = at != Vector2.INF
		if at == Vector2.INF:
			continue
		var hit: Dictionary = foe.touch_hit()
		var away := signf(center().x - foe.nearest_point(center()).x)
		hit.at = at
		if not hit.has("dir"):  # Unless it comes from above, say.
			hit.dir = Vector2(away if away != 0.0 else float(-facing), 0.0)
		if not hit.strike:
			if _safe > 0.0 or iframes > 0.0 or invuln > 0.0 or umbrella.is_expanding() or state in [S.DASH, S.SNAP, S.LUNGE, S.SPIN, S.DIVE, S.FINISH, S.REST, S.DEAD, S.GROW]:
				continue
			if on_canopy or (umbrella.is_shield() and aim_dir().dot(-hit.dir) > 0.1):
				_safe = 0.25
				velocity.x = hit.dir.x * 190.0
				Game.sfx("block", -9.0, 0.06, 1.25)
				Game.fx.sparks(at, hit.dir, 3, Color("#ffd98a"))
				continue
			near = true
			_touch_for += dt
			if _touch_for < TOUCH_GRACE:
				continue
		var answer := receive(hit)
		if answer != "none" and answer != "dodge":
			_touch_for = 0.0
			foe.touched(answer)
			return
	if not near:
		_touch_for = 0.0


func _parry(attack: Dictionary) -> void:
	umbrella.perfect()
	_since_parry = 0.0
	invuln = 0.4
	_safe = 0.7
	_refresh_air()
	dash_wait = 0.0
	gain_flow(0.35)
	if not on_floor:
		velocity.y = minf(velocity.y, -120.0)
	_flash = 0.6
	Game.sfx("parry", 2.0, 0.02)
	Game.hitstop(0.1)
	Game.slow(0.42, 0.35)
	Game.shake(0.25)
	Game.kick -= attack.dir.normalized() * 4.0
	Game.fx.parry(attack.at)
	Game.burst(attack.at, 80.0, 1.6, aim_dir())


## Dashing through a strike at the last moment. Time stretches and the next hit is a big one.
func _slip(at: Vector2) -> void:
	if _slipped:
		return
	_slipped = true
	sharp = 1.1
	iframes = maxf(iframes, 0.12)
	_safe = 0.6  # Slipping past a strike takes you past the body too.
	dash_wait = 0.0
	gain_flow(0.25)
	_refresh_air()
	Game.slow(0.4, 0.3)
	Game.sfx("slip", -1.0, 0.02)
	Game.fx.slip(center(), at)


func _take_damage(amount: int, dir: Vector2) -> void:
	hp -= amount
	invuln = 1.15
	_hurt_for = 1.15
	flow = 0.0
	sharp = 0.0
	_flash = 1.0
	umbrella.release()
	umbrella.tension = 0
	velocity = Vector2((signf(dir.x) if dir.x != 0.0 else -facing) * 185.0, -185.0)
	_jumping = false
	body.beak_open = 0.35
	Game.sfx("hurt", 0.0)
	Game.hitstop(0.13)
	Game.shake(0.5)
	Game.fx.feathers(center(), Vector2(velocity.x * 0.3, -60), 9, DuckBody.SKIN)
	if hp <= 0:
		go(S.DEAD)
		Game.slow(0.7, 0.3)
		died.emit()
	else:
		go(S.HURT)


# --------------------------------------------------------------------------- the tug

## Hooks the umbrella's handle on something, to pull it. The thing needs:
##   tug_point()          where the handle holds on. It may move while you pull
##   tug_step(dt, pull)   pull from 0 to 1 is how hard the duck strains. A jerk counts as more time.
##                        True once it gives way
##   tug_end(gave_way)    let go of, or pulled loose
## and may have tug_way(), which side the duck pulls to: -1 or 1. Otherwise that is the side it is on.
func start_tug(thing: Node2D) -> void:
	if state != S.FREE or _tugged != null or umbrella.flipped:
		return
	umbrella.release()
	go(S.TUG)
	_tugged = thing
	_tug_way = int(signf(global_position.x - thing.tug_point().x))
	if thing.has_method("tug_way"):
		_tug_way = thing.tug_way()
	if _tug_way == 0:
		_tug_way = -facing
	_tug_old_ix = int(ix)
	_was_ix = int(ix)
	_tug_for = 0.0
	_tug_air = 0.0
	_tug_noise = 0.3
	pull = 0.0
	yank = 0.0
	face(-_tug_way)
	umbrella.hooking = true
	Game.sfx("swing", -10.0, 0.05, 1.2)


## Lets go of whatever it is pulling. Does nothing if it isn't pulling anything.
func drop_tug() -> void:
	if state == S.TUG:
		go(S.FREE)


func _unhook(gave_way: bool) -> void:
	var thing := _tugged
	_tugged = null
	umbrella.hooking = false
	umbrella.strain = 0.0
	pull = 0.0
	yank = 0.0
	if is_instance_valid(thing):
		thing.tug_end(gave_way)


## Leans back and pulls. Jumping, defending, hitting, walking towards it or losing the ground under
## its feet all let go at once, so nothing can ever hold the duck.
func _tug(dt: float) -> void:
	if _phase == 2:
		_tumble(dt)
		return
	if not is_instance_valid(_tugged):
		go(S.FREE)
		return
	var way := int(ix)
	if way != _tug_old_ix or state_t > 0.5:
		_tug_old_ix = 0
	_tug_air = 0.0 if on_floor else _tug_air + dt
	var at: Vector2 = _tugged.tug_point()
	if jump_buf > 0.0 or open_buf > 0.0 or attack_buf > 0.0 or _tug_air > 0.25 or hand().distance_to(at) > TUG_LEASH \
			or (way == -_tug_way and _tug_old_ix == 0):
		Game.sfx("cloth", -10.0, 0.1, 1.3)
		go(S.FREE)
		_free(dt)  # Whatever you pressed happens now, not one step later.
		return

	if _phase == 0 and umbrella.hook >= 1.0:
		_phase = 1
		Game.sfx("tink", -9.0, 0.05, 0.7)
		body.squash_vel += Vector2(4.0, -3.0)
	var away := way == _tug_way
	if (away and _was_ix != way) or dash_buf > 0.0:
		_jerk(1.0 if dash_buf <= 0.0 else 1.3)
	_was_ix = way
	pull = move_toward(pull, 1.0 if away else 0.0, dt * (TUG_RISE if away else 4.0))
	yank = move_toward(yank, 0.0, dt * 4.5)
	var force := clampf(maxf(pull, yank), 0.0, 1.0)
	umbrella.strain = force

	# Stand so far away that the umbrella is a straight line, plus what everything stretches.
	var rise := at.y - hand().y
	var across := sqrt(maxf(81.0, TUG_LENGTH * TUG_LENGTH - rise * rise))
	var slip := 2.2 * maxf(0.0, sin(body.walk * 2.0)) * pull  # The feet lose their grip and find it again.
	var goal := at.x + _tug_way * (across + absf(_hand.x) + 3.0 * pull + 6.0 * minf(yank, 1.0) - slip)
	velocity.x = move_toward(velocity.x, clampf((goal - global_position.x) * 16.0, -RUN, RUN), 2600.0 * dt)
	if _phase == 0:
		return

	_strain_sounds(dt, force)
	if force > 0.2:
		_tug_for += dt
	var gave: bool = _tugged.tug_step(dt * (1.0 + TUG_YANK * minf(yank, 1.0)), force)
	if gave and state == S.TUG and _tugged:
		_give_way(at)


## One hard pull with the whole body.
func _jerk(power: float) -> void:
	dash_buf = 0.0
	if yank > 0.55:  # The feet need a moment to find new hold.
		return
	yank = power
	body.squash_vel += Vector2(5.0, -4.0)
	body.beak_open = 0.1
	umbrella.jolt(4.0)
	Game.sfx("tug_grunt", -7.0, 0.1, 0.92 if grown else 1.1)
	Game.shake(0.05)
	Game.kick += Vector2(_tug_way * 0.8, 0.0)
	Game.fx.dust(global_position + Vector2(-_tug_way * 4.0, 0), 3, Vector2(-_tug_way * 50.0, -12))


func _strain_sounds(dt: float, force: float) -> void:
	_tug_noise -= dt * (0.35 + force)
	if force > 0.3 and randf() < dt * 14.0 * force:
		Game.fx.dust(global_position + Vector2(-_tug_way * 3.0, 0), 1, Vector2(-_tug_way * 34.0, -8))
	if _tug_noise > 0.0 or force < 0.3:
		return
	_tug_noise = randf_range(0.28, 0.5)
	match randi() % 3:
		0: Game.sfx("creak", -13.0, 0.1, 1.5 + 0.4 * force)
		1: Game.sfx("tug_grunt", -12.0, 0.12, 0.85 if grown else 1.0)
		2: Game.sfx("cloth", -14.0, 0.15, 0.7)


## It came loose. The longer it held, the further you tumble.
func _give_way(at: Vector2) -> void:
	var hard := clampf(_tug_for / 0.9, 0.25, 1.0)
	_unhook(true)
	if state != S.TUG:  # What it was tied to had other plans.
		return
	_phase = 2
	state_t = 0.0
	_safe = 0.4
	velocity = Vector2(_tug_way * lerpf(90.0, 205.0, hard), -lerpf(40.0, 165.0, hard))
	_jumping = false
	umbrella.jolt(14.0)
	Game.sfx("tug_snap", -2.0 - 5.0 * (1.0 - hard), 0.05, 1.25 - 0.25 * hard)
	Game.hitstop(0.05 + 0.07 * hard)
	Game.shake(0.08 + 0.2 * hard)
	Game.kick += Vector2(_tug_way * 4.0 * hard, -1.0)
	Game.fx.sparks(at, Vector2(_tug_way, -0.5), 6 + int(8 * hard), Color("#ffe3a0"))
	if hard > 0.5:
		body.flip(-1.0, 0.44)
		Game.fx.ring(at, 26.0)
		Game.fx.feathers(center(), Vector2(_tug_way * 30.0, -50), 3, DuckBody.SKIN)
	gain_flow(0.1)


## Rolls backwards, sits up and shakes itself. Anything you press ends it early.
func _tumble(dt: float) -> void:
	umbrella.aim = deg_to_rad(-150.0)
	if on_floor and state_t > 0.1:
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * dt)
	var wants := ix != 0.0 or attack_buf > 0.0
	if state_t > 0.1 and _cancel():
		return
	if state_t > 0.55 or (state_t > 0.3 and wants and on_floor):
		body.shake_off(0.6)
		Game.sfx("cloth", -8.0, 0.1, 1.5)
		go(S.FREE)


# --------------------------------------------------------------------------- growing up

## The down comes off, everything stretches, and there it stands on legs that are far too long.
func grow() -> void:
	if grown or state in [S.GROW, S.DEAD]:
		return
	umbrella.release()
	dreaming = false
	velocity = Vector2.ZERO
	go(S.GROW)
	Music.moment("grown")
	Game.sfx("cloth", -8.0, 0.1, 1.3)


func _grow(dt: float) -> void:
	umbrella.aim = deg_to_rad(-128.0)
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * dt)
	if _phase == 0:  # Something itches.
		body.itch = smoothstep(0.35, 1.15, state_t)
		_tick -= dt
		if _tick <= 0.0 and state_t > 0.4:
			_tick = lerpf(0.26, 0.07, body.itch)
			Game.fx.feathers(center() + Vector2(0, 2), Vector2(0, -22), 1, DuckBody.SKIN)
			Game.sfx("cloth", -16.0, 0.2, 1.7)
		if state_t > 1.3:
			_phase = 1
			_burst_out()
	elif _phase == 1:  # Stands there and can't believe how far down the floor is.
		waking = move_toward(waking, 1.0, dt * 3.0)
		if state_t > 2.15:
			_phase = 2
	elif _phase == 2:  # First steps.
		if state_t < 3.35:
			velocity.x = facing * 21.0
		elif state_t > 3.45:  # And one wobble.
			_phase = 3
			body.wobble(1.0)
			umbrella.angle_vel += 16.0
			Game.sfx("flap", -9.0, 0.05, 1.5)
			Game.fx.dust(global_position, 4)
	else:
		waking = move_toward(waking, 0.0, dt * 1.6)
	if state_t > GROW_TIME:
		body.itch = 0.0
		waking = 0.0
		body.shake_off(0.45)
		go(S.FREE)


func _burst_out() -> void:
	grown = true
	hp = max_hp()
	Game.done["grown"] = true
	body.itch = 0.0
	body.squash_vel += Vector2(-7.0, 10.0)
	Game.hitstop(0.09)
	Game.slow(0.8, 0.45)
	Game.shake(0.2)
	Game.sfx("grow_up", 0.0, 0.0)
	Game.sfx("bloom", -5.0, 0.03, 0.8)
	var at := center()
	Game.fx.ring(at, 40.0)
	Game.fx.rays(at, 10, 52.0, Color("#fff3d2"), 0.4)
	for i in 3:  # Down, in every direction, and it takes its time to land.
		Game.fx.feathers(at + Vector2(0, 4 - i * 5), Vector2(0, -34.0 - i * 22.0), 15, DuckBody.SKIN)
	Game.burst(at, 90.0, 0.9)
	get_tree().call_group("hud", "banner", "YOU HAVE GROWN", "YOU JUMP HIGHER, GLIDE FURTHER AND CARRY ONE MORE EGG")
	Game.save_game()


# --------------------------------------------------------------------------- hurt, fed and asleep

func _hurt(_dt: float) -> void:
	umbrella.aim = deg_to_rad(-150.0)
	if state_t > 0.24 or (state_t > 0.13 and _cancel()):
		if state == S.HURT:
			go(S.FREE)


func _eat(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, STOP * dt)
	umbrella.aim = deg_to_rad(-125.0)
	if not Input.is_action_pressed("eat") or not on_floor or dash_buf > 0.0:
		go(S.FREE)
		return
	body.beak_open = 0.1 if fmod(state_t, 0.22) < 0.11 else 0.0
	if state_t > 0.75:
		food -= HEAL_COST
		hp = mini(max_hp(), hp + 1)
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
		hp = max_hp()
		umbrella.stress = 0.0
		if umbrella.flipped:
			umbrella.unflip()
		Game.sfx("heal", -3.0)
		get_tree().call_group("mobs", "come_back")
		Game.save_game()
	if state_t > 0.8 and not dreaming and (ix != 0.0 or jump_buf > 0.0 or attack_buf > 0.0):
		go(S.FREE)


func _dead(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 260.0 * dt)
	umbrella.aim = deg_to_rad(-185.0)


func revive() -> void:
	global_position = respawn_at
	velocity = Vector2.ZERO
	hp = max_hp()
	food = 0  # That day's food is gone. The map and the moves are not.
	invuln = 1.0
	if umbrella.flipped:
		umbrella.unflip()
	get_tree().call_group("mobs", "come_back")
	go(S.FREE)


func feed(amount: int) -> void:
	food = mini(MAX_FOOD, food + amount)
	body.beak_open = 0.14
	body.squash_vel += Vector2(3.0, -4.0)
	Game.sfx("eat", -4.0, 0.1)


func learn_long_thrust() -> void:
	knows_long_thrust = true
	learned.emit("LONG THRUST", "THE THRUST THAT ENDS YOUR COMBO REACHES FURTHER")


func learn_tug() -> void:
	knows_tug = true
	learned.emit("TUG", "HOOK THE HANDLE ON SOMETHING WITH {up}, THEN PULL AWAY FROM IT. SHORT JERKS PULL HARDER")


# --------------------------------------------------------------------------- looks

func _ghost(dt: float) -> void:
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.028
		_ghosts.append({"p": body.snapshot(), "t": 0.16})


func _process(dt: float) -> void:
	_since_parry += dt
	_drift += dt
	_step_feet(dt)
	body.tick(dt)

	umbrella.position = _hand
	aura.strength = lerpf(0.45, 1.0, float(hp) / max_hp()) * (0.55 if rained_on else 1.0) if hp > 0 else 0.0  # In the rain its dry circle is light enough.

	_flash = maxf(0.0, _flash - dt * 7.0)
	var m: ShaderMaterial = rig.material
	var queasy := sick * (0.2 + 0.14 * sin(_drift * 9.0))
	m.set_shader_parameter("flash", Color.WHITE if _flash > queasy else Color("#8fd13c"))
	m.set_shader_parameter("flash_amount", maxf(_flash, queasy))
	_hurt_for -= dt
	var blinking := _hurt_for > 0.0 and state != S.HURT and hp > 0
	m.set_shader_parameter("fade", 0.45 if blinking and fmod(_hurt_for, 0.12) < 0.06 else 1.0)
	for g in _ghosts:
		g.t -= dt
	_ghosts = _ghosts.filter(func(g): return g.t > 0.0)
	umbrella.queue_redraw()
	queue_redraw()


func _hold_umbrella(dt: float) -> void:
	var n := Vector2.from_angle(umbrella.angle)
	# Swung low, it passes in front of the duck instead of through the ground.
	if on_floor:
		_floor_y = global_position.y
	umbrella.flat = 1.0
	var height := _floor_y - global_position.y
	if state in [S.SWING, S.SNAP, S.THRUST] and height > -1.0 and height < 30.0:
		umbrella.flat = lerpf(1.0, clampf((height + 15.0) / 42.0, 0.34, 1.0), smoothstep(0.0, 0.75, n.y))
	if state == S.SWING:  # Arm out straight, swinging around the body.
		var arm := 7.0 + tall() * 0.6
		_hand = _hand.lerp(Vector2(0.5, -10.0 - tall()) + n * Vector2(arm, arm * umbrella.flat), 1.0 - pow(0.0001, dt * 14.0))
		return
	if boating:  # Handle in the lap, canopy all around.
		_hand = _hand.lerp(Vector2(0, -7), 1.0 - pow(0.0001, dt * 5.0))
		umbrella.extend = -5.0
		return
	if state == S.TUG and is_instance_valid(_tugged):  # The wing is part of the line to what it pulls.
		var from := Vector2(-3.0 - 3.0 * pull, -9.5 - tall())
		var to: Vector2 = _tugged.tug_point() - global_position
		to.x *= facing
		var line := (to - from).normalized()
		_hand = _hand.lerp(from + line * (9.0 + 3.0 * maxf(pull, yank)), 1.0 - pow(0.0001, dt * 9.0))
		umbrella.hook_at = to - _hand
		umbrella.aim = (-umbrella.hook_at).angle()
		umbrella.stiff_aim = 9000.0
		return
	var goal := Vector2(1, -9.5) + n * Vector2(5.5, 5.0)
	if state == S.FREE and not umbrella.wants_open and on_floor:
		goal = Vector2(-1, -9)
	goal.y -= tall()
	_hand = _hand.lerp(goal, 1.0 - pow(0.0001, dt * 4.0))


func _leaves_trail() -> bool:
	match state:
		S.SWING: return _u > _whip
		S.THRUST: return _phase == 0
		S.SNAP: return state_t < 0.12
		S.DOWN_STAB, S.DIVE: return true
		S.FREE: return absf(umbrella.angle_vel) > 13.0 and umbrella.open < 0.3 and state_t < 0.12
	return false


func _step_feet(dt: float) -> void:
	var speed := absf(velocity.x)
	var before := body.walk
	if state == S.TUG and _phase < 2:  # Scrabbling on the spot.
		body.walk += dt * (5.0 * pull + 16.0 * yank)
	elif on_floor and speed > 8.0:
		body.walk += dt * speed * (0.3 if state == S.GROW else (0.12 if grown else 0.15))
		if int(body.walk / PI) != int(before / PI):
			Game.sfx("step", -6.0, 0.2)
			if speed > 90.0:  # Behind an open umbrella you walk slowly, and nothing hears you.
				Game.noise(global_position, 130.0)
				Game.fx.dust(global_position, 1)
	else:
		body.walk = lerpf(body.walk, roundf(body.walk / PI) * PI, minf(1.0, dt * 12.0))


func _draw() -> void:
	draw_set_transform(-global_position)
	for g in _ghosts:
		var p: PackedVector2Array = g.p
		var a: float = g.t / 0.16
		DuckBody.shape(self, p[0], p[1], p[2], p[3], Color(1.0, 0.93, 0.74, a * 0.32), body.stage)
