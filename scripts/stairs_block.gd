@tool
class_name StairsBlock
extends Node2D
## A block of flats whose front wall has fallen away, so you look into every room at once, like into a
## doll's house. This is only what you see: tools/rooms/stairwell.py puts the solid parts behind it.

const CORNER := Vector2(-20, -700)  ## Where the painting starts. The same as in tools/make_stairs_art.py.
const PICTURE := preload("res://art/stairs_block.png")
const EDGES := preload("res://art/stairs_front.png")
const GLOW := preload("res://art/glow.png")

const SUN := Color(1.0, 0.8, 0.6)
const LAMP := Color(1.0, 0.74, 0.4)
const SKYLIGHT := Rect2(452, -640, 132, 0)

## The middle of the doorstep of the radio flat. Somebody left a lamp on in there.
@export var lit_door := Vector2(398, -460)
@export var door_wide := 50.0

var _front := Node2D.new()
var _dark := Node2D.new()
var _glow := Node2D.new()
var _time := 0.0


func _ready() -> void:
	z_index = -7
	for n: Array in [[_front, 18], [_dark, 11], [_glow, 11]]:
		n[0].z_as_relative = false
		n[0].z_index = n[1]
		add_child(n[0])
	_front.draw.connect(func(): _front.draw_texture(EDGES, CORNER))
	_dark.draw.connect(_draw_dark)
	_glow.draw.connect(_draw_glow)


func _process(dt: float) -> void:
	_time += dt
	if not Engine.is_editor_hint() and Game.player and Game.player.global_position.y < 60.0:
		_glow.queue_redraw()


func _draw() -> void:
	draw_texture(PICTURE, CORNER)


## Four corners, each with its own colour.
static func shade(on: Node2D, pts: Array[Vector2], colors: Array[Color]) -> void:
	on.draw_polygon(PackedVector2Array(pts), PackedColorArray(colors))


## The hall lies in the dark, and it gets lighter with every floor. Dusty light falls in from the top.
func _draw_dark() -> void:
	var night := Color(0.03, 0.04, 0.11)
	var x := [202.0, 362.0, 738.0]
	shade(_dark, [Vector2(x[0], 124), Vector2(x[2], 124), Vector2(x[2], 300), Vector2(x[0], 300)],
			[Color(night, 0.18), Color(night, 0.18), Color(night, 0.2), Color(night, 0.2)])
	shade(_dark, [Vector2(x[1], -560), Vector2(x[2], -560), Vector2(x[2], 124), Vector2(x[1], 124)],
			[Color(night, 0.0), Color(night, 0.0), Color(night, 0.18), Color(night, 0.18)])
	var top := SKYLIGHT.position
	for i in 4:
		var e := i * 13.0
		var low := -40.0 + i * 74.0
		var lean := (low - top.y) * -0.13
		shade(_dark, [top + Vector2(e, 0), top + Vector2(SKYLIGHT.size.x - e, 0), Vector2(top.x + SKYLIGHT.size.x + 26.0 - e + lean, low), Vector2(top.x - 26.0 + e + lean, low)],
				[Color(SUN, 0.085), Color(SUN, 0.085), Color(SUN, 0.0), Color(SUN, 0.0)])


## Lamplight leaks out under the door, over the step and down the wall.
func _draw_glow() -> void:
	var flick := 0.94 + 0.06 * sin(_time * 9.0) * sin(_time * 2.3)
	var w := door_wide * 0.5
	_glow.draw_texture_rect(GLOW, Rect2(lit_door + Vector2(-86, -66), Vector2(172, 112)), false, Color(LAMP, 0.4 * flick))
	_glow.draw_texture_rect(GLOW, Rect2(lit_door + Vector2(-44, -20), Vector2(88, 34)), false, Color(LAMP, 0.7 * flick))
	shade(_glow, [lit_door + Vector2(-w, -2), lit_door + Vector2(w, -2), lit_door + Vector2(w + 16, 5), lit_door + Vector2(-w - 16, 5)],
			[Color(LAMP, 0.6 * flick), Color(LAMP, 0.6 * flick), Color(LAMP, 0.0), Color(LAMP, 0.0)])
	_glow.draw_rect(Rect2(lit_door + Vector2(-w, -3), Vector2(w * 2.0, 2)), Color(1.0, 0.9, 0.64, flick))
	for s: float in [-1.0, 1.0]:  # A thin line up each side, where the door has warped.
		var a := lit_door + Vector2(s * w, -3)
		_glow.draw_line(a, a + Vector2(0, -46.0 if s > 0.0 else -22.0), Color(LAMP, 0.55 * flick), 1.0)
	_glow.draw_rect(Rect2(lit_door + Vector2(w - 5, -40), Vector2(1, 2)), Color(1.0, 0.92, 0.7, flick))
	_glow.draw_colored_polygon(PackedVector2Array([lit_door + Vector2(w - 5, -40), lit_door + Vector2(w - 5, -38), lit_door + Vector2(w + 30, -26), lit_door + Vector2(w + 30, -36)]), Color(LAMP, 0.06))
