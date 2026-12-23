class_name VillageFar
extends Node2D
## A house in the second row. You can't reach it, and it moves more slowly than the first row.
##
## Its position is its left wall, at the water, when it is in the middle of the picture.

@export var look := "blue"
@export var depth := 0.24  ## 0 moves like everything else, 1 not at all.
@export var hazy := 0.42
@export var flip := false
@export var lower := 0.0  ## How much deeper it has sunk than the others.

var _wide := 0.0


func _ready() -> void:
	z_index = -20
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/village_haze.gdshader")
	m.set_shader_parameter("amount", hazy)
	material = m
	_wide = VillageHouse.ART[look][0].get_width()


func _process(_dt: float) -> void:
	var middle := 320.0 - get_viewport_transform().origin.x
	var slid := (middle - global_position.x - _wide * 0.5) * depth
	visible = absf(global_position.x + slid + _wide * 0.5 - middle) < 330.0 + _wide * 0.5
	if visible:
		var to := roundf(slid)
		if to != _slid:
			_slid = to
			queue_redraw()


var _slid := 0.0


func _draw() -> void:
	draw_set_transform(Vector2(_slid + (_wide if flip else 0.0), lower), 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	for i in 2:
		var tex: Texture2D = VillageHouse.ART[look][i]
		draw_texture(tex, Vector2(-VillageHouse.MARGIN, VillageHouse.BELOW - tex.get_height()))
