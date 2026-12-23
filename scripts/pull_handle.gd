class_name PullHandle
extends Node2D
## Something to hook the umbrella's handle on and pull. Once it gives way, Game.done[flag] stays set.

@export var flag := ""
@export var text := "{up}  HOOK IT"
@export var way := 1  ## Which side the duck pulls to.
@export var weight := 1.2  ## Seconds of pulling as hard as it can.

var pulled := 0.0


func _ready() -> void:
	z_index = 5
	add_to_group("usable")


func use_text() -> String:
	return text if Game.player.knows_tug else "IT WON'T BUDGE"


func in_reach(p: Vector2) -> bool:
	return not Game.done.has(flag) and absf(p.x - global_position.x) < 30.0 and absf(p.y - global_position.y - 20.0) < 40.0


func use() -> void:
	Game.sfx("clank", -8.0)
	if Game.player.knows_tug:
		Game.player.start_tug(self)


func tug_point() -> Vector2:
	return global_position + Vector2(way * pulled * 14.0, 0)


func tug_step(dt: float, pull: float) -> bool:
	pulled = clampf(pulled + (pull / weight if pull > 0.0 else -1.5) * dt, 0.0, 1.0)
	queue_redraw()
	return pulled >= 1.0


func tug_end(gave_way: bool) -> void:
	if gave_way:
		Game.done[flag] = true
		Game.sfx_at("clank", global_position, 0.0, 0.05, 0.7)
	else:
		pulled = 0.0
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2(way * pulled * 14.0, 0), 6.0, 0.0, TAU, 12, Color("#c4ced0"), 2.0)
