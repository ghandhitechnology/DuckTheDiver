class_name SchoolFloat
extends Node2D
## Furniture that floats. It bobs, it knows how heavy you are, and it drifts when you push it or blow
## at it. A table makes a fair raft.
##
## Its position is the middle of the thing, at the water.

## Picture, how far the picture sits above the water, half its width, where you can stand, and how heavy it is.
const KINDS := {
	"table": [preload("res://art/sc_float_table.png"), 8.0, 52.0, [-52, 52], 4.0],
	"chair": [preload("res://art/sc_float_chair.png"), 15.0, 17.0, [], 1.4],
	"boat": [preload("res://art/sc_boat.png"), 10.0, 11.0, [], 0.25],
}

@export_enum("table", "chair", "boat") var kind := "table"
@export var from_x := 480.0
@export var to_x := 1000.0

var speed := 0.0
var _y := 0.0
var _vy := 0.0
var _tilt := 0.0
var _tilt_vel := 0.0
var _load := 0.0
var _rider := false
var _body: StaticBody2D
var _water: Sewer
var _quiet := 0.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("school_float")
	z_index = 7
	if not KINDS[kind][3].is_empty():
		_body = YardThing.ledge(Rect2(KINDS[kind][3][0], -KINDS[kind][1], KINDS[kind][3][1] - KINDS[kind][3][0], 4))
		add_child(_body)


func half() -> float:
	return KINDS[kind][2]


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	var reach := radius * 1.3 + half()
	if absf(d.y) < radius and absf(d.x) < reach:
		var f := 1.0 - absf(d.x) / reach
		speed += (signf(d.x) * 0.6 + dir.x * 1.1) * power * f * (42.0 if kind == "table" else 90.0)
		_vy += power * f * 26.0
		_tilt_vel += signf(-d.x) * power * f * 1.4


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	if _water == null:
		for w: Sewer in get_tree().get_nodes_in_group("sewer"):
			if w.contains(global_position.x):
				_water = w
		if _water == null:
			return
		_y = global_position.y
	_quiet -= dt
	var was := global_position
	var d := duck.global_position - global_position
	var on: bool = _body != null and duck.is_on_floor() and absf(d.x) < half() + 5.0 and absf(d.y + float(KINDS[kind][1])) < 6.0
	if on and not _rider:
		_vy += clampf(duck._fall_speed, 0.0, 420.0) * 0.22
		_tilt_vel += d.x * clampf(duck._fall_speed, 0.0, 420.0) * 0.00012
		_water.splash(global_position.x + signf(d.x) * half(), 0.3)
		Game.sfx_at("school_knock", global_position, -14.0, 0.1, 0.8)
	_rider = on
	_load = move_toward(_load, 1.0 if on else 0.0, dt * 6.0)
	if not on and duck.afloat and absf(d.x) < half() + 7.0 and signf(duck.velocity.x) == -signf(d.x) and absf(d.x) > half() * 0.5:
		speed = move_toward(speed, duck.velocity.x * 0.8, 160.0 * dt)  # Pushed along by a swimming duck.
	speed += (_water.flow - speed) * 0.45 * dt + 1.2 * sin(Game.time * 0.31 + global_position.x * 0.05) * dt
	var x := was.x + speed * dt
	for other: SchoolFloat in get_tree().get_nodes_in_group("school_float"):
		var gap := x - other.global_position.x
		var need := half() + other.half()
		if other != self and absf(gap) < need and gap != 0.0:
			var mine: float = KINDS[kind][4]
			var its: float = KINDS[other.kind][4]
			x += signf(gap) * (need - absf(gap)) * its / (mine + its)  # The lighter one gives way.
			if (speed - other.speed) * gap < 0.0:
				_knock(absf(speed - other.speed))
				var both := (speed * mine + other.speed * its) / (mine + its)
				speed = both + (both - speed) * 0.4
				other.speed = both + (both - other.speed) * 0.4
	if x < from_x + half() or x > to_x - half():
		x = clampf(x, from_x + half(), to_x - half())
		_knock(absf(speed))
		speed *= -0.4
	var surface := _water.surface_at(x)
	_vy += ((surface + _load * 4.0 - _y) * 130.0 - _vy * 5.0) * dt
	_y = clampf(_y + _vy * dt, surface - 14.0, surface + 16.0)
	var w := half() * 0.8
	var lean := atan((_water.surface_at(minf(x + w, to_x)) - _water.surface_at(maxf(x - w, from_x))) / (2.0 * w)) * 0.7
	_tilt_vel += ((lean + _load * d.x * 0.0011 - _tilt) * 46.0 - _tilt_vel * 3.0) * dt
	_tilt = clampf(_tilt + _tilt_vel * dt, -0.16, 0.16)
	global_position = Vector2(x, _y)
	if _body:
		_body.rotation = _tilt
	if on:
		var top: float = _y - KINDS[kind][1] + d.x * tan(_tilt) - absf(tan(_tilt)) * 5.0
		YardThing.carry(duck, Vector2(x - was.x, top - duck.global_position.y))
	queue_redraw()


func _knock(hard: float) -> void:
	if hard < 7.0 or _quiet > 0.0:
		return
	_quiet = 0.5
	Game.sfx_at("school_knock", global_position, -24.0 + minf(16.0, hard * 0.3), 0.12, 1.0 if kind == "table" else 1.35)


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	draw_set_transform(Vector2.ZERO, _tilt)
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -KINDS[kind][1]))
