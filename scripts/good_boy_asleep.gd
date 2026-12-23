class_name GoodBoyAsleep
extends Node2D
## Stand-in. The Good Boy after he has gone home: asleep, with his head on a pair of old boots.
## He is about 190 long and 70 high. The position is the floor under the middle of him.

@export var flip := false  ## His head is on the right. Flipped, it is on the left.


func _ready() -> void:
	z_index = -3


func _draw() -> void:
	draw_set_transform(Vector2(0, -30), 0.0, Vector2(3.0, 1.0))
	draw_circle(Vector2.ZERO, 30.0, Color("#b8944f"))
