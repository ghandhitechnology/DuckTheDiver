class_name PullHandle
extends Node2D
## Something to hook the umbrella's handle on and pull. Once it gives way, Game.done[flag] stays set.

@export var flag := ""
@export var text := "{up}  HOOK IT"
@export var way := 1  ## Which side the duck pulls to.


func _ready() -> void:
	z_index = 5
	add_to_group("usable")


func use_text() -> String:
	return text if Game.player.knows_tug else "IT WON'T BUDGE"


func in_reach(p: Vector2) -> bool:
	return not Game.done.has(flag) and absf(p.x - global_position.x) < 30.0 and absf(p.y - global_position.y - 20.0) < 40.0


func use() -> void:
	if Game.player.knows_tug:
		Game.done[flag] = true
	Game.sfx("clank", -8.0)


func _draw() -> void:
	draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 12, Color("#c4ced0"), 2.0)
