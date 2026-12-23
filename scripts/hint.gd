class_name Hint
extends Node2D
## A short control tip that fades in when the duck comes near. The interface draws it, so it can
## be read in the dark too.

@export var text := ""
@export var reach := 95.0

var shown := 0.0


func _ready() -> void:
	add_to_group("hints")


func _process(dt: float) -> void:
	if Game.player:
		var near := absf(Game.player.global_position.x - global_position.x) < reach \
				and absf(Game.player.global_position.y - global_position.y) < 130.0
		shown = move_toward(shown, 1.0 if near else 0.0, dt * 3.0)
