@tool
class_name ReedsThing
extends Node2D
## Something that stands among the reeds and doesn't move: masts, signs, fences, the hut of the bird
## watchers. Works like Furniture: its position is the middle of its feet, and its flat parts are ledges.

## Picture, how far in front it is drawn, and the flat parts: from, to, and how far below the top.
const KINDS := {
	"pylon": [preload("res://art/reeds_pylon.png"), -7, []],
	"warning": [preload("res://art/reeds_warning.png"), -4, []],
	"horn": [preload("res://art/reeds_horn.png"), -5, []],
	"board": [preload("res://art/reeds_board.png"), -3, []],
	"fence": [preload("res://art/reeds_fence.png"), -4, []],
	"drum": [preload("res://art/reeds_drum.png"), 1, [[1, 19, 2]]],
	"over": [preload("res://art/reeds_over_in.png"), -3, [[44, 128, 6]]],
	"hide": [preload("res://art/reeds_hide_in.png"), -4, []],
	"perch": [preload("res://art/reeds_perch.png"), 1, [[10, 106, 16]]],
	"crate": [preload("res://art/warm_crate.png"), -2, [[0, 46, 0]]],
	"mouth": [preload("res://art/pipe_mouth.png"), -5, []],
	"pile": [preload("res://art/reeds_pile.png"), -5, []],
}
const OVER := preload("res://art/reeds_over.png")
const ROOF := preload("res://art/reeds_hide_roof.png")
const POST := preload("res://art/reeds_hide_post.png")
const CHART := preload("res://art/reeds_chart_small.png")

@export var kind := "fence":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()

const GLOW := preload("res://art/glow.png")

var _front: Node2D
var _time := 0.0
var _was := false


func _ready() -> void:
	z_index = KINDS[kind][1]
	if kind in ["over", "hide"]:  # You walk into these, so a part of them is in front of you.
		_front = Node2D.new()
		_front.z_as_relative = false
		_front.z_index = 10
		_front.draw.connect(_draw_front)
		add_child(_front)
	if Engine.is_editor_hint():
		return
	var size: Vector2 = KINDS[kind][0].get_size()
	for l: Array in KINDS[kind][2]:
		var a: float = size.x - l[1] if flip else l[0]
		add_child(WarmThing.ledge(Rect2(a - roundf(size.x * 0.5), l[2] - size.y, l[1] - l[0], 4)))
	if kind == "hide":
		add_child(WarmThing.ledge(Rect2(-70, -94, 140, 4)))


## Only the horn has anything to do: it shakes on its mast while it sounds, and its lamp turns.
func _process(dt: float) -> void:
	if kind != "horn" or Engine.is_editor_hint():
		set_process(false)
		return
	_time += dt
	if Game.siren or _was:
		_was = Game.siren
		queue_redraw()


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	var shiver := Vector2(1.0 if fmod(_time, 0.07) < 0.035 else 0.0, 0.0) if _was else Vector2.ZERO
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height()) + shiver)
	if _was:
		var beat := maxf(0.0, sin(_time * 7.0))
		draw_texture_rect(GLOW, Rect2(-40, -125, 80, 80), false, Color(1.0, 0.66, 0.24, 0.75 * beat))
		draw_rect(Rect2(-3, -88, 7, 6), Color("#ffd98a").lerp(Color("#a5633e"), 1.0 - beat))
	if kind == "hide":
		draw_texture(CHART, Vector2(-52, -76))


func _draw_front() -> void:
	if flip:
		_front.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	if kind == "over":
		_front.draw_texture(OVER, Vector2(-86, -62))
	else:
		_front.draw_texture(POST, Vector2(-67, -78))
		_front.draw_texture(POST, Vector2(57, -78))
		_front.draw_texture(ROOF, Vector2(-75, -98))
