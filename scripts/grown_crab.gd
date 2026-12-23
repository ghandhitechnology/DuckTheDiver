class_name GrownCrab
extends Mob
## A tin crab that never left its can. It has grown through the metal, it has too many legs, and
## it lives on the ceiling. It drops when you walk underneath. Hold the umbrella overhead and it
## lands on its back.
##
## Place it on the ceiling: its position is where its feet hold on.

enum M { CLING, SHAKE, DROP, LANDED, CRAWL, CROUCH, LEAP, ON_BACK }

const HIDE := Color("#56625e")
const HIDE_LIT := Color("#a9b8ac")
const HIDE_DARK := Color("#20292a")
const FLESH := Color("#a5757b")
const FLESH_LIT := Color("#e2bcb2")
const EYES: Array[Vector2] = [Vector2(7, -11), Vector2(10, -9), Vector2(8, -7), Vector2(11, -12), Vector2(5, -13)]

var _legs := Legs.new(4, 13.0, 9.0)
var _wait := 1.0
var _roll := 0.0
var _side := 1.0  ## 1 hangs from the ceiling, -1 stands on the floor. In between, it is falling.
var _tick := 0.0


func _ready() -> void:
	max_hp = 42.0
	meals = 3
	bulk = 10.0
	hurt_r = 7.0
	super()
	add_to_group("lights")
	middle = Vector2(0, 8)
	_legs.plant(center(), _home.y)
	go(M.CLING)


func come_back() -> void:
	super()
	_side = 1.0
	_roll = 0.0
	middle = Vector2(0, 8)
	_legs.plant(center(), _home.y)


func touch_hit() -> Dictionary:
	var hit := {"damage": 1, "force": 1.1, "strain": 0.3, "strike": charging}
	if mood == M.DROP:
		hit.dir = Vector2.DOWN
	return hit


func touched(answer: String) -> void:
	if mood == M.DROP and answer in ["block", "parry"]:
		var away := signf(global_position.x - Game.player.global_position.x)
		_knocked_over()
		velocity = Vector2((away if away != 0.0 else 1.0) * 120.0, -150.0)
		return
	super(answer)
	if mood == M.CLING:  # The base sends every animal back to its first mood.
		go(M.LANDED)


func _under_it() -> bool:
	var duck := Game.player
	if duck == null or duck.hp <= 0:
		return false
	var d := duck.global_position - global_position
	return d.y > 40.0 and d.y < 330.0 and absf(d.x + duck.velocity.x * 0.34) < 17.0


func _act(dt: float) -> void:
	_wait -= dt
	_tick -= dt
	var duck := Game.player
	charging = mood in [M.DROP, M.LEAP]
	helpless = mood == M.ON_BACK
	var far := absf(duck.global_position.x - global_position.x) if duck else 999.0
	var floor_now := is_on_floor()
	if mood in [M.CLING, M.SHAKE]:
		velocity = Vector2.ZERO
		global_position.y = _home.y
	else:
		velocity.y = minf(620.0, velocity.y + (1500.0 if mood == M.DROP else 900.0) * dt)
	match mood:
		M.CLING:
			# It moves in short bursts and then holds completely still.
			var creeping := fmod(_time, 3.4) < 1.1
			if absf(global_position.x - _home.x) > roam:
				facing = int(signf(_home.x - global_position.x))
			if Game.is_lit(center() + Vector2(facing * 26.0, 0)):
				facing = -facing
			if creeping:
				velocity.x = facing * 44.0
				if _tick < 0.0 and far < 330.0:
					_tick = randf_range(0.09, 0.2)
					Game.sfx_at("skitter", global_position, -15.0, 0.25, 0.7)
			if _wait < 0.0 and _under_it():
				go(M.SHAKE)
				Game.sfx_at("creak", global_position, -2.0, 0.06)
		M.SHAKE:
			if t > 0.16 and t - dt <= 0.16:
				glint()
			if randf() < dt * 30.0:
				Game.fx.dust(global_position + Vector2(randf_range(-12, 12), 4), 1, Vector2(0, 50))
			if t > 0.4:
				go(M.DROP)
				middle = Vector2(0, -8)
				global_position.y += 19.0
				velocity = Vector2(0, 60)
				Game.sfx_at("hiss", global_position, -4.0, 0.08)
		M.DROP:
			if floor_now or t > 1.6:
				go(M.LANDED)
				Game.sfx("hit_big", -5.0, 0.06, 0.85)
				Game.sfx("clank", -5.0, 0.05, 0.6)
				Game.shake(0.3)
				Game.fx.dust(global_position, 12)
				Game.fx.shock(global_position, 90.0, 3.0, 0.3)
				get_tree().call_group("water", "splash", global_position.x, 0.9)
		M.LANDED:
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * dt)
			if t > 0.55:
				_wait = randf_range(0.7, 1.2)
				go(M.CRAWL)
		M.CRAWL:
			look()
			var want := facing * 92.0 if far > 46.0 else 0.0
			if Game.is_lit(center() + Vector2(facing * 24.0, 0)):  # It won't follow you into the light.
				want = -facing * 60.0 if Game.is_lit(center()) else 0.0
			elif not ground_ahead(facing) and floor_now:
				want = 0.0
			elif _wait < 0.0 and far < 92.0 and floor_now:
				go(M.CROUCH)
			if fmod(_time, 1.3) > 0.95:  # Stops dead, listens, comes on again.
				want = 0.0
			velocity.x = move_toward(velocity.x, want, 900.0 * dt)
			if far > 430.0:
				come_back()
		M.CROUCH:
			velocity.x = move_toward(velocity.x, -facing * 16.0, 700.0 * dt)
			if t > 0.14 and t - dt <= 0.14:
				glint()
			if t > 0.38:
				look()
				velocity = Vector2(facing * clampf(far * 2.6, 110.0, 250.0), -215.0)
				Game.sfx_at("hiss", global_position, -4.0, 0.08, 1.15)
				go(M.LEAP)
		M.LEAP:
			if floor_now and t > 0.1:
				velocity.x *= 0.3
				_wait = randf_range(0.8, 1.5)
				Game.fx.dust(global_position, 5)
				go(M.LANDED)
		M.ON_BACK:
			if floor_now:
				velocity.x = move_toward(velocity.x, 0.0, 320.0 * dt)
			if t > 2.5:
				velocity.y = -160.0
				_wait = 0.6
				go(M.LANDED)
	_side = move_toward(_side, 1.0 if mood in [M.CLING, M.SHAKE] else -1.0, dt * 7.0)
	_roll = move_toward(_roll, PI if mood == M.ON_BACK else 0.0, dt * 15.0)
	var holding := mood in [M.CLING, M.SHAKE] or (floor_now and mood != M.ON_BACK)
	_legs.tick(dt, center(), velocity.x, global_position.y, 1.0 if mood in [M.CLING, M.SHAKE] else -1.0, holding)


func _knocked_over() -> void:
	if mood == M.ON_BACK:
		return
	if mood in [M.CLING, M.SHAKE]:
		middle = Vector2(0, -8)
		global_position.y += 19.0
	Game.sfx("clank", -3.0, 0.06, 0.7)
	go(M.ON_BACK)
	helpless = true
	velocity.y = minf(velocity.y, -120.0)


func _on_hurt(_hit: Dictionary) -> void:
	Game.sfx("squelch", -5.0, 0.12)
	Game.fx.fumes(center(), 3, Color("#b7a6a0"))
	if mood in [M.CLING, M.SHAKE]:
		_knocked_over()
	elif not helpless:
		# The base class sends a hit animal back to its first mood, and this one's is the ceiling.
		(func(): if not dead and mood == M.CLING and _side < 0.9: go(M.CRAWL)).call_deferred()


func go(next: int) -> void:
	if next == M.CLING and middle.y < 0.0 and not dead:
		next = M.CRAWL
	super(next)


func _on_death(hit: Dictionary) -> void:
	Game.sfx("squelch", 0.0, 0.05, 0.8)
	Game.fx.scrap(center(), Vector2(hit.dir.x * 140.0, -220.0), global_position.y, Color("#59645f"))
	Game.fx.scrap(center(), Vector2(-hit.dir.x * 60.0, -170.0), global_position.y, Color("#4a3a34"))
	Game.fx.feathers(center(), hit.dir * 50.0 + Vector2(0, -50), 12, Color("#3a4644"))


func shine(on: Node2D, seen: Rect2) -> void:
	if dead or helpless or not seen.has_point(global_position):
		return
	var anger := 1.0 if mood != M.CLING else 0.62
	var flat := -1.0 if _side > 0.0 else 1.0
	for e in EYES:
		Dark.glow(on, center() + Vector2((e.x + 1.0) * facing, (e.y + 9.0) * flat), 5.0, Color("#ffb27a"), 1.1 * anger)
	Dark.glow(on, center(), 44.0, Color("#c89a8c"), 0.42 * anger)


func _draw_mob() -> void:
	var shudder := randf_range(-1.0, 1.0) if mood == M.SHAKE else 0.0
	var body := center() + Vector2(shudder, 0)
	var up := 1.0 if _side > 0.0 else -1.0
	if mood != M.ON_BACK:
		_legs.draw(art, global_position, body, up, 8.0, HIDE_DARK.lightened(0.1), false)
	var turn := snappedf(_roll, PI / 8.0) * facing
	art.draw_set_transform(body - global_position, turn, Vector2(facing, -1.0 if _side > 0.0 else 1.0) * _squash)
	var o := Vector2(0, 8)  # Drawn from its feet, standing up.
	if mood == M.ON_BACK:
		for i in 8:
			var a := -PI * 0.1 + i * 0.16 + sin(_time * 17.0 + i * 1.9) * 0.3
			var hip := Vector2(-9.0 + i * 2.6, 5.0)
			var knee := hip + Vector2(sin(a - 0.6) * 7.0, 6.0)
			art.draw_line(hip, knee, HIDE_DARK.lightened(0.14), 2.0)
			art.draw_line(knee, knee + Vector2(cos(a * 5.0) * 4.0, 4.0), HIDE_DARK.lightened(0.14), 1.0)
	# The can, crushed and split. Flesh bulges out through the seams.
	var breath := sin(_time * 2.2) * 0.7
	art.draw_circle(o + Vector2(-3, -9), 8.5 + breath * 0.5, FLESH.darkened(0.45))
	art.draw_circle(o + Vector2(-5, -12 - breath * 0.4), 5.2, FLESH.darkened(0.2))
	art.draw_circle(o + Vector2(-6, -13 - breath * 0.4), 2.4, FLESH_LIT.darkened(0.1))
	art.draw_colored_polygon(PackedVector2Array([o + Vector2(-13, -4), o + Vector2(-14, -13), o + Vector2(-9, -16), o + Vector2(-8, -9), o + Vector2(-5, -4)]), HIDE)
	art.draw_colored_polygon(PackedVector2Array([o + Vector2(-3, -4), o + Vector2(-2, -11), o + Vector2(3, -17), o + Vector2(6, -13), o + Vector2(5, -4)]), HIDE)
	art.draw_line(o + Vector2(-14, -13), o + Vector2(-9, -16), HIDE_LIT, 1.0)
	art.draw_line(o + Vector2(-2, -11), o + Vector2(3, -17), HIDE_LIT, 1.0)
	art.draw_rect(Rect2(o + Vector2(-13, -9), Vector2(4, 2)), Color("#7d4a34"))
	art.draw_rect(Rect2(o + Vector2(0, -8), Vector2(4, 3)), Color("#7d4a34"))
	art.draw_rect(Rect2(o + Vector2(-12, -5), Vector2(16, 1)), HIDE_DARK)
	# What is left of the crab.
	art.draw_circle(o + Vector2(7, -8), 5.0, FLESH.darkened(0.3))
	art.draw_circle(o + Vector2(7, -10), 3.2, FLESH)
	for i in EYES.size():
		var e: Vector2 = o + EYES[i]
		var shut := helpless or fmod(_time + i * 0.9, 3.7) < 0.12
		art.draw_rect(Rect2(e.round(), Vector2(2, 1 if shut else 2)), HIDE_DARK if shut else Color("#fff0d0"))
	# One huge claw, one withered one.
	var raise := 0.0
	if mood in [M.CROUCH, M.SHAKE]:
		raise = smoothstep(0.0, 0.14, t) * 9.0
	elif mood in [M.DROP, M.LEAP]:
		raise = 3.0
	art.draw_line(o + Vector2(5, -5), o + Vector2(12, -4), HIDE_DARK, 1.0)
	art.draw_rect(Rect2(o + Vector2(11, -6), Vector2(3, 3)), HIDE)
	var c := o + Vector2(14, -8 - raise)
	art.draw_line(o + Vector2(7, -7), c, HIDE_DARK, 3.0)
	art.draw_circle(c, 5.2, HIDE_DARK)
	art.draw_circle(c + Vector2(-0.5, -0.8), 4.2, HIDE)
	art.draw_line(c + Vector2(-3, -4), c + Vector2(2, -4), HIDE_LIT, 1.0)
	var gape := 4.0 if mood in [M.CROUCH, M.DROP, M.LEAP] else 1.5
	art.draw_line(c + Vector2(3, -2 - gape * 0.4), c + Vector2(9, -1 - gape), HIDE_LIT, 2.0)
	art.draw_line(c + Vector2(3, 1), c + Vector2(9, 1 + gape * 0.5), HIDE, 2.0)
	art.draw_set_transform(Vector2.ZERO)
	if mood != M.ON_BACK:
		_legs.draw(art, global_position, body, up, 10.0, HIDE_DARK.lightened(0.26), true)
	draw_glint(body - global_position + Vector2(facing * 8.0, 4.0 * -up))
