@tool
class_name LinesThing
extends Node2D
## Everything that hangs on the blocks of flats or stands between them. Its position is what you stand
## on, or the middle of its feet.

## Picture, where its top left corner goes, the parts you can stand on (from, to, height), and how far in front it is.
const KINDS := {
	"balcony": [preload("res://art/w_slab.png"), Vector2(-68, 0), [[-68, 68, 0]], -5],
	"slab": [preload("res://art/w_slab.png"), Vector2(-68, 0), [[-68, 68, 0]], -5],
	"cooler": [preload("res://art/w_cooler.png"), Vector2(-24, 0), [[-24, 24, 0]], -4],
	"flowers": [preload("res://art/w_flowers.png"), Vector2(-36, -22), [[-36, 36, 0]], -4],
	"pots": [preload("res://art/w_pots.png"), Vector2(-43, -46), [], -4],
	"stand": [preload("res://art/w_stand.png"), Vector2(-46, 0), [[-46, 46, 0]], -4],
	"arms": [preload("res://art/w_arms.png"), Vector2(-86, -9), [], -5],
	"arm": [preload("res://art/w_arm.png"), Vector2(0, -7), [], -5],
	"mast": [preload("res://art/w_mast.png"), Vector2(-15, 0), [], -6],
	"way_down": [preload("res://art/w_way_down.png"), Vector2(-33, -104), [], -6],
	"shut_door": [preload("res://art/w_shut_door.png"), Vector2(-33, -104), [], -6],
	"way_in": [preload("res://art/w_way_in.png"), Vector2(-56, -98), [], -6],
	"lit": [preload("res://art/w_lit.png"), Vector2(-36, -93), [], -6],
}
const RAIL := preload("res://art/w_rail.png")
const GLOW := preload("res://art/glow.png")

@export var kind := "balcony":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()
@export var tall := 60.0  ## Only for the mast.

var _time := 0.0


func _ready() -> void:
	z_index = KINDS[kind][3]
	if kind == "balcony":  # You are behind the railing.
		var rail := Node2D.new()
		rail.z_as_relative = false
		rail.z_index = 9
		rail.draw.connect(func(): rail.draw_texture(RAIL, Vector2(-68, -38)))
		add_child(rail)
	set_process(kind == "lit" and not Engine.is_editor_hint())
	if Engine.is_editor_hint():
		return
	for l: Array in KINDS[kind][2]:
		var body := StaticBody2D.new()
		body.add_to_group("one_way")
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(l[1] - l[0], 4)
		shape.shape = box
		shape.one_way_collision = true
		shape.position = Vector2((l[0] + l[1]) * 0.5, l[2] + 2.0)
		body.add_child(shape)
		add_child(body)


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	var at: Vector2 = KINDS[kind][1]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	if kind == "mast":
		var y := 0.0
		while y < tall:
			y += 60.0
			draw_texture(tex, at - Vector2(0, y))
		return
	if kind == "lit":
		var flick := 0.94 + 0.06 * sin(_time * 9.0) * sin(_time * 2.3)
		draw_texture_rect(GLOW, Rect2(-150, -190, 300, 290), false, Color(1.0, 0.72, 0.38, 0.6 * flick))
		draw_texture(tex, at, Color(flick, flick, flick))
		draw_texture_rect(GLOW, Rect2(-64, -84, 96, 80), false, Color(1.0, 0.8, 0.46, 0.2 * flick))
		return
	draw_texture(tex, at)
