class_name PondFloat
extends Node2D
## Something that floats in the fish ponds: a fish box you can stand on, a glass float, a keep-net. It bobs, it
## knows how heavy you are, and running water takes it along, through a sluice too if that is open.

## Picture, how far it sits above the water, half its width, if you can stand on it, how heavy it is.
const KINDS := {
	"crate": [preload("res://art/pond_crate.png"), 11.0, 24.0, true, 3.0],
	"buoy": [preload("res://art/pond_buoy.png"), 8.0, 7.0, false, 0.4],
	"basket": [preload("res://art/pond_basket.png"), 7.0, 17.0, false, 1.0],
}

@export_enum("crate", "buoy", "basket") var kind := "crate"

var speed := 0.0
var _y := 0.0
var _vy := 0.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _load := 0.0
var _on := false
var _body: StaticBody2D
var _water: PondWater
var _quiet := 0.0
var _home := Vector2.ZERO


func _ready() -> void:
	add_to_group("airy")
	add_to_group("pond_floats")
	z_index = 7
	_home = global_position
	_y = global_position.y
	if KINDS[kind][3]:
		_body = YardThing.ledge(Rect2(-half(), -KINDS[kind][1], half() * 2.0, 4))
		add_child(_body)


func half() -> float:
	return KINDS[kind][2]


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	var reach := radius * 1.3 + half()
	if absf(d.y) < radius and absf(d.x) < reach:
		var f := 1.0 - absf(d.x) / reach
		if _on:  # Rowing with an umbrella.
			speed -= dir.x * power * 62.0
		else:
			speed += (signf(d.x) * 0.6 + dir.x * 1.1) * power * f * 120.0 / (0.6 + KINDS[kind][4] * 0.5)
		_vy += power * f * 26.0
		_tilt_vel += signf(-d.x) * power * f * 1.4


func _find_water(x: float) -> PondWater:
	for w: MarshWater in get_tree().get_nodes_in_group("water"):
		if w is PondWater and w.contains(x):
			return w
	return null


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 900.0:
		return
	if _water == null or not _water.contains(global_position.x):
		_water = _find_water(global_position.x)
		if _water == null:
			global_position = _home
			return
	_quiet -= dt
	var was := global_position
	var d := duck.global_position - global_position
	var on: bool = _body != null and duck.is_on_floor() and absf(d.x) < half() + 5.0 and absf(d.y + float(KINDS[kind][1])) < 7.0
	if on and not _on:
		var fell := clampf(duck._fall_speed, 0.0, 420.0)
		_vy += fell * 0.24
		_tilt_vel += d.x * fell * 0.0002
		_water.splash(global_position.x + signf(d.x) * half(), 0.3)
		_knock(20.0)
	_on = on
	_load = move_toward(_load, 1.0 if on else 0.0, dt * 6.0)
	if not on and duck.afloat and absf(d.x) < half() + 7.0 and duck.velocity.x * d.x < 0.0:
		speed = move_toward(speed, duck.velocity.x * 0.9, 220.0 * dt)  # Pushed along by a swimming duck.
	speed += (_water.flow * 0.8 - speed) * (1.8 if absf(_water.flow) > 5.0 else 0.5) * dt
	speed += 1.4 * sin(Game.time * 0.31 + _home.x * 0.05) * dt
	var x := was.x + speed * dt
	x = _keep_in(x, was.x)
	for other: PondFloat in get_tree().get_nodes_in_group("pond_floats"):
		var gap := x - other.global_position.x
		var need := half() + other.half()
		if other != self and absf(gap) < need and gap != 0.0 and absf(other._y - _y) < 20.0:
			var mine: float = KINDS[kind][4]
			var its: float = KINDS[other.kind][4]
			x = _keep_in(x + signf(gap) * (need - absf(gap)) * its / (mine + its), was.x)
			if (speed - other.speed) * gap < 0.0:
				_knock(absf(speed - other.speed))
				var both := (speed * mine + other.speed * its) / (mine + its)
				speed = both + (both - speed) * 0.4
				other.speed = both + (both - other.speed) * 0.4
	var surface := _water.surface_at(x)
	_vy += ((surface + _load * 5.0 - _y) * 130.0 - _vy * 5.0) * dt
	_y = clampf(_y + _vy * dt, surface - 26.0, surface + 16.0)
	_tilt_vel += ((_load * d.x * 0.004 - speed * 0.0005 - _tilt) * 46.0 - _tilt_vel * 3.4) * dt
	_tilt = clampf(_tilt + _tilt_vel * dt, -0.2, 0.2)
	global_position = Vector2(x, _y)
	if _body:
		_body.rotation = _tilt
	if on:
		var top: float = _y - KINDS[kind][1] + d.x * tan(_tilt) - absf(tan(_tilt)) * 5.0
		YardThing.carry(duck, Vector2(x - was.x, top - duck.global_position.y))
	queue_redraw()


## Between the walls of its basin. An open sluice is no wall.
func _keep_in(x: float, was: float) -> float:
	var a := _water.global_position.x + half() + 1.0
	var b := _water.global_position.x + _water.width - half() - 1.0
	for s: PondSluice in get_tree().get_nodes_in_group("sluices"):
		if s.left == _water or s.right == _water:
			var at := s.global_position.x
			if s.is_open():
				if s.left == _water:
					b = INF
				else:
					a = -INF
			elif s.left == _water:
				b = at - PondSluice.WIDE * 0.5 - half() - 3.0
			else:
				a = at + PondSluice.WIDE * 0.5 + half() + 3.0
	if a > b:
		return was
	if x < a or x > b:
		_knock(absf(speed))
		speed *= -0.35
		return clampf(x, a, b) if absf(clampf(x, a, b) - was) < 40.0 else was
	return x


func _knock(hard: float) -> void:
	if hard < 8.0 or _quiet > 0.0:
		return
	_quiet = 0.4
	Game.sfx_at("tink" if kind == "buoy" else "school_knock", global_position, -24.0 + minf(14.0, hard * 0.2), 0.12, 1.1)


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	draw_set_transform(Vector2.ZERO, _tilt)
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -KINDS[kind][1]))
