class_name VillageWash
extends Node2D
## The rope between two poles, with the washing that nobody took in. The cloth is a curtain (curtain.gd).
##
## Its position is the hook on the left.

@export var to := Vector2(56, 0)
@export var slack := 7.0
## Pieces: how far along, how wide, how long.
@export var pieces: PackedVector3Array = []


func _ready() -> void:
	z_index = 8
	var tones: Array[String] = ["ochre", "teal", "rose", "green"]
	for i in pieces.size():
		var c := Curtain.new()
		c.width = pieces[i].y
		c.length = pieces[i].z
		c.color = tones[(i * 3 + int(global_position.x)) % 4]
		c.torn = 0.5
		c.position = _at((pieces[i].x + pieces[i].y * 0.5) / to.x) - Vector2(pieces[i].y * 0.5, 0)
		add_child(c)


func _at(f: float) -> Vector2:
	return to * f + Vector2(0, sin(f * PI) * slack)


func _draw() -> void:
	var last := Vector2.ZERO
	for i in range(1, 13):
		var p := _at(i / 12.0)
		draw_line(last, p, Color("#b98f47"), 1.0)
		last = p
