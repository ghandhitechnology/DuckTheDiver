class_name VillageSmoke
extends Node2D
## Peat burns slowly. In two of the houses it has smouldered under the ashes ever since, and warm air and a
## little smoke still come out of the chimney.
##
## Its position is the mouth of the chimney.

const GLOW := preload("res://art/glow.png")
const PICTURE := preload("res://art/vl_chimney.png")

@export var chimney := false  ## Draws one, for a roof that has none in its picture.

var _puffs: Array[Dictionary] = []
var _wind: VillageWind


func _ready() -> void:
	z_index = 11
	for i in 11:
		_puffs.append({"f": i / 11.0, "w": randf() * 9.0, "x": 0.0, "s": randf_range(0.8, 1.25)})


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 480.0:
		return
	if _wind == null:
		_wind = get_tree().get_first_node_in_group("village_wind")
	var air := _wind.now() if _wind else 0.0
	for p in _puffs:
		p.f += dt * 0.17
		p.x += air * p.f * 0.42 * dt
		if p.f > 1.0:
			p.f -= 1.0
			p.x = 0.0
	if randf() < dt * 1.3:
		Game.fx.embers(global_position + Vector2(randf_range(-6, 6), -2), 1, Vector2(air * 0.3, -46))
	queue_redraw()


func _draw() -> void:
	if chimney:
		draw_texture(PICTURE, Vector2(-20, -8))
	var beat := 0.8 + 0.2 * sin(Game.time * 2.1) * sin(Game.time * 5.3)
	draw_texture_rect(GLOW, Rect2(-26, -20, 52, 34), false, Color(1.0, 0.55, 0.24, 0.5 * beat))
	draw_rect(Rect2(-7, -1, 14, 1), Color(1.0, 0.62, 0.28, 0.75 * beat))
	for p in _puffs:
		var f: float = p.f
		var r: float = (5.0 + f * 24.0) * p.s
		var at := Vector2(p.x + sin(f * 5.0 + p.w) * 4.0 * f, -f * 96.0)
		draw_texture_rect(GLOW, Rect2(at - Vector2(r, r * 0.8), Vector2(r, r * 0.8) * 2.0), false, Color(0.74, 0.8, 0.72, 0.3 * minf(1.0, f * 6.0) * (1.0 - f)))
