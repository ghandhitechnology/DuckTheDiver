class_name Pigeon
extends Mob
## One of the pigeon gang. It has three wings, two of them on the same side, so it flies in crooked
## loops. It doesn't want to hurt you. It wants your food.
##
## They sit, bob their heads and watch. If you carry food they get interested one after another, and
## only one at a time comes for it while the rest make noise. It stops bobbing, stretches its neck and
## calls. Then it swoops, takes a seed or two and flees to a perch with your food glowing in its beak.
## Hit it, bloom at it or parry it, and it drops everything. Wait too long and it eats it, and gets fat.
##
## A swoop never costs an egg. Walking into one that sits does, like with every animal.

enum M { SIT, WARN, SWOOP, FLEE, EAT, HOP, TUMBLE }

const BODY := Color("#6f7d95")
const BODY_LIT := Color("#a3afc0")
const BODY_DARK := Color("#3f4a60")
const NECK := Color("#4e8a78")
const NECK_LIT := Color("#8d74a0")
const PINK := Color("#c9807a")
const SEED := Color("#ffb84a")

# --- Flying with three wings. Raise THIRD for crookeder loops.
const LIFT := 1000.0  ## How hard every wing beat pushes it along.
const THIN_AIR := 0.0105  ## Drag. Sets its top speed.
const FALLS := 180.0  ## Diving makes it faster, climbing slower.
const THIRD := 58.0  ## How hard the third wing turns it, on every beat.
const TAIL := 62.0  ## How hard it can steer against that. The tail bites less when it is slow.
const CRUISE := 170.0

const WARNS := 0.72  ## Seconds between the call and the swoop.
const GREED := 0.42  ## Seconds of watching food before it wants it. Every one is a little different.
const CALM := 3.4  ## Seconds between two thefts of the whole gang.
const DIGESTS := 6.0  ## Seconds it sits on its loot before it swallows it.
const LOOT := preload("res://art/glow.png")

static var _next_theft := 0.0  ## In seconds of Game.time.

var loot := 0  ## Your seeds, in its beak.
var fat := 0  ## How many it has swallowed.

var _heading := 0.0  ## Where it flies, as an angle, and how fast that turns.
var _turn := 0.0
var _pace := 0.0
var _beat := 0.0
var _side := 1.0  ## Which side the third wing is on.
var _goal := Vector2.ZERO
var _line: WashingLine  ## The line it sits on, and where.
var _line_x := 0.0
var _home_line: WashingLine
var _home_x := 0.0
var _wants := 0.0
var _bob := 0.0
var _coo := 0.0
var _spin := 0.0
var _missed := false
var _loop := 0.0  ## How much of a loop is left, as an angle.
var _dizzy := 0.0  ## Seconds until it can go round again.
var _closest := 0.0
var _was_at := Vector2.ZERO
var _quirk := 1.0
var _wing := 0.0  ## 0 folded, 1 spread.
var _perches: PackedVector2Array = []
var _settled := false
var _loot_at := Vector2.ZERO
var _shining := false


func _ready() -> void:
	max_hp = 9.0
	meals = 1 + absi(int(position.x)) % 2
	middle = Vector2(0, -7)
	bulk = 8.0
	hurt_r = 4.6
	sight = maxf(sight, 235.0)
	super()
	add_to_group("pigeons")
	_quirk = 0.8 + fposmod(position.x * 0.0137, 0.5)
	_side = 1.0 if int(position.x / 10.0) % 2 else -1.0
	_coo = randf_range(1.0, 6.0)
	_was_at = center()


func _exit_tree() -> void:
	_get_up()


## Finds out what it sits on, and where else it could sit. Needs one step of physics first.
func _settle() -> void:
	_settled = true
	for l: WashingLine in get_tree().get_nodes_in_group("washing_lines"):
		var at := _home - l.global_position
		if at.x > 8.0 and at.x < l.to.x - 8.0 and absf(l.rest_at(at.x) - at.y) < 16.0:
			_home_line = l
			_home_x = at.x
	var space := get_world_2d().direct_space_state
	for k in 15:
		var x := _home.x + (k / 7.0 - 1.0) * (roam + 170.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, _home.y - 170.0), Vector2(x, _home.y + 150.0), 1))
		if not hit.is_empty() and hit.normal.y < -0.7 and absf(hit.position.x - _home.x) > 24.0:
			_perches.append(hit.position)
	if _home_line and mood == M.SIT:
		_sit_on(_home_line, _home_x)


# --------------------------------------------------------------------------- being hit

func touch_at(at: Vector2, r: float) -> Vector2:
	return super(at, r) if mood in [M.SIT, M.WARN, M.EAT] else Vector2.INF


## You walked into it. It pecks, and leaves.
func touched(answer: String) -> void:
	super(answer)
	_take_off(M.HOP)


func take_hit(hit: Dictionary) -> void:
	if dead:
		return
	_spill()
	super(hit)
	if not dead:
		_tumble(hit.dir * 90.0 + Vector2(0, -90))


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := center() - at
	if dead or d.length() > radius * 1.25:
		return
	var push := power * (1.0 - d.length() / (radius * 1.25))
	if power >= 0.5 and push > 0.1:
		_spill()
		_tumble((d.normalized() + dir) * (80.0 + 170.0 * push) + Vector2(0, -60))
	elif push > 0.12 and mood in [M.SIT, M.EAT]:  # You landed close by.
		_take_off(M.HOP)


func _on_death(hit: Dictionary) -> void:
	Game.sfx("pigeon_call", -5.0, 0.05, 0.7)
	Game.fx.feathers(center(), hit.dir * 60.0 + Vector2(0, -50), 14, BODY_LIT)
	_get_up()


## Everything it took falls out of its beak again.
func _spill() -> void:
	for i in loot:
		_drop()
	loot = 0


func _drop() -> void:
	var m := Morsel.new()
	m.velocity = Vector2(randf_range(-60, 60), randf_range(-150, -90))
	m.floor_y = maxf(_home.y, Game.player.global_position.y)
	m.position = center()
	get_parent().add_child.call_deferred(m)


func _tumble(push: Vector2) -> void:
	_get_up()
	velocity = push
	_spin = randf_range(9.0, 15.0) * (1.0 if push.x >= 0.0 else -1.0)
	_wants = 0.0
	charging = false
	helpless = true
	go(M.TUMBLE)
	Game.fx.feathers(center(), push * 0.4, 5 + fat, BODY_LIT)
	Game.sfx_at("pigeon_wings", global_position, -3.0, 0.1, 1.25)


func come_back() -> void:
	_get_up()
	super()
	loot = 0
	fat = 0
	_wants = 0.0
	art.rotation = 0.0
	if _home_line and not _home_line.snapped:
		_sit_on(_home_line, _home_x)


# --------------------------------------------------------------------------- sitting

func _sit_on(line: WashingLine, x: float) -> void:
	_line = line
	_line_x = x
	global_position = line.global_position + line.point_at(x)
	line.sit(self, x)


func _get_up() -> void:
	if is_instance_valid(_line):
		_line.leave(self)
	_line = null


## The line it sits on jumped, or snapped.
func line_shaken(line: WashingLine, power: float) -> void:
	if line == _line and not dead:
		_take_off(M.HOP)
		_heading = -PI * 0.5 + randf_range(-0.7, 0.7)
		_pace = 130.0 + 90.0 * minf(power, 1.0)
		Game.fx.feathers(center(), Vector2(0, -60), 2, BODY_LIT)


func _take_off(next: int) -> void:
	_get_up()
	charging = false
	helpless = false
	_wants = 0.0
	_heading = -PI * 0.5 + facing * 0.7
	_pace = 110.0
	_turn = 0.0
	_loop = 0.0
	Game.sfx_at("pigeon_wings", global_position, -7.0, 0.1, 1.0 - 0.07 * fat)
	go(next)
	_pick_perch()


## Somewhere to go that is far from the duck. Home, if it has nothing to hide.
func _pick_perch() -> void:
	var duck := Game.player.global_position
	var best := -INF
	_goal = _home
	var free := func(p: Vector2) -> bool:
		for other: Pigeon in get_tree().get_nodes_in_group("pigeons"):
			if other != self and not other.dead and other._goal.distance_to(p) < 16.0:
				return false
		return true
	if loot == 0 and duck.distance_to(_home) > 80.0 and not (_home_line and _home_line.snapped) and free.call(_home):
		return
	var all := _perches.duplicate()
	for l: WashingLine in get_tree().get_nodes_in_group("washing_lines"):
		if not l.snapped:
			for f: float in [0.2, 0.36, 0.52, 0.7, 0.84]:
				all.append(l.global_position + Vector2(l.to.x * f, l.rest_at(l.to.x * f)))
	all.append(_home)
	for p in all:
		if absf(p.x - _home.x) > roam + 250.0 or absf(p.y - _home.y) > 230.0 or not free.call(p):
			continue
		var d := p.distance_to(duck)
		# Far enough to be safe, close enough to be seen.
		var score := minf(d, 230.0) - maxf(0.0, d - 230.0) * 0.6 + randf() * 40.0
		if score > best:
			best = score
			_goal = p


func _land_here() -> void:
	velocity = Vector2.ZERO
	global_position = _goal
	for l: WashingLine in get_tree().get_nodes_in_group("washing_lines"):
		var at := _goal - l.global_position
		if not l.snapped and at.x > 4.0 and at.x < l.to.x - 4.0 and absf(l.rest_at(at.x) - at.y) < 6.0:
			_sit_on(l, at.x)
			break
	look()
	_squash = Vector2(1.25, 0.75)
	Game.sfx_at("pigeon_coo", global_position, -13.0, 0.1, 1.1 - 0.06 * fat)
	go(M.EAT if loot > 0 else M.SIT)


# --------------------------------------------------------------------------- what it wants

func _someone_busy() -> bool:
	for p: Pigeon in get_tree().get_nodes_in_group("pigeons"):
		if p != self and not p.dead and p.mood in [M.WARN, M.SWOOP, M.FLEE]:
			return true
	return false


func _tempted() -> bool:
	return Game.player.food > 0 and sees(215.0) and Game.player.state != Duckling.S.DEAD


func _way_is_clear() -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(center(), Game.player.center(), 1)).is_empty()


func _act(dt: float) -> void:
	if not _settled:
		_settle()
	var duck := Game.player
	charging = mood == M.SWOOP
	helpless = mood == M.TUMBLE
	_wing = move_toward(_wing, 1.0 if mood in [M.SWOOP, M.FLEE, M.HOP, M.TUMBLE] else 0.0, dt * 9.0)
	_was_at = center()
	match mood:
		M.SIT, M.WARN, M.EAT:
			_sit(dt, duck)
		M.SWOOP:
			_swoop(dt, duck)
		M.FLEE, M.HOP:
			_fly(dt, _goal, 1.0)
			if (t > 0.25 and global_position.distance_to(_goal) < 13.0) or t > 7.0:
				_land_here()
		M.TUMBLE:
			velocity.y = minf(330.0, velocity.y + 640.0 * dt)
			velocity.x = move_toward(velocity.x, 0.0, 90.0 * dt)
			collision_mask = 1
			if is_on_floor():
				_spin = move_toward(_spin, 0.0, dt * 60.0)
				velocity.x = move_toward(velocity.x, 0.0, 500.0 * dt)
			art.rotation = 0.0
			_heading += _spin * dt
			if t > (1.25 if is_on_floor() else 0.95):
				_take_off(M.HOP)
	if mood != M.TUMBLE:
		collision_mask = 0  # Flying, it passes in front of everything.


func _sit(dt: float, duck: Duckling) -> void:
	velocity = Vector2.ZERO
	if is_instance_valid(_line):
		global_position = _line.global_position + _line.point_at(_line_x)
	elif not dead and mood == M.SIT and t < 0.4 and global_position.distance_to(_home) > 1.0 and _home_line == null and _goal == Vector2.ZERO:
		global_position = _home
	if _reel > 0.0:
		return
	var far := duck.center().distance_to(center())
	if mood != M.WARN and far < 24.0 and duck.velocity.length() > 90.0 and t > 0.3:  # You come at it too fast.
		_take_off(M.HOP)
		return
	if mood == M.EAT:
		if fmod(t, 0.7) < dt:
			Game.sfx_at("pigeon_steal", global_position, -20.0, 0.2, 0.7)
		if far < 62.0 and t > 0.8:  # Not letting go of it.
			_take_off(M.FLEE)
		elif t > DIGESTS:
			fat = mini(3, fat + loot)
			loot = 0
			_squash = Vector2(1.5, 0.7)
			Game.sfx_at("gulp", global_position, -5.0, 0.05, 1.5)
			go(M.SIT)
		return
	look()
	if mood == M.WARN:
		if t >= WARNS * 0.5 and t - dt < WARNS * 0.5:
			glint()
		if not _tempted():
			go(M.SIT)
		elif t > WARNS:
			_get_up()
			go(M.SWOOP)
			_missed = false
			_closest = INF
			_dizzy = 0.0
			_heading = (duck.center() - center()).angle() - _side * 0.9
			_pace = 150.0
			_turn = 0.0
			_loop = 0.0
			Game.sfx_at("pigeon_wings", global_position, -1.0, 0.05, 1.1)
		return
	_coo -= dt * (3.0 if _someone_busy() else 1.0)
	if _coo < 0.0:  # The others make noise while one of them works.
		_coo = randf_range(3.0, 9.0)
		_squash = Vector2(0.85, 1.2)
		Game.sfx_at("pigeon_coo", global_position, -9.0, 0.12)
	if not _tempted():
		_wants = move_toward(_wants, 0.0, dt)
		return
	_wants += dt
	if _wants > GREED * (1.0 + _quirk) and Game.time > _next_theft and not _someone_busy() and _way_is_clear():
		_wants = 0.0
		_next_theft = Game.time + CALM
		go(M.WARN)
		Game.sfx_at("pigeon_call", global_position, 1.0, 0.04)


# --------------------------------------------------------------------------- flying

## Beats its three wings towards a place. Two wings against one: every beat turns it a little, and it
## has to steer against that all the time. Now and then the tail gets tired, and then the third wing
## wins: it wobbles off course, or goes right round in a loop.
func _fly(dt: float, goal: Vector2, power: float) -> void:
	var heavy := 1.0 + 0.16 * fat
	_beat += dt * TAU * (6.4 + 2.0 * power) / heavy
	var stroke := maxf(0.0, sin(_beat))
	var far := goal.distance_to(global_position)
	var off := wrapf((goal - global_position).angle() - _heading, -PI, PI)
	var bite := clampf(_pace / CRUISE, 0.25, 1.0)
	var now := fmod(t + _quirk, 0.85)
	_dizzy -= dt
	if _loop > 0.0:
		_turn = lerpf(_turn, _side * 9.0, 1.0 - exp(-14.0 * dt))
		_loop -= absf(_turn) * dt
		bite = 0.0
	elif absf(off) > 0.6 and far < 150.0:  # Overshot. It spreads its tail, brakes and turns on the spot.
		bite = 1.1
		_pace = move_toward(_pace, 85.0, 1100.0 * dt)
	elif now < 0.24 and far > 95.0:
		bite = 0.1
		if _dizzy <= 0.0 and now >= 0.12 and now - dt < 0.12 and randf() < (0.3 if mood == M.SWOOP else 0.6):
			_loop = TAU * 0.92
			_dizzy = 1.9
	if _loop <= 0.0:
		_turn += (clampf(off * 95.0, -TAIL, TAIL) * bite + _side * THIRD * stroke * power - _turn * 6.0) * dt
	_heading = wrapf(_heading + _turn * dt, -PI, PI)
	_pace += (LIFT * power * stroke / heavy - THIN_AIR * _pace * _pace * heavy + FALLS * sin(_heading)) * dt
	_pace = clampf(_pace, 50.0, 330.0)
	velocity = Vector2.from_angle(_heading) * _pace
	if absf(velocity.x) > 20.0:
		facing = int(signf(velocity.x))
	if fmod(_beat, TAU) < dt * 50.0 and randf() < 0.3:
		Game.sfx_at("pigeon_wings", global_position, -19.0, 0.2, 1.3)


func _swoop(dt: float, duck: Duckling) -> void:
	var to := duck.center() - center()
	_fly(dt, duck.global_position + duck.velocity * clampf(to.length() / 320.0, 0.0, 0.25) if not _missed else _goal, 1.35)
	if _missed or t > 2.0 or duck.food <= 0 or duck.hp <= 0:
		_take_off_in_flight(M.HOP)
		return
	var by := center() + velocity * dt
	var touched_what := duck.touched_by(_was_at, by, 5.0)
	if touched_what != "":
		var way := velocity.normalized()
		if duck.iframes > 0.0 or _guarded(duck, way):
			var answer := duck.receive({"dir": way, "damage": 0, "force": 0.4, "strain": 0.1, "at": center()})
			if answer in ["parry", "block"]:
				_wants = -1.5
				_tumble(-way * (190.0 if answer == "parry" else 110.0) + Vector2(0, -80))
				if answer == "parry":
					Game.sfx("pigeon_call", -4.0, 0.05, 0.8)
				return
			_missed = true
		elif touched_what == "body" and duck.invuln <= 0.0:
			_steal(duck)
			return
	_closest = minf(_closest, to.length())
	if to.length() > _closest + 34.0 and _closest < 80.0:  # Past you. It doesn't try twice.
		_missed = true


## Would the open umbrella stop something that comes this way? The same rule as in Duckling.receive.
func _guarded(duck: Duckling, way: Vector2) -> bool:
	var u := duck.umbrella
	var expanding := u.is_expanding()
	if not u.is_shield() and not expanding:
		return false
	return duck.aim_dir().dot(-way) > 0.1 or (expanding and duck.to_world_dir(Vector2.from_angle(u.aim)).dot(-way) > 0.0)


func _steal(duck: Duckling) -> void:
	loot = mini(duck.food, 2 if duck.food >= 5 else 1)
	duck.food -= loot
	duck.body.squash_vel += Vector2(7.0, -6.0)
	duck.body.beak_open = 0.3
	Game.sfx("pigeon_steal", -1.0, 0.04)
	Game.sfx_at("pigeon_wings", global_position, -4.0, 0.05, 1.2)
	Game.fx.sparks(center(), -velocity.normalized(), 7, SEED)
	Game.fx.feathers(center(), velocity * 0.2, 2, BODY_LIT)
	Game.kick += velocity.normalized() * 2.0
	_next_theft = Game.time + CALM
	_dizzy = 0.4
	_take_off_in_flight(M.FLEE)


func _take_off_in_flight(next: int) -> void:
	charging = false
	_loop = 0.0
	go(next)
	_pick_perch()


# --------------------------------------------------------------------------- looks

func _draw_mob() -> void:
	var flying := _wing > 0.4
	var tilt := 0.0
	if mood == M.TUMBLE:
		tilt = _heading
	elif flying:  # Leans into where it flies, but never upside down for long.
		tilt = clampf(asin(clampf(sin(_heading), -1.0, 1.0)) * facing, -0.9, 0.9) * 0.8
	var round_ := 1.0 + 0.15 * fat
	var neck := 0.0
	var nod := 0.0
	if mood == M.WARN:
		neck = 4.5 * smoothstep(0.0, 0.14, t)
	elif not flying:  # A quick nod forwards, a slow one back.
		_bob += get_process_delta_time() * (1.5 + 0.6 * _quirk) * (1.7 if _wants > 0.0 else 1.0)
		nod = pow(maxf(0.0, 1.0 - fmod(_bob, 1.0) * 1.6), 2.0) * 2.4
	art.draw_set_transform(middle, tilt * facing if mood != M.TUMBLE else tilt, Vector2(facing, 1) * _squash)
	var stroke := sin(_beat)
	_wing_far(stroke, round_)
	# Tail, body, breast.
	art.draw_colored_polygon(PackedVector2Array([Vector2(-5, -2), Vector2(-13, 0.5), Vector2(-13.5, 3), Vector2(-5, 3)]), BODY_DARK)
	art.draw_line(Vector2(-12.5, 0.8), Vector2(-13, 3), Color("#20283a"), 1.0)
	art.draw_circle(Vector2(-2.0, 0.6), 5.2 * round_, BODY_DARK)
	art.draw_circle(Vector2(-1.2, 0.0), 4.9 * round_, BODY)
	art.draw_circle(Vector2(1.6, 0.4 + fat * 0.7), 4.0 * round_, BODY)
	art.draw_circle(Vector2(2.4, -0.8), 2.6 * round_, BODY.lerp(NECK_LIT, 0.55))
	if not flying:
		for x: float in [-1.0, 2.0]:
			art.draw_line(Vector2(x, 4.6), Vector2(x, 7.4), PINK, 1.0)
			art.draw_line(Vector2(x, 7), Vector2(x + 2, 7), PINK, 1.0)
	elif mood == M.TUMBLE:
		for x: float in [-1.0, 2.0]:
			art.draw_line(Vector2(x, 4.6), Vector2(x - 2.0, 8.0 + sin(_time * 31.0 + x)), PINK, 1.0)
	# Neck and head.
	var throat := Vector2(3.4, -3.0)
	var head := Vector2(5.4 + nod, -7.4 - neck + nod * 0.3) if not flying else Vector2(8.4, -3.6)
	art.draw_line(throat, head, NECK, 4.0)
	art.draw_line(throat + Vector2(1.2, 0.6), head + Vector2(1.0, 2.0), NECK_LIT, 1.0)
	art.draw_circle(head, 2.9, BODY_DARK)
	art.draw_circle(head + Vector2(0, -0.5), 2.4, BODY)
	art.draw_rect(Rect2(head + Vector2(2.2, -0.8), Vector2(1.4, 1.4)), Color("#e4e0d6"))
	var gape := 1.2 if mood == M.WARN and t < 0.34 else 0.0
	art.draw_line(head + Vector2(2.6, 0.2 - gape), head + Vector2(5.4, 0.8 - gape), Color("#2a2430"), 1.0)
	art.draw_line(head + Vector2(2.6, 0.9 + gape), head + Vector2(5.0, 1.4 + gape), Color("#2a2430"), 1.0)
	var eye := head + Vector2(0.4, -1.4)
	art.draw_rect(Rect2(eye, Vector2(2, 2)), Color("#ff9a3c") if mood != M.TUMBLE else Color("#e4e0d6"))
	art.draw_rect(Rect2(eye + Vector2(0.6, 0.4), Vector2(1, 1)), Color("#1a1420"))
	_wings_near(stroke, round_)
	if loot > 0:
		for i in loot:
			var s := head + Vector2(5.6 + i * 1.4, 1.6 + i * 2.6)
			_loot_at = middle + Vector2(s.x * facing, s.y).rotated(tilt * facing)
			art.draw_rect(Rect2(s - Vector2(2, 2), Vector2(4, 4)), SEED)
			art.draw_rect(Rect2(s - Vector2(1, 2), Vector2(2, 2)), Color("#fff2c0"))
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(middle + Vector2(facing * 6.0, -17.0))


## The seeds shine, so you always see who has your food.
func _process(dt: float) -> void:
	super(dt)
	if loot > 0 or _shining:
		_shining = loot > 0 and not dead
		queue_redraw()


func _draw() -> void:
	if _shining:
		var beat := 0.8 + 0.2 * sin(_time * 7.0)
		draw_texture_rect(LOOT, Rect2(_loot_at - Vector2(26, 26), Vector2(52, 52)), false, Color(1.0, 0.72, 0.32, 0.85 * beat))
		draw_texture_rect(LOOT, Rect2(_loot_at - Vector2(11, 11), Vector2(22, 22)), false, Color(1.0, 0.86, 0.5, beat))


func _feather(root: Vector2, tip: Vector2, wide: float, color: Color) -> void:
	var side := (tip - root).orthogonal().normalized() * wide
	var mid := root.lerp(tip, 0.45)
	art.draw_colored_polygon(PackedVector2Array([root - side * 0.5, mid - side, tip, mid + side * 0.7, root + side * 0.6]), color)


func _wing_far(stroke: float, _fat: float) -> void:
	if _wing > 0.3:
		_feather(Vector2(1.5, -2.5), Vector2(-5.0, -2.5 - 13.0 * stroke * _wing), 3.0, BODY_DARK)


## The two wings on the wrong side. The third grows out of the middle of its back and is always late.
func _wings_near(stroke: float, round_: float) -> void:
	var late := sin(_beat - 1.5)
	if _wing > 0.3:
		_feather(Vector2(-3.0, -3.0), Vector2(-10.0, -5.0 - 11.0 * late * _wing), 2.6, NECK.darkened(0.35))
		_feather(Vector2(-3.4, -3.0), Vector2(-9.4, -5.4 - 9.0 * late * _wing), 1.0, NECK_LIT.darkened(0.2))
		_feather(Vector2(1.0, -1.5), Vector2(-4.0, -1.5 - 14.0 * stroke * _wing), 3.4, BODY_LIT)
		_feather(Vector2(0.4, -1.5), Vector2(-4.6, -1.0 - 12.0 * stroke * _wing), 1.2, BODY_DARK)
		return
	_feather(Vector2(3.0, -1.4), Vector2(-9.0, 2.6), 3.0 * round_, BODY_LIT)
	for i in 2:  # Two dark bars, as every pigeon has.
		art.draw_line(Vector2(-2.5 - i * 3.0, -1.6), Vector2(-3.5 - i * 3.0, 3.2), BODY_DARK, 1.0)
	var twitch := maxf(0.0, sin(_time * 1.3 + _quirk * 20.0) - 0.86) * 16.0 * sin(_time * 40.0) + (2.0 if mood == M.WARN else 0.0)
	_feather(Vector2(-1.6, -4.0), Vector2(-7.4, -9.6 - twitch), 2.1, NECK.darkened(0.25))  # The one too many doesn't fold.
	art.draw_line(Vector2(-2.2, -4.6), Vector2(-7.0, -9.2 - twitch), NECK_LIT, 1.0)
