class_name TinCrab
extends Mob
## A crab that lives in a food can, because there are no shells left. It lifts its claws, then
## charges. Parry it, or blow a gust of air under it, and it lands on its back.
##
## Left alone it looks for beetles, and fishes: one claw goes up, the tip of the other wriggles in the water
## like a worm. Its own back is soft where the can is open, and marsh wasps know that.

enum M { WANDER, RAISE, CHARGE, TIRED, ON_BACK }

const SPEED := 205.0
const LABELS: Array[Color] = [Color("#4f8f8a"), Color("#c9a04a"), Color("#7a6a9a")]
const SHELL := Color("#dd6a3a")
const SHELL_LIT := Color("#ffb070")
const SHELL_DARK := Color("#983c2c")

@export_range(0, 2) var label := 0

const REACH := 14.0  ## How far in front of it the tip of its claw hangs into the water.

var _wait := 0.6
var _roll := 0.0
var _dust := 0.0
var _bumped := false  ## One charge knocks over one animal.
var _bank_x := 0.0
var _stuck := 0.0
var _slow := 0.0  ## Seconds until it has noticed that the wasp is on its other side.
var _noise := 0.0
var _subject: Node2D  ## What it is curious about.

# Pose. All of these ease towards what it is doing.
var _tuck := 0.0  ## 1 is all the way inside its can.
var _tall := 1.0  ## Its eyes: 0 half shut, 1 as usual, 2 up on their toes.
var _side := 1.0  ## The way it faces, turning.
var _claws: Array[Vector2] = [Vector2(11, -7), Vector2(9, -4)]


func _ready() -> void:
	kin = "crab"
	prey = ["spitfish", "small"]
	fears = ["wasp"]
	max_hp = 26.0
	meals = 2
	super()


func _act(dt: float) -> void:
	_pose(dt)
	if _live(dt):
		charging = false
		helpless = false
		_roll = move_toward(_roll, 0.0, dt * 14.0)
		return
	velocity.y = minf(400.0, velocity.y + 900.0 * dt)
	_wait -= dt
	var floor_now := is_on_floor()
	charging = mood == M.CHARGE
	helpless = mood == M.ON_BACK
	if _reel > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 260.0 * dt)
	else:
		match mood:
			M.WANDER:
				var walking := fmod(_time, 2.6) < 1.5
				if absf(global_position.x - _home.x) > roam:
					facing = int(signf(_home.x - global_position.x))
				elif walking and floor_now and not ground_ahead(facing):
					facing = -facing
				velocity.x = move_toward(velocity.x, facing * 24.0 * vigour() if walking else 0.0, 500.0 * dt)
				if _wait <= 0.0 and floor_now and sees(_looks_up) and my_turn():
					look()
					go(M.RAISE)
			M.RAISE:
				velocity.x = move_toward(velocity.x, -facing * 14.0, 700.0 * dt)
				look()
				if t > 0.26 and t - dt <= 0.26:
					glint()
				if t > 0.5:
					go(M.CHARGE)
					_bumped = false
					Game.sfx("clank", -7.0, 0.06, 1.2)
			M.CHARGE:
				velocity.x = move_toward(velocity.x, facing * SPEED * (1.0 - 0.3 * weak), 2600.0 * dt)
				_bump()
				_dust -= dt
				if _dust <= 0.0:
					_dust = 0.05
					Game.fx.dust(global_position - Vector2(facing * 8, 0), 1)
				if t > 0.62 or at_leash(facing) or (floor_now and not ground_ahead(facing)):
					velocity.x *= 0.4
					go(M.TIRED)
			M.TIRED:
				velocity.x = move_toward(velocity.x, 0.0, 420.0 * dt)
				if t > 0.75:
					_wait = randf_range(0.4, 0.9)
					go(M.WANDER)
	if mood == M.ON_BACK:
		_roll = move_toward(_roll, PI, dt * 14.0)
		if floor_now:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * dt)
		if t > 2.1:
			velocity.y = -150.0
			_wait = 0.5
			go(M.WANDER)
	else:
		_roll = move_toward(_roll, 0.0, dt * 14.0)


func _knocked_over() -> void:
	if mood != M.ON_BACK:
		Game.sfx("clank", -2.0)
		go(M.ON_BACK)
		helpless = true
		velocity.y = minf(velocity.y, -130.0)


func _on_hurt(hit: Dictionary) -> void:
	if hit.has("by"):
		Game.sfx_at("clank", center(), -10.0, 0.12, 1.2)
		if hit.kind in ["jet", "charge"] and mood != M.ON_BACK:  # Water in the face. Over it goes.
			_knocked_over()
			velocity.x = hit.dir.x * 110.0
			_sulk = 9.0
	else:
		Game.sfx("clank", -8.0, 0.12, 1.1)


func come_back() -> void:
	super()
	_tuck = 0.0
	_roll = 0.0


## Whoever stands in the way of a charge is in for it, duck or not.
func _bump() -> void:
	if _bumped:
		return
	for m in get_tree().get_nodes_in_group("mobs"):
		if m is Mob and m != self and not m.kin in ["", "crab"] and not m.dead and m.hit_circle(center() + Vector2(facing * 6.0, 0), 5.0) != Vector2.INF:
			_bumped = true
			bite(m, 3.0, Vector2(facing, -0.7), "charge")
			return


## Inside the can nothing on it hurts.
func touch_at(at: Vector2, r: float) -> Vector2:
	return Vector2.INF if _tuck > 0.7 else super(at, r)


# --------------------------------------------------------------------------- its own life

## Walks to x. True once it is there, or can't get any closer.
func _walk_to(x: float, speed: float, dt: float) -> bool:
	velocity.y = minf(400.0, velocity.y + 900.0 * dt)
	var way := x - global_position.x
	if absf(way) < 3.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * dt)
		return true
	facing = int(signf(way))
	if is_on_floor() and not ground_ahead(facing):
		velocity.x = 0.0
		_stuck += dt
		return _stuck > 0.25
	_stuck = 0.0
	velocity.x = move_toward(velocity.x, facing * speed * vigour(), 700.0 * dt)
	return false


func _rest(dt: float) -> void:
	_stand(dt)
	if whim_t > 1.5 and dice.randf() < dt * 0.25:
		Game.sfx_at("crab_tap", center(), -20.0, 0.1, 0.8)


## Eyes up. What is that?
func _look_about(dt: float) -> void:
	if _part == 0:
		_next_step(1)
		_subject = _something_new()
	if _subject == null or not is_instance_valid(_subject):
		_stand(dt)
		if whim_t > 1.0:
			_whim(W.NONE)
		return
	var gap := _subject.global_position.x - global_position.x
	if absf(gap) > 74.0 and _part_t < 2.2:
		_walk_to(global_position.x + signf(gap) * 20.0, 22.0, dt)
	else:
		_stand(dt)
		if absf(gap) > 6.0:
			facing = int(signf(gap))


func _something_new() -> Node2D:
	var all: Array[Node2D] = []
	for g: String in ["mobs", "small", "leftovers"]:
		for n: Node2D in get_tree().get_nodes_in_group(g):
			if n != self and n.is_visible_in_tree() and n.global_position.distance_to(global_position) < 200.0:
				all.append(n)
	return all[dice.randi() % all.size()] if not all.is_empty() else null


func _in_reach(what: Node2D) -> bool:
	if what is Spitfish:  # It has to be able to stand beside the water. The fish will come by itself.
		return what.water != null and absf(what.surface() - global_position.y) < 34.0 and _near_bank(what.water) != INF
	return super(what) and absf(what.global_position.y - global_position.y) < 26.0 and absf(what.global_position.x - global_position.x) < 150.0


## The side of that water it can walk to, or INF.
func _near_bank(w: MarshWater) -> float:
	var a := w.global_position.x - 6.0
	var b := w.global_position.x + w.width + 6.0
	var best := a if absf(a - global_position.x) < absf(b - global_position.x) else b
	return best if absf(best - global_position.x) < roam + 150.0 and (global_position.x <= a + 8.0 or global_position.x >= b - 8.0) else INF


func _hunt(dt: float) -> void:
	if quarry is Spitfish:
		_fish(dt)
	else:
		_chase(dt)


## A beetle: creep, freeze, dash.
func _chase(dt: float) -> void:
	var gap := quarry.global_position - global_position
	if absf(gap.y) > 34.0:
		_lost_it()
		return
	match _part:
		0:
			if _walk_to(quarry.global_position.x, 36.0, dt) and absf(gap.x) > 20.0:
				_lost_it()
			elif absf(gap.x) < 44.0:
				_next_step(1)
		1:
			_stand(dt)
			facing = int(signf(gap.x)) if absf(gap.x) > 2.0 else facing
			if _part_t > 0.5:
				_next_step(2)
				quarry.scare(global_position)
				Game.sfx_at("crab_tap", center(), -12.0, 0.1, 1.3)
		2:
			var there := _walk_to(quarry.global_position.x, 150.0, dt)
			if absf(gap.x) < 15.0 and gap.y > -28.0:
				quarry.eaten()
				Game.sfx_at("crab_snip", center(), -8.0, 0.08)
				_won(0.45)
				_whim(W.EAT)
			elif there or _part_t > 0.9:
				_next_step(0)


## Where the claw hangs into the water. A spitfish finds this very interesting.
func lure() -> Vector2:
	return Vector2(global_position.x + facing * REACH, global_position.y + _dangle() + 2.0)


## How far below its feet the water is that it fishes in.
func _dangle() -> float:
	if is_instance_valid(quarry) and quarry is Spitfish and quarry.water:
		return clampf(quarry.surface() - global_position.y, 2.0, 24.0)
	return 8.0


## Fishing: wait, wait, wait, snap.
func _fish(dt: float) -> void:
	var fish := quarry as Spitfish
	match _part:
		0:
			if fish.water == null:
				_lost_it()
				return
			if _part_t <= dt * 1.5:
				_bank_x = _near_bank(fish.water)
			if _bank_x == INF:
				_lost_it()
			elif _walk_to(_bank_x, 52.0, dt):
				if absf(_bank_x - global_position.x) > 22.0:
					_lost_it()
				else:
					var middle_x := fish.water.global_position.x + fish.water.width * 0.5
					facing = int(signf(middle_x - global_position.x))
					_next_step(1)
					fish.hunter = self
		1:
			_stand(dt)
			var tip := lure()
			_noise -= dt
			if _noise < 0.0:
				_noise = dice.randf_range(0.5, 0.9)
				if fish.water:
					fish.water.poke(tip.x, dice.randf_range(6, 14))
				Game.sfx_at("drip", tip, -17.0, 0.2, 1.3)
			if not fish.can_be_hunted():
				_lost_it()
			elif absf(fish.global_position.x - tip.x) < 17.0 and not fish.is_under() and _part_t > 0.8:
				_next_step(2)
			elif _part_t > 13.0:
				_lost_it()
		2:
			_stand(dt)
			if _part_t < 0.16:
				return
			Game.sfx_at("crab_snip", center(), -3.0, 0.06)
			if absf(fish.global_position.x - lure().x) < 27.0 and not fish.is_under() and fish.can_be_hunted():
				_next_step(3)
				_yank(fish)
			else:
				Game.fx.drops(lure(), 6, 0.7)
				_next_step(1)
		3:  # Out it comes, over its head.
			_stand(dt)
			if _part_t > 0.7:
				_next_step(4)
		4:
			if fish.wet:  # It got home. But a mouthful stayed behind.
				_won(0.6)
				_whim(W.EAT)
				return
			var gap := fish.global_position.x - global_position.x
			if absf(gap) > 17.0:
				_walk_to(fish.global_position.x, 74.0, dt)
				_noise = 0.28
				return
			_stand(dt)
			facing = int(signf(gap)) if gap != 0.0 else facing
			_noise -= dt
			if _noise < 0.0:
				_noise = 0.8
				Game.sfx_at("crab_snip", center(), -5.0, 0.08)
				bite(fish, 5.0 if fish.doomed else 2.0, Vector2(facing, -0.4), "claw")


func _yank(fish: Spitfish) -> void:
	var doomed_one := fish.doomed
	fish.global_position.y = fish.surface() + Spitfish.EYES_OUT
	bite(fish, 3.0, Vector2(-facing, -1.0), "claw")
	if not fish.dead:
		fish.throw_out(-facing)
		fish.doomed = doomed_one


## A wasp. It turns to keep its claws towards it, but it is slow, and the wasp isn't.
func _guard(dt: float) -> void:
	_stand(dt)
	var gap := rival.global_position.x - global_position.x
	if rival.quarry != self or absf(gap) > 150.0:
		if whim_t > 1.0:
			_whim(W.NONE)
		return
	if signf(gap) == facing or absf(gap) < 5.0:
		_slow = dice.randf_range(0.3, 1.1)
	else:
		_slow -= dt
		if _slow <= 0.0:
			facing = int(signf(gap))
			Game.sfx_at("crab_tap", center(), -13.0, 0.1)
	_noise -= dt
	if _noise < 0.0:
		_noise = dice.randf_range(0.5, 0.8)
		Game.sfx_at("crab_snip", center(), -15.0, 0.1, 1.2)


## True if the claws were where the sting came from.
func fends_off(from: Mob) -> bool:
	if whim != W.GUARD or (from.global_position.x - global_position.x) * facing < 2.0:
		return false
	_squash = Vector2(1.2, 0.85)
	Game.sfx_at("crab_snip", center(), -2.0, 0.05)
	bite(from, 2.0, Vector2(facing, -0.8), "claw")
	from.velocity = Vector2(facing * 120.0, -120.0)
	from._knocked_over()
	return true


## Runs, and then shuts itself in.
func _flee(dt: float) -> void:
	if _part == 0:
		var way := signf(global_position.x - rival.global_position.x) if is_instance_valid(rival) else float(-facing)
		way = way if way != 0.0 else 1.0
		_noise -= dt
		if _noise < 0.0:
			_noise = 0.09
			Game.fx.dust(global_position, 1)
		if _walk_to(global_position.x + way * 40.0, 112.0, dt) or _part_t > 1.5 or at_leash(way):
			_next_step(1)
			Game.sfx_at("clank", center(), -14.0, 0.05, 0.8)
	else:
		_stand(dt)
		if _part_t > 3.4:
			_whim(W.LOOK)


func _eat(dt: float) -> void:
	if food and is_instance_valid(food) and absf(food.global_position.x - global_position.x) > 13.0 and whim_t < 4.0:
		if _walk_to(food.global_position.x, 40.0, dt):
			food = null
		return
	_stand(dt)
	if _part == 1 and not is_instance_valid(food):  # Somebody took it, right from under its nose.
		food = null
		cross = 4.0
		_whim(W.NONE)
		return
	if _part == 0 and food:
		_next_step(1)
		facing = int(signf(food.global_position.x - global_position.x)) if absf(food.global_position.x - global_position.x) > 2.0 else facing
	_noise -= dt
	if _noise < 0.0:
		_noise = 0.7
		Game.sfx_at("crab_munch", center(), -11.0, 0.12)
		Game.fx.chips(center() + Vector2(facing * 8.0, 2.0), 1, Vector2(facing * 20.0, -50.0), Color("#f0a867"))
		if food and not food.nibble():
			_whim(W.REST)
			return
	if whim_t > (8.0 if food else 2.4):
		_whim(W.REST)


# --------------------------------------------------------------------------- the siren

## Into the nearest dry place if it isn't far. If it is, that is what the can is for.
func _run_for_cover() -> void:
	_bank_x = global_position.x
	var least := 190.0
	for s in get_tree().get_nodes_in_group("shelter"):
		var r := Rect2(s.global_position, s.size)
		if global_position.y - 5.0 < r.position.y or global_position.y - 5.0 > r.end.y:
			continue
		var x := clampf(global_position.x, r.position.x + 14.0, r.end.x - 14.0)
		if absf(x - global_position.x) < least:
			least = absf(x - global_position.x)
			_bank_x = x


func _sit_out(dt: float) -> void:
	if _part == 0:
		if _walk_to(_bank_x, 125.0, dt) or _part_t > 4.0:
			_next_step(1)
			Game.sfx_at("clank", center(), -14.0, 0.05, 0.8)
	else:
		_stand(dt)
		_noise -= dt
		if _noise < 0.0:
			_noise = dice.randf_range(1.6, 3.2)
			Game.sfx_at("crab_rattle", center(), -14.0, 0.1)


func is_dry() -> bool:
	return _tuck > 0.7 or super()


func _pose(dt: float) -> void:
	var fishing := whim == W.HUNT and is_instance_valid(quarry) and quarry is Spitfish
	var tuck := 0.0
	var tall := 1.0
	var a := Vector2(11, -7)
	var b := Vector2(9, -4)
	if alarm and mood == M.WANDER:
		tuck = 1.0 if _part == 1 else 0.0
	elif mood == M.WANDER:
		match whim:
			W.REST:
				tuck = 0.45
				tall = 0.0 if fmod(_time, 3.4) > 0.5 else 0.7
				a = Vector2(7, -2)
				b = Vector2(6, -1)
			W.LOOK:
				tall = 2.0
				a = Vector2(9, -4 + sin(_time * 2.0))
			W.HUNT:
				if fishing and _part in [1, 2]:
					tall = 1.7
					a = Vector2(4, -23) + Vector2(sin(_time * 1.7), sin(_time * 2.3))  # High up, ready.
					b = Vector2(REACH, _dangle() + sin(_time * 9.0) * 1.2) + Vector2(sin(_time * 13.0) * 1.5, 0)
					if _part == 2:
						a = Vector2(16, _dangle())
				elif fishing and _part == 3:
					a = Vector2(-6, -24)
				elif _part == 1:
					a = Vector2(10, -17)
					b = Vector2(12, -13)
				elif _part == 4 and _noise > 0.62:
					a = Vector2(15, 1)
			W.GUARD:
				tall = 1.6
				a = Vector2(12, -20 + sin(_time * 7.0) * 2.0)
				b = Vector2(9, -17 + cos(_time * 6.0) * 2.0)
			W.EAT:
				var up := fmod(_time * 1.4, 1.0) < 0.5
				a = Vector2(8, -9) if up else Vector2(13, 0)
				b = Vector2(12, 0) if up else Vector2(8, -8)
			W.FLEE:
				tuck = 1.0 if _part == 1 else 0.0
				a = Vector2(3, -14)
				b = Vector2(2, -12)
	var k := 1.0 - pow(0.001, dt * 2.6)
	_tuck = lerpf(_tuck, tuck, 1.0 - pow(0.001, dt * 1.6))
	_tall = lerpf(_tall, tall, k)
	_side = move_toward(_side, facing, dt * (11.0 if whim == W.GUARD else 18.0))
	_claws[0] = _claws[0].lerp(a, 1.0 - pow(0.001, dt * (7.0 if _part == 2 else 2.6)))
	_claws[1] = _claws[1].lerp(b, k)


func _on_death(hit: Dictionary) -> void:
	Game.fx.scrap(center(), Vector2(hit.dir.x * 150.0 + randf_range(-30, 30), -230.0), global_position.y, Color("#9fb4b0"))
	for i in 7:
		Game.fx.feathers(center(), hit.dir * 60.0 + Vector2(0, -60), 1, SHELL)


func _draw_mob() -> void:
	var turn := snappedf(_roll, PI / 8.0) * facing
	var wide := signf(_side) * maxf(0.35, absf(_side)) if _side != 0.0 else 0.35
	art.draw_set_transform(Vector2(0, -7), turn, Vector2(wide, 1) * _squash)
	var o := Vector2(0, 7)  # Everything below is drawn from its feet.
	var step := int(_time * (22.0 if mood in [M.CHARGE, M.ON_BACK] else 9.0)) % 2 if absf(velocity.x) > 8.0 or mood == M.ON_BACK else 0
	var gone := roundf(_tuck * 9.0)  # How far it has drawn itself in.
	for i in 3:
		if _tuck > 0.6:
			break
		var x := -4.0 + i * 4.0
		var k := 1.0 if (i + step) % 2 == 0 else -1.0
		art.draw_line(o + Vector2(x, -4), o + Vector2(x + 1 + k, 0), SHELL_DARK, 1.0)
	# The can.
	art.draw_rect(Rect2(o + Vector2(-10, -13), Vector2(14, 10)), Color("#7f9794"))
	art.draw_rect(Rect2(o + Vector2(-7, -13), Vector2(9, 10)), LABELS[label])
	art.draw_rect(Rect2(o + Vector2(-7, -10), Vector2(9, 3)), Color("#efe2bd"))
	art.draw_rect(Rect2(o + Vector2(-10, -13), Vector2(14, 1)), Color("#e6f0e6"))
	art.draw_rect(Rect2(o + Vector2(-10, -4), Vector2(14, 1)), Color("#4a5f60"))
	art.draw_rect(Rect2(o + Vector2(-11, -12), Vector2(1, 8)), Color("#c4d3cd"))
	art.draw_rect(Rect2(o + Vector2(-5, -6), Vector2(3, 2)), Color("#8a4f3a"))
	# The crab. Drawn in all the way, there is only a dark hole with two eyes in it.
	if _tuck < 0.75:
		art.draw_rect(Rect2(o + Vector2(3 - gone, -10), Vector2(5, 7)), SHELL)
		art.draw_rect(Rect2(o + Vector2(3 - gone, -10), Vector2(5, 2)), SHELL_LIT)
		art.draw_rect(Rect2(o + Vector2(3 - gone, -4), Vector2(5, 1)), SHELL_DARK)
	else:
		art.draw_rect(Rect2(o + Vector2(1, -12), Vector2(3, 8)), Color("#15131a"))
	if _tuck > 0.2:
		pass
	elif whim == W.FLEE or whim == W.GUARD or mood == M.ON_BACK:  # The soft part, at the open end.
		art.draw_rect(Rect2(o + Vector2(-13, -10), Vector2(3, 5)), Color("#eeb39a"))
	var tall := roundf((_tall - 1.0) * 3.0)
	for x: float in [4.0, 7.0]:
		if _tuck > 0.75:
			art.draw_rect(Rect2(o + Vector2(2, -11 + (x - 4.0) * 1.4), Vector2(1, 1 if fmod(_time, 2.3) > 0.12 else 0)), Color("#fff8e4"))
			continue
		var e := o + Vector2(x - gone, -15 - tall)
		art.draw_rect(Rect2(e + Vector2(0, 2), Vector2(1, 3 + tall)), SHELL_DARK)
		art.draw_rect(Rect2(e + Vector2(-0.5, 0), Vector2(2, 2)), Color("#fff8e4"))
		if _tall < 0.4:
			art.draw_rect(Rect2(e + Vector2(-0.5, 0), Vector2(2, 1)), SHELL_LIT)
		else:
			art.draw_rect(Rect2(e + Vector2(0.5, 1), Vector2(1, 1)), Color("#1a1016"))
	var up := 0.0
	var out := 0.0
	if mood == M.RAISE:
		up = smoothstep(0.0, 0.2, t) * 15.0 + sin(t * 50.0) * 0.8
		out = -3.0
	elif mood == M.CHARGE:
		out = 5.0
		up = 2.0
	elif mood == M.TIRED:
		up = -2.0
	if mood != M.WANDER:
		_claw(o + Vector2(6, -7), Vector2(11.0 + out, -7.0 - up), SHELL_DARK, mood == M.RAISE)
		_claw(o + Vector2(5, -5), Vector2(9.0 + out, -4.0 - up), SHELL, mood == M.RAISE)
	elif _tuck < 0.75:
		_claw(o + Vector2(6 - gone, -7), _claws[0] - Vector2(gone, 0), SHELL_DARK, whim in [W.GUARD, W.HUNT])
		_claw(o + Vector2(5 - gone, -5), _claws[1] - Vector2(gone, 0), SHELL, whim in [W.GUARD, W.EAT])
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(Vector2(facing * 8.0, -21.0))


func _claw(from: Vector2, at: Vector2, color: Color, open: bool) -> void:
	at.y += 7.0
	art.draw_line(from, at, color, 2.0)
	art.draw_circle(at, 3.4, color)
	art.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(3, 1)), color.lightened(0.35))
	var snap := 2.0 if open and int(_time * 16.0) % 2 == 0 else 1.0
	art.draw_rect(Rect2(at + Vector2(2, -snap * 0.5 - 0.5), Vector2(3, snap)), Color("#3a1a1a"))
