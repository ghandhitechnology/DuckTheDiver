class_name TowerHide
extends Node2D
## The bird hide at the top. Its front melts away when you climb in. Every row of chalk on its wall is one
## evening. It is dry in here, and nothing that crawls over the land reaches this high.
##
## Its position is the left end of its floor.

const IN := preload("res://art/tw_hide_in.png")
const FRONT := preload("res://art/tw_hide_front.png")
const ROOF := preload("res://art/tw_roof.png")

@export var width := 196.0
@export var tall := 134.0

var shown := 1.0
var _front := Node2D.new()
var _roof := Node2D.new()
var _cut := ShaderMaterial.new()


func _ready() -> void:
	z_index = -7
	_cut.shader = preload("res://shaders/dissolve.gdshader")
	_front.material = _cut
	for n: Array in [[_front, 12], [_roof, 13]]:
		n[0].z_as_relative = false
		n[0].z_index = n[1]
		add_child(n[0])
	_front.draw.connect(func(): _front.draw_texture(FRONT, Vector2(-20, -tall - 34.0)))
	_roof.draw.connect(func(): _roof.draw_texture(ROOF, Vector2(-28, -tall - 14.0)))
	add_child(YardThing.ledge(Rect2(-14, 0, width + 28.0, 5)))
	add_child(YardThing.ledge(Rect2(-22, -tall, width + 44.0, 5)))
	for l: Rect2 in [Rect2(122, -44, 32, 4), Rect2(143, -82, 12, 4), Rect2(158, -92, 36, 4), Rect2(158, -24, 32, 4), Rect2(34, -78, 80, 4)]:
		add_child(YardThing.ledge(l))
	var walls := StaticBody2D.new()
	for x: float in [0.0, width - 7.0]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(7, tall - 6.0)
		shape.shape = box
		shape.position = Vector2(x + 3.5, -tall * 0.5 + 2.0)
		walls.add_child(shape)
	add_child(walls)
	var dry := Shelter.new()
	dry.size = Vector2(width - 4.0, tall - 4.0)
	dry.position = Vector2(2, -tall + 6.0)
	add_child(dry)


func inside(p: Vector2) -> bool:
	return Rect2(global_position + Vector2(3, -tall + 4.0), Vector2(width - 6.0, tall)).has_point(p)


func _process(dt: float) -> void:
	var duck := Game.player
	var goal := 0.0 if duck and inside(duck.center()) else 1.0
	if goal != shown:
		shown = move_toward(shown, goal, dt * (3.4 if goal < shown else 2.2))
		_cut.set_shader_parameter("show", shown)
		_front.visible = shown > 0.0


func _draw() -> void:
	draw_texture(IN, Vector2(-20, -tall - 34.0))
