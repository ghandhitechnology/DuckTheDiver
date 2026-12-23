class_name CurtainBat
extends Mob
## A bat with wings as big as curtains, far too heavy to fly with. So it hangs on a rail and
## pretends. Real curtains blow in the wind and sway when you pass. This one only breathes.
##
## Walk under it and it shivers from top to bottom, then drops and wraps itself around you. Dash to
## tear free. An open umbrella overhead makes it slide off and land on its back, and a bloom nearby
## scares it off its rail. On the ground it is only heavy and sad, and drags itself home.
##
## Its position is the left end of the rail, like a curtain's.

enum M { CRAWL, HANG, SHIVER, DROP, WRAP, BACK, DAZED, TELL, SWAT, TIRED, CLIMB }

const FACE := preload("res://art/bat_face.png")
const SAD := 0
const ASLEEP := 1
const STARTLED := 2
const FIERCE := 3

const WIDTH := 36.0
const WARNING := 0.56  ## Seconds from the first shiver until it lets go.
const HOLD := 1.5  ## Seconds you have to tear free.
const REACH := 56.0  ## How far a wing sweeps over the floor.
const SWEEP := 0.34
const DRAG := 0.84  ## How long its wings are on the ground, compared to the curtain it was.
const FUR := Color("#4a3b44")
const FUR_LIT := Color("#6e5a5e")

@export var length := 96.0
@export_enum("teal", "ochre", "rose", "green") var color := "teal"

var _past: Array[PhysicsBody2D] = []  ## Furniture it slides past while it drops.
var _drape := Curtain.new()  ## The disguise: a real curtain that nothing moves.
var _ears := Node2D.new()
var _wings: Array[Rope] = []  ## Three fingers for each wing, with cloth between them.
var _fingers: PackedVector2Array = []  ## Where each finger starts right now.
var _was_at := Vector2.ZERO
var _ground := INF  ## Height of the floor its wings lie on.
var _wait := 0.0
var _grip := 0.0
var _struck := false
var _pull := 0.0  ## Where it is in one heave of its thumbs, 0 to 1.
var _stuck := 0.0
var _roll := 0.0
var _breath := 0.0
var _sigh := 2.0
var _cover: CanvasLayer  ## The cloth in front of your eyes.
var _closed := 0.0
var _by := 1.0  ## Which side it falls off to.


func _ready() -> void:
	max_hp = 22.0
	middle = Vector2(0, -9)
	bulk = 9.0
	hurt_r = 6.0
	super()
	add_to_group("lights")
	_drape.width = WIDTH
	_drape.length = length
	_drape.color = color
	_drape.z_as_relative = false
	add_child(_drape)
	_drape.remove_from_group("airy")
	_drape.set_physics_process(false)
	_ears.z_as_relative = false
	_ears.z_index = 9
	_ears.draw.connect(_draw_ears)
	add_child(_ears)
	_fingers.resize(6)
	_hang_up()


func _exit_tree() -> void:
	_release()


func hanging() -> bool:
	return mood == M.HANG or mood == M.SHIVER


## The middle of its rail.
func rail() -> Vector2:
	return _home + Vector2(WIDTH * 0.5, 0)


func center() -> Vector2:
	return rail() + Vector2(0, 14) if hanging() else global_position + middle


# --------------------------------------------------------------------------- hits, both ways

func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if dead or not hanging():
		return super(a, b, r)
	for k in 6:  # All of the cloth can be hit.
		var p := rail() + Vector2(0, length * k / 5.0)
		if Game.seg_dist(p, a, b) < r + WIDTH * 0.42:
			return p
	return Vector2.INF


## Nothing you do is drawn towards it while it hangs there, or your own umbrella would give it away.
func nearest_point(from: Vector2) -> Vector2:
	return Vector2.INF if mood == M.HANG else super(from)


func touch_at(at: Vector2, r: float) -> Vector2:
	return super(at, r) if mood in [M.CRAWL, M.TELL, M.SWAT, M.TIRED, M.CLIMB] else Vector2.INF


func take_hit(hit: Dictionary) -> void:
	if dead:
		return
	var from := mood
	var held := t
	if hanging():
		_unhook()
	if from == M.WRAP:
		_grip -= 0.4  # Every blow from the inside loosens it.
	Game.sfx_at("cloth", center(), -4.0, 0.1, 0.8)
	super(hit)
	if dead:
		return
	if from == M.WRAP and _grip > 0.0:
		mood = M.WRAP
		t = held
	elif from == M.WRAP:
		_torn_off(Game.player)
	elif from in [M.HANG, M.SHIVER, M.CLIMB] or hit.power > 1.3:
		_knocked_over()


func _die(hit: Dictionary) -> void:
	_release()
	var home := _home
	_home.y = global_position.y  # What it drops falls to the floor, not to the rail.
	meals = randi_range(2, 3)
	super(hit)
	_home = home


func _on_death(hit: Dictionary) -> void:
	Game.sfx("bat_whine", -3.0, 0.04, 0.8)
	for w in _wings:
		for i in range(0, w.points.size(), 2):
			Game.fx.feathers(w.points[i], hit.dir * 50.0 + Vector2(0, -30), 1, Curtain.COLORS[color])


func come_back() -> void:
	_release()
	super()
	_hang_up()


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if dead or mood == M.WRAP:
		return
	for i in _wings.size() * 6:
		var w := _wings[i / 6]
		var d := w.points[i % 6] - at
		if i % 6 > 0 and d.length() < radius * 1.5:
			w.push(i % 6, (d.normalized() + dir) * power * 2.0 * (1.0 - d.length() / (radius * 1.5)))
	if hanging() or mood == M.CLIMB:
		var low := rail() + Vector2(0, length) if hanging() else center()
		var near := Geometry2D.get_closest_point_to_segment(at, rail(), low)
		if power >= 0.5 and near.distance_to(at) < radius * 1.7:  # As far as a real curtain would feel it.
			_fright(near - at)
		return
	super(at, radius, power, dir)


## It hates to be startled. It forgets to hold on.
func _fright(away: Vector2) -> void:
	var side := signf(away.x) if absf(away.x) > 1.0 else _by
	if hanging():
		_unhook()
	Game.sfx_at("bat_shiver", center(), -3.0, 0.05, 1.3)
	_knocked_over()
	velocity = Vector2(side * 40.0, -60.0)


func _knocked_over() -> void:
	if mood == M.WRAP:
		_release()
	if mood != M.BACK:
		Game.sfx_at("bat_whine", center(), -4.0, 0.08, 1.15)
	go(M.BACK)
	helpless = true
	charging = false
	velocity.y = minf(velocity.y, -90.0)


# --------------------------------------------------------------------------- on and off the rail

func _hang_up() -> void:
	global_position = _home
	velocity = Vector2.ZERO
	_wait = 1.0
	_roll = 0.0
	_breath = randf() * TAU
	z_index = 5
	go(M.HANG)
	_show_drape(true)
	_shape_drape()


func _show_drape(on: bool) -> void:
	_drape.visible = on and not dead
	_ears.visible = on and not dead
	rig.visible = not on and not dead


## Lets go of the rail. From here on it is an animal with a place of its own.
func _unhook() -> void:
	global_position = rail() + Vector2(0, 14) - middle
	_was_at = center()
	_wings.clear()
	for k in 6:  # The cloth starts out exactly where it hung.
		var w := Rope.new(rail() + Vector2((k / 5.0 - 0.5) * WIDTH, 0), length * DRAG, 6)
		for i in 6:
			w.points[i] = rail() + Vector2((k / 5.0 - 0.5) * WIDTH, length * i / 5.0)
			w._was[i] = w.points[i]
		_wings.append(w)
		_fingers[k] = w.points[0]
	mood = M.DAZED
	_show_drape(false)


## Holds the disguise in shape. The only thing that moves is its breath, and then the shiver.
func _shape_drape() -> void:
	var swell := sin(_breath) * 1.1
	var n := _drape._strips.size()
	for k in n:
		var side := float(k) / (n - 1) - 0.5
		var s := _drape._strips[k]
		for i in s.points.size():
			var f := float(i) / (s.points.size() - 1)
			var p := _home + Vector2((side + 0.5) * WIDTH + side * swell * sin(f * PI) * 2.0, f * length)
			if mood == M.SHIVER:
				var wave := exp(-pow((f - t / (WARNING * 0.72)) * 4.0, 2.0))
				p.x += sin(_time * 74.0 + k) * 4.2 * wave
			s.points[i] = p
			s._was[i] = p


# --------------------------------------------------------------------------- brain

func _physics_process(dt: float) -> void:
	if dead:
		return
	t += dt
	_time += dt
	_reel -= dt
	_tell -= dt
	_wait -= dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	_squash = _squash.lerp(Vector2.ONE, 1.0 - pow(0.001, dt * 2.4))
	_was_at = center()
	if not _past.is_empty() and mood != M.DROP:
		_solid_again()
	_act(dt)
	if not mood in [M.HANG, M.SHIVER, M.WRAP, M.CLIMB]:
		move_and_slide()
		if mood == M.DROP:
			_catch(Game.player)
	if not hanging():
		_move_wings(dt)


func _act(dt: float) -> void:
	var duck := Game.player
	helpless = mood in [M.BACK, M.DAZED]
	charging = mood == M.DROP or (mood == M.SWAT and t < SWEEP)
	_roll = move_toward(_roll, PI if mood == M.BACK else 0.0, dt * 13.0)
	match mood:
		M.HANG:
			_hang(dt, duck)
			return
		M.SHIVER:
			_shiver(duck)
			return
		M.WRAP:
			_hug(dt, duck)
			return
		M.CLIMB:
			_climb(dt)
			return
	velocity.y = minf(520.0, velocity.y + (1500.0 if mood == M.DROP else 900.0) * dt)
	var floor_now := is_on_floor()
	if _reel > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 280.0 * dt)
		return
	match mood:
		M.DROP:
			velocity.x = move_toward(velocity.x, clampf((duck.global_position.x - global_position.x) * 8.0, -135.0, 135.0), 1100.0 * dt)
			if floor_now or t > 1.6:  # Missed. That hurt.
				Game.sfx_at("bat_flop", center(), -1.0)
				Game.shake(0.08)
				Game.fx.dust(global_position, 8)
				go(M.DAZED)
		M.BACK:
			if floor_now:
				if t > 0.1 and absf(velocity.x) > 30.0:
					Game.sfx_at("bat_flop", center(), -4.0, 0.08, 1.1)
				velocity.x = move_toward(velocity.x, 0.0, 700.0 * dt)
			if t > 2.0 and floor_now:
				velocity.y = -120.0
				_wait = 0.9
				go(M.CRAWL)
		M.DAZED:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * dt)
			if t > 0.9:
				_wait = 0.7
				go(M.CRAWL)
		M.CRAWL:
			_crawl(dt, duck, floor_now)
		M.TELL:  # One wing goes up behind it, slowly. It is so heavy.
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * dt)
			if t > 0.36 and t - dt <= 0.36:
				glint()
			if t > 0.6:
				_struck = false
				go(M.SWAT)
				Game.sfx_at("bat_sweep", center(), 1.0)
		M.SWAT:
			velocity.x = move_toward(velocity.x, facing * 26.0, 600.0 * dt)
			if t < SWEEP:
				_sweep(duck)
				if randf() < dt * 40.0:
					Game.fx.dust(global_position + Vector2(facing * _swept(), 0), 1)
			elif t > SWEEP + 0.12:
				go(M.TIRED)
		M.TIRED:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * dt)
			if t > 0.95:
				_wait = randf_range(0.8, 1.3)
				go(M.CRAWL)


func _hang(dt: float, duck: Duckling) -> void:
	if duck == null or absf(duck.global_position.x - rail().x) > 420.0:
		return
	_breath += dt * 1.9
	_shape_drape()
	_sigh -= dt
	if _sigh < 0.0:
		_sigh = 3.4
		if duck.center().distance_to(center()) < 170.0:
			Game.sfx_at("bat_breath", center(), -9.0, 0.05)
	if _wait > 0.0 or duck.hp <= 0 or duck.state in [Duckling.S.REST, Duckling.S.FINISH] or duck.invuln > 0.0:
		return
	var low := duck.center().y - _home.y
	if low < 34.0 or low > length + 110.0:
		return
	# It listens for feet, and lets go so that it lands where you are going to be.
	var here := duck.global_position.x - rail().x
	var soon := here + clampf(duck.velocity.x, -190.0, 190.0) * (WARNING + 0.1)
	if (absf(here) < 22.0 or (absf(here) < 78.0 and absf(soon) < 24.0)) and _clear(center() + Vector2(0, 10), duck.center()):
		go(M.SHIVER)
		Game.sfx_at("bat_shiver", center(), 2.0, 0.03)


## Nothing solid between two points. The tops of furniture don't count: it slides past them.
func _clear(a: Vector2, b: Vector2) -> bool:
	var past: Array[RID] = []
	for i in 9:
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a, b, 1, past))
		if hit.is_empty():
			return true
		if not (hit.collider as Node).is_in_group("one_way"):
			return false
		past.append(hit.rid)
	return false


## Falling on somebody in front of a sofa, it goes past the sofa. Only the ledges above them are let through.
func _slide_past(feet: float) -> void:
	for body: PhysicsBody2D in get_tree().get_nodes_in_group("one_way"):
		var shape: Node2D = body.get_child(0) if body.get_child_count() > 0 else null
		if shape and absf(shape.global_position.x - global_position.x) < 240.0 and shape.global_position.y < feet - 6.0:
			add_collision_exception_with(body)
			_past.append(body)


func _solid_again() -> void:
	for body in _past:
		if is_instance_valid(body):
			remove_collision_exception_with(body)
	_past.clear()


func _shiver(duck: Duckling) -> void:
	_shape_drape()
	if t > 0.3 and _tell <= -0.3:
		glint()
		Game.sfx_at("bat_click", center(), 2.0, 0.03)
	if t > WARNING:
		_unhook()
		_by = signf(rail().x - duck.global_position.x)
		_by = _by if _by != 0.0 else -1.0
		velocity = Vector2(0, 130.0)
		_slide_past(duck.global_position.y)
		go(M.DROP)
		charging = true
		look()
		Game.sfx_at("cloth", center(), 0.0, 0.1, 0.6)


# --------------------------------------------------------------------------- the hug

## Falling on you: an umbrella, a dash and good timing each have their own answer.
func _catch(duck: Duckling) -> void:
	if duck.hp <= 0 or duck.state in [Duckling.S.REST, Duckling.S.FINISH, Duckling.S.DEAD]:
		return
	if duck.touched_by(_was_at, center(), 11.0) == "":
		return
	var u := duck.umbrella
	var aimed := duck.to_world_dir(Vector2.from_angle(u.aim))
	var roof := (u.is_shield() and duck.aim_dir().y < -0.1) or (u.is_expanding() and minf(aimed.y, duck.aim_dir().y) < -0.1)
	if not roof and duck.iframes <= 0.0 and duck.invuln <= 0.0:
		_wrap(duck)
		return
	# Whatever side it comes from: an umbrella that covers the duck is in the way.
	match duck.receive({"dir": Vector2(-signf(duck.aim_dir().x) * 0.15, 1.0), "damage": 1, "force": 0.8, "strain": 0.3, "at": center() + Vector2(0, 8)}):
		"parry":
			_knocked_over()
			velocity = Vector2(_by * 170.0, -230.0)
		"block":  # Down the outside of the umbrella it goes.
			_knocked_over()
			velocity = Vector2(_by * 125.0, -70.0)
			Game.sfx_at("bat_drag", center(), 0.0, 0.05, 1.3)


func _wrap(duck: Duckling) -> void:
	go(M.WRAP)
	charging = false
	z_index = 10
	_grip = 1.0
	velocity = Vector2.ZERO
	duck.umbrella.release()
	duck.umbrella.seized = true
	duck.air_dash = true
	duck.dash_wait = 0.0
	duck.velocity *= 0.3
	Game.sfx("bat_wrap", 2.0, 0.04)
	Game.hitstop(0.05)
	Game.shake(0.3)
	_cover = CanvasLayer.new()  # In front of the world, behind the texts.
	_cover.layer = 7
	var cloth := Node2D.new()
	cloth.draw.connect(_draw_cover.bind(cloth))
	_cover.add_child(cloth)
	add_child(_cover)
	_closed = 0.0


func _hug(dt: float, duck: Duckling) -> void:
	global_position = duck.global_position + Vector2(0, 2)
	velocity = Vector2.ZERO
	if duck.hp <= 0 or duck.state in [Duckling.S.REST, Duckling.S.FINISH, Duckling.S.HURT]:  # Something else got you.
		_release()
		go(M.DAZED)
		return
	duck.umbrella.seized = true
	if duck.state in [Duckling.S.DASH, Duckling.S.DIVE]:
		_torn_off(duck)
		return
	duck.velocity.x = move_toward(duck.velocity.x, clampf(duck.velocity.x, -38.0, 38.0), 2600.0 * dt)
	if t > HOLD:
		var side := -_by
		_release()
		_reel = 0.3
		go(M.DAZED)
		velocity = Vector2(_by * 95.0, -150.0)
		duck.receive({"dir": Vector2(side, 0), "damage": 1, "force": 1.0, "strain": 0.0, "at": duck.center()})


func _torn_off(duck: Duckling) -> void:
	_by = -duck.facing
	_release()
	duck.gain_flow(0.2)
	Game.sfx("bloom", -7.0, 0.05, 0.7)
	Game.hitstop(0.05)
	Game.shake(0.2)
	Game.fx.feathers(duck.center(), Vector2(_by * 60, -50), 8, Curtain.COLORS[color])
	mood = M.DAZED
	_knocked_over()
	velocity = Vector2(_by * 120.0, -170.0)


## Lets go of the duck, whatever happened.
func _release() -> void:
	if _cover and is_instance_valid(Game.player):
		Game.player.umbrella.seized = false
	if mood == M.WRAP:
		mood = M.DAZED
	z_index = 5
	if _cover:
		_cover.queue_free()
		_cover = null


# --------------------------------------------------------------------------- on the ground

## Home is always straight up. It gets there one heave at a time, unless you come too close.
func _crawl(dt: float, duck: Duckling, floor_now: bool) -> void:
	if not floor_now:
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * dt)
		return
	var home := rail().x - global_position.x
	var to := duck.global_position.x - global_position.x
	var near := sees(40.0) and absf(to) < 92.0
	var way := signf(home)
	if near:
		facing = int(signf(to)) if to != 0.0 else facing
		way = -signf(to) if absf(to) < 34.0 else 0.0  # It would rather not be this close.
		if _wait <= 0.0 and absf(to) < REACH + 4.0:
			go(M.TELL)
			Game.sfx_at("bat_whine", center(), -8.0, 0.1, 1.3)
			return
	elif absf(home) < 5.0:
		if _way_up():
			global_position.x = rail().x
			go(M.CLIMB)
			return
		way = 0.0
	if way != 0.0 and not ground_ahead(way):
		way = 0.0
	if way == 0.0 and not near:  # No way home from here. Nobody has to see how it manages.
		_stuck += dt
		if _stuck > 5.0 and absf(to) > 380.0:
			_stuck = 0.0
			_hang_up()
		if fmod(_time, 2.4) < dt:  # It looks around for a way.
			facing = -facing
	else:
		_stuck = 0.0
		if not near:
			facing = int(way)
	var before := _pull
	_pull = fposmod(_pull + dt / 0.72, 1.0) if way != 0.0 else move_toward(_pull, 0.0, dt * 2.0)
	if way != 0.0 and before < 0.45 and _pull >= 0.45:
		Game.sfx_at("bat_drag", center(), -7.0, 0.12)
		if randf() < 0.22:
			Game.sfx_at("bat_whine", center(), -12.0, 0.15, 0.9)
		Game.fx.dust(global_position + Vector2(-way * 14.0, 0), 1)
	var heave := 84.0 * sin(clampf((_pull - 0.45) / 0.45, 0.0, 1.0) * PI)
	velocity.x = move_toward(velocity.x, way * heave, 1400.0 * dt)


func _way_up() -> bool:
	return absf(rail().y - global_position.y) < 420.0 and _clear(center(), rail() + Vector2(0, 6))


## Thumb over thumb, up the wall beside its window.
func _climb(dt: float) -> void:
	var before := _pull
	_pull = fposmod(_pull + dt / 0.5, 1.0)
	if before > _pull:
		Game.sfx_at("bat_click", center(), -10.0, 0.2, 0.8)
	global_position.y -= 78.0 * sin(clampf(_pull / 0.7, 0.0, 1.0) * PI) * dt
	if center().y <= rail().y + 15.0:
		Game.sfx_at("bat_shiver", center(), -9.0, 0.05, 0.8)
		_hang_up()


func _swept() -> float:
	return lerpf(10.0, REACH, 1.0 - pow(1.0 - clampf(t / SWEEP, 0.0, 1.0), 1.7))


## A long, low wave of cloth over the floor. Jump it, block it or parry it.
func _sweep(duck: Duckling) -> void:
	if _struck:
		return
	var from := global_position + Vector2(facing * 6.0, -8.0)
	var to := global_position + Vector2(facing * _swept(), -7.0)
	if duck.touched_by(from, to, 4.0) == "":
		return
	var answer := duck.receive({"dir": Vector2(facing, 0), "damage": 1, "force": 1.0, "strain": 0.3, "at": to})
	_struck = answer != "none"
	if answer == "parry":
		_knocked_over()
		velocity = Vector2(-facing * 130.0, -170.0)
	elif answer == "block":
		velocity.x = -facing * 80.0
		go(M.TIRED)


# --------------------------------------------------------------------------- its wings

## Where a finger of a wing starts. side 0 is the wing nearer to you, i counts from the shoulder.
func _finger(side: int, i: int) -> Vector2:
	var c := center()
	var f := i / 2.0
	var out := -1.0 if side == 0 else 1.0
	match mood:
		M.DROP:
			return c + Vector2(out * (4.0 + f * 22.0), -3.0 - sin(f * PI) * 6.0)
		M.BACK, M.DAZED:
			return c + Vector2(out * (4.0 + f * 24.0), 6.0)
		M.WRAP:
			return c + Vector2(out * (3.0 + f * 5.0), -11.0 + f * 4.0)
		M.CLIMB:
			var up := sin(_pull * TAU + side * PI)
			return c + Vector2(out * (4.0 + f * 8.0), -6.0 - f * (9.0 + 6.0 * up))
		M.TELL:
			if side == 0:
				var high := smoothstep(0.0, 0.42, t)
				return c + Vector2(-facing * f * (10.0 + 10.0 * high), -4.0 - f * 26.0 * high + sin(t * 60.0) * f * high)
		M.SWAT:
			if side == 0:
				return c + Vector2(facing * lerpf(4.0, _swept(), f), lerpf(-2.0, 5.0, f) - sin(f * PI) * 7.0)
	var ahead := smoothstep(0.0, 0.4, _pull) * (1.0 - smoothstep(0.45, 0.95, _pull)) if mood == M.CRAWL else 0.2
	var thumb := Vector2(facing * (11.0 + 9.0 * ahead + side * 3.0), 8.0 - 5.0 * sin(clampf(_pull / 0.45, 0.0, 1.0) * PI) * float(mood == M.CRAWL))
	var elbow := Vector2(facing * (8.0 + 3.0 * ahead), -8.0)
	return c + [Vector2(facing * 2.0, -3.0), elbow, thumb][i]


func _move_wings(dt: float) -> void:
	if _wings.is_empty():
		return
	if is_on_floor() and mood != M.CLIMB:
		_ground = global_position.y
	elif mood != M.WRAP and mood != M.CLIMB:  # In the air: whatever is below.
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(center(), center() + Vector2(0, 190), 1))
		_ground = hit.position.y if hit else INF
	var snug := minf(1.0, dt * (26.0 if mood in [M.SWAT, M.TELL] else 15.0))
	for k in 6:
		_fingers[k] = _finger(k / 3, k % 3) if mood in [M.DROP, M.WRAP] else _fingers[k].lerp(_finger(k / 3, k % 3), snug)
		var w := _wings[k]
		w.tick(dt, _fingers[k], 620.0 if mood != M.DROP else 200.0, 3.2 if mood != M.SWAT else 1.2)
		for i in range(1, 6):
			if k < 3 and mood == M.TELL:  # The whole wing goes up like a sail.
				w.push(i, Vector2(-facing * 0.012, -0.034) * i * dt * 120.0 * smoothstep(0.0, 0.3, t))
			elif k < 3 and mood == M.SWAT and t < SWEEP:
				w.push(i, Vector2(facing * 0.16, 0.03) * i * dt * 120.0)
			if w.points[i].y > _ground - 0.5:  # It drags over the floor.
				w.points[i].y = _ground - 0.5
				w._was[i].x = lerpf(w._was[i].x, w.points[i].x, 0.6 if mood != M.SWAT else 0.1)
	if mood in [M.TELL, M.SWAT, M.CLIMB]:
		return
	for k in 6:  # Two sheets of cloth can't lie in the same place.
		_wings[k].push(5, Vector2(-facing * 0.03 * (k % 3), 0))


# --------------------------------------------------------------------------- looks

func shine(on: Node2D, seen: Rect2) -> void:
	if dead or not seen.has_point(center()):
		return
	if _tell > 0.0:
		Dark.glow(on, center(), 60.0, Color("#fff2c8"), 0.9 * sin(clampf(_tell / 0.2, 0.0, 1.0) * PI))
	if not hanging():  # You must be able to see what it is about to do.
		Dark.glow(on, center(), 46.0, Color("#cfd6e6"), 0.3)
	elif mood == M.SHIVER:
		Dark.glow(on, center() + Vector2(0, 20), 70.0, Color("#cfd6e6"), 0.35)


func _process(dt: float) -> void:
	if dead:
		_show_drape(false)
		return
	var duck := Game.player
	if hanging():
		if duck and absf(duck.global_position.x - rail().x) < 420.0:
			_drape.queue_redraw()
			_ears.queue_redraw()
		return
	super(dt)
	if _cover:
		_closed = minf(1.0, _closed + dt * 6.0)
		_cover.get_child(0).queue_redraw()


## Small, folded, and always there for anyone who looks.
func _draw_ears() -> void:
	var base: Color = Curtain.COLORS[color]
	var awake := mood == M.SHIVER
	var lift := 2.0 if awake else 0.0
	for w: float in [-1.0, 1.0]:
		var at := Vector2(WIDTH * 0.5 + w * 7.0, 6.0 + sin(_breath) * 0.4).round()
		_ears.draw_colored_polygon(PackedVector2Array([at + Vector2(-w * 3.0, 3), at + Vector2(w * 1.5, -2.0 - lift), at + Vector2(w * 3.5, 2.0 - lift), at + Vector2(w * 2.0, 5)]), base.darkened(0.42))
		_ears.draw_line(at + Vector2(-w * 1.0, 2), at + Vector2(w * 2.0, 0.0 - lift), base.darkened(0.12), 1.0)
		if awake and t > 0.16:  # Two eyes, where a curtain has none.
			var eye := (at + Vector2(-w * 3.0, 7)).round()
			_ears.draw_rect(Rect2(eye - Vector2(1.5, 1.5), Vector2(4, 3)), Color("#f3ead8"))
			_ears.draw_rect(Rect2(eye + Vector2(0, -1), Vector2(1, 2)), Color("#120d14"))
	if _tell > 0.0:
		var r := 9.0 * sin(clampf(_tell / 0.2, 0.0, 1.0) * PI)
		var at := Vector2(WIDTH * 0.5, 4)
		_ears.draw_line(at - Vector2(r, 0), at + Vector2(r, 0), Color("#fff6c8"), 1.0)
		_ears.draw_line(at - Vector2(0, r), at + Vector2(0, r), Color("#fff6c8"), 1.0)


## The same cloth as the curtains, but now it has bones in it.
func _draw_wing(side: int) -> void:
	var base: Color = Curtain.COLORS[color]
	if side == 1:
		base = base.darkened(0.3)
	var full := length * DRAG / 5.0
	for k in 2:
		var a := _wings[side * 3 + k].points
		var b := _wings[side * 3 + k + 1].points
		for i in 5:
			var wide := clampf(a[i].distance_to(b[i]) / full, 0.0, 1.4)
			var c := base.darkened(clampf(0.42 - wide * 0.26 + (0.13 if (i + k) % 2 else 0.0), 0.02, 0.6))
			RenderingServer.canvas_item_add_triangle_array(art.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
					PackedVector2Array([a[i], b[i], b[i + 1], a[i + 1]]), PackedColorArray([c]))
		art.draw_line(a[5], b[5], base.darkened(0.5), 1.0)
	for k in 3:
		var p := _wings[side * 3 + k].points
		art.draw_line(p[0], p[1], base.darkened(0.45), 1.0)
		art.draw_line(p[1], p[3], base.lightened(0.1), 1.0)
	var arm: Array[Vector2] = [_fingers[side * 3], _fingers[side * 3 + 1], _fingers[side * 3 + 2]]
	art.draw_line(arm[0], arm[1], FUR, 3.0)
	art.draw_line(arm[1], arm[2], FUR, 2.0)
	art.draw_line(arm[2], arm[2] + Vector2(facing * 3.0, 1.5), Color("#d8cdb8"), 1.0)  # The claw on its thumb.


func _draw_mob() -> void:
	if hanging() or _wings.is_empty():
		return
	if mood == M.WRAP:
		_draw_bundle()
		return
	art.draw_set_transform(-global_position)
	_draw_wing(1)
	if mood != M.SWAT:
		_draw_wing(0)
	var kick := sin(_time * 24.0) if mood == M.BACK else 0.0
	var pant := sin(_time * (15.0 if mood in [M.TIRED, M.DAZED] else 5.0)) * 0.5
	art.draw_set_transform(middle, snappedf(_roll, PI / 8.0) * facing, Vector2(facing, 1) * _squash)
	for k: float in [-1.0, 1.0]:  # Feet that have not walked in years.
		art.draw_line(Vector2(-5.0 + k * 2.0, 5), Vector2(-6.0 + k * (3.0 + kick), 9), FUR.darkened(0.2), 2.0)
	art.draw_circle(Vector2(-2, 1), 7.5 + pant, FUR)
	art.draw_circle(Vector2(-1.5, -0.5), 5.8 + pant, FUR_LIT)
	art.draw_circle(Vector2(1, 2.5), 4.0, FUR.lightened(0.04))
	art.draw_set_transform(Vector2.ZERO)
	var face := SAD
	if mood in [M.BACK, M.DAZED]:
		face = STARTLED
	elif mood in [M.DROP, M.TELL, M.SWAT]:
		face = FIERCE
	var turn := snappedf(_roll, PI / 8.0)
	var nod := Vector2(facing * (6.0 + 2.0 * float(mood == M.CRAWL) * sin(_pull * PI)), -5.0 + pant).rotated(turn * facing)
	_face(center() - global_position + nod, turn * facing + sin(_time * 2.2) * 0.06, face)
	if mood == M.SWAT:  # This wing goes past in front.
		art.draw_set_transform(-global_position)
		_draw_wing(0)
	art.draw_set_transform(Vector2.ZERO)
	draw_glint(center() - global_position + Vector2(facing * 6.0, -20.0))


func _face(at: Vector2, turn: float, which: int) -> void:
	art.draw_set_transform(at.round(), turn)
	art.draw_texture_rect_region(FACE, Rect2(-10, -9, 21, 18), Rect2(which * 21, 0, 21, 18))
	art.draw_set_transform(Vector2.ZERO)


## All you see of it from outside: a bundle, a tail of cloth, and a face that has not been this
## warm for a long time.
func _draw_bundle() -> void:
	var base: Color = Curtain.COLORS[color]
	var fight := 1.0 + 0.5 * (1.0 - _grip)
	var c := Vector2(0, -12)
	var edge := PackedVector2Array()
	for k in 16:
		var a := k * TAU / 16.0
		edge.append(c + Vector2.from_angle(a) * Vector2(15, 16) * (1.0 + 0.07 * fight * sin(_time * 17.0 + k * 2.4)) + Vector2(0, 2.0 * maxf(0.0, sin(a))))
	for k in 16:
		var shade := base.darkened(0.12 + 0.3 * absf(sin(k * 1.9)) + (0.12 if k in [2, 3, 4, 5] else 0.0))
		RenderingServer.canvas_item_add_triangle_array(art.get_canvas_item(), PackedInt32Array([0, 1, 2]), PackedVector2Array([c + Vector2(0, -4), edge[k], edge[(k + 1) % 16]]), PackedColorArray([shade]))
	for k in range(0, 16, 3):
		art.draw_line(edge[k].lerp(c, 0.75), edge[k], base.darkened(0.55), 1.0)
	for w: float in [-1.0, 1.0]:  # Its thumbs, folded in front of you.
		art.draw_line(c + Vector2(w * 13.0, -2), c + Vector2(w * 3.0, 5), FUR, 2.0)
		art.draw_rect(Rect2(c + Vector2(w * 3.0 - 1.0, 4), Vector2(2, 2)), Color("#d8cdb8"))
	_face(c + Vector2(0, -14.0 + sin(_time * 3.0)), sin(_time * 2.0) * 0.1, ASLEEP)


## Folds of cloth from every side. They leave only a small, dim circle around the duck.
func _draw_cover(on: Node2D) -> void:
	var at: Vector2 = get_viewport().get_canvas_transform() * Game.player.center()
	var base: Color = Curtain.COLORS[color].darkened(0.36)
	var wide := lerpf(430.0, 60.0 + 26.0 * (1.0 - _grip), 1.0 - pow(1.0 - _closed, 2.0)) + 3.0 * sin(_time * 3.0)
	const N := 60
	const RINGS: Array[float] = [1.0, 1.35, 1.9, 3.2, 14.0]
	var edges: Array[PackedVector2Array] = []
	for k in N:
		var a := (k + 0.36 * sin(k * 2.7)) * TAU / N
		var from := wide * (1.0 + 0.09 * sin(k * 1.7) + 0.04 * sin(_time * 5.0 + k * 0.9))
		var line := PackedVector2Array()
		for i in RINGS.size():  # Cloth never hangs in a straight line.
			var bend := 0.09 * sin(i * 1.7 + k * TAU / N * 5.0 + _time * 0.9) * minf(i, 3.0) * 0.5
			line.append((at + Vector2.from_angle(a + bend) * from * RINGS[i]).round())
		edges.append(line)
	for k in N:
		var a := edges[k]
		var b := edges[(k + 1) % N]
		var deep: float = [0.05, 0.3, 0.62, 0.42][k % 4] + 0.1 * sin(k * 2.1)
		for i in RINGS.size() - 1:
			var c := base.darkened(clampf(deep + 0.07 * i, 0.0, 0.85))
			RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), PackedVector2Array([a[i], b[i], b[i + 1], a[i + 1]]), PackedColorArray([c]))
			if k % 4 == 0:
				on.draw_line(a[i], a[i + 1], base.lightened(0.12), 1.0)
		on.draw_line(a[0], b[0], base.darkened(0.8), 3.0)
