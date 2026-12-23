class_name CapRat
extends Mob
## A rat without a single hair, so it hides under a bottle cap. The cap stops everything from the
## front and from above. Blow it off with a bloom, parry its bash, or get behind it. Without the cap
## it panics, and runs to get it back.
##
## Come down on the cap with Down + Attack and it throws you high into the air. Once you know how to
## tug, you can hook the cap with the umbrella's handle and simply take it away.

enum M { WANDER, GUARD, TAP, BASH, TIRED, BARE, HELD }

const SKIN := Color("#a87f86")
const SKIN_LIT := Color("#d3aca6")
const SKIN_DARK := Color("#6f4f5e")
const CAPS: Array[Color] = [Color("#4f8088"), Color("#b08a45"), Color("#6c8a5c")]
const SPEED := 178.0

@export_range(0, 2) var cap_color := 0

var cap_on := true
var cap_at := Vector2.ZERO  ## Where the cap is while it is off, in the world.
var _cap_v := Vector2.ZERO
var _cap_turn := 0.0
var _cap_rest := false
var _dents := 0.0  ## Hits on the cap. Enough of them knock it off too.
var _raise := 0.0  ## 0 wears it on its back, 1 holds it in front.
var _wait := 0.5
var _tail: Rope
var _squeal := 0.0
var _loose := 0.0  ## How far a tug has got the cap off, 0 to 1.


func _ready() -> void:
	max_hp = 15.0
	meals = 2
	middle = Vector2(0, -6)
	bulk = 7.5
	hurt_r = 5.0
	super()
	add_to_group("usable")
	_tail = Rope.new(global_position, 15.0, 6)


func come_back() -> void:
	super()
	cap_on = true
	_dents = 0.0
	_raise = 0.0
	_loose = 0.0


# --------------------------------------------------------------------------- the tug

func use_text() -> String:
	return "{up}  HOOK THE CAP"


## Only for a duck that knows how, standing right next to it. A door or a note always comes first.
func in_reach(p: Vector2) -> bool:
	if dead or not cap_on or mood in [M.BASH, M.HELD, M.BARE] or not Game.player.knows_tug:
		return false
	var d := p - global_position
	if absf(d.x) < 12.0 or absf(d.x) > 46.0 or absf(d.y) > 14.0:
		return false
	for other in get_tree().get_nodes_in_group("usable"):
		if not other is CapRat and other.in_reach(p):
			return false
	return true


func use() -> void:
	Game.player.start_tug(self)
	if Game.player.state != Duckling.S.TUG:
		return
	_loose = 0.0
	go(M.HELD)
	Game.sfx_at("squeak", global_position, -6.0, 0.1, 1.3)


## The rim of the cap, on the side of the duck.
func tug_point() -> Vector2:
	return global_position + _cap_spot() + Vector2(signf(Game.player.global_position.x - global_position.x) * 7.0, 0)


## It is only a cap and a rat, so a short pull is enough. Hold on without pulling and it wrenches free.
func tug_step(dt: float, pull: float) -> bool:
	if dead or not cap_on or mood != M.HELD or t > 1.8:
		Game.player.drop_tug()
		return false
	_loose = clampf(_loose + (pull / 0.34 if pull > 0.3 else -0.8) * dt, 0.0, 1.0)
	return _loose >= 1.0


func tug_end(gave_way: bool) -> void:
	_loose = 0.0
	if dead or mood != M.HELD:
		return
	if gave_way:
		var way := signf(Game.player.global_position.x - global_position.x)
		velocity = Vector2(-way * 60.0, -90.0)
		lose_cap(Vector2(way * 1.5, 0), 1.0)  # Over the duck and far behind it.
	else:
		_wait = 0.7
		go(M.GUARD)


## True if the cap is between the rat and where this comes from.
func covered(dir: Vector2) -> bool:
	if not cap_on or mood == M.TIRED:
		return false
	return dir.x * facing < -0.25 or dir.y > 0.6


func take_hit(hit: Dictionary) -> void:
	if dead:
		return
	if not covered(hit.dir) or hit.kind in ["bloom", "snap"]:
		if cap_on and hit.kind in ["bloom", "snap"]:
			lose_cap(hit.dir, 1.0)
		super(hit)
		return
	_dents += hit.damage
	_flash = 0.35
	_reel = 0.3
	_squash = Vector2(1.2, 0.8)
	Game.fx.sparks(hit.at, -hit.dir, 5, Color("#fff4d6"))
	if hit.dir.y > 0.6:  # Straight down onto the cap.
		Game.player.spring = 1.34
		Game.sfx("boing", -3.0, 0.05)
		Game.fx.ring(center() + Vector2(0, -6), 18.0)
		_squash = Vector2(1.5, 0.5)
	else:
		Game.sfx("tink", -5.0, 0.08, 1.0 + _dents * 0.02)
		velocity.x = hit.dir.x * 95.0
		if mood in [M.WANDER, M.TAP]:
			go(M.GUARD)
	if _dents >= 17.0:
		lose_cap(hit.dir, 0.9)


func lose_cap(dir: Vector2, power: float) -> void:
	if not cap_on:
		return
	cap_on = false
	_dents = 0.0
	cap_at = center() + Vector2(0, -4)
	_cap_v = Vector2(dir.x * 150.0 + randf_range(-30, 30), -230.0) * power
	_cap_rest = false
	Game.sfx("tink", -1.0, 0.04, 0.8)
	Game.sfx("squeak", -3.0, 0.1)
	go(M.BARE)
	helpless = true


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	super(at, radius, power, dir)
	if not cap_on:
		var d := cap_at - at
		if d.length() < radius * 1.3:
			_cap_v += (d.normalized() + dir + Vector2(0, -0.6)) * power * 150.0
			_cap_rest = false


func touched(answer: String) -> void:
	if answer == "parry":
		lose_cap(Vector2(signf(global_position.x - Game.player.global_position.x), 0), 1.1)
		charging = false
		velocity = Vector2(-facing * 120.0, -150.0)
		return
	super(answer)


func _knocked_over() -> void:
	lose_cap(Vector2(signf(velocity.x), 0), 0.9)


func go(next: int) -> void:
	if next == M.WANDER and not cap_on and not dead:
		next = M.BARE
	super(next)


func _act(dt: float) -> void:
	velocity.y = minf(400.0, velocity.y + 900.0 * dt)
	_wait -= dt
	_squeal -= dt
	var floor_now := is_on_floor()
	charging = mood == M.BASH
	helpless = mood == M.BARE
	if mood == M.HELD:
		_held(dt)
	_fly_cap(dt)
	if mood == M.HELD:
		pass
	elif _reel > 0.0 and mood != M.BARE:
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * dt)
	else:
		match mood:
			M.WANDER:
				var walking := fmod(_time, 2.2) < 1.1
				if absf(global_position.x - _home.x) > roam:
					facing = int(signf(_home.x - global_position.x))
				elif walking and floor_now and not ground_ahead(facing):
					facing = -facing
				velocity.x = move_toward(velocity.x, facing * 34.0 if walking else 0.0, 600.0 * dt)
				if _wait <= 0.0 and floor_now and sees(34.0):
					look()
					_wait = randf_range(0.5, 0.9)
					go(M.GUARD)
					Game.sfx_at("squeak", global_position, -12.0, 0.15)
			M.GUARD:  # Peers over the rim and shuffles about, always facing you.
				look()
				var far := absf(Game.player.global_position.x - global_position.x)
				var want := facing * (30.0 if far > 60.0 else (-34.0 if far < 34.0 else 0.0))
				if floor_now and want != 0.0 and not ground_ahead(signf(want)):
					want = 0.0
				velocity.x = move_toward(velocity.x, want, 500.0 * dt)
				if not sees(60.0) and t > 0.8:
					go(M.WANDER)
				elif _wait <= 0.0 and far < 104.0 and floor_now and _raise > 0.9:
					go(M.TAP)
			M.TAP:  # Two taps on the ground. Then it comes.
				velocity.x = move_toward(velocity.x, -facing * 10.0, 700.0 * dt)
				look()
				for k: float in [0.08, 0.3]:
					if t > k and t - dt <= k:
						Game.sfx_at("tink", global_position, -5.0, 0.0, 0.75)
						Game.fx.dust(global_position + Vector2(facing * 9, 0), 2)
				if t > 0.38 and t - dt <= 0.38:
					glint()
				if t > 0.54:
					go(M.BASH)
			M.BASH:
				velocity.x = move_toward(velocity.x, facing * SPEED, 2400.0 * dt)
				if randf() < dt * 24.0:
					Game.fx.dust(global_position - Vector2(facing * 6, 0), 1)
				if t > 0.5 or at_leash(facing) or (floor_now and not ground_ahead(facing)):
					velocity.x *= 0.3
					go(M.TIRED)
			M.TIRED:  # Out of breath. The cap sinks and its nose sticks out.
				velocity.x = move_toward(velocity.x, 0.0, 460.0 * dt)
				if t > 0.95:
					_wait = randf_range(0.6, 1.1)
					go(M.GUARD)
			M.BARE:
				_bare(dt, floor_now)
	_raise = move_toward(_raise, 1.0 if mood in [M.GUARD, M.TAP, M.BASH] else 0.0, dt * 7.0)
	var back := global_position + Vector2(-facing * 7.0, -5.0)
	for i in range(1, _tail.points.size()):
		_tail.push(i, Vector2(-facing * 0.12, sin(_time * 7.0 + i) * 0.05))
		if _tail.points[i].y > global_position.y - 0.5:
			_tail.points[i].y = global_position.y - 0.5
	_tail.tick(dt, back, 260.0, 3.0)


## Digs its heels in and hangs on to its cap with everything it has. It has no time to be dangerous.
func _held(dt: float) -> void:
	_reel = 0.12
	look()
	velocity.x = move_toward(velocity.x, facing * 26.0 * Game.player.pull, 500.0 * dt)
	if randf() < dt * 18.0 * Game.player.pull:
		Game.fx.dust(global_position + Vector2(facing * 5.0, 0), 1)
	if _squeal <= 0.0:
		_squeal = randf_range(0.18, 0.4)
		Game.sfx_at("squeak", global_position, -10.0, 0.2, 1.5)


func _bare(dt: float, floor_now: bool) -> void:
	var duck := Game.player
	var way := signf(global_position.x - duck.global_position.x)
	if t > 7.0 and absf(duck.global_position.x - global_position.x) > 150.0:  # Lost for good. It finds another.
		cap_on = true
		go(M.WANDER)
		return
	if t > 1.3:  # It can't stand being naked. It would rather run past you.
		way = signf(cap_at.x - global_position.x)
		if absf(cap_at.x - global_position.x) < 6.0 and _cap_rest and floor_now:
			cap_on = true
			_wait = 0.8
			Game.sfx_at("tink", global_position, -8.0, 0.0, 1.3)
			go(M.GUARD)
			return
	if at_leash(way) or (floor_now and not ground_ahead(way)):
		way = 0.0
		if floor_now and fmod(t, 0.3) < dt:
			velocity.y = -90.0  # Hops on the spot.
	if way != 0.0:
		facing = int(way)
	velocity.x = move_toward(velocity.x, way * 112.0, 900.0 * dt)
	if _squeal <= 0.0:
		_squeal = randf_range(0.25, 0.6)
		Game.sfx_at("squeak", global_position, -11.0, 0.2, 1.2)


func _fly_cap(dt: float) -> void:
	if cap_on or _cap_rest:
		return
	_cap_v.y += 720.0 * dt
	_cap_v.x -= _cap_v.x * 0.9 * dt
	var far := cap_at.x - _home.x  # Never further than the rat dares to run.
	if absf(far) > roam + sight - 24.0 and _cap_v.x * far > 0.0:
		_cap_v.x *= -0.3
	var hit := move_probe(cap_at, _cap_v * dt)
	if hit.is_empty():
		cap_at += _cap_v * dt
		_cap_turn += _cap_v.x * dt * 0.12
		return
	cap_at = hit.position + hit.normal * 0.6
	_cap_v = _cap_v.bounce(hit.normal) * 0.45
	Game.sfx_at("tink", cap_at, -14.0, 0.1, 1.25)
	if hit.normal.y < -0.7 and _cap_v.length() < 42.0:
		_cap_rest = true
		_cap_turn = roundf(_cap_turn / PI) * PI


func move_probe(from: Vector2, by: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + by + by.normalized(), 1))


func _on_death(hit: Dictionary) -> void:
	Game.sfx("squeak", -2.0, 0.05, 0.7)
	if cap_on:
		Game.fx.scrap(center(), Vector2(hit.dir.x * 130.0, -240.0), global_position.y, CAPS[cap_color])
	else:
		Game.fx.scrap(cap_at, Vector2(0, -40.0), global_position.y, CAPS[cap_color])


## A crown cap: a flat lid with a crimped rim. Turned so that `up` points out of its top.
func _cap(at: Vector2, turn: float, flat := 1.0) -> void:
	var c := CAPS[cap_color]
	art.draw_set_transform(at, turn, Vector2(1.0, flat))
	art.draw_colored_polygon(PackedVector2Array([Vector2(-10, 3), Vector2(-8, -3), Vector2(-5, -5), Vector2(5, -5), Vector2(8, -3), Vector2(10, 3)]), c.darkened(0.12))
	art.draw_rect(Rect2(-6, -5, 12, 2), c.lightened(0.35))
	art.draw_rect(Rect2(-8, -3, 5, 4), c.lightened(0.12))
	art.draw_rect(Rect2(3, -2, 4, 2), Color("#8a5a3e"))
	for i in 7:
		art.draw_rect(Rect2(-10 + i * 3, 2, 2, 3), c.darkened(0.42) if i % 2 else c.lightened(0.05))
	art.draw_set_transform(Vector2.ZERO)


## Where the cap sits, seen from the rat's feet.
func _cap_spot() -> Vector2:
	var f := smoothstep(0.0, 1.0, _raise)
	var dip := 0.0
	if mood == M.TAP:
		dip = 3.4 * maxf(0.0, sin((t - 0.02) * 28.0)) if t < 0.36 else -2.0
	var worn := Vector2(-facing * 2.0, -11.5) + Vector2(0, 2.5 if mood == M.TIRED else 0.0)
	var held := Vector2(facing * (10.5 + (2.5 if mood == M.BASH else 0.0)), -7.5 + dip)
	var at := worn.lerp(held, f) + Vector2(0, -sin(f * PI) * 4.0)
	if mood == M.HELD:  # Lifted off its back a little more with every bit of the pull.
		at += Vector2(facing * 6.0 * _loose + sin(_time * 55.0) * 0.8 * _loose, -2.0 * _loose)
	return at


func _draw_mob() -> void:
	art.draw_set_transform(-global_position)  # The tail lives in the world.
	for i in _tail.points.size() - 1:
		art.draw_line(_tail.points[i], _tail.points[i + 1], SKIN_DARK.lerp(SKIN, 0.4), 2.0 if i < 2 else 1.0)
	var running := absf(velocity.x) > 12.0
	var step := sin(_time * (30.0 if absf(velocity.x) > 70.0 else 15.0)) if running else 0.0
	var shiver := randf_range(-0.6, 0.6) if mood in [M.BARE, M.HELD] else 0.0
	art.draw_set_transform(Vector2(shiver, 0), 0.0, Vector2(facing, 1) * _squash)
	for k: Array in [[-5.0, step], [-3.0, -step], [3.0, -step], [5.0, step]]:  # Pink feet.
		var x: float = k[0] + k[1] * 2.2
		art.draw_line(Vector2(k[0], -4), Vector2(x, -maxf(0.0, k[1]) * 1.6), SKIN_DARK if k[0] in [-3.0, 3.0] else SKIN, 2.0)
	var hunch := 1.5 if mood in [M.GUARD, M.TAP, M.HELD] else 0.0
	art.draw_circle(Vector2(-4, -6 - hunch * 0.5), 5.0, SKIN_DARK)
	art.draw_circle(Vector2(-3.5, -6.6 - hunch * 0.5), 4.4, SKIN)
	art.draw_circle(Vector2(2, -6 - hunch), 3.8, SKIN)
	for i in 3:  # Wrinkles.
		art.draw_line(Vector2(-6.0 + i * 2.6, -9.5 - hunch * 0.5), Vector2(-5.4 + i * 2.6, -5.5), SKIN_DARK, 1.0)
	var nose := Vector2(8.5, -6 - hunch + (1.6 if mood == M.TIRED else 0.0) + sin(_time * 11.0) * 0.4)
	art.draw_colored_polygon(PackedVector2Array([nose + Vector2(-6, -3.4), nose + Vector2(0, -0.6), nose + Vector2(0, 1), nose + Vector2(-6, 2.6)]), SKIN)
	art.draw_line(nose + Vector2(-6, -3), nose + Vector2(-1, -0.8), SKIN_LIT, 1.0)
	art.draw_rect(Rect2(nose + Vector2(-0.6, -1), Vector2(2, 2)), Color("#d98f8c"))
	art.draw_rect(Rect2(nose + Vector2(-1.5, 1), Vector2(1, 2)), Color("#efe4c4"))  # Teeth.
	art.draw_circle(nose + Vector2(-6.5, -4.4), 2.6, SKIN_DARK)
	art.draw_circle(nose + Vector2(-6.3, -4.2), 1.7, Color("#c98f90"))
	var wide := 2.0 if mood in [M.BARE, M.TAP, M.HELD] else 1.0
	art.draw_rect(Rect2(nose + Vector2(-3.6, -2.6), Vector2(wide, wide)), Color("#151019"))
	for k in 2:
		art.draw_line(nose, nose + Vector2(3.4, -1.6 + k * 2.6 + sin(_time * 17.0 + k) * 0.7), Color(1, 0.9, 0.86, 0.5), 1.0)
	art.draw_set_transform(Vector2.ZERO)
	if cap_on:
		_cap(_cap_spot(), facing * (PI * 0.5 * smoothstep(0.0, 1.0, _raise) + 0.35 * _loose), 1.0)
	else:
		_cap(cap_at - global_position + Vector2(0, -3 if _cap_rest else 0), _cap_turn)
	draw_glint(Vector2(facing * 11.0, -20.0))
