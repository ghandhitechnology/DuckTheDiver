class_name SirenLesson
extends Node2D
## The first siren of the game sounds when the duck passes here, and never before. Stand-in.

@export var reach := 60.0


func _physics_process(_dt: float) -> void:
	if Game.player and not Game.done.has("heard_siren") and absf(Game.player.global_position.x - global_position.x) < reach:
		Game.done["heard_siren"] = true
		var room := get_tree().current_scene
		if room is SwampRoom:
			room.start_siren()
