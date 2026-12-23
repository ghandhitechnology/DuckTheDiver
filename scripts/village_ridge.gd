class_name VillageRidge
extends Node2D
## A house of which only the roof is left above the water. Its ridge has gone soft: it sags where you
## stand, and the water comes a little closer.
##
## Its position is the left end of the ridge.

const PICTURE := preload("res://art/vl_sunk.png")
const OLD := 4.0  ## How deep it hangs in the middle with nobody on it,
const GIVE := 9.0  ## and how much more under a duck.
const STRIP := 5

@export var width := 110.0

var _dip := 0.0
var _vel := 0.0
var _at := 55.0
var _on := false
var _body: StaticBody2D


func _ready() -> void:
	z_index = -4
	_body = YardThing.ledge(Rect2(0, 0, width, 5))
	add_child(_body)


## How far the ridge is below its ends, x pixels from the left one.
func sag(x: float) -> float:
	var u := clampf(x / width, 0.0, 1.0)
	var here := clampf(_at / width, 0.08, 0.92)
	return OLD * sin(u * PI) + _dip * (u / here if u < here else (1.0 - u) / (1.0 - here)) * sin(here * PI)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x - width * 0.5) > 480.0:
		return
	var x := duck.global_position.x - global_position.x
	var on := duck.is_on_floor() and x > -5.0 and x < width + 5.0 and absf(duck.global_position.y - global_position.y - sag(x)) < 7.0
	if on:
		if not _on:
			_vel += clampf(duck._fall_speed, 0.0, 400.0) * 0.3
			Game.sfx_at("creak", duck.global_position, -12.0, 0.1, 0.8)
			get_tree().call_group("village_water", "poke", global_position.x - 8.0, -12.0)
			get_tree().call_group("village_water", "poke", global_position.x + width + 8.0, -12.0)
		_at = lerpf(_at, x, 1.0 - exp(-14.0 * dt))
	_on = on
	_vel += (((GIVE if on else 0.0) - _dip) * 90.0 - _vel * 8.0) * dt
	_dip += _vel * dt
	_body.position.y = sag(x)
	if on:
		YardThing.carry(duck, Vector2(0, global_position.y + sag(x) - duck.global_position.y))
	queue_redraw()


func _draw() -> void:
	var w := PICTURE.get_width()
	for x in range(0, w, STRIP):
		var wide := mini(STRIP, w - x)
		draw_texture_rect_region(PICTURE, Rect2(x - 20, -24 + roundf(sag(x - 18.0)), wide, 120), Rect2(x, 0, wide, 120))
