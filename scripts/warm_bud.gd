class_name WarmBud
extends Node2D
## A sunflower that never opened, because nobody watered it. It is still not too late.

const LEAVES := preload("res://art/warm_sunleaves.png")
const POTS := preload("res://art/warm_pots.png")
const FLOWER := preload("res://art/warm_sunflower.png")
const DONE := "warm_flower"

@export var lamp_x := 0.0

var open := 0.0
var _thirst := 1.1  ## Seconds of water it needs.
var _nod := 0.0
var _nod_vel := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 2
	if Game.done.has(DONE):
		open = 1.0
		_visit.call_deferred()


func drink() -> void:
	_thirst -= get_physics_process_delta_time()
	_nod_vel += randf_range(-0.6, 0.6)
	if _thirst <= 0.0 and not Game.done.has(DONE):
		Game.done[DONE] = true
		Game.sfx_at("warm_flower", global_position, 0.0, 0.0)
		_nod_vel += 4.0
		_visit()


## Somebody has noticed. It is good to eat, too.
func _visit() -> void:
	var m := Critter.new()
	m.kind = "moth"
	m.roam = 14.0
	m.position = position + Vector2(-8, -78)
	get_parent().add_child(m)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var to := global_position + Vector2(0, -40) - at
	if to.length() < radius * 1.3:
		_nod_vel += (signf(to.x) + dir.x) * power * 3.0


func _process(dt: float) -> void:
	_time += dt
	if Game.done.has(DONE):
		open = move_toward(open, 1.0, dt * 0.55)
	_nod_vel += (-_nod * 60.0 - _nod_vel * 3.0) * dt
	_nod += _nod_vel * dt
	queue_redraw()


func _draw() -> void:
	var way := -1.0 if lamp_x < global_position.x else 1.0
	var up := smoothstep(0.0, 0.7, open)
	var tall := lerpf(24.0, 52.0, up)
	draw_texture_rect_region(POTS, Rect2(-9, -18, 18, 18), Rect2(0, 0, 18, 18))
	var last := Vector2(0, -17)
	for i in 6:
		var f := (i + 1) / 6.0
		var a := _nod * f + way * lerpf(1.7, 0.45, up) * f * f * f + 0.02 * sin(_time * 1.3)
		var next := last + Vector2(sin(a), -cos(a)) * tall / 6.0
		draw_line(last, next, WarmPlant.STEM[0], 3.0)
		draw_line(last + Vector2(0.5, 0), next + Vector2(0.5, 0), WarmPlant.STEM[1], 1.5)
		if i in [1, 3]:
			var s := lerpf(0.6, 1.0, up)
			draw_texture_rect_region(LEAVES, Rect2(next + Vector2(-20, -14) * s, Vector2(40, 26) * s), Rect2(80, 0, 40, 26))
		last = next
	var bloom := smoothstep(0.45, 1.0, open)
	draw_set_transform(last.round(), _nod + way * lerpf(1.9, 0.1, up), Vector2(-way, 1.0))
	if bloom < 1.0:
		draw_texture_rect_region(LEAVES, Rect2(-7, -11, 14, 22), Rect2(133, 1, 14, 22), Color(1, 1, 1, 1.0 - bloom))
	if bloom > 0.0:
		var r := 17.0 * (bloom + 0.15 * sin(bloom * PI))
		draw_texture_rect_region(FLOWER, Rect2(-r, -r, r * 2.0, r * 2.0), Rect2(0, 0, 34, 34))
