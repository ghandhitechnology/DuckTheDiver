class_name VillageWires
extends Node2D
## The poles that carried light into every house. They stand at odd angles in the water, and the wires between
## them hum when the wind blows.
##
## Its position is on the water. Every pole: x, how far it leans, how far it has sunk.

const POLE := preload("res://art/vl_wire_pole.png")

@export var poles: PackedVector3Array = []

var _sway := 0.0
var _wind: VillageWind


func _ready() -> void:
	z_index = -9


func _process(dt: float) -> void:
	if _wind == null:
		_wind = get_tree().get_first_node_in_group("village_wind")
	var air := _wind.now() if _wind else 0.0
	_sway = lerpf(_sway, air * 0.05 + sin(Game.time * 1.4) * (0.6 + absf(air) * 0.02), 1.0 - exp(-2.0 * dt))
	queue_redraw()


## Where the wires hold on: 0 left, 1 right.
func _top(p: Vector3, side: int) -> Vector2:
	return Vector2(p.x, p.z) + Vector2(-8.0 if side == 0 else 8.0, -146.0).rotated(p.y)


func _draw() -> void:
	var left := -get_global_transform_with_canvas().origin.x
	for i in poles.size():
		var p := poles[i]
		if i + 1 < poles.size() and poles[i + 1].x > left - 20.0 and p.x < left + 660.0:
			for side in 2:
				var a := _top(p, side)
				var b := _top(poles[i + 1], side)
				var last := a
				for k in range(1, 15):
					var f := k / 14.0
					var q := a.lerp(b, f) + Vector2(_sway * sin(f * PI) * 0.7, sin(f * PI) * (16.0 + side * 5.0) + _sway * sin(f * PI * 2.0 + side) * 0.4)
					draw_line(last, q, Color("#1d3339", 0.85), 1.0)
					last = q
		if p.x > left - 60.0 and p.x < left + 700.0:
			draw_set_transform(Vector2(p.x, p.z), p.y)
			draw_texture(POLE, Vector2(-13, -160))
			draw_set_transform(Vector2.ZERO)
