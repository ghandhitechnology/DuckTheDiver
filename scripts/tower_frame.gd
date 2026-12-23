@tool
class_name TowerFrame
extends Node2D
## The watchtower: four iron legs, six floors, and the bits of ladder that are left. The plan of it is in
## tools/make_village_art.py. Every ledge lets you through from below.
##
## Its position is the ground under its middle.

const BACK := preload("res://art/tw_back.png")
const FRONT := preload("res://art/tw_front.png")
const AT := Vector2(-190, -1200)

## Everything you can stand on: its middle, its height in the world, and its width.
@export var ledges: PackedVector3Array = []

var _back := Node2D.new()
var _drop := 0.0


func _ready() -> void:
	z_index = -5
	_back.z_as_relative = false
	_back.z_index = -9
	_back.draw.connect(func(): _back.draw_texture(BACK, AT))
	add_child(_back)
	if Engine.is_editor_hint():
		return
	for l in ledges:
		var body := YardThing.ledge(Rect2(l.x - l.z * 0.5 - global_position.x, l.y - global_position.y, l.z, 4))
		add_child(body)


## Rust, drops and a creak, now and then, somewhere above or below you.
func _process(dt: float) -> void:
	var duck := Game.player
	if Engine.is_editor_hint() or duck == null:
		return
	_drop -= dt
	if _drop < 0.0:
		_drop = randf_range(1.5, 5.0)
		var at := Vector2(global_position.x + randf_range(-90, 90), duck.global_position.y - randf_range(-120, 170))
		if randf() < 0.3:
			Game.sfx_at("groan", at, -25.0, 0.1, 1.6)
		else:
			Game.fx.chips(at, 1, Vector2(0, 10), Color("#69402f"))


func _draw() -> void:
	draw_texture(FRONT, AT)
