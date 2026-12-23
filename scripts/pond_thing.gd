@tool
class_name PondThing
extends Node2D
## Something that stands at the fish ponds. Works like Furniture: its position is the middle of its feet, and its
## flat parts are ledges. A kind with a front shows what is inside once the duck goes in.

## Picture, how far in front it is drawn, and the flat parts: from, to, and how far below the top of the picture.
const KINDS := {
	"hut": [preload("res://art/pond_hut.png"), -5, [[6, 208, 104], [24, 66, 32], [66, 108, 27], [108, 150, 23], [150, 192, 19]]],
	"shed": [preload("res://art/pond_shed.png"), -5, [[0, 168, 8]]],
	"boat": [preload("res://art/pond_boat.png"), -5, [[22, 90, 7]]],
	"tank": [preload("res://art/pond_tank.png"), -6, [[3, 65, 6]]],
	"table": [preload("res://art/pond_table.png"), -4, [[0, 90, 27]]],
	"drums": [preload("res://art/pond_drums.png"), -3, []],
	"tower": [preload("res://art/pond_tower_foot.png"), -6, []],
	"pump": [preload("res://art/pond_pump.png"), -6, []],
	"post": [preload("res://art/pond_post.png"), -7, []],
	"pillar": [preload("res://art/pond_pillar.png"), -4, [[4, 36, 0]]],
}
const FRONTS := {"hut": [preload("res://art/pond_hut_front.png"), Rect2(34, 36, 144, 70)]}
const TOWER := preload("res://art/pond_tower_mid.png")

@export var kind := "hut":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()
@export var storeys := 0  ## How often the middle piece of the tower is repeated.

var _front: Node2D
var _inside := 0.0


func _ready() -> void:
	z_index = KINDS[kind][1]
	if Engine.is_editor_hint():
		return
	var size: Vector2 = KINDS[kind][0].get_size()
	for l: Array in KINDS[kind][2]:
		var a: float = size.x - l[1] if flip else l[0]
		add_child(YardThing.ledge(Rect2(a - roundf(size.x * 0.5), l[2] - size.y, l[1] - l[0], 4)))
	if FRONTS.has(kind):
		_front = Node2D.new()
		_front.z_as_relative = false
		_front.z_index = 11
		add_child(_front)
		_front.draw.connect(func(): _front.draw_texture(FRONTS[kind][0], Vector2(-roundf(size.x * 0.5), -size.y)))


func _process(dt: float) -> void:
	if _front == null or Game.player == null:
		return
	var size: Vector2 = KINDS[kind][0].get_size()
	var room: Rect2 = FRONTS[kind][1]
	room.position += global_position - Vector2(roundf(size.x * 0.5), size.y)
	_inside = move_toward(_inside, 1.0 if room.has_point(Game.player.center()) else 0.0, dt * 4.0)
	_front.modulate.a = 1.0 - 0.94 * smoothstep(0.0, 1.0, _inside)


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	var corner := Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height())
	draw_texture(tex, corner)
	for i in storeys:
		draw_texture(TOWER, corner - Vector2(0, 64.0 * (i + 1)))
