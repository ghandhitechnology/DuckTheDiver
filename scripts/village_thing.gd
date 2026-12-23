@tool
class_name VillageThing
extends Node2D
## Something that stands in the village and doesn't move. Its position is on the water, or on the ground
## under its middle. Works like furniture.gd: its flat parts are ledges.

## Picture, where its top left corner goes, how far in front it is, and the parts you can stand on: from, to, height.
const KINDS := {
	"jetty": [preload("res://art/vl_jetty.png"), Vector2(-6, -44), -3, [[0, 132, -14]]],
	"pier": [preload("res://art/vl_pier.png"), Vector2(-6, -44), -3, [[0, 76, -14]]],
	"turned_boat": [preload("res://art/vl_turned_boat.png"), Vector2(-55, -66), -3, [[-46, 46, -59]]],
	"firewood": [preload("res://art/vl_firewood.png"), Vector2(-28, -40), -4, [[-28, 28, -34]]],
	"barrel": [preload("res://art/vl_barrel.png"), Vector2(-20, -32), -2, [[-19, 0, -30], [0, 20, -22]]],
	"crate": [preload("res://art/vl_crate.png"), Vector2(-14, -22), -5, [[-14, 14, -22]]],
	"heron_sign": [preload("res://art/vl_heron_sign.png"), Vector2(-22, -73), -4, []],
	"bench": [preload("res://art/vl_bench.png"), Vector2(-37, -52), -3, [[-33, 13, -24]]],
	"fence": [preload("res://art/vl_fence.png"), Vector2(-60, -42), -5, []],
	"wash_pole": [preload("res://art/vl_wash_pole.png"), Vector2(-12, -88), -5, [[-12, 12, -84]]],
	"well": [preload("res://art/vl_well.png"), Vector2(-30, -56), -3, [[-28, 26, -45]]],
	"tower": [preload("res://art/vl_tower.png"), Vector2(-110, -190), -5, []],
	"church": [preload("res://art/vl_church.png"), Vector2(-20, -196), -6, [[120, 152, -112]]],
	"porch": [preload("res://art/vl_porch.png"), Vector2(0, -86), -4, [[0, 54, -75]]],
	"hut": [preload("res://art/vl_hut.png"), Vector2(-62, -120), -5, [[-42, 44, -36]]],
	"bindweed": [preload("res://art/vl_bindweed.png"), Vector2(-32, 0), 14, []],
	"bowl": [preload("res://art/vl_bowl.png"), Vector2(-17, -13), -3, []],
	"wasp_nest": [preload("res://art/vl_wasp_nest.png"), Vector2(-18, 0), 11, []],
}

@export var kind := "jetty":
	set(v):
		kind = v
		queue_redraw()


func _ready() -> void:
	z_index = KINDS[kind][2]
	if Engine.is_editor_hint():
		return
	for l: Array in KINDS[kind][3]:
		add_child(YardThing.ledge(Rect2(l[0], l[2], l[1] - l[0], 4)))
	if kind == "hut":
		_hut()


## Its roof is two slopes, and under them it is dry.
func _hut() -> void:
	for way: float in [-1.0, 1.0]:
		var body := StaticBody2D.new()
		body.add_to_group("one_way")
		var shape := CollisionShape2D.new()
		var s := ConvexPolygonShape2D.new()
		s.points = PackedVector2Array([Vector2(0, -98), Vector2(way * 50.0, -87), Vector2(way * 50.0, -82), Vector2(0, -93)])
		shape.shape = s
		shape.one_way_collision = true
		body.add_child(shape)
		add_child(body)
	var dry := Shelter.new()
	dry.size = Vector2(88, 56)
	dry.position = Vector2(-44, -90)
	add_child(dry)


func _draw() -> void:
	draw_texture(KINDS[kind][0], KINDS[kind][1])
