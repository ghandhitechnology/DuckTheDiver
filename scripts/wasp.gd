class_name Wasp
extends Mob
## A marsh wasp. It hovers just out of reach, pulls back, then dives sting first. It weighs
## almost nothing, so any wind or bloom throws it around.

enum M { HOVER, AIM, DIVE, AWAY, DIZZY }

var _to := Vector2.RIGHT
var _wait := 0.8
var _wings := 0.0
var _streak := 0.0


func _ready() -> void:
	max_hp = 8.0
	meals = 1
	middle = Vector2.ZERO
	bulk = 6.5
	hurt_r = 3.5
	super()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func _act(dt: float) -> void:
	_wait -= dt
	charging = mood == M.DIVE
	helpless = mood == M.DIZZY
	var duck := Game.player
	var wind := Game.wind_at(center())
	match mood:
		M.HOVER:
			var goal := _home + Vector2(sin(_time * 0.8) * roam * 0.6, sin(_time * 1.9) * 7.0)
			if sees(100.0):
				look()
				var side := signf(global_position.x - duck.global_position.x)
				goal = duck.center() + Vector2((side if side != 0.0 else 1.0) * 58.0, -42.0 + sin(_time * 3.0) * 6.0)
				if _wait <= 0.0 and _reel <= 0.0 and global_position.distance_to(goal) < 34.0:
					go(M.AIM)
			else:
				facing = int(signf(goal.x - global_position.x)) if absf(goal.x - global_position.x) > 4.0 else facing
			velocity = velocity.lerp((goal - global_position).limit_length(46.0) * 2.4 + wind * 0.8, 1.0 - pow(0.001, dt * 0.7))
		M.AIM:
			look()
			_to = (duck.center() + duck.velocity * 0.1 - center()).normalized()
			velocity = velocity.lerp(-_to * 34.0 + wind * 0.8, 1.0 - pow(0.001, dt * 1.4))
			if t > 0.18 and t - dt <= 0.18:
				glint()
			if t > 0.42:
				go(M.DIVE)
				_streak = 0.0
				Game.sfx("buzz", -4.0)
		M.DIVE:
			velocity = _to * 285.0 + wind * 0.5
			_streak -= dt
			if _streak <= 0.0:
				_streak = 0.04
				Game.fx.lance(center() - _to * 20.0, center(), 2.2, Color("#ffcf5a"), 0.12)
			if t > 0.42 or get_slide_collision_count() > 0:
				velocity *= 0.3
				go(M.AWAY)
		M.AWAY:
			velocity = velocity.lerp(Vector2(-_to.x * 40.0, -95.0) + wind, 1.0 - pow(0.001, dt * 0.8))
			if t > 0.5:
				_wait = randf_range(0.7, 1.3)
				go(M.HOVER)
		M.DIZZY:
			velocity.y += 620.0 * dt
			velocity.x = move_toward(velocity.x, 0.0, 90.0 * dt)
			if get_slide_collision_count() > 0:
				velocity.x = move_toward(velocity.x, 0.0, 700.0 * dt)
			if t > 1.7:
				_wait = 0.8
				go(M.HOVER)


func _knocked_over() -> void:
	go(M.DIZZY)
	helpless = true


func _on_death(hit: Dictionary) -> void:
	for i in 6:
		Game.fx.feathers(center(), hit.dir * 70.0, 1, Color("#f2b13a") if i % 2 else Color("#d9efe8"))


func _process(dt: float) -> void:
	_wings += dt
	super(dt)


func _draw_mob() -> void:
	var turn := 0.0
	if mood == M.DIVE:  # Tail first.
		turn = wrapf(_to.angle() - (0.0 if facing > 0 else PI), -PI, PI) + PI * 0.75 * facing
	elif mood == M.DIZZY:
		turn = t * 9.0
	elif mood == M.AIM:
		turn = -0.7 * facing * smoothstep(0.0, 0.3, t)
	art.draw_set_transform(Vector2(randf_range(-0.7, 0.7) if mood == M.AIM else 0.0, 0.0), snappedf(turn, PI / 8.0), Vector2(facing, 1) * _squash)
	# Wings, a blur.
	if mood != M.DIZZY:
		var up := int(_wings * 40.0) % 2 == 0
		var glass := Color("#e6fbf2")
		art.draw_line(Vector2(0, -2), Vector2(-6, -9) if up else Vector2(-8, -3), glass, 3.0)
		art.draw_line(Vector2(1, -2), Vector2(0, -10) if up else Vector2(-3, -7), glass.darkened(0.2), 2.0)
	# Sting, striped body, chest, head.
	art.draw_line(Vector2(-9, 3), Vector2(-12, 5), Color("#fff3d0"), 1.0)
	art.draw_rect(Rect2(-9, 0, 3, 4), Color("#3a2230"))
	art.draw_rect(Rect2(-7, -1, 2, 5), Color("#ffb833"))
	art.draw_rect(Rect2(-5, -2, 2, 6), Color("#3a2230"))
	art.draw_rect(Rect2(-3, -2, 2, 5), Color("#ffb833"))
	art.draw_rect(Rect2(-1, -3, 4, 5), Color("#5a3040"))
	art.draw_rect(Rect2(3, -3, 4, 5), Color("#ffb833"))
	art.draw_rect(Rect2(5, -2, 2, 2), Color("#c22c2c"))
	art.draw_line(Vector2(6, -3), Vector2(8, -6), Color("#3a2230"), 1.0)
	for i in 2:
		art.draw_line(Vector2(i * 2, 2), Vector2(i * 2 + 1, 5), Color("#3a2230"), 1.0)
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(Vector2(facing * 5.0, -2.0))
