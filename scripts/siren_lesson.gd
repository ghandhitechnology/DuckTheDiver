class_name SirenLesson
extends Node2D
## The first siren of the game sounds when the duck passes here, and never before. Put it where there is high
## ground or a roof nearby, and a little after the note that warns of it. From then on it comes by itself.

@export var reach := 60.0


func _physics_process(_dt: float) -> void:
	var room := get_tree().current_scene as SwampRoom
	if room == null or Game.player == null or Game.player.hp <= 0 or Game.done.has("heard_siren"):
		return
	if absf(Game.player.global_position.x - global_position.x) < reach:
		Game.done["heard_siren"] = true
		room.start_siren()
