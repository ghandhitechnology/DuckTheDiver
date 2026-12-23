class_name TinCrab
extends Mob
## A crab that lives in a food can, because there are no shells left. It lifts its claws, then
## charges. Parry it, or blow a gust of air under it, and it lands on its back.

enum M { WANDER, RAISE, CHARGE, TIRED, ON_BACK }

const SPEED := 205.0
const LABELS: Array[Color] = [Color("#4f8f8a"), Color("#c9a04a"), Color("#7a6a9a")]
const SHELL := Color("#dd6a3a")
const SHELL_LIT := Color("#ffb070")
const SHELL_DARK := Color("#983c2c")

@export_range(0, 2) var label := 0

var _wait := 0.6
var _roll := 0.0
var _dust := 0.0


func _ready() -> void:
	max_hp = 26.0
	meals = 2
	super()


func _act(dt: float) -> void:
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
				velocity.x = move_toward(velocity.x, facing * 24.0 if walking else 0.0, 500.0 * dt)
				if _wait <= 0.0 and floor_now and sees(26.0):
					look()
					go(M.RAISE)
			M.RAISE:
				velocity.x = move_toward(velocity.x, -facing * 14.0, 700.0 * dt)
				look()
				if t > 0.26 and t - dt <= 0.26:
					glint()
				if t > 0.5:
					go(M.CHARGE)
					Game.sfx("clank", -7.0, 0.06, 1.2)
			M.CHARGE:
				velocity.x = move_toward(velocity.x, facing * SPEED, 2600.0 * dt)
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


func _on_hurt(_hit: Dictionary) -> void:
	Game.sfx("clank", -8.0, 0.12, 1.1)


func _on_death(hit: Dictionary) -> void:
	Game.fx.scrap(center(), Vector2(hit.dir.x * 150.0 + randf_range(-30, 30), -230.0), global_position.y, Color("#9fb4b0"))
	for i in 7:
		Game.fx.feathers(center(), hit.dir * 60.0 + Vector2(0, -60), 1, SHELL)


func _draw_mob() -> void:
	var turn := snappedf(_roll, PI / 8.0) * facing
	art.draw_set_transform(Vector2(0, -7).rotated(turn) * 0.0 + Vector2(0, -7), turn, Vector2(facing, 1) * _squash)
	var o := Vector2(0, 7)  # Everything below is drawn from its feet.
	var step := int(_time * (22.0 if mood in [M.CHARGE, M.ON_BACK] else 9.0)) % 2 if absf(velocity.x) > 8.0 or mood == M.ON_BACK else 0
	for i in 3:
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
	# The crab.
	art.draw_rect(Rect2(o + Vector2(3, -10), Vector2(5, 7)), SHELL)
	art.draw_rect(Rect2(o + Vector2(3, -10), Vector2(5, 2)), SHELL_LIT)
	art.draw_rect(Rect2(o + Vector2(3, -4), Vector2(5, 1)), SHELL_DARK)
	for x: float in [4.0, 7.0]:
		art.draw_rect(Rect2(o + Vector2(x, -13), Vector2(1, 3)), SHELL_DARK)
		art.draw_rect(Rect2(o + Vector2(x - 0.5, -15), Vector2(2, 2)), Color("#fff8e4"))
		art.draw_rect(Rect2(o + Vector2(x + 0.5, -14), Vector2(1, 1)), Color("#1a1016"))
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
	_claw(o + Vector2(6, -7), Vector2(11.0 + out, -7.0 - up), SHELL_DARK, mood == M.RAISE)
	_claw(o + Vector2(5, -5), Vector2(9.0 + out, -4.0 - up), SHELL, mood == M.RAISE)
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(Vector2(facing * 8.0, -21.0))


func _claw(from: Vector2, at: Vector2, color: Color, open: bool) -> void:
	at.y += 7.0
	art.draw_line(from, at, color, 2.0)
	art.draw_circle(at, 3.4, color)
	art.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(3, 1)), color.lightened(0.35))
	var snap := 2.0 if open and int(t * 16.0) % 2 == 0 else 1.0
	art.draw_rect(Rect2(at + Vector2(2, -snap * 0.5 - 0.5), Vector2(3, snap)), Color("#3a1a1a"))
