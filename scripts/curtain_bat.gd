class_name CurtainBat
extends Mob
## Stand-in. It hangs in a window and looks like a curtain.

@export var length := 96.0
@export_enum("teal", "ochre", "rose", "green") var color := "teal"


func _draw_mob() -> void:
	art.draw_circle(middle, 7.0, Color("#5b8890"))
