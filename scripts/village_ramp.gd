@tool
class_name VillageRamp
extends StaticBody2D
## A solid thing with slanted sides. Something else draws it.

@export var points: PackedVector2Array = []


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var s := ConvexPolygonShape2D.new()
	s.points = points
	shape.shape = s
	add_child(shape)
