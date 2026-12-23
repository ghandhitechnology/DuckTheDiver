class_name Spitfish
extends Mob
## Stand-in. Shoots water at you from ponds and puddles.


func _draw_mob() -> void:
	art.draw_circle(middle, 7.0, Color("#4f8f86"))
