class_name Pigeon
extends Mob
## Stand-in. It steals your food and flies off.


func _draw_mob() -> void:
	art.draw_circle(middle, 7.0, Color("#5b8890"))
