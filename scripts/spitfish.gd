class_name Spitfish
extends Mob
## A fish that has grown legs, and they are no use at all on land. It lives in any water, even in puddles hardly
## bigger than itself. Mostly you see two eyes that turn separately, and a ripple.
##
## When both eyes look at the same thing, that thing is about to get wet. It spits like an archerfish: a hard jet,
## very precise. Send it back with a perfect parry, stab down on its eyes, or open the umbrella right over it, and
## it lands on the bank, where it can only flop about.

enum M { LURK, AIM, GASP, DIVE, FLOP, BELLY }

const EYES_OUT := 9.0  ## How far its feet are below the surface in each case.
const FACE_OUT := 4.0
const HIDDEN := 27.0
const TOO_CLOSE := 54.0
const SETTLED := 0.44  ## From here on it won't change its aim any more,
const SPITS := 0.68  ## and here it spits.
const STARTLE := 0.26  ## How long it takes to notice that you are that close.
const FALL := 760.0

const SKIN := Color("#4b8474")
const SKIN_LIT := Color("#93c096")
const SKIN_DARK := Color("#234a4b")
const BELLY := Color("#e3cc92")
const SPOT := Color("#2e605b")
const LEG := Color("#ecb25e")
const LEG_BACK := Color("#a8743f")
const CHEEK := Color("#e08a5e")
const FAT: Array[float] = [6.6, 7.0, 5.6, 3.8, 2.2]  ## Thickness of the body from head to tail.
const GAP := 4.4

var water: MarshWater
var wet := true  ## In the water. Out of it, it is helpless.
var _depth := HIDDEN
var _goal_x := 0.0
var _wait := 1.5
var _near := 0.0
var _hop := 0.0
var _flying := 0.0  ## Seconds left of being thrown through the air.
var _landed := false
var _spit := Vector2.ZERO  ## Where the next jet goes.
var _swell := 0.0  ## Cheeks, 0 to 1.
var _mouth := 0.0  ## 0 shut, 1 wide open.
var _tries := 0
var _tempted := false  ## It likes the look of that claw in the water.
var _target := Vector2.ZERO

var _spine: PackedVector2Array = []
var _spine_was: PackedVector2Array = []
var _toes: Array[Rope] = []
var _eye: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]  ## Where each eye looks.
var _eye_at: Array[Vector2] = [Vector2.INF, Vector2.INF]  ## What each eye looks at. INF is nothing.
var _eye_wait: Array[float] = [0.0, 0.0]
var _lid := 0.0  ## 1 is shut.
var _blink := 2.0
var _drift := 0.0
var _ripples: Array[Vector2] = []  ## Place and age.
var _ripple_wait := 0.0
var _over := Node2D.new()


func _init() -> void:
	sight = 190.0


func _ready() -> void:
	kin = "spitfish"
	prey = ["wasp", "small"]
	_looks_up = 170.0
	fears = ["crab"]
	_wary = 200.0  # That wriggling claw can be seen from far away.
	max_hp = 14.0
	meals = 2
	bulk = 7.0
	hurt_r = 4.0
	super()
	motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
	collision_mask = 0
	_goal_x = global_position.x
	for i in FAT.size():
		_spine.append(global_position + Vector2(-i * GAP * facing, 0))
	_spine_was = _spine.duplicate()
	for i in 2:
		_toes.append(Rope.new(global_position, 15.0, 4))
	_over.z_as_relative = false
	_over.z_index = 16  # On top of the water.
	add_child(_over)
	_over.draw.connect(_draw_ripples)


func come_back() -> void:
	super()
	wet = true
	collision_mask = 0
	_depth = HIDDEN
	_wait = 1.5
	_swell = 0.0
	_goal_x = _home.x
	_ripples.clear()


# --------------------------------------------------------------------------- its water

func _find_water() -> void:
	var least := 70.0
	water = null
	for w: MarshWater in get_tree().get_nodes_in_group("water"):
		var x := global_position.x - w.global_position.x
		var off := absf(w.global_position.y - _home.y)
		if x > -6.0 and x < w.width + 6.0 and off < least:
			least = off
			water = w
	if water:
		roam = maxf(roam, water.width)


func surface() -> float:
	return PondLeftover.surface(water, global_position.x) if water else _home.y


func left_side() -> float:
	return water.global_position.x + minf(9.0, water.width * 0.3)


func right_side() -> float:
	return water.global_position.x + water.width - minf(9.0, water.width * 0.3)


## Nobody can see or touch it.
func is_under() -> bool:
	return wet and _depth > 15.0


func center() -> Vector2:
	if not wet or mood == M.BELLY:
		return global_position + Vector2(0, -6)
	return Vector2(global_position.x + facing * 3.0, minf(global_position.y - 11.0, surface() + 1.0))


func mouth() -> Vector2:
	return _spine[0] + Vector2(facing * 9.0, 1.0)


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	return Vector2.INF if is_under() else super(a, b, r)


func nearest_point(from: Vector2) -> Vector2:
	return Vector2.INF if is_under() else super(from)


func touch_at(at: Vector2, r: float) -> Vector2:
	return Vector2.INF if is_under() else super(at, r)


func can_be_hunted() -> bool:
	return super() and wet and mood == M.LURK


# --------------------------------------------------------------------------- hits

## A stab from above squeezes it out of the water like a bar of soap. Everything else only makes it dive.
func take_hit(hit: Dictionary) -> void:
	if dead or is_under():
		return
	var was_wet := wet
	super(hit)
	if dead or not was_wet:
		return
	if hit.dir.y > 0.6 or hit.kind in ["bloom", "snap", "flipback", "burst", "shock"]:
		throw_out(signf(Game.player.global_position.x - global_position.x))
	elif mood != M.BELLY:
		_dive()


func _on_hurt(_hit: Dictionary) -> void:
	Game.sfx_at("spit_gulp", center(), -5.0, 0.1, 1.25)
	_swell = 0.0
	_mouth = 1.0


func touched(answer: String) -> void:
	super(answer)
	if wet and not dead:
		if answer == "parry":
			throw_out(signf(Game.player.global_position.x - global_position.x))
		else:
			_dive()


## A bloom right over it does the same.
func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if dead:
		return
	if not wet:
		var d := center() - at
		if d.length() < radius:
			velocity += (d.normalized() + dir + Vector2(0, -0.5)) * power * (1.0 - d.length() / radius) * 110.0
		return
	var d := center() - at
	if is_under() or mood == M.BELLY:
		return
	if power > 0.5 and d.length() < radius * 0.85:
		throw_out(signf(Game.player.global_position.x - global_position.x) if Game.player else 1.0)


## Its own jet, sent back by the umbrella.
func jet_back() -> void:
	if dead or not wet:
		return
	global_position.y = minf(global_position.y, surface() + EYES_OUT)
	_flash = 0.8
	Game.hitstop(0.05)
	Game.shake(0.15)
	Game.sfx("spit_gulp", 0.0, 0.05, 0.9)
	throw_out(signf(Game.player.global_position.x - global_position.x))


## Out of the water and onto the bank, if there is one near enough. Otherwise it floats belly up for a while.
func throw_out(way: float) -> void:
	if dead or not wet:
		return
	_whim(W.NONE)
	charging = false
	helpless = true
	_swell = 0.0
	_mouth = 1.0
	Game.sfx_at("splash", center(), 0.0, 0.05)
	Game.fx.plumes(Vector2(global_position.x, surface()), 2, 9.0, 32.0)
	Game.fx.drops(center(), 12, 1.1)
	if water:
		water.splash(global_position.x, 1.0)
	var to := _bank(way if way != 0.0 else 1.0)
	if to == Vector2.INF:
		go(M.BELLY)
		velocity = Vector2.ZERO
		return
	wet = false
	_landed = false
	_flying = 0.62
	collision_mask = 0
	go(M.FLOP)
	velocity = (to - global_position) / _flying - Vector2(0, FALL * _flying * 0.5)
	Game.sfx_at("spit_gasp", center(), -4.0, 0.06)


## A dry place beside its water, first on the side it was thrown to.
func _bank(way: float) -> Vector2:
	if water == null:
		return Vector2.INF
	var space := get_world_2d().direct_space_state
	for side: float in [way, -way]:
		var edge := water.global_position.x + (water.width if side > 0.0 else 0.0)
		for out: float in [27.0, 18.0, 38.0]:
			var x := edge + side * out
			if absf(x - global_position.x) > 235.0:
				continue
			var ray := PhysicsRayQueryParameters2D.create(Vector2(x, surface() - 58.0), Vector2(x, surface() + 30.0), 1)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty() and hit.position.y > surface() - 50.0 and _water_at(hit.position + Vector2(0, 4)) == null:
				return hit.position
	return Vector2.INF


func _water_at(p: Vector2) -> MarshWater:
	for w: MarshWater in get_tree().get_nodes_in_group("water"):
		var x := p.x - w.global_position.x
		if x > 0.0 and x < w.width and p.y > w.global_position.y and p.y < w.global_position.y + w.depth:
			return w
	return null


func _on_death(hit: Dictionary) -> void:
	Game.sfx_at("spit_gasp", center(), -2.0, 0.05, 0.8)
	Game.fx.drops(center(), 14, 0.9)
	for i in 7:
		Game.fx.feathers(center(), hit.dir * 50.0 + Vector2(0, -40), 1, SKIN_LIT if i % 2 else BELLY)


# --------------------------------------------------------------------------- brain

func _act(dt: float) -> void:
	if water == null or not is_instance_valid(water):
		_find_water()
	_wait -= dt
	charging = false
	helpless = not wet or mood == M.BELLY
	_mouth = move_toward(_mouth, 0.0, dt * 3.0)
	_swell = move_toward(_swell, 0.0, dt * 2.0)
	if not wet:
		_flop(dt)
		_live(dt)  # Its stomach goes on counting.
		return
	var want := HIDDEN
	if _live(dt):
		want = _depth_now
	else:
		want = _alone_or_not(dt)
	_swim(dt, want)


var _depth_now := HIDDEN  ## What the whims ask for.


## Swims along under the surface, or drifts with its eyes out.
func _swim(dt: float, want: float) -> void:
	if water == null:
		velocity = Vector2.ZERO
		return
	global_position.x = clampf(global_position.x, left_side(), right_side())
	_goal_x = clampf(_goal_x, left_side(), right_side())
	_depth = lerpf(_depth, want, 1.0 - pow(0.001, dt * (2.4 if want > _depth else 1.3)))
	var way := _goal_x - global_position.x
	var fast := 34.0 if want < HIDDEN - 1.0 else 150.0
	fast *= vigour()
	velocity.x = lerpf(velocity.x, clampf(way * 4.0, -fast, fast), 1.0 - pow(0.001, dt * 1.4))
	if mood == M.LURK and whim == W.NONE and absf(velocity.x) > 12.0:
		facing = int(signf(velocity.x))
	var bob := sin(_time * 2.1) * 0.8 if want < HIDDEN - 1.0 else 0.0
	velocity.y = (surface() + _depth + bob - global_position.y) * 26.0
	if water is Sewer:  # A strong current takes it along.
		velocity.x += (water as Sewer).pull_at(global_position.x) * 0.35


## Minding the duck, or nothing in particular. Returns how deep it wants to be.
func _alone_or_not(dt: float) -> float:
	var duck := Game.player
	var seen := sees(_looks_up)
	var d := duck.center() - Vector2(global_position.x, surface()) if duck else Vector2.INF
	match mood:
		M.LURK:
			if not seen:
				return _idle(dt)
			_both_eyes(duck.center())
			_near = _near + dt if d.length() < TOO_CLOSE else 0.0
			if d.length() < TOO_CLOSE:
				if _near > STARTLE or _depth > EYES_OUT + 6.0:
					_dive()
				return HIDDEN if _depth > EYES_OUT + 6.0 else EYES_OUT
			look()
			if absf(d.x) > 150.0:
				_goal_x = global_position.x + signf(d.x) * 40.0
			elif absf(d.x) < 74.0:
				_goal_x = global_position.x - signf(d.x) * 40.0
			else:
				_goal_x = global_position.x
			if _wait <= 0.0 and _reel <= 0.0 and _depth < EYES_OUT + 3.0 and _can_hit(duck.center()) and my_turn():
				go(M.AIM)
				Game.sfx_at("spit_swell", center(), -4.0, 0.05)
			return EYES_OUT
		M.AIM:
			look()
			_both_eyes(duck.center() if duck else mouth())
			_goal_x = global_position.x
			if _puff_up(dt, duck.center(), _slowed(duck.velocity)):
				_spit_now()
				go(M.GASP)
			return FACE_OUT
		M.GASP:  # Out of breath. This is the moment for a stab.
			_mouth = 0.5 + 0.4 * sin(t * 16.0)
			if t > 0.62:
				_dive()
			return EYES_OUT - 1.0
		M.DIVE:
			if t < 0.7 or absf(_goal_x - global_position.x) > 12.0 and t < 2.2:
				return HIDDEN
			if t < 6.0 and seen and d.length() < TOO_CLOSE + 8.0:  # It waits until you are gone.
				if t > 1.5 and right_side() - left_side() > 130.0:
					_dive()
				return HIDDEN
			_wait = dice.randf_range(0.7, 1.3)
			go(M.LURK)
		M.BELLY:
			_mouth = 0.6
			_goal_x = global_position.x
			if t > 2.4:
				_dive()
			return 6.0
	return HIDDEN


## A glide is quick, but nobody can tell exactly where it will end.
func _slowed(v: Vector2) -> Vector2:
	return Vector2(clampf(v.x, -170.0, 170.0), clampf(v.y, -120.0, 110.0)) * 0.92


## Swells, and shows that it is about to spit. True at the moment it does. Where it aims is settled a
## quarter of a second before, so there is time to be somewhere else.
func _puff_up(dt: float, at: Vector2, moving := Vector2.ZERO) -> bool:
	_swell = smoothstep(0.05, 0.5, t if mood == M.AIM else _part_t)
	var now := t if mood == M.AIM else _part_t
	if now > SETTLED and now - dt <= SETTLED:
		_spit = PondJet.aim(mouth(), at, moving, SPITS - SETTLED)
		if mood == M.AIM:
			glint()
		else:
			_tell = 0.2
	return now > SPITS


func _spit_now() -> void:
	var j := PondJet.new()
	j.position = mouth()
	j.from = self
	j.velocity = _spit
	get_parent().add_child(j)
	_swell = 0.0
	_mouth = 0.7
	velocity.x -= signf(_spit.x) * 60.0
	Game.sfx_at("spit_jet", mouth(), 1.0, 0.05)
	Game.fx.spray(mouth(), _spit * 0.5, 7, 2.0)
	if water:
		water.poke(global_position.x, 34.0)


func _can_hit(at: Vector2) -> bool:
	return PondJet.clear(get_world_2d().direct_space_state, Vector2(global_position.x + facing * 11.0, surface() - 7.0), at)


## Gone. It comes up again somewhere else in the same water.
func _dive() -> void:
	if _depth < EYES_OUT + 8.0:
		Game.sfx_at("spit_dive", center(), -5.0, 0.1)
		if water:
			water.poke(global_position.x, 40.0)
	go(M.DIVE)
	_swell = 0.0
	if water == null:
		return
	var a := left_side()
	var b := right_side()
	var duck := Game.player
	var best := -1.0
	for i in 8:  # Far from the duck, and not where it just was.
		var x := dice.randf_range(a, b)
		if absf(x - global_position.x) < 50.0 and b - a > 130.0:
			continue
		var good := minf(absf(x - global_position.x), 90.0) + (minf(absf(x - duck.global_position.x), 110.0) if duck else 0.0)
		if good > best:
			best = good
			_goal_x = x


## Nobody about. It swims a little, looks a little, and never does either for long.
func _idle(_dt: float) -> float:
	var beat := fmod(_time + _home.x * 0.37, 9.5)
	if beat < 1.7:
		if absf(_goal_x - global_position.x) < 6.0 and beat < 0.2 and water:
			_goal_x = dice.randf_range(left_side(), right_side())
		return HIDDEN
	_goal_x = lerpf(_goal_x, global_position.x, 0.02)
	return EYES_OUT


# --------------------------------------------------------------------------- on land

func _flop(dt: float) -> void:
	velocity.y = minf(430.0, velocity.y + FALL * dt)
	_flying -= dt
	if _flying > 0.0:
		collision_mask = 0
		return
	collision_mask = 1
	if t > 0.7 and velocity.y > 0.0:
		var w := _water_at(global_position)
		if w:
			_plunge(w)
			return
	if t > 9.0 and water:  # Wherever it ended up: one great leap home.
		_leap_home()
		return
	if not is_on_floor():
		return
	if not _landed:
		_landed = true
		_hop = 0.35
		Game.sfx_at("spit_flop", global_position, 0.0, 0.05)
		Game.fx.drops(global_position, 8, 0.6)
		_squash = Vector2(1.5, 0.6)
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * dt)
	_hop -= dt
	if _hop > 0.0:
		return
	_hop = dice.randf_range(0.36, 0.62)
	Game.sfx_at("spit_flop", global_position, -4.0, 0.15, dice.randf_range(0.95, 1.2))
	Game.fx.drops(global_position, 3, 0.4)
	_squash = Vector2(0.75, 1.3)
	facing = -facing if dice.randf() < 0.6 else facing
	var home := signf(_middle_of_water() - global_position.x)
	if t < 2.7:  # It has no idea where it is.
		velocity = Vector2(dice.randf_range(-34, 34) + home * 6.0, dice.randf_range(-150, -100))
	else:
		velocity = Vector2(home * dice.randf_range(62, 92), dice.randf_range(-190, -150))
	for i in range(1, _spine.size()):
		_spine_was[i] = _spine[i] - Vector2(dice.randf_range(-1.5, 1.5), -2.4 if i % 2 else 1.8)
	for r in _toes:
		r.push(r.points.size() - 1, Vector2(dice.randf_range(-3, 3), -2.5))


func _middle_of_water() -> float:
	return water.global_position.x + water.width * 0.5 if water else _home.x


func _leap_home() -> void:
	var to := Vector2(clampf(global_position.x, left_side(), right_side()), water.global_position.y + 6.0)
	_flying = 0.7
	t = 0.75
	velocity = (to - global_position) / _flying - Vector2(0, FALL * _flying * 0.5)


func _plunge(w: MarshWater) -> void:
	wet = true
	water = w
	collision_mask = 0
	helpless = false
	_depth = global_position.y - surface()
	w.splash(global_position.x, 0.9)
	Game.fx.plume(Vector2(global_position.x, surface()), 26.0, 5.0)
	Game.sfx_at("spit_dive", center(), -2.0, 0.06)
	_dive()


# --------------------------------------------------------------------------- its own life

func _rest(_dt: float) -> void:
	_depth_now = EYES_OUT
	_goal_x = global_position.x + sin(_time * 0.3) * 6.0


## One eye on this, the other on that.
func _look_about(_dt: float) -> void:
	_depth_now = EYES_OUT - 1.0
	if _part == 0:
		_next_step(1)
		if water:
			_goal_x = dice.randf_range(left_side(), right_side())
	if whim_t < 1.2 and absf(_goal_x - global_position.x) > 30.0:
		_depth_now = HIDDEN


func _eat(dt: float) -> void:
	_depth_now = EYES_OUT + 1.0
	if food and is_instance_valid(food):
		_goal_x = food.global_position.x
		if absf(_goal_x - global_position.x) > 12.0:
			_depth_now = HIDDEN if whim_t < 1.6 else EYES_OUT
		elif _part_t > 0.7:
			_next_step(1)
			_mouth = 1.0
			Game.sfx_at("spit_gulp", center(), -10.0, 0.1, 1.2)
			if not food.nibble():
				_whim(W.REST)
				return
	if fmod(whim_t, 0.6) < dt and _depth < EYES_OUT + 4.0:
		_mouth = 0.6
		Game.fx.bubble(Vector2(global_position.x + facing * 8.0, surface()), Color("#bfe8dc"))
	if whim_t > (8.0 if food else 2.6):
		_whim(W.REST)


func _flee(_dt: float) -> void:
	_depth_now = HIDDEN
	if _part == 0 and water:
		_next_step(1)
		_goal_x = right_side() if is_instance_valid(rival) and rival.global_position.x < global_position.x else left_side()
	if whim_t > 4.5:
		_whim(W.REST)


## Both sides of its pond, and a good way beyond: it doesn't have to go there, only to aim there.
func _in_reach(what: Node2D) -> bool:
	if water == null or what.global_position.y > surface() + 6.0:
		return false
	var x := what.global_position.x
	var room := 110.0 if what is Mob else 60.0
	return x > water.global_position.x - room and x < water.global_position.x + water.width + room and what.global_position.y > surface() - 150.0


## Waits under a wasp, or a moth, until it has both eyes on it.
func _hunt(dt: float) -> void:
	var at: Vector2 = quarry.center() if quarry is Mob else quarry.global_position
	var moving: Vector2 = quarry.velocity if quarry is Mob else Vector2.ZERO
	var gap := at.x - global_position.x
	match _part:
		0:  # Under water, to a good place.
			_depth_now = HIDDEN if _part_t < 2.4 and (absf(gap) > 105.0 or absf(gap) < 26.0) else EYES_OUT
			_goal_x = at.x - (signf(gap) if gap != 0.0 else 1.0) * 62.0
			if absf(_goal_x - global_position.x) < 14.0 or _part_t > 1.4:
				_goal_x = global_position.x
				_depth_now = EYES_OUT
				if _depth < EYES_OUT + 2.0 and _part_t > 0.7:
					_next_step(1)
		1:  # Two eyes, one thought.
			_depth_now = EYES_OUT
			_goal_x = global_position.x
			_both_eyes(at)
			facing = int(signf(gap)) if gap != 0.0 else facing
			if _part_t > 0.75:
				if not _can_hit(at) or not _in_reach(quarry):
					_miss()
				else:
					_next_step(2)
					Game.sfx_at("spit_swell", center(), -9.0, 0.08, 1.15)
		2:
			_depth_now = FACE_OUT
			_both_eyes(at)
			facing = int(signf(gap)) if gap != 0.0 else facing
			if _puff_up(dt, at, moving):
				_spit_now()
				_next_step(3)
		3:  # Did it work?
			_depth_now = EYES_OUT
			_both_eyes(at)
			if quarry is Wasp and quarry.mood == Wasp.M.DIZZY:
				_next_step(4)
			elif _part_t > 0.8:
				_miss()
		4:  # Whatever falls into its water belongs to it.
			_goal_x = at.x
			_depth_now = HIDDEN
			_both_eyes(at)
			if not quarry is Wasp or quarry.mood != Wasp.M.DIZZY or _part_t > 4.0:
				_lost_it()
			elif quarry.swims_in == water and absf(gap) < 9.0:
				_next_step(5)
		5:
			_depth_now = FACE_OUT - 2.0
			_mouth = 1.0
			_goal_x = at.x
			if _part_t > 0.24:
				_gulp()


func _gulp() -> void:
	var meal := quarry as Wasp
	Game.sfx_at("spit_gulp", center(), -1.0, 0.05)
	Game.fx.ring(Vector2(global_position.x, surface()), 20.0)
	Game.fx.drops(Vector2(global_position.x, surface()), 10, 0.9)
	if water:
		water.splash(global_position.x, 0.6)
	if meal.doomed:
		bite(meal, 99.0, Vector2.UP, "gulp")
	else:  # Only just.
		meal.slip_away(self)
		_mouth = 1.0
		_lost_it()


func _miss() -> void:
	_tries += 1
	if _tries >= 3:
		_tries = 0
		_lost_it()
	else:
		_next_step(0)


## The jet knocked a moth or a beetle into the water.
func shot_down(what: Critter) -> void:
	what.eaten()
	_won(0.4)
	_whim(W.EAT)
	if water:
		_goal_x = what.global_position.x


## A claw in the water, and something that wriggles at its tip. Some fall for it. The others know what a crab is.
func _in_danger() -> bool:
	if is_instance_valid(hunter) and hunter is TinCrab and hunter._part != 1:
		return false  # It hasn't put its claw into the water yet.
	if not super():
		return false
	_tempted = dice.randf() < 0.55
	return true


func _guard(dt: float) -> void:
	if not rival.has_method("lure") or rival.quarry != self:
		_whim(W.NONE)
		return
	var tip: Vector2 = rival.lure()
	var gap := tip.x - global_position.x
	facing = int(signf(gap)) if absf(gap) > 3.0 else facing
	if _tempted:
		_eye_at = [tip, rival.center()]
		_goal_x = tip.x
		_depth_now = EYES_OUT if absf(gap) < 70.0 else HIDDEN
		if whim_t > 11.0:
			_whim(W.LOOK)
		return
	var at := rival.center()
	_both_eyes(at)
	match _part:
		0:
			_goal_x = tip.x - signf(gap) * 88.0 if absf(gap) < 60.0 or absf(gap) > 130.0 else global_position.x
			_depth_now = HIDDEN if absf(_goal_x - global_position.x) > 16.0 and _part_t < 2.0 else EYES_OUT
			if _part_t > 1.1 and _depth < EYES_OUT + 2.0:
				_goal_x = global_position.x
				if _can_hit(at):
					_next_step(1)
					Game.sfx_at("spit_swell", center(), -8.0, 0.08, 1.1)
				else:
					_whim(W.FLEE)
		1:
			_depth_now = FACE_OUT
			if _puff_up(dt, at):
				_spit_now()
				_next_step(2)
		2:
			_depth_now = EYES_OUT
			if _part_t > 1.3:
				_whim(W.LOOK)


func _sit_out(_dt: float) -> void:
	_depth_now = HIDDEN + 6.0
	if water:
		_goal_x = lerpf(_goal_x, _middle_of_water() + sin(_home.x) * water.width * 0.3, 0.01)


func is_dry() -> bool:  # The rain doesn't reach it down there.
	return is_under()


# --------------------------------------------------------------------------- looks

func _both_eyes(at: Vector2) -> void:
	_eye_at = [at, at]


func _process(dt: float) -> void:
	super(dt)
	if dead:
		_ripples.clear()
	else:
		_move_body(minf(dt, 0.04))
		_move_eyes(dt)
		_make_ripples(dt)
	_over.queue_redraw()


## A chain of round pieces. Everything it does goes through the head, the rest comes along.
func _move_body(dt: float) -> void:
	if dt <= 0.0:
		return
	var tilt := 0.0
	if not wet:
		tilt = clampf(velocity.y * 0.0022, -0.7, 0.7)
	elif mood == M.AIM or _swell > 0.1:
		tilt = -0.25
	var head := global_position + Vector2(facing * 6.0, -6.0).rotated(tilt * facing)
	if (_spine[0] - head).length() > 40.0:  # Just put back somewhere else.
		for i in _spine.size():
			_spine[i] = head - Vector2(facing * GAP * i, 0)
		_spine_was = _spine.duplicate()
	_spine[0] = head
	for i in range(1, _spine.size()):
		var v := (_spine[i] - _spine_was[i]) * exp(-(6.0 if wet else 2.0) * dt)
		_spine_was[i] = _spine[i]
		var weight := Vector2(0, 0.0 if wet else 620.0)
		var rest := _spine[i - 1] + Vector2(-facing * GAP, (i * 0.7 if not wet else 0.0))
		weight += (rest - _spine[i]) * (90.0 if wet else 130.0)
		if wet:
			weight.y += sin(_time * (5.0 + absf(velocity.x) * 0.09) - i * 1.1) * (26.0 + absf(velocity.x) * 2.2)
		_spine[i] += v + weight * dt * dt
	for n in 3:
		for i in range(1, _spine.size()):
			var d := _spine[i] - _spine[i - 1]
			var l := maxf(0.01, d.length())
			_spine[i] = _spine[i - 1] + d / l * clampf(l, GAP * 0.86, GAP)
			if not wet and _flying <= 0.0:
				_spine[i].y = minf(_spine[i].y, maxf(global_position.y, head.y) - FAT[i] * 0.7)
	for i in 2:
		var r := _toes[i]
		var ahead := float(facing) if i == 1 else -float(facing)  # One in front, one behind.
		var hip := _spine[2 - i] + Vector2(ahead * 2.0, FAT[2 - i] * 0.55)
		if (r.points[0] - hip).length() > 30.0:
			for k in r.points.size():
				r.points[k] = hip + Vector2(0, k * r.gap)
			r._was = r.points.duplicate()
		var kick := sin(_time * (17.0 if not wet else 7.0) + i * PI)
		if wet:
			r.push(3, Vector2(kick * 6.0, -2.0) * dt)
			r.tick(dt, hip, 60.0, 5.0)
		else:  # They stick out to both sides, and they kick, and it does no good.
			var high := -5.0 if _flying <= 0.0 else 6.0
			var foot := hip + Vector2(ahead * (12.0 + kick * 2.0), high + kick * 5.0)
			r.push(3, (foot - r.points[3]) * minf(1.0, dt * 5.0))
			r.push(1, Vector2(ahead * 7.0, -16.0) * dt)
			r.tick(dt, hip, 160.0, 7.0)
		if not wet and _flying <= 0.0 and is_on_floor():
			for k in range(1, 4):
				r.points[k].y = minf(r.points[k].y, global_position.y - 0.5)


func _move_eyes(dt: float) -> void:
	_blink -= dt
	if _blink < -0.13:
		_blink = dice.randf_range(1.4, 4.5)
	var shut := 0.0
	if whim == W.REST:
		shut = 0.55
	elif mood == M.BELLY:
		shut = 0.3
	_lid = move_toward(_lid, 1.0 if _blink < 0.0 and mood != M.AIM else shut, dt * 14.0)
	var busy := mood == M.AIM or whim in [W.HUNT, W.GUARD] or (mood == M.LURK and whim == W.NONE and sees(_looks_up))
	for i in 2:
		_eye_wait[i] -= dt
		if not wet:  # All over the place.
			_eye_at[i] = _eye_place(i) + Vector2.from_angle(_time * (7.0 + i * 3.1) + i * 2.0) * 40.0
		elif not busy and _eye_wait[i] < 0.0:
			_eye_wait[i] = dice.randf_range(0.7, 2.4)
			_eye_at[i] = _something_to_see(i)
		var to := _eye_at[i] - _eye_place(i) if _eye_at[i] != Vector2.INF else Vector2(facing, 0)
		if to.length() > 1.0:
			_eye[i] = _eye[i].lerp(to.normalized(), 1.0 - pow(0.001, dt * (3.4 if busy else 1.6)))


## Each eye picks for itself.
func _something_to_see(i: int) -> Vector2:
	var all: Array[Vector2] = []
	for n in get_tree().get_nodes_in_group("mobs"):
		if n is Mob and n != self and not n.dead and n.center().distance_to(global_position) < 190.0:
			all.append(n.center())
	for c: Critter in get_tree().get_nodes_in_group("small"):
		if c.there() and c.global_position.distance_to(global_position) < 130.0:
			all.append(c.global_position)
	if all.is_empty() or dice.randf() < 0.35:
		return _eye_place(i) + Vector2((1.0 if dice.randf() < 0.5 else -1.0) * 40.0, dice.randf_range(-34, 8))
	return all[dice.randi() % all.size()]


func _eye_place(i: int) -> Vector2:
	return _spine[0] + Vector2(facing * (3.0 - i * 6.0), -8.0)


## They always start exactly where it is.
func _make_ripples(dt: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		_ripples[i].y += dt
		if _ripples[i].y > 1.1:
			_ripples.remove_at(i)
	if not wet or water == null or not near_screen():
		return
	_ripple_wait -= dt
	var fast := absf(velocity.x)
	if _ripple_wait > 0.0:
		return
	_ripple_wait = 0.13 if fast > 40.0 else dice.randf_range(0.9, 1.5)
	_ripples.append(Vector2(global_position.x + signf(velocity.x) * (4.0 if fast > 40.0 else 0.0), 0.0))
	water.poke(global_position.x, -clampf(fast * 0.09, 4.0, 13.0))
	if is_under() and fast < 40.0 and dice.randf() < 0.5:
		Game.fx.bubble(Vector2(global_position.x + dice.randf_range(-3, 3), surface() - 0.5), Color("#bfe8dc"))


func _draw_ripples() -> void:
	if water == null or not is_instance_valid(water):
		return
	_over.draw_set_transform(-global_position)
	for r in _ripples:
		var f := r.y / 1.1
		var out := 5.0 + 20.0 * f
		var wide := roundf(7.0 * (1.0 - f)) + 1.0
		for side: float in [-1.0, 1.0]:
			var x := r.x + side * out
			if x < water.global_position.x + 1.0 or x > water.global_position.x + water.width - 1.0:
				continue
			var y := roundf(PondLeftover.surface(water, x))
			_over.draw_rect(Rect2(roundf(x - wide * 0.5), y - 1.0, wide, 1), Color("#f2ecc8", 0.85 * (1.0 - f)))
			_over.draw_rect(Rect2(roundf(x - wide * 0.5) + side, y + 1.0, wide, 1), Color("#12313a", 0.6 * (1.0 - f)))


func _draw_mob() -> void:
	art.draw_set_transform(-global_position, 0.0, Vector2.ONE)
	var p := _spine
	var up := Vector2(0, -1)
	var flipped := mood == M.BELLY
	_draw_leg(0, LEG_BACK)
	# Tail.
	var t0 := p[4]
	var back := (p[4] - p[3]).normalized()
	var side := back.orthogonal()
	var fan := 6.0 + sin(_time * 6.0) * 1.0
	art.draw_colored_polygon(PackedVector2Array([t0 - back, t0 + back * 8.0 + side * fan, t0 + back * 5.0, t0 + back * 8.0 - side * fan]), LEG_BACK.lerp(CHEEK, 0.35))
	art.draw_line(t0, t0 + back * 7.0 + side * (fan - 1.0), LEG, 1.0)
	art.draw_line(t0, t0 + back * 7.0 - side * (fan - 1.0), LEG, 1.0)
	# Back fin, like a broken comb.
	for i in 3:
		var root := p[1].lerp(p[3], i / 2.0) + up * (FAT[1 + i] - 1.0) * (-1.0 if flipped else 1.0)
		art.draw_line(root, root + Vector2(-facing * 3.0, (-5.0 + i) * (-1.0 if flipped else 1.0)), CHEEK.darkened(0.15), 2.0)
	for i in range(4, -1, -1):
		art.draw_circle(p[i], FAT[i] * lerpf(_squash.y, 1.0, 0.5), SKIN_DARK)
	for i in range(4, -1, -1):
		art.draw_circle(p[i] + up * 0.8, FAT[i] - 1.0, SKIN)
	for i in range(3, -1, -1):  # Belly and back.
		var down := Vector2(0, -1.0 if flipped else 1.0)
		art.draw_circle(p[i] + down * FAT[i] * 0.42, FAT[i] * 0.56, BELLY if i < 3 else BELLY.darkened(0.15))
		art.draw_line(p[i] - down * (FAT[i] - 1.5) + Vector2(-2, 0), p[i] - down * (FAT[i] - 1.5) + Vector2(2, 0), SKIN_LIT, 1.0)
	for i in range(1, 4):
		art.draw_rect(Rect2((p[i] + Vector2(-1, -2.5)).round(), Vector2(2, 2)), SPOT)
	_draw_leg(1, LEG)
	_draw_face(p[0], flipped)
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(_spine[0] - global_position + Vector2(facing * 12.0, -4.0))


func _draw_leg(i: int, color: Color) -> void:
	var r := _toes[i].points
	art.draw_line(r[0], r[1], color, 3.0)
	art.draw_line(r[1], r[2], color, 2.0)
	art.draw_line(r[2], r[3], color, 2.0)
	art.draw_rect(Rect2((r[1] - Vector2(1, 1)).round(), Vector2(3, 3)), color.lightened(0.12))
	var d := (r[3] - r[2]).normalized()  # Webbed, and far too big.
	var web := PackedVector2Array([r[3] - d, r[3] + d.rotated(-0.75) * 6.0, r[3] + d * 4.5, r[3] + d.rotated(0.75) * 6.0])
	art.draw_colored_polygon(web, color.lightened(0.1))


func _draw_face(h: Vector2, flipped: bool) -> void:
	var f := float(facing)
	# Cheeks.
	if _swell > 0.02:
		var r := 3.0 + 4.6 * _swell
		var c := h + Vector2(f * 3.0, 2.0)
		art.draw_circle(c, r + 1.0, SKIN_DARK)
		art.draw_circle(c, r, CHEEK.lerp(BELLY, 0.25))
		art.draw_rect(Rect2((c + Vector2(-1.0 + f, -r + 1.5)).round(), Vector2(2, 1)), Color("#fff1cf"))
	# A mouth that has never had a good day.
	var m := h + Vector2(f * 6.0, 2.0 if not flipped else -2.0)
	if _swell > 0.25:  # Lips like a spout.
		art.draw_rect(Rect2((m + Vector2(f * 2.0 - 1.5, -2)).round(), Vector2(3, 3)), CHEEK.darkened(0.25))
		art.draw_rect(Rect2((m + Vector2(f * 3.5 - 0.5, -1)).round(), Vector2(1, 1)), Color("#1a1016"))
	elif _mouth > 0.12:
		var r := 1.2 + 2.0 * _mouth
		art.draw_circle(m, r + 1.0, CHEEK.darkened(0.2))
		art.draw_circle(m, r, Color("#2a1218"))
	else:
		art.draw_line(m + Vector2(-f * 3.0, 1.5), m + Vector2(-f * 0.5, 0.0), SKIN_DARK, 1.0)
		art.draw_line(m + Vector2(-f * 0.5, 0.0), m + Vector2(f * 1.5, 1.5), SKIN_DARK, 1.0)
	if not wet:  # It isn't crying. It is a fish.
		var fall := fmod(_time * 1.6, 1.0)
		art.draw_rect(Rect2((h + Vector2(f * 5.0, -5.0 + fall * 9.0)).round(), Vector2(1, 2)), Color("#d8f2ea", 1.0 - fall))
	for i: int in [1, 0]:
		var e := _eye_place(i)
		if flipped:
			e = h + Vector2(f * (3.0 - i * 6.0), 7.0)
		e = e.round()
		art.draw_line(h + Vector2(f * (2.0 - i * 4.0), -4.0 if not flipped else 4.0), e, SKIN, 3.0)
		art.draw_circle(e, 3.9, SKIN_DARK)
		art.draw_circle(e, 3.0, Color("#fff6da") if i == 0 else Color("#eadfb8"))
		var look_to := (_eye[i] * 1.5).round()
		art.draw_rect(Rect2(e + look_to - Vector2(1, 1), Vector2(2, 2)), Color("#17131c"))
		if _lid > 0.05:
			art.draw_rect(Rect2(e + Vector2(-4, -4), Vector2(8, roundf(8.0 * _lid))), SKIN)
			art.draw_line(e + Vector2(-3, -4 + roundf(8.0 * _lid)), e + Vector2(3, -4 + roundf(8.0 * _lid)), SKIN_DARK, 1.0)
