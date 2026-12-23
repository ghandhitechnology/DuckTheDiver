class_name BlackLeech
extends Mob
## It hangs from the ceiling and looks like one more loose cable. It grabs the umbrella, holds it
## shut and hoists you up to drink. Dash to tear free. It can't get a grip on an open umbrella.
##
## Place it where it holds on to the ceiling.

enum M { HANG, STIR, LASH, DRINK, LIMP }

const SKIN := Color("#26282e")

@export var length := 82.0

var rope: Rope
var _grip := 0.0
var _gulp := 0.0
var _gulps: Array[float] = []
var _long := 82.0
var _wait := 0.5


func _ready() -> void:
	max_hp = 15.0
	meals = 2
	bulk = 6.0
	_long = length
	super()
	add_to_group("lights")
	z_index = 9
	rope = Rope.new(global_position, length, 12)


func center() -> Vector2:
	return rope.tip() if rope else global_position


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if dead:
		return Vector2.INF
	for i in range(rope.points.size() - 1, 4, -1):
		if Game.seg_dist(rope.points[i], a, b) < r + bulk * 0.7:
			return rope.points[i]
	return Vector2.INF


func touch_at(_at: Vector2, _r: float) -> Vector2:
	return Vector2.INF  # It grabs. It does not bump.


func come_back() -> void:
	_let_go()
	super()
	_long = length
	rope = Rope.new(_home, length, 12)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if dead:
		return
	for i in range(2, rope.points.size()):
		var d := rope.points[i] - at
		if d.length() < radius:
			rope.push(i, (d.normalized() + dir) * power * 2.6 * (1.0 - d.length() / radius))
	if mood == M.STIR and center().distance_to(at) < radius:
		go(M.LIMP)


func _let_go() -> void:
	if mood == M.DRINK and Game.player:
		Game.player.umbrella.seized = false


func _exit_tree() -> void:
	_let_go()


func _physics_process(dt: float) -> void:
	if dead:
		return
	t += dt
	_time += dt
	_wait -= dt
	_tell -= dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	var duck := Game.player
	helpless = mood == M.LIMP
	var hold := Vector2.INF
	var want := length
	var reach := _home.distance_to(duck.hand())
	match mood:
		M.HANG:
			rope.push(rope.points.size() - 1, Vector2(sin(_time * 0.9) * 0.014, 0))
			if _wait < 0.0 and duck.hp > 0 and duck.state != Duckling.S.REST and duck.global_position.y > _home.y \
					and absf(duck.global_position.x - _home.x) < 34.0 and reach < length + 46.0 and not Game.is_lit(duck.center()):
				go(M.STIR)
				Game.sfx_at("creak", center(), -9.0, 0.1, 1.4)
		M.STIR:  # The cable turns its head.
			var to := (duck.tip() - center()).normalized()
			rope.push(rope.points.size() - 1, to * 0.16 - Vector2(0, 0.13))
			if t > 0.14 and t - dt <= 0.14:
				glint()
			if t > 0.36:
				go(M.LASH)
				Game.sfx_at("hiss", center(), -5.0, 0.08, 0.85)
		M.LASH:
			var goal := duck.tip()
			var step := (goal - center()).limit_length(620.0 * dt)
			hold = center() + step
			want = length + 50.0
			if goal.distance_to(hold) < 9.0:
				if duck.iframes > 0.0 or duck.umbrella.open > 0.3 or duck.umbrella.flipped or duck.state in [Duckling.S.FINISH, Duckling.S.DEAD]:
					_slide_off()
				else:
					go(M.DRINK)
					_grip = 1.0
					_gulp = 0.9
					duck.umbrella.release()
					duck.umbrella.seized = true
					duck.air_dash = true
					duck.dash_wait = 0.0
					Game.sfx("squelch", -2.0, 0.05, 0.75)
					Game.hitstop(0.05)
					Game.shake(0.2)
			elif t > 0.3:
				_slide_off()
		M.DRINK:
			_drink(dt, duck)
			hold = duck.tip()
			want = length * 0.62
		M.LIMP:
			if t > 1.9:
				_wait = 1.2
				go(M.HANG)
	_long = move_toward(_long, want, dt * (240.0 if mood == M.LASH else 46.0))
	rope.gap = _long / (rope.points.size() - 1)
	rope.tick(dt, _home, 760.0, 2.2 if mood != M.LASH else 6.0, hold)


func _drink(dt: float, duck: Duckling) -> void:
	duck.umbrella.seized = true
	# Hauls you up by the umbrella until your feet leave the ground.
	var over := duck.tip().distance_to(_home) - _long
	if over > 0.0:
		var up := (_home - duck.tip()).normalized()
		duck.velocity += up * minf(2600.0, over * 210.0 + 500.0) * dt
		duck.velocity -= duck.velocity * minf(1.0, 3.5 * dt)
	duck.umbrella.aim = Vector2((_home.x - duck.hand().x) * duck.facing, _home.y - duck.hand().y).angle()
	_gulp -= dt
	if _gulp < 0.0:
		_gulp = 1.25
		_gulps.append(0.0)
		Game.sfx("gulp", -4.0, 0.08)
		duck.sicken(1.0)
	if duck.state == Duckling.S.DASH:
		_grip = 0.0
	elif duck.state in [Duckling.S.SWING, Duckling.S.THRUST, Duckling.S.DOWN_STAB]:
		_grip -= dt * 1.5
	if _grip <= 0.0 or duck.hp <= 0 or t > 7.0:
		_tear_off(duck)


func _tear_off(duck: Duckling) -> void:
	duck.umbrella.seized = false
	duck.gain_flow(0.2)
	Game.sfx("squelch", -1.0, 0.05, 1.2)
	Game.sfx("bloom", -8.0, 0.05, 1.5)
	Game.hitstop(0.06)
	Game.shake(0.25)
	Game.fx.sparks(center(), Vector2(duck.facing, -0.3), 8, Color("#c9d3a0"))
	Game.fx.cut_mark(center(), Vector2(duck.facing, -0.3), 14.0)
	for i in range(3, rope.points.size()):
		rope.push(i, Vector2(randf_range(-3, 3) - duck.facing * 2.0, -1.0))
	go(M.LIMP)


func _slide_off() -> void:
	Game.sfx("block", -8.0, 0.06, 1.3)
	rope.push(rope.points.size() - 1, Vector2(randf_range(-4, 4), -4))
	go(M.LIMP)


func take_hit(hit: Dictionary) -> void:
	if dead:
		return
	hp -= hit.damage * (1.5 if helpless else 1.0)
	_flash = 0.8
	var from := mood
	for i in range(4, rope.points.size()):
		rope.push(i, hit.dir * 2.6 * hit.power * i / rope.points.size())
	Game.sfx("squelch", -4.0, 0.12)
	Game.fx.sparks(hit.at, hit.dir, 5, Color("#d8dcc0"))
	Game.fx.cut_mark(hit.at, hit.dir, 11.0)
	if hp <= 0.0:
		_let_go()
		_die(hit)
	elif from == M.DRINK:
		_grip -= 0.45
	elif from != M.LIMP:
		go(M.LIMP)


func _on_death(hit: Dictionary) -> void:
	for p in rope.points:
		Game.fx.feathers(p, hit.dir * 40.0, 1, SKIN.lightened(0.15))
	Game.fx.fumes(center(), 8, Color("#8fae5a"))


func shine(on: Node2D, seen: Rect2) -> void:
	if dead or not seen.has_point(center()):
		return
	if mood in [M.STIR, M.LASH, M.DRINK]:
		Dark.glow(on, center(), 30.0, Color("#ff5a48"), 0.9)


func _draw_mob() -> void:
	art.draw_set_transform(-global_position)
	var p := rope.points
	var n := p.size()
	var breath := sin(_time * 2.0)
	for i in _gulps.size():
		_gulps[i] += get_process_delta_time() * 1.6
	_gulps = _gulps.filter(func(g): return g < 1.0)
	# Hanging still it is exactly as thick as a cable. Only the slow breathing gives it away.
	var awake := 0.0 if mood in [M.HANG, M.LIMP] else 1.0
	for layer in 2:
		for i in n - 1:
			var f := float(i) / n
			var w := 2.0 + awake * 2.4 * f + 0.5 * maxf(0.0, breath) * f
			for g in _gulps:
				w += 4.0 * exp(-pow((f - (1.0 - g)) * 9.0, 2.0))
			if layer == 0:
				art.draw_line(p[i], p[i + 1], SKIN.darkened(0.5), w + 1.0)
			else:
				art.draw_line(p[i] + Vector2(0.5, 0), p[i + 1] + Vector2(0.5, 0), SKIN.lightened(0.16 + 0.1 * (i % 2) * awake), maxf(1.0, w - 1.0))
	if awake > 0.0:  # The mouth: a ring of teeth around something red.
		var at := p[n - 1]
		var d := (p[n - 1] - p[n - 2]).normalized()
		art.draw_circle(at, 4.6, SKIN.darkened(0.4))
		art.draw_circle(at + d, 3.4, Color("#a8322e"))
		art.draw_circle(at + d * 1.6, 1.8, Color("#3a0f12"))
		for k in 6:
			var a := k * TAU / 6.0 + _time * 2.0
			art.draw_rect(Rect2((at + d + Vector2.from_angle(a) * 3.2).round(), Vector2.ONE), Color("#fff1d8"))
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(center() - global_position)
