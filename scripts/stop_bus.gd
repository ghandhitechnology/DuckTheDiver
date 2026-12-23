@tool
class_name StopBus
extends Node2D
## An old bus that has sunk into the road, with its door still open. You can climb the ladder at its
## back and stand on its roof.
##
## In the second half of the fight the last power in the city finds its way into one of them, and its
## lights come on. The Good Boy thinks she has come back, and for as long as he runs there is somebody in
## the door. In the dark of the storm it is the only warm light, and it shows where he will be.
## Its position is the road under its middle.

const LOOKS := [preload("res://art/stop_bus_0.png"), preload("res://art/stop_bus_1.png"), preload("res://art/stop_bus_2.png")]
const LIT := [preload("res://art/stop_bus_lit_0.png"), preload("res://art/stop_bus_lit_1.png"), preload("res://art/stop_bus_lit_2.png")]
const GLOW := preload("res://art/glow.png")
const SIZE := Vector2(214, 122)
const TOP := 118.0  ## Height of the roof.
## From, to and height of everything you can stand on.
const LEDGES := [[8, 208, 115], [0, 26, 78], [0, 26, 38]]
const DOOR := 158.0
const LAMP := Vector2(206, 86)
const WARM := Color("#ffd061")
const GIRL := preload("res://art/stage_girl.png")

@export_range(0, 2) var look := 0:
	set(v):
		look = v
		queue_redraw()
@export var flip := false:
	set(v):
		flip = v
		queue_redraw()

var on := false
var power := 0.0  ## How bright it is right now, from 0 to 1.
var _since := 9.0
var _she := 0.0  ## Somebody stands in the door. Only he can see her.
var _rock := 0.0
var _rock_vel := 0.0
var _time := 0.0
var _over := Node2D.new()  ## Its light, in front of everything.


func _ready() -> void:
	z_index = -4
	if Engine.is_editor_hint():
		return
	add_to_group("stop_bus")
	add_to_group("lights")
	for l: Array in LEDGES:
		_ledge(l[0], l[1], l[2])
	add_child(_over)
	_over.z_as_relative = false
	_over.z_index = 12
	_over.draw.connect(_draw_light)


func _ledge(from: float, to: float, high: float) -> void:
	var body := StaticBody2D.new()
	body.add_to_group("one_way")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(to - from, 4)
	shape.shape = box
	shape.one_way_collision = true
	shape.position = Vector2(_x((from + to) * 0.5), -high + 2.0)
	body.add_child(shape)
	add_child(body)


## From the picture to this node, whichever way round it stands.
func _x(x: float) -> float:
	return (SIZE.x * 0.5 - x) if flip else (x - SIZE.x * 0.5)


func door() -> Vector2:
	return global_position + Vector2(_x(DOOR), -40)


func lamp() -> Vector2:
	return global_position + Vector2(_x(LAMP.x), LAMP.y - TOP)


## Is this point on its roof, on its ladder or in front of it?
func covers(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < SIZE.x * 0.5 + 4.0 and p.y > global_position.y - TOP - 34.0


## Its light in the dark: the door, the windows, and the headlamp down the wet road.
func shine(on_map: Node2D, seen: Rect2) -> void:
	if power < 0.02 or not seen.grow(260.0).has_point(global_position):
		return
	var f := _flick()
	var way := -1.0 if flip else 1.0
	Dark.glow(on_map, door() + Vector2(0, -14), 132.0, Color("#ffc05a"), 0.85 * f)
	Dark.glow(on_map, door() + Vector2(0, 36), 96.0, Color("#ffc05a"), 0.5 * f)
	for x: float in [48.0, 104.0]:
		Dark.glow(on_map, global_position + Vector2(_x(x), -78), 92.0, Color("#ffae4a"), 0.5 * f)
	Dark.beam(on_map, lamp() + Vector2(way * 4.0, 0), lamp() + Vector2(way * 290.0, 26.0), 12.0, 120.0, WARM, 1.5 * f, 0.3 * f)
	Dark.glow(on_map, lamp(), 60.0, Color("#fff0c0"), 1.1 * f)


func light_up() -> void:
	on = true
	_she = 1.0
	_since = 0.0
	Game.sfx_at("stop_engine", global_position, 2.0, 0.04)
	Game.sfx_at("stop_lamp", global_position, 0.0, 0.04)


## Power runs through it and is gone again.
func flicker(much: float) -> void:
	power = maxf(power, much)
	Game.sfx_at("stop_lamp", global_position, -6.0, 0.1, 1.3)


func go_dark() -> void:
	if on:
		Game.sfx_at("stop_lamp", global_position, -4.0, 0.04, 0.7)
	on = false


## A long low voice makes the windows sing.
func hum(push: float) -> void:
	_rock_vel += push * (1.0 if Game.fx.luck.randf() < 0.5 else -1.0)


## Something heavy lands on it. Its lamps spit, and in the rain everything that lay on the roof comes down.
func rock(push: float) -> void:
	_rock_vel += push
	_she = 0.0
	Game.fx.sparks(lamp(), Vector2(-signf(push) * 0.6, -1.0), 12, WARM)
	for i in 3:
		Game.fx.glint(global_position + Vector2(_x(44.0 + i * 38.0), -84.0), Color("#fff2c4"))
	for i in 26:
		var at := global_position + Vector2(Game.fx.luck.randf_range(-98, 98), -TOP + 2.0)
		if Game.fx.breeze(at).x != 0.0 or i % 2:
			Game.fx.spray(at, Vector2(signf(push) * 40.0, 20.0), 1, 3.0)
	Game.fx.dust(global_position + Vector2(0, -TOP), 6)
	Game.sfx_at("groan", global_position, -4.0, 0.1, 1.7)


## Its windows shake, because of a loud voice.
func rattle(push: float) -> void:
	_rock_vel += push * (1.0 if randf() < 0.5 else -1.0)
	Game.fx.dust(global_position + Vector2(randf_range(-80, 80), -TOP), 4)


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += dt
	_since += dt
	# It stutters on, the way a tube light does.
	var goal := 1.0 if on else 0.0
	if on and _since < 0.7 and sin(_since * 61.0) + sin(_since * 37.0) > 1.5 * _since:
		goal = 0.15
	power = move_toward(power, goal, dt * (16.0 if on else 5.0))
	if _she > 0.0 and (not on or _near()):
		_she = move_toward(_she, 0.0, dt * 4.0)
	_rock_vel += (-_rock * 260.0 - _rock_vel * 9.0) * dt
	_rock = clampf(_rock + _rock_vel * dt, -5.0, 5.0)
	if on and randf() < dt * 5.0:
		Game.fx.dust(global_position + Vector2(_x(24.0), -12), 1, Vector2(-30.0 if not flip else 30.0, -14))  # A cough from the exhaust.
	queue_redraw()
	_over.queue_redraw()


## He is nearly there. She never waits.
func _near() -> bool:
	for b in get_tree().get_nodes_in_group("boss"):
		if absf(b.global_position.x - door().x) < 165.0 and b.get("charging"):
			return true
	return false


func _flick() -> float:
	return power * (0.9 + 0.1 * sin(_time * 23.0) * sin(_time * 7.1))


func _draw() -> void:
	var lean := roundf(_rock)
	if flip:
		draw_set_transform(Vector2(lean, 0), 0.0, Vector2(-1, 1))
	else:
		draw_set_transform(Vector2(lean, 0))
	draw_texture(LOOKS[look], Vector2(-SIZE.x * 0.5, -TOP))
	if power > 0.01:
		draw_texture(LIT[look], Vector2(-SIZE.x * 0.5, -TOP), Color(1, 1, 1, _flick()))
		if _she > 0.0 and on:
			draw_texture_rect_region(GIRL, Rect2(DOOR - SIZE.x * 0.5 - 20.0, -94, 48, 84), Rect2(7 * 48, 0, 48, 84), Color(0.2, 0.11, 0.1, _she * minf(1.0, power * 1.2)))


func _draw_light() -> void:
	if power < 0.01 or (Game.fx.stage and Game.fx.stage.memory > 0.3):
		return
	var f := _flick()
	var way := -1.0 if flip else 1.0
	var at := lamp() - global_position
	for i in 3:  # The headlamp looks down the road, in flat steps of light.
		var far := 210.0 - i * 40.0
		_over.draw_colored_polygon(PackedVector2Array([at + Vector2(way * 3.0, -2), at + Vector2(way * far, -26.0 + i * 9.0), at + Vector2(way * far, 34.0 - at.y - 34.0), at + Vector2(way * 3.0, 3)]),
				Color(WARM, 0.05 * f))
	for i in 26:  # Rain, or only dust, crosses the beam and lights up for a moment.
		var x := 14.0 + fposmod(i * 61.7, 190.0)
		var y := fposmod(i * 37.9 + _time * (170.0 + 13.0 * (i % 5)), 60.0) - 24.0
		if absf(y) < 5.0 + x * 0.13:
			var p := (at + Vector2(way * x, y)).round()
			_over.draw_line(p, p + Vector2(-1, 5), Color(1.0, 0.93, 0.72, 0.5 * f * (1.0 - x / 215.0)), 1.0)
	_over.draw_texture_rect(GLOW, Rect2(at - Vector2(30, 30), Vector2(60, 60)), false, Color(WARM, 0.9 * f))
	_over.draw_texture_rect(GLOW, Rect2(Vector2(_x(DOOR) - 70, -112), Vector2(140, 140)), false, Color(1.0, 0.7, 0.3, 0.42 * f))
	_over.draw_texture_rect(GLOW, Rect2(Vector2(_x(80) - 90, -140), Vector2(180, 130)), false, Color(1.0, 0.7, 0.3, 0.3 * f))
	# The wet road gives it back.
	for i in 9:
		var y := 3.0 + i * 2.0
		var wide := (15.0 - i) * (1.0 + 0.3 * sin(_time * 3.0 + i * 1.9))
		for x: float in [_x(DOOR), at.x]:
			_over.draw_rect(Rect2(roundf(x - wide), y, roundf(wide * 2.0), 1), Color(WARM, 0.34 * f * (1.0 - i / 9.0)))
