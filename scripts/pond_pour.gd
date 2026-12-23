class_name PondPour
extends Node2D
## A pipe that has been running into a basin for thirty years. Its position is the end of the pipe.

@export var way := 1  ## Which side it points to.
@export var strong := 1.0

const PIPE := preload("res://art/pond_inlet.png")

var _time := 0.0
var _water: MarshWater
var _stream := Node2D.new()
var _sound := AudioStreamPlayer2D.new()


func _ready() -> void:
	z_index = -4
	_stream.z_as_relative = false
	_stream.z_index = 3
	add_child(_stream)
	_stream.draw.connect(_draw_stream)
	_sound.stream = Game.loop("pond_pour")
	_sound.max_distance = 420.0
	_sound.volume_db = -14.0
	add_child(_sound)
	if not Game.muted:
		_sound.play(randf() * 2.0)


func _process(dt: float) -> void:
	_time += dt
	if _water == null or not is_instance_valid(_water):
		for w: MarshWater in get_tree().get_nodes_in_group("water"):
			var x := global_position.x + way * 10.0 - w.global_position.x
			if x > 0.0 and x < w.width:
				_water = w
		return
	_stream.queue_redraw()
	if randf() < dt * 14.0:
		var x := _end_x()
		_water.poke(x, randf_range(5, 14))
		Game.fx.drops(Vector2(x, _water.global_position.y), 1, 0.35)


func _fall() -> float:
	return maxf(2.0, _water.global_position.y - global_position.y)


func _end_x() -> float:
	return global_position.x + way * (4.0 + 26.0 * strong * sqrt(_fall() / 60.0))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(way, 1))
	draw_texture(PIPE, Vector2(-22, -9))


func _draw_stream() -> void:
	if _water == null:
		return
	var deep := _fall()
	for k in 3:
		var was := Vector2(0, 1 + k)
		for i in range(1, 9):
			var f := i / 8.0
			var p := Vector2(way * (26.0 * strong * sqrt(deep / 60.0) * f + sin(_time * 17.0 + i * 1.3 + k) * 0.7 + k), 1.0 + k + deep * f * f)
			_stream.draw_line(was, p, [Color("#3c6f72"), Color("#8fc0b4"), Color("#eaf4dc")][k], 2.0 if k == 0 else 1.0)
			was = p
