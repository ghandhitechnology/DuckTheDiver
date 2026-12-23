class_name HotSpot
extends Node2D
## Something that still gives off radiation. You can't see it. Once the duck carries the counter, you hear it.

@export var radius := 150.0
@export_range(0.0, 1.0) var power := 1.0


func _ready() -> void:
	add_to_group("hot")


## From 0 far away to `power` right beside it.
func heat_at(p: Vector2) -> float:
	return power * pow(clampf(1.0 - p.distance_to(global_position) / radius, 0.0, 1.0), 1.5)
