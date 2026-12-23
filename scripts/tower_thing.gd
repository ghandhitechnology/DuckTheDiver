@tool
class_name TowerThing
extends Node2D
## Something that was left on the watchtower or at its foot, by the men who looked for fish thieves, by the
## people who counted birds, or by the soldiers who came last. Its position is the middle of its feet.

## Picture, how far in front it is, and the parts you can stand on: from, to, height.
const KINDS := {
	"house": [preload("res://art/pond_tower_foot.png"), -4, [[-36, 38, 55]]],
	"gate": [preload("res://art/tw_gate.png"), -4, []],
	"fence": [preload("res://art/tw_fence.png"), -4, []],
	"sentry": [preload("res://art/tw_sentry.png"), -4, []],
	"sandbags": [preload("res://art/tw_sandbags.png"), -3, [[-26, 26, 20], [-14, 12, 32]]],
	"light": [preload("res://art/tw_light.png"), -4, [[-14, 14, 26]]],
	"boxes": [preload("res://art/tw_boxes.png"), -4, [[-24, 8, 32], [8, 31, 16]]],
	"sheet": [preload("res://art/tw_sheet.png"), -4, []],
	"stool": [preload("res://art/tw_stool.png"), -4, [[-28, -8, 26]]],
	"birdboxes": [preload("res://art/tw_birdboxes.png"), -6, []],
	"helmet": [preload("res://art/tw_helmet.png"), -1, []],
	"guard": [preload("res://art/tw_guard.png"), -3, []],
	"stack": [preload("res://art/tw_stack.png"), -6, []],
	"ring": [preload("res://art/tw_ring.png"), -3, [[-44, 44, 28]]],
}

@export var kind := "gate":
	set(v):
		kind = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()


func _ready() -> void:
	z_index = KINDS[kind][1]
	if Engine.is_editor_hint():
		return
	for l: Array in KINDS[kind][2]:
		var a: float = -l[1] if flip else l[0]
		add_child(YardThing.ledge(Rect2(a, -l[2], l[1] - l[0], 4)))


func _draw() -> void:
	var tex: Texture2D = KINDS[kind][0]
	if flip:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	if kind == "house":  # The little house that you see at the foot of the tower from the ponds, without the tower.
		draw_texture_rect_region(tex, Rect2(-39, -60, 78, 60), Rect2(20, 90, 78, 60))
		return
	draw_texture(tex, Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height()))
