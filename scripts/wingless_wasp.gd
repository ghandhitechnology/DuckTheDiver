class_name WinglessWasp
extends Mob
## A marsh wasp the waste has robbed of its wings. It is blind and runs at any noise. Walk slowly
## behind an open umbrella and it never knows you were there.

enum M { WANDER, HUNT, CROUCH, LEAP, ON_BACK }

## A swarm takes turns. Only one leaps at a time, so every leap can be answered.
static var _next_leap := 0.0

var _legs := Legs.new(3, 5.0, 5.0)
var _sound := Vector2.ZERO  ## Where it last heard something.
var _heard := 0.0
var _burst := 0.0
var _roll := 0.0


func _ready() -> void:
	max_hp = 10.0
	meals = 1
	middle = Vector2(0, -5)
	bulk = 6.5
	hurt_r = 3.0
	super()
	add_to_group("ears")
	add_to_group("lights")
	facing = 1 if randf() < 0.5 else -1
	_legs.plant(center(), global_position.y)


func heard(at: Vector2, reach: float) -> void:
	if dead or helpless or at.distance_to(center()) > reach * 1.15:
		return
	if _heard <= 0.0:
		_wake()
	_sound = at
	_heard = 2.6


func _wake() -> void:
	_flash = 0.25
	Game.sfx_at("hiss", global_position, -10.0, 0.15, 1.6)
	velocity.y = -60.0


func _act(dt: float) -> void:
	velocity.y = minf(420.0, velocity.y + 900.0 * dt)
	_heard -= dt
	_burst -= dt
	var floor_now := is_on_floor()
	charging = mood == M.LEAP
	helpless = mood == M.ON_BACK
	var duck := Game.player
	var way := signf(_sound.x - global_position.x)
	match mood:
		M.WANDER:
			if absf(global_position.x - _home.x) > roam:
				facing = int(signf(_home.x - global_position.x))
			elif floor_now and (not ground_ahead(facing) or Game.is_lit(center() + Vector2(facing * 14.0, 0))):
				facing = -facing
			# Short twitchy runs with long stops.
			var going := fmod(_time * 1.7 + _home.x, 2.8) < 0.7
			velocity.x = move_toward(velocity.x, facing * 46.0 if going else 0.0, 900.0 * dt)
			if _heard > 0.0:
				go(M.HUNT)
		M.HUNT:
			if way != 0.0:
				facing = int(way)
			if _burst < -0.09:
				_burst = randf_range(0.16, 0.34)
				if randf() < 0.6:
					Game.sfx_at("skitter", global_position, -11.0, 0.25, 1.35)
			var want := facing * 158.0 if _burst > 0.0 else 0.0
			var blocked := floor_now and not ground_ahead(facing)
			if blocked or Game.is_lit(center() + Vector2(facing * 14.0, 0)):
				want = 0.0
			if absf(_sound.x - global_position.x) < 9.0:
				want = 0.0
			var near := duck != null and duck.hp > 0 and absf(duck.center().x - center().x) < 58.0 \
					and absf(duck.center().y - center().y) < 40.0
			if near and absf(duck.center().x - center().x) < 40.0:  # Keeps its distance until it is its turn.
				want = -signf(duck.center().x - center().x) * 70.0
			velocity.x = move_toward(velocity.x, want, 1700.0 * dt)
			if _heard < 0.0 or absf(global_position.x - _home.x) > roam + sight * 1.6:
				go(M.WANDER)
			elif near and floor_now and _reel <= 0.0 and Game.time > _next_leap and absf(_sound.x - duck.global_position.x) < 60.0:
				_next_leap = Game.time + 1.05
				go(M.CROUCH)
		M.CROUCH:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * dt)
			look()
			if t > 0.1 and t - dt <= 0.1:
				glint()
			if t > 0.3:
				velocity = Vector2(facing * 215.0, -150.0)
				go(M.LEAP)
		M.LEAP:
			if floor_now and t > 0.08:
				velocity.x *= 0.4
				go(M.WANDER)
				_heard = 1.0
				_reel = 0.35  # Winded for a moment.
		M.ON_BACK:
			if floor_now:
				velocity.x = move_toward(velocity.x, 0.0, 340.0 * dt)
			if t > 1.8:
				velocity.y = -120.0
				go(M.WANDER)
	_roll = move_toward(_roll, PI if mood == M.ON_BACK else 0.0, dt * 16.0)
	_legs.tick(dt, center(), velocity.x, global_position.y, -1.0, floor_now and mood != M.ON_BACK)


func _knocked_over() -> void:
	if mood != M.ON_BACK:
		go(M.ON_BACK)
		helpless = true
		velocity.y = minf(velocity.y, -130.0)


func _on_hurt(_hit: Dictionary) -> void:
	_heard = 3.0
	_sound = Game.player.global_position


func _on_death(hit: Dictionary) -> void:
	Game.sfx("squelch", -6.0, 0.1, 1.5)
	for i in 5:
		Game.fx.feathers(center(), hit.dir * 60.0, 1, Color("#c9c06a") if i % 2 else Color("#33303a"))


func shine(on: Node2D, seen: Rect2) -> void:
	if dead or not seen.has_point(global_position):
		return
	var beat := 0.5 + 0.5 * sin(_time * (13.0 if _heard > 0.0 else 3.2))
	Dark.glow(on, center() + Vector2(-facing * 4.0, 0), 34.0, Color("#d7e24a"), 0.35 + 0.5 * beat)
	Dark.glow(on, center() + Vector2(-facing * 4.0, 0), 12.0, Color("#f2ff8a"), 0.7 + 0.5 * beat)


func _draw_mob() -> void:
	var body := center() - global_position
	var dark := Color("#2a2730")
	if mood != M.ON_BACK:
		_legs.draw(art, global_position, center(), -1.0, 5.0, dark, false)
	art.draw_set_transform(body, snappedf(_roll, PI / 8.0) * facing, Vector2(facing, 1) * _squash)
	# A swollen, glowing belly with dark bands, dragged behind.
	var swell := 1.0 + 0.12 * sin(_time * (13.0 if _heard > 0.0 else 3.2))
	art.draw_circle(Vector2(-5, 0.5), 4.2 * swell, Color("#8c9a2e"))
	art.draw_circle(Vector2(-5.5, -0.5), 3.0 * swell, Color("#dbe65a"))
	art.draw_rect(Rect2(-7, -3, 1, 7), dark)
	art.draw_rect(Rect2(-4, -4, 1, 8), dark)
	art.draw_line(Vector2(-9, 2), Vector2(-12, 3), Color("#f4efc8"), 1.0)
	art.draw_rect(Rect2(-1, -3, 4, 5), Color("#4a4452"))
	# Two torn stumps where the wings were.
	art.draw_line(Vector2(0, -3), Vector2(-3, -6 + sin(_time * 31.0) * 1.2), Color("#b8c4ba"), 1.0)
	art.draw_line(Vector2(2, -3), Vector2(1, -6 - sin(_time * 29.0) * 1.0), Color("#b8c4ba"), 1.0)
	art.draw_rect(Rect2(3, -3, 5, 5), Color("#5d5666"))
	art.draw_rect(Rect2(3, -3, 5, 1), Color("#8d8598"))
	art.draw_rect(Rect2(5, -2, 3, 2), Color("#cfcabb"))  # Blind.
	var bite := 1.5 if mood in [M.CROUCH, M.LEAP] else 0.5
	art.draw_line(Vector2(8, 0), Vector2(11, -bite), dark, 1.0)
	art.draw_line(Vector2(8, 1), Vector2(11, 1 + bite), dark, 1.0)
	for k in 2:  # Feelers that never stop.
		art.draw_line(Vector2(6, -3), Vector2(10 + k * 2, -7 + sin(_time * 9.0 + k * 1.4) * 2.0), dark, 1.0)
	art.draw_set_transform(Vector2.ZERO)
	if mood != M.ON_BACK:
		_legs.draw(art, global_position, center(), -1.0, 5.5, dark.lightened(0.14), true)
	draw_glint(body + Vector2(facing * 6.0, -3.0))
