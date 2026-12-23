class_name VillageBoat
extends Node2D
## A rowing boat without oars. Stand in it, hold the umbrella open in front of you, and it is a sail.
##
## The boat goes where the umbrella points. In still air it only creeps along. When a gust comes from
## behind it runs, with water breaking at its bow. An umbrella held against the wind drives you backwards.
##
## Its position is its middle, at the water. A tied one only rocks, and there are things in it.

const PICTURES := {
	"blue": [preload("res://art/vl_boat_far.png"), preload("res://art/vl_boat_near.png")],
	"ochre": [preload("res://art/vl_boat_red_far.png"), preload("res://art/vl_boat_red_near.png")],
}
const LOAD := preload("res://art/vl_load.png")
const HALF := 41.0
const DECK := 4.0  ## You stand this far above the water.
const RAIL := 29.0  ## You can walk this far from the middle. Jump to get out.
const CALM := 66.0  ## How fast an open umbrella pulls it in still air,
const RUN := 214.0  ## and at the height of a gust.
const GRIP := 1.05  ## How soon it gets there.
const COAST := 0.42  ## How soon it stops without a sail.

@export_enum("blue", "ochre") var look := "blue"
@export var from_x := 0.0  ## Its bow and its stern never get past these two.
@export var to_x := 400.0
@export var tied := false  ## Loaded and ready to go, on a short rope.

var speed := 0.0
var sail := 0.0  ## How well it is sailing right now, 0 to 1. For looks and sounds.
var _y := 0.0
var _vy := 0.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _load := 0.0
var _rider := false
var _home := 0.0
var _alone := 0.0
var _quiet := 0.0
var _foam_in := 0.0
var _body: StaticBody2D
var _near := Node2D.new()
var _foam := Node2D.new()  ## White water, on top of the real one.
var _wash: Array[Vector3] = []  ## Where the bow broke it: the place, how long ago, and how much.
var _water: VillageWater
var _wind: VillageWind
var _wake: AudioStreamPlayer2D


func _ready() -> void:
	add_to_group("airy")
	add_to_group("village_boats")
	z_index = -2
	_home = global_position.x
	_y = global_position.y
	_body = YardThing.ledge(Rect2(-HALF + 6.0, -DECK, HALF * 2.0 - 12.0, 5))
	add_child(_body)
	if tied:
		add_child(YardThing.ledge(Rect2(-30, -26, 24, 4)))
		add_child(YardThing.ledge(Rect2(-4, -20, 34, 4)))
	_near.z_as_relative = false
	_near.z_index = 10  # You stand in it, not on it.
	_near.draw.connect(_draw_near)
	add_child(_near)
	_foam.z_as_relative = false
	_foam.z_index = 16
	_foam.draw.connect(_draw_foam)
	add_child(_foam)
	if not Game.muted and not tied:
		_wake = AudioStreamPlayer2D.new()
		_wake.stream = Game.loop("village_wake")
		_wake.volume_db = -70.0
		_wake.max_distance = 700.0
		add_child(_wake)
		_wake.play()


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(0, -12) - at
	var reach := radius * 1.2 + HALF
	if absf(d.y) > radius * 1.2 or absf(d.x) > reach:
		return
	var f := 1.0 - absf(d.x) / reach
	# Opening the umbrella on board fills it at once. Anywhere else it is only a shove of air.
	speed += (dir.x * 52.0 if _rider else (signf(d.x) * 0.6 + dir.x) * 40.0) * power * f * (0.2 if tied else 1.0)
	_vy += power * f * 20.0
	_tilt_vel += (-dir.x * 0.5 if _rider else signf(-d.x) * 0.9) * power * f


## Is the duck standing in it?
func carries(duck: Duckling) -> bool:
	var d := duck.global_position - global_position
	return duck.is_on_floor() and absf(d.x) < HALF + 2.0 and d.y > -34.0 and d.y < 9.0 and duck.velocity.y > -20.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	if _water == null:
		_water = get_tree().get_first_node_in_group("village_water")
		_wind = get_tree().get_first_node_in_group("village_wind")
		if _water == null:
			return
		if not tied:  # You may have come in from the other side.
			global_position.x = _side_of(duck)
	_quiet -= dt
	var was := global_position
	var d := duck.global_position - global_position
	var on := carries(duck)
	var air := _wind.now() if _wind else 0.0
	if on and not _rider:
		var hard := clampf(duck._fall_speed, 0.0, 420.0)
		_vy += hard * 0.2
		_tilt_vel += d.x * hard * 0.00016
		speed += duck.velocity.x * (0.05 if tied else 0.16)
		_water.splash(global_position.x + signf(d.x) * HALF * 0.8, 0.25 + hard / 900.0)
		Game.sfx_at("village_knock", global_position, -10.0 + hard * 0.012, 0.1, 0.9)
	if _wind and not tied and on != _rider:
		_wind.riding = on
	_rider = on
	_load = move_toward(_load, 1.0 if on else 0.0, dt * 6.0)
	_sail(dt, duck if on else null, air)
	if not on and duck.afloat and absf(d.x) < HALF + 7.0 and signf(duck.velocity.x) == -signf(d.x) and absf(d.x) > HALF * 0.5 and not tied:
		speed = move_toward(speed, duck.velocity.x * 0.8, 160.0 * dt)  # Pushed along by a swimming duck.
	_drift_home(dt, duck, on)
	var x := was.x + speed * dt
	if tied:
		speed += (_home - x) * 9.0 * dt
		x = clampf(x, _home - 9.0, _home + 9.0)
	elif x < from_x + HALF or x > to_x - HALF:
		x = clampf(x, from_x + HALF, to_x - HALF)
		_bump(absf(speed), duck if on else null)
		speed *= -0.22
	var surface := _water.surface_at(x)
	_vy += ((surface + _load * 2.5 - _y) * 120.0 - _vy * 4.2) * dt
	_y = clampf(_y + _vy * dt, surface - 12.0, surface + 13.0)
	var w := HALF * 0.8
	var lean := atan((_water.surface_at(x + w) - _water.surface_at(x - w)) / (2.0 * w)) * 0.8
	lean += (d.x * 0.0012 * _load) - clampf(speed * 0.00034, -0.07, 0.07)  # The bow comes up when it runs.
	lean += sin(Game.time * 1.3 + _home) * 0.012
	_tilt_vel += ((lean - _tilt) * 40.0 - _tilt_vel * 2.6) * dt
	_tilt = clampf(_tilt + _tilt_vel * dt, -0.17, 0.17)
	global_position = Vector2(x, _y)
	_body.rotation = _tilt
	if on:
		var by := Vector2(x - was.x, _y - was.y)
		if d.y > -10.0:  # On the boards. Higher up it stands on what is loaded.
			by.y = _y - DECK + d.x * tan(_tilt) - absf(tan(_tilt)) * 5.0 - duck.global_position.y
			if not tied and absf(d.x) > RAIL - 1.0 and signf(duck.velocity.x) == signf(d.x) and duck.state != Duckling.S.DASH:
				duck.velocity.x = 0.0
				if absf(d.x) > RAIL and absf(d.x) < RAIL + 5.0:
					by.x += signf(d.x) * RAIL - d.x
		YardThing.carry(duck, by)
	_noise(dt)
	for i in range(_wash.size() - 1, -1, -1):
		_wash[i].y += dt
		if _wash[i].y > 1.9:
			_wash.remove_at(i)
	queue_redraw()
	_near.queue_redraw()
	_foam.queue_redraw()


## What an open umbrella does to it.
func _sail(dt: float, duck: Duckling, air: float) -> void:
	var goal := air * 0.1
	var rate := COAST
	sail = move_toward(sail, 0.0, dt * 2.0)
	if tied:
		speed += (air * 0.12 - speed * 1.6) * dt
		return
	if duck and duck.umbrella.open > 0.3 and not duck.umbrella.flipped:
		var pull := duck.aim_dir().x * duck.umbrella.area()
		var fair := clampf(air * signf(pull) / VillageWind.POWER, -1.0, 1.0)  # 1 is a gust from right behind.
		var most := lerpf(CALM, RUN, fair) if fair > 0.0 else lerpf(CALM, -CALM * 0.8, -fair)
		goal = most * pull
		rate = GRIP * clampf(absf(pull) * 1.6, 0.0, 1.0)
		sail = move_toward(sail, clampf(speed * signf(pull) / RUN, 0.0, 1.0), dt * 4.0)
	speed += (goal - speed) * (1.0 - exp(-rate * dt))


## While nobody looks it goes back to where it is needed: to the side you will come from.
func _drift_home(dt: float, duck: Duckling, on: bool) -> void:
	_alone = 0.0 if on or tied else _alone + dt
	if _alone < 3.0 or absf(duck.global_position.x - global_position.x) < 400.0:
		return
	speed = clampf((_side_of(duck) - global_position.x) * 2.0, -170.0, 170.0)


## Its place at the pier, on the duck's side of the water.
func _side_of(duck: Duckling) -> float:
	return to_x - HALF - 6.0 if duck.global_position.x > (from_x + to_x) * 0.5 else from_x + HALF + 6.0


func _bump(hard: float, duck: Duckling) -> void:
	if hard < 12.0:
		return
	_tilt_vel += signf(speed) * minf(hard, 200.0) * 0.006
	if duck and hard > 60.0:
		duck.velocity.x += signf(speed) * hard * 0.45  # Hold on.
		Game.shake(minf(0.3, hard * 0.0014))
	if _quiet <= 0.0:
		_quiet = 0.5
		Game.sfx_at("village_knock", global_position, -20.0 + minf(18.0, hard * 0.12), 0.1, 0.75)
		_water.splash(global_position.x + signf(speed) * HALF, clampf(hard / 170.0, 0.2, 1.1))


## Water breaks at the bow and closes behind the stern.
func _noise(dt: float) -> void:
	var fast := absf(speed)
	if _wake:
		_wake.volume_db = lerpf(-46.0, -7.0, clampf(sqrt(fast / RUN), 0.0, 1.0)) if fast > 8.0 else -70.0
		_wake.pitch_scale = 0.75 + 0.5 * clampf(fast / RUN, 0.0, 1.0)
	if fast < 26.0 or tied:
		return
	var bow := global_position.x + signf(speed) * (HALF - 4.0)
	_water.poke(bow, -fast * 2.6 * dt)
	_water.poke(global_position.x - signf(speed) * (HALF - 8.0), fast * 1.3 * dt)
	_foam_in -= dt * fast / 60.0
	if _foam_in < 0.0:
		_foam_in = 0.12
		_wash.append(Vector3(bow, 0.0, randf_range(0.7, 1.2)))
		if fast > 90.0:
			Game.fx.spray(Vector2(bow, global_position.y - 2.0), Vector2(speed * randf_range(0.4, 0.75), -fast * randf_range(0.3, 0.55)), 1 + int(fast / 80.0), 7.0)
		else:
			Game.fx.drops(Vector2(bow, global_position.y), 1, 0.35)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _tilt)
	draw_texture(PICTURES[look][0], Vector2(-46, -21))
	if tied:
		draw_texture(LOAD, Vector2(-46, -44))


func _draw_near() -> void:
	_near.draw_set_transform(Vector2.ZERO, _tilt)
	_near.draw_texture(PICTURES[look][1], Vector2(-46, -21))
	if not tied:
		return
	_near.draw_set_transform(Vector2.ZERO)  # The rope it is tied with.
	var from := Vector2(36, -8).rotated(_tilt)
	var to := Vector2(_home + 58.0 - global_position.x, -14.0)
	var last := from
	for i in range(1, 9):
		var f := i / 8.0
		var p := from.lerp(to, f) + Vector2(0, sin(f * PI) * clampf(16.0 - from.distance_to(to) * 0.3, 1.0, 12.0))
		_near.draw_line(last, p, Color("#8b7039"), 1.0)
		last = p


func _draw_foam() -> void:
	var white := Color("#fffdf0")
	for w in _wash:  # It runs out behind the boat in broken lines.
		var f := w.y / 1.9
		var long := (3.0 + 15.0 * f) * w.z
		var y := _water.surface_at(w.x) - global_position.y + 1.0 + 7.0 * f * w.z
		var x := w.x - global_position.x
		_foam.draw_line(Vector2(x - long, y).round(), Vector2(x - long * 0.2, y).round(), Color(white, 0.9 * (1.0 - f)), 1.0)
		_foam.draw_line(Vector2(x + long * 0.3, y + 1.0).round(), Vector2(x + long, y + 1.0).round(), Color(white, 0.7 * (1.0 - f)), 1.0)
	var fast := clampf(absf(speed) / RUN, 0.0, 1.0)
	if fast < 0.2 or _water == null:
		return
	var way := signf(speed)
	var bow := Vector2(way * (HALF - 3.0), _water.surface_at(global_position.x + way * HALF) - global_position.y)
	for i in 3:  # A moustache of foam at its bow.
		var t := fposmod(Game.time * 3.4 + i / 3.0, 1.0)
		var up := sin(t * PI) * 6.0 * fast
		_foam.draw_line(bow + Vector2(way * (t * 9.0 - 2.0), -up), bow + Vector2(way * (t * 9.0 + 2.0), 1.0 - up * 0.6), Color(white, 0.8 * fast * (1.0 - t)), 1.0)
	_foam.draw_line(bow + Vector2(-way * 12.0, 0), bow + Vector2(way * 5.0, 0), Color(white, 0.75 * fast), 1.0)
