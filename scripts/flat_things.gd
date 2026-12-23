@tool
class_name FlatThings
extends Node2D
## What the family left in their flat. To a duckling a desk is a roof. Its position is the middle of
## its feet, or the middle of its bottom edge if it hangs on the wall.

## Picture, and the flat parts you can stand on: from, to, and how far below the top of the picture.
const KINDS := {
	"coats": [preload("res://art/flat_coats.png"), []],
	"shoes": [preload("res://art/flat_shoes.png"), []],
	"basket": [preload("res://art/flat_basket.png"), []],
	"stand": [preload("res://art/flat_stand.png"), []],
	"bowls": [preload("res://art/flat_bowls.png"), []],
	"calendar": [preload("res://art/flat_calendar.png"), []],
	"desk": [preload("res://art/flat_desk.png"), [[0, 104, 18]]],
	"plush": [preload("res://art/flat_plush.png"), []],
	"lamp": [preload("res://art/flat_lamp.png"), []],
	"drawing": [preload("res://art/flat_drawings.png"), []],
}
const GLOW := preload("res://art/glow.png")

@export var kind := "desk":
	set(v):
		kind = v
		queue_redraw()
@export_range(0, 4) var which := 0  ## Which of her drawings.
@export var tilt := 0.0

var _swing := 0.0  ## Paper on one pin.
var _swing_vel := 0.0
var _rattle := 0.0


func _ready() -> void:
	z_index = -5
	rotation = tilt if kind != "drawing" else 0.0
	if Engine.is_editor_hint():
		set_process(false)
		return
	set_process(kind in ["drawing", "bowls"])
	if kind == "drawing":
		add_to_group("airy")
	var tex: Texture2D = KINDS[kind][0]
	for t: Array in KINDS[kind][1]:
		var body := StaticBody2D.new()
		body.add_to_group("one_way")
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(t[1] - t[0], 4)
		shape.shape = box
		shape.one_way_collision = true
		shape.position = Vector2((t[0] + t[1] - tex.get_width()) * 0.5, t[2] - tex.get_height() + 2.0)
		body.add_child(shape)
		add_child(body)


func on_burst(at: Vector2, radius: float, power: float, _dir: Vector2) -> void:
	var d := global_position + Vector2(0, -12) - at
	if d.length() < radius * 1.8:
		_swing_vel += signf(d.x + 0.1) * power * 9.0 * (1.0 - d.length() / (radius * 1.8))


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	if kind == "drawing":
		_swing_vel += (-_swing * 60.0 - _swing_vel * 2.2) * dt
		_swing += _swing_vel * dt
		if absf(_swing_vel) > 0.01:
			queue_redraw()
		return
	_rattle -= dt  # The bowls. You can't walk past them quietly.
	if _rattle < 0.0 and absf(duck.velocity.x) > 90.0 and duck.global_position.distance_to(global_position) < 16.0:
		_rattle = 1.6
		_swing = 1.0
		Game.sfx_at("flat_bowl", global_position, -8.0, 0.08)
	if _swing > 0.0:
		_swing = maxf(0.0, _swing - dt * 2.4)
		queue_redraw()


func _draw() -> void:
	if not KINDS.has(kind):
		return
	var tex: Texture2D = KINDS[kind][0]
	if kind == "drawing":
		draw_set_transform(Vector2(0, -25), tilt + _swing)
		draw_rect(Rect2(-16, 2, 34, 25), Color(0.02, 0.03, 0.08, 0.35))
		draw_texture_rect_region(tex, Rect2(-17, 0, 34, 25), Rect2(which * 34, 0, 34, 25))
		return
	var hop := Vector2(0, -roundf(absf(sin(_swing * 14.0)) * _swing * 1.6)) if kind == "bowls" else Vector2.ZERO
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height()) + hop)
	if kind == "lamp":
		draw_texture_rect(GLOW, Rect2(-46, -178, 92, 92), false, Color(1.0, 0.7, 0.38, 0.3))
