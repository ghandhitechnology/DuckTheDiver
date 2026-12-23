class_name Door
extends Node2D
## A way into another room. Stand at it and press Up. The other side is the door with the name
## given in `leads_to`, inside `scene`.

@export_file("*.tscn") var scene := ""
@export var leads_to := ""
@export var text := "{up}  CLIMB IN"
## Only opens once this boss is gone. Empty for every other door.
@export var after := ""
@export var shut_text := "NOT YET"
@export var reach := Vector2(20, 26)
## Where the duck comes out, seen from here, and how fast it is moving.
@export var arrive := Vector2(0, -2)
@export var arrive_speed := Vector2.ZERO


func _ready() -> void:
	add_to_group("usable")
	add_to_group("doors")


func use_text() -> String:
	return text if open() else shut_text


func open() -> bool:
	return after == "" or Game.done.has(after)


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < reach.x and absf(p.y - global_position.y) < reach.y


func use() -> void:
	if scene == "" or not open():
		Game.sfx("clank", -14.0, 0.05, 0.6)
		return
	Game.travel(scene, leads_to)


func welcome(duck: Duckling) -> void:
	duck.global_position = global_position + arrive
	duck.velocity = arrive_speed
