class_name Wasp
extends Mob
## A marsh wasp. It hovers just out of reach, pulls back, then dives sting first. It weighs
## almost nothing, so any wind or bloom throws it around.
##
## Its favourite food is crab. It circles until the soft back of one is turned to it. When something knocks it
## into the water it can only buzz in circles for a while, and hope.

enum M { HOVER, AIM, DIVE, AWAY, DIZZY }

var _to := Vector2.RIGHT
var _wait := 0.8
var _wings := 0.0
var _streak := 0.0
var swims_in: MarshWater  ## The water it has fallen into.
var _soaked := 0.0  ## Seconds until its wings are dry.
var _seat := Vector2.INF  ## Where it sits, or wants to.
var _sitting := false
var _hangs := false  ## Head down, under a roof.
var _subject: Node2D
var _hum := 0.0
var _struck := false
var _side := 1.0
var _careless := -1.0


func _ready() -> void:
	kin = "wasp"
	prey = ["crab", "small"]
	_looks_up = 100.0
	fears = ["spitfish"]
	max_hp = 8.0
	meals = 1
	middle = Vector2.ZERO
	bulk = 6.5
	hurt_r = 3.5
	super()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func _act(dt: float) -> void:
	_wait -= dt
	_soaked -= dt
	charging = mood == M.DIVE
	helpless = mood == M.DIZZY
	if _live(dt):
		charging = false
		return
	_sitting = false
	_hangs = false
	var duck := Game.player
	var wind := Game.wind_at(center())
	match mood:
		M.HOVER:
			var goal := _home + Vector2(sin(_time * 0.8) * roam * 0.6, sin(_time * 1.9) * 7.0)
			if sees(_looks_up):
				look()
				var side := signf(global_position.x - duck.global_position.x)
				goal = duck.center() + Vector2((side if side != 0.0 else 1.0) * 58.0, -42.0 + sin(_time * 3.0) * 6.0)
				if _wait <= 0.0 and _reel <= 0.0 and global_position.distance_to(goal) < 34.0 and my_turn():
					go(M.AIM)
			else:
				facing = int(signf(goal.x - global_position.x)) if absf(goal.x - global_position.x) > 4.0 else facing
			velocity = velocity.lerp((goal - global_position).limit_length(46.0) * 2.4 * vigour() + wind * 0.8, 1.0 - pow(0.001, dt * 0.7))
		M.AIM:
			look()
			_to = (duck.center() + duck.velocity * 0.1 - center()).normalized()
			velocity = velocity.lerp(-_to * 34.0 + wind * 0.8, 1.0 - pow(0.001, dt * 1.4))
			if t > 0.18 and t - dt <= 0.18:
				glint()
			if t > 0.42:
				go(M.DIVE)
				_struck = false
				_streak = 0.0
				Game.sfx("buzz", -4.0)
		M.DIVE:
			velocity = _to * 285.0 + wind * 0.5
			_stray_sting()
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
			_float_on(dt)
			if t > (1.7 if swims_in == null else 3.6):
				_wait = 0.8
				_take_off()
				go(M.HOVER)


func _knocked_over() -> void:
	go(M.DIZZY)
	helpless = true
	_sitting = false
	_hangs = false


func come_back() -> void:
	super()
	swims_in = null
	_soaked = 0.0
	_sitting = false
	_hangs = false


# --------------------------------------------------------------------------- water and strangers

## Wet wings don't fly. It buzzes about on the surface.
func _float_on(_dt: float) -> void:
	if swims_in == null:
		for w: MarshWater in get_tree().get_nodes_in_group("water"):
			var x := global_position.x - w.global_position.x
			if x > 0.0 and x < w.width and global_position.y > w.global_position.y - 2.0 and global_position.y < w.global_position.y + minf(w.depth, 40.0):
				swims_in = w
				t = minf(t, 0.6)
				w.splash(global_position.x, 0.5)
				Game.sfx_at("wasp_wet", center(), -5.0, 0.06)
				break
	if swims_in == null or not is_instance_valid(swims_in):
		swims_in = null
		return
	_soaked = 7.0
	var x := clampf(global_position.x, swims_in.global_position.x + 5.0, swims_in.global_position.x + swims_in.width - 5.0)
	global_position = Vector2(x, PondLeftover.surface(swims_in, x) - 1.0)
	velocity = Vector2(cos(_time * 5.0) * 30.0, 0.0)
	if swims_in is Sewer:
		velocity.x += (swims_in as Sewer).pull_at(x) * 0.6
	if fmod(t, 0.16) < get_physics_process_delta_time():
		swims_in.poke(x, 5.0)
		Game.fx.drops(center(), 1, 0.4)


func _take_off() -> void:
	if swims_in and is_instance_valid(swims_in):
		swims_in.splash(global_position.x, 0.3)
		global_position.y -= 4.0
		velocity.y = -90.0
	swims_in = null
	helpless = false


## The mouth was already open under it.
func slip_away(from: Mob) -> void:
	rival = from
	_take_off()
	velocity = Vector2(dice.randf_range(-60, 60), -190.0)
	go(M.HOVER)
	_whim(W.FLEE)
	Game.sfx_at("wasp_angry", center(), -7.0, 0.08, 1.2)


## A dive that was meant for the duck goes into whoever is in the way.
func _stray_sting() -> void:
	if _struck:
		return
	for m in get_tree().get_nodes_in_group("mobs"):
		if m is Mob and m != self and not m.kin in ["", "wasp"] and not m.dead and m.hit_circle(center(), 2.0) != Vector2.INF:
			_struck = true
			bite(m, 3.0, _to, "sting")
			Game.sfx_at("wasp_sting", center(), -6.0, 0.06)
			return


func _on_hurt(hit: Dictionary) -> void:
	_sitting = false
	if hit.has("by") and hit.kind == "jet":
		_knocked_over()
		velocity = Vector2(hit.dir.x * 60.0, -40.0)
		Game.fx.drops(center(), 8, 0.8)


# --------------------------------------------------------------------------- its own life

func _fly_to(goal: Vector2, speed: float, dt: float, sharp := 1.0) -> float:
	var to := goal - global_position
	var wind := Game.wind_at(center()) * 0.8
	var fast := speed * vigour() * (0.7 if _soaked > 0.0 else 1.0)
	var wobble := Vector2(sin(_time * 7.0 + _home.x), cos(_time * 9.0)) * 12.0
	velocity = velocity.lerp((to * 4.0).limit_length(fast) + wobble + wind, 1.0 - pow(0.001, dt * sharp))
	if absf(to.x) > 6.0:
		facing = int(signf(to.x))
	return to.length()


func _in_reach(what: Node2D) -> bool:
	return super(what) and absf(what.global_position.y - _home.y) < 190.0


## Sits down on something and cleans its feelers.
func _rest(dt: float) -> void:
	if _part == 0:
		_next_step(1)
		_sitting = false
		_seat = _find_seat()
		if _seat == Vector2.INF:
			_whim(W.LOOK)
			return
	if _sitting:
		velocity = Vector2.ZERO
		global_position = _seat
		if dice.randf() < dt * 0.3:
			Game.sfx_at("wasp_hum", center(), -20.0, 0.1)
	elif _fly_to(_seat, 78.0, dt) < 6.0:
		_sitting = true
	elif _part_t > 3.5:
		_whim(W.LOOK)


## The top of something near home that isn't water.
func _find_seat() -> Vector2:
	var space := get_world_2d().direct_space_state
	for i in 9:  # If there is only water around, it looks further away.
		var x := _home.x + dice.randf_range(-1.0, 1.0) * (roam + 40.0 + i * 20.0)
		var ray := PhysicsRayQueryParameters2D.create(Vector2(x, _home.y - 30.0), Vector2(x, _home.y + 150.0), 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y > -0.5:
			continue
		var p: Vector2 = hit.position - Vector2(0, 5)
		var wet := false
		for w: MarshWater in get_tree().get_nodes_in_group("water"):
			wet = wet or (x > w.global_position.x and x < w.global_position.x + w.width and w.global_position.y < p.y + 8.0 and w.global_position.y > _home.y - 30.0)
		if not wet:
			return p
	return Vector2.INF


## Hangs in the air in front of something and looks at it from all sides.
func _look_about(dt: float) -> void:
	if _part == 0:
		_next_step(1)
		_subject = null
		var all: Array[Node2D] = []
		for g: String in ["mobs", "small", "leftovers", "airy"]:
			for n in get_tree().get_nodes_in_group(g):
				if n is Node2D and n != self and n.is_visible_in_tree() and not n is MarshWater and not n is Fx and n.global_position.distance_to(global_position) < 170.0:
					all.append(n)
		if not all.is_empty():
			_subject = all[dice.randi() % all.size()]
	if _subject == null or not is_instance_valid(_subject):
		_fly_to(_home + Vector2(sin(_time * 0.8) * roam * 0.6, sin(_time * 1.9) * 7.0), 60.0, dt)
		return
	var at := _subject.global_position
	_fly_to(at + Vector2(sin(whim_t * 0.9 + _home.x) * 46.0, -34.0 + sin(_time * 2.4) * 5.0), 84.0, dt)
	facing = 1 if at.x > global_position.x else -1


func _hunt(dt: float) -> void:
	_sitting = false
	if quarry is Critter:
		var gap := _fly_to(quarry.global_position + Vector2(0, -2), 104.0, dt, 1.5)
		if gap < 26.0:
			quarry.scare(global_position)
		if gap < 9.0:
			quarry.eaten()
			Game.sfx_at("wasp_sting", center(), -13.0, 0.1, 1.5)
			_won(0.45)
			_whim(W.EAT)
		elif quarry.global_position.y > _home.y + 200.0:
			_lost_it()
	else:
		_circle(dt)


## Round and round. When the soft side comes past, it goes in.
func _circle(dt: float) -> void:
	var it := quarry as Mob
	var at := it.center()
	var eyes := it is Spitfish
	_hum -= dt
	match _part:
		0:
			if _part_t <= dt * 1.5:
				_side = signf(global_position.x - at.x) if global_position.x != at.x else 1.0
			if _fly_to(at + Vector2(_side * 40.0, -34.0), 118.0, dt) < 22.0:
				_next_step(1)
			elif _part_t > 6.0:
				_lost_it()
		1:
			if eyes and it.is_under():  # It can wait. But not for long.
				if _part_t > 3.0:
					_lost_it()
				_fly_to(at + Vector2(_side * 34.0, -40.0), 90.0, dt)
				return
			if fmod(_part_t, 1.15) > 1.15 - dt:  # Over to the other side.
				_side = -_side
			_fly_to(at + Vector2(_side * 40.0, -28.0 + sin(_time * 5.0) * 4.0), 175.0, dt, 1.7)
			facing = 1 if at.x > global_position.x else -1
			if _hum < 0.0:
				_hum = 0.8
				Game.sfx_at("wasp_hum", center(), -12.0, 0.1, 1.2)
			var behind := (global_position.x - at.x) * it.facing < -14.0
			if _part_t > 1.3 and (behind or eyes or _part_t > 4.2):
				_next_step(2)
				_tell = 0.2
				Game.sfx_at("wasp_angry", center(), -8.0, 0.06)
		2:
			_to = (at - center()).normalized()
			facing = 1 if at.x > global_position.x else -1
			velocity = velocity.lerp(-_to * 30.0, 1.0 - pow(0.001, dt * 1.6))
			if _part_t > 0.42:
				_next_step(3)
				Game.sfx_at("buzz", center(), -9.0)
		3:
			velocity = _to * 265.0
			if it.dead or (eyes and it.is_under()):
				_lost_it()
			elif center().distance_to(at) < 13.0:
				_strike(it)
			elif _part_t > 0.34 or get_slide_collision_count() > 0:
				velocity *= 0.3
				_next_step(0)
				_hum = 0.4
				if whim_t > 11.0:
					_lost_it()


func _strike(it: Mob) -> void:
	velocity = Vector2(-_to.x * 60.0, -110.0)
	if it.has_method("fends_off") and it.fends_off(self):
		return
	if it is TinCrab and it._tuck > 0.6:  # Tin.
		Game.sfx_at("tink", center(), -9.0, 0.08)
		Game.fx.sparks(center(), -_to, 4, Color("#fff4d6"))
		_lost_it()
		return
	Game.sfx_at("wasp_sting", center(), -4.0, 0.06)
	Game.fx.cut_mark(it.center(), _to, 7.0)
	bite(it, 4.0, Vector2(_to.x, -0.3), "sting")
	if it is Spitfish or it.dead:
		_won(0.2)
		if not it.dead:
			_whim(W.LOOK)
		return
	# It came away with something.
	var bit := PondLeftover.new()
	bit.bites = 4
	bit.position = it.center()
	bit.velocity = Vector2(-_to.x * 40.0, -90.0)
	get_parent().add_child(bit)
	_sit_down_to(bit)


## About half the time it doesn't notice that something down there has both eyes on it.
func _in_danger() -> bool:
	if Game.time < _careless or not super():
		return false
	if dice.randf() < 0.55:
		_careless = Game.time + 9.0
		_whim(W.NONE)
		return false
	return true


## Something with both eyes on it, down there in the water. Better not to fly in a straight line.
func _guard(dt: float) -> void:
	var from := signf(global_position.x - rival.global_position.x)
	var goal := Vector2(_home.x + from * 20.0, _home.y - 18.0) + Vector2(sin(_time * 3.7) * 34.0, cos(_time * 5.1) * 15.0)
	_fly_to(goal, 96.0, dt)
	facing = 1 if rival.global_position.x > global_position.x else -1
	if rival.quarry != self and whim_t > 0.8:
		if dice.randf() < 0.3 and is_instance_valid(rival) and not rival.dead:  # And now it is angry.
			var enemy := rival
			_whim(W.HUNT)
			quarry = enemy
			enemy.hunter = self
		else:
			_whim(W.LOOK)


func _eat(dt: float) -> void:
	if food and is_instance_valid(food):
		if not _sitting:
			if _fly_to(food.global_position + Vector2(-facing * 4.0, -7.0), 90.0, dt) < 7.0 or _part_t > 3.0:
				_sitting = true
				_next_step(1)
			return
		_seat = food.global_position + Vector2(-facing * 4.0, -7.0)
	elif _sitting or whim_t > 2.2:
		_sitting = false
		_whim(W.LOOK if whim_t > 2.2 else W.NONE)
		return
	else:
		_fly_to(_home, 40.0, dt)
		return
	velocity = Vector2.ZERO
	global_position = _seat
	_hum -= dt
	if _hum < 0.0:
		_hum = 1.0
		Game.sfx_at("wasp_munch", center(), -14.0, 0.12)
		if not food.nibble():
			_sitting = false
			_whim(W.REST)


func _flee(dt: float) -> void:
	var away := signf(global_position.x - rival.global_position.x) if is_instance_valid(rival) else 1.0
	_fly_to(Vector2(_home.x + away * roam, _home.y - 34.0), 150.0, dt)
	if whim_t > 1.8:
		_whim(W.NONE)


# --------------------------------------------------------------------------- the siren

## Under the nearest roof, head down.
func _run_for_cover() -> void:
	_seat = Vector2.INF
	_hangs = false
	_sitting = false
	var least := 460.0
	for s in get_tree().get_nodes_in_group("shelter"):
		var r := Rect2(s.global_position, s.size)
		var x := clampf(global_position.x, r.position.x + 12.0, r.end.x - 12.0)
		x = clampf(x + sin(_home.x * 7.0) * 26.0, r.position.x + 9.0, r.end.x - 9.0)
		var far := Vector2(x, r.position.y).distance_to(global_position)
		if far < least:
			least = far
			_seat = Vector2(x, r.position.y + 11.0)
			_hangs = true
	if _seat == Vector2.INF:  # No roof far and wide. Down into the grass.
		_seat = _find_seat()


func _come_out() -> void:
	_sitting = false
	_hangs = false


func _sit_out(dt: float) -> void:
	if _seat == Vector2.INF:
		_seat = global_position
	if _sitting:
		velocity = Vector2.ZERO
		global_position = _seat
		_hum -= dt
		if _hum < 0.0:
			_hum = dice.randf_range(1.4, 3.0)
			Game.sfx_at("wasp_hum", center(), -18.0, 0.1, 0.8)
		return
	if _hangs and _part_t < 3.0 and _way_blocked():  # In through the side, not through the roof.
		_fly_to(Vector2(_seat.x, _seat.y + 16.0), 170.0, dt, 1.6)
	elif _fly_to(_seat, 170.0, dt, 1.6) < 7.0 or _part_t > 7.0:
		_sitting = true


func _way_blocked() -> bool:
	return global_position.y < _seat.y - 4.0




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
	if _hangs and _sitting:
		art.draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, -1) * _squash)
	elif swims_in:
		art.draw_set_transform(Vector2(0, sin(_time * 21.0)), sin(_time * 13.0) * 0.3 + PI * float(int(_time * 2.0) % 2), Vector2(facing, 1))
	elif whim == W.HUNT and _part >= 2 and is_instance_valid(quarry) and not quarry is Critter:
		var a := wrapf(_to.angle() - (0.0 if facing > 0 else PI), -PI, PI)
		art.draw_set_transform(Vector2.ZERO, snappedf(a + PI * 0.75 * facing if _part == 3 else -0.7 * facing, PI / 8.0), Vector2(facing, 1) * _squash)
	# Wings, a blur.
	if _sitting:  # Folded, over its back.
		var lift := 1.0 if fmod(_time, 2.7) < 0.12 else 0.0
		art.draw_line(Vector2(1, -3), Vector2(-9, -3 - lift * 3.0), Color("#c9e4dc"), 2.0)
		art.draw_line(Vector2(1, -4), Vector2(-8, -5 - lift * 3.0), Color("#e6fbf2"), 1.0)
	elif mood != M.DIZZY:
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
	var feel := sin(_time * 8.0) * 2.0 if _sitting else 0.0  # It keeps its feelers clean.
	art.draw_line(Vector2(6, -3), Vector2(8, -6 + feel), Color("#3a2230"), 1.0)
	for i in 2:
		art.draw_line(Vector2(i * 2, 2), Vector2(i * 2 + 1, 5), Color("#3a2230"), 1.0)
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(Vector2(facing * 5.0, -2.0))
