class_name Door
extends Node2D
## A way into another room. Stand at it and press Up. The other side is the door with the name
## given in `leads_to`, inside `scene`.
##
## With `edge` it is no door at all but the side of a room: just walk on, and you are in the next one.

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
@export_range(-1, 1) var edge := 0  ## -1 is the left side of the room, 1 the right side.

const TALL := 700.0  ## An edge counts from the ground up to here, so you can also glide across it.


func _ready() -> void:
	add_to_group("usable")
	add_to_group("doors")


func _physics_process(_dt: float) -> void:
	var duck := Game.player
	if edge == 0 or duck == null or duck.hp <= 0 or not open():
		return
	var past := (duck.global_position.x - global_position.x) * edge
	if past > 0.0 and past < 90.0 and duck.global_position.y < global_position.y + 30.0 and duck.global_position.y > global_position.y - TALL:
		use()


func use_text() -> String:
	return text if open() else shut_text


func open() -> bool:
	return after == "" or Game.done.has(after)


func in_reach(p: Vector2) -> bool:
	return edge == 0 and absf(p.x - global_position.x) < reach.x and absf(p.y - global_position.y) < reach.y


func use() -> void:
	if scene == "" or not open():
		Game.sfx("clank", -14.0, 0.05, 0.6)
		return
	Game.travel(scene, leads_to)


func welcome(duck: Duckling) -> void:
	duck.global_position = global_position + arrive + Vector2(-edge * 34.0, 0)
	duck.velocity = arrive_speed
	if edge != 0:
		duck.face(-edge)
