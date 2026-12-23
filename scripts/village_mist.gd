class_name VillageMist
extends ColorRect
## Mist over the water. One veil lies behind the houses and one in front of them.

@export var level := 312.0
@export var high := 90.0
@export var strength := 0.4
@export var near := 1.0
@export var tint := Color("#f6cf92")

var _paint := ShaderMaterial.new()
var _blown := 0.0
var _wind: VillageWind


func _ready() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_as_relative = false
	_paint.shader = preload("res://shaders/village_mist.gdshader")
	_paint.set_shader_parameter("noise", preload("res://art/noise.png"))
	for k: String in ["level", "high", "strength", "near", "tint"]:
		_paint.set_shader_parameter(k, get(k))
	material = _paint


func _process(dt: float) -> void:
	if _wind == null:
		_wind = get_tree().get_first_node_in_group("village_wind")
	var corner := -get_viewport_transform().origin
	global_position = corner
	_blown += (_wind.now() * 0.5 if _wind else 6.0) * near * dt
	_paint.set_shader_parameter("corner", corner)
	_paint.set_shader_parameter("blown", _blown)
