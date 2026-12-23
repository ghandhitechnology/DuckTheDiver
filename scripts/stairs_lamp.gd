class_name StairsLamp
extends Node2D
## Something that hangs from a ceiling and swings: lamps nobody switches on any more, and a mobile over
## a child's bed. It feels every landing on the floor under it, moving air, and the duck itself.
##
## Its position is the hook in the ceiling.

const SHADES := {"rose": preload("res://art/stairs_shade_rose.png"), "tin": preload("res://art/stairs_shade_tin.png"),
	"bulb": preload("res://art/stairs_shade_bulb.png"), "mobile": preload("res://art/stairs_mobile.png")}
const WEIGHT := 420.0  ## How fast it swings. Longer cords swing slower.
const DRAG := 0.55
const FEELS := 170.0  ## How far away a landing still shakes it.

@export var length := 60.0
@export_enum("rose", "tin", "bulb", "mobile") var kind := "rose"

var angle := 0.0
var _vel := 0.0
var _shade := 0.0  ## The shade trails behind its cord a little.
var _quiet := 0.0
var _time := randf() * 20.0


func _ready() -> void:
	add_to_group("airy")
	z_index = -3


func end() -> Vector2:
	return global_position + Vector2(sin(angle), cos(angle)) * length


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var to := end() - at
	if to.length() < radius * 1.3:  # Air shoves it.
		_push(signf(to.x + dir.x * 40.0) * power * 2.6)
	elif dir == Vector2.DOWN and to.length() < FEELS:  # A landing goes through the whole floor.
		_push((1.0 if to.x > 0.0 else -1.0) * power * 5.0 * (1.0 - to.length() / FEELS))


func _push(by: float) -> void:
	_vel += by
	if absf(by) > 0.25 and _quiet <= 0.0:
		_quiet = 0.8
		Game.sfx_at("stairs_lamp", global_position, -11.0 + minf(absf(by), 2.0) * 3.0, 0.12, 1.2 - length * 0.004)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	_time += dt
	_quiet -= dt
	if duck.center().distance_to(end()) < 15.0 and absf(duck.velocity.x) > 30.0:
		_vel += duck.velocity.x * dt * 0.1
	_vel += (-sin(angle) * WEIGHT / length - _vel * DRAG + Game.wind_at(end()).x * 0.01 + sin(_time * 0.8) * 0.05) * dt
	angle = clampf(angle + _vel * dt, -1.2, 1.2)
	_shade = lerpf(_shade, angle + _vel * 0.12, 1.0 - exp(-dt * 11.0))
	queue_redraw()


func _draw() -> void:
	var tip := Vector2(sin(angle), cos(angle)) * length
	var mid := tip * 0.5 + Vector2(cos(angle), -sin(angle)) * _vel * -1.4
	draw_line(Vector2.ZERO, mid, Color("#10161f"), 2.0)
	draw_line(mid, tip, Color("#10161f"), 2.0)
	draw_line(Vector2(0.5, 0), mid + Vector2(0.5, 0), Color("#495968"), 1.0)
	draw_line(mid + Vector2(0.5, 0), tip + Vector2(0.5, 0), Color("#495968"), 1.0)
	if kind == "mobile":
		_draw_mobile(tip)
		return
	var tex: Texture2D = SHADES[kind]
	draw_set_transform(tip, -_shade)
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -2))


## Four little paper birds on a cross of wire.
func _draw_mobile(tip: Vector2) -> void:
	var tex: Texture2D = SHADES.mobile
	for i in 4:
		var turn := _time * 0.35 + _vel * 0.6 + i * PI * 0.5
		var arm := Vector2(cos(turn) * 24.0, sin(_shade + i) * 1.5 + sin(turn) * 3.0)
		var hang := tip + arm + Vector2(-_vel * 1.5, 11.0 + (i % 2) * 6.0)
		draw_line(tip, tip + arm, Color("#91a1aa"), 1.0)
		draw_line(tip + arm, hang, Color("#91a1aa", 0.6), 1.0)
		var way := 1.0 if sin(turn) > 0.0 else -1.0
		draw_set_transform(hang.round(), -_vel * 0.12, Vector2(way, 1))
		draw_texture_rect_region(tex, Rect2(-7, 0, 14, 9), Rect2(i * 14, 0, 14, 9), Color.WHITE if sin(turn) > 0.0 else Color("#b8bccc"))
		draw_set_transform(Vector2.ZERO)
