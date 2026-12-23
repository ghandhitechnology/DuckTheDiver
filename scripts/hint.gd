class_name Hint
extends Node2D
## A short control tip that fades in when the duck comes near.

@export var text := ""
@export var reach := 95.0

var _shown := 0.0


func _ready() -> void:
	z_index = 30


func _process(dt: float) -> void:
	if Game.player:
		var near := absf(Game.player.global_position.x - global_position.x) < reach \
				and absf(Game.player.global_position.y - global_position.y) < 130.0
		_shown = move_toward(_shown, 1.0 if near else 0.0, dt * 3.0)
	queue_redraw()


func _draw() -> void:
	if _shown > 0.01:
		Hud.label(self, Vector2(0, 0), Hud.keys(text), Color(1.0, 0.97, 0.86, _shown))
