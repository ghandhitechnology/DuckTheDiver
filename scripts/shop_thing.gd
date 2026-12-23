@tool
class_name ShopThing
extends Node2D
## What is left of the supermarket: tills, freezers, posters and boxes. Like Furniture, its
## position is the middle of its feet. A few of them still get some power.

## Picture, and the flat parts you can stand on: from, to, and how far below the top of the picture.
const KINDS := {
	"till": [preload("res://art/shop_till.png"), [[118, 188, 38], [140, 172, 12]]],
	"dogfood": [preload("res://art/shop_dogfood.png"), [[4, 74, 6], [118, 190, 6], [0, 196, 52]]],
	"fridge": [preload("res://art/shop_fridge_off.png"), [[0, 104, 0]]],
	"fridge_on": [preload("res://art/shop_fridge_on.png"), [[0, 104, 0]]],
	"chest": [preload("res://art/shop_chest_off.png"), [[0, 168, 8]]],
	"chest_on": [preload("res://art/shop_chest_on.png"), [[0, 168, 8]]],
	"towels": [preload("res://art/shop_towels.png"), [[0, 104, 0]]],
	"trolley_down": [preload("res://art/shop_trolley_down.png"), [[14, 88, 6], [18, 86, 24]]],
	"coins": [preload("res://art/shop_coins.png"), []],
	"poster": [preload("res://art/shop_posters.png"), []],
	"mushrooms": [preload("res://art/shop_mushrooms.png"), []],
	"mark": [preload("res://art/shop_mark.png"), []],
	"stripes": [preload("res://art/shop_stripes.png"), []],
}
const COLD := Color("#7fd4ff")

@export var kind := "till":
	set(v):
		kind = v
		queue_redraw()
@export var pick := 0  ## Which of several pictures.
@export var flip := false

var _time := randf() * 9.0
var _dip := 1.0


func _ready() -> void:
	z_index = {"coins": 2, "mushrooms": 1, "poster": -11, "mark": -11, "stripes": 5}.get(kind, -4)
	if Engine.is_editor_hint():
		return
	var size: Vector2 = KINDS[kind][0].get_size()
	for t: Array in KINDS[kind][1]:
		var a: float = size.x - t[1] if flip else t[0]
		ledge(self, Rect2(a - size.x * 0.5, t[2] - size.y, t[1] - t[0], 4))
	set_process(kind.ends_with("_on") or kind == "mushrooms")
	if not is_processing():
		return
	add_to_group("lights")
	if kind == "fridge_on" and not Game.muted:  # It has been humming to itself for thirty years.
		var hum := AudioStreamPlayer2D.new()
		hum.stream = Game.loop("shop_hum")
		hum.volume_db = -17.0
		hum.max_distance = 420.0
		hum.attenuation = 2.0
		hum.position = Vector2(0, -90)
		hum.pitch_scale = randf_range(0.97, 1.03)
		hum.autoplay = true
		add_child(hum)


## A shelf you can jump up through.
static func ledge(on: Node, r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.add_to_group("one_way")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	shape.one_way_collision = true
	shape.position = r.get_center()
	body.add_child(shape)
	on.add_child(body)


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += dt
	_dip = move_toward(_dip, 0.45 if fmod(_time * 0.37, 1.0) < 0.03 else 1.0, dt * 9.0)  # The power hiccups.


func shine(on: Node2D, seen: Rect2) -> void:
	var at := global_position
	if not seen.grow(200.0).has_point(at):
		return
	if kind == "mushrooms":
		var tall: float = [22.0, 30.0, 38.0][pick]
		Dark.glow(on, at + Vector2(0, -tall * 0.7), 40.0 + tall, Color("#b9a8ff"), 0.42 + 0.06 * sin(_time * 1.1))
	elif kind == "fridge_on":
		on.draw_rect(Rect2(at + Vector2(-46, -168), Vector2(92, 144)), Color(COLD, 0.24 * _dip))
		Dark.glow(on, at + Vector2(0, -96), 200.0, COLD, 0.62 * _dip)
		Dark.glow(on, at + Vector2(0, -10), 120.0, COLD, 0.35 * _dip)
	else:
		Dark.glow(on, at + Vector2(0, -56), 130.0, COLD, 0.75 * _dip)
		Dark.beam(on, at + Vector2(0, -52), at + Vector2(0, -170), 150.0, 190.0, COLD, 0.55 * _dip, 0.0)


func _draw() -> void:
	if not KINDS.has(kind):
		return
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	if kind in ["poster", "mushrooms"]:
		var w := tex.get_width() / 3.0
		draw_texture_rect_region(tex, Rect2(-w * 0.5, -tex.get_height(), w, tex.get_height()), Rect2(pick * w, 0, w, tex.get_height()))
		return
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height()))
