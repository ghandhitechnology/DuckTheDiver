class_name SchoolDrawing
extends Note
## A drawing on the wall, held by one pin. It flutters when the air moves. Give it a picture and you
## can take a closer look. Number 7 is the empty place where one of them used to hang.

const SHEET := preload("res://art/sc_drawings.png")

@export_range(0, 7) var which := 0
@export var floor_y := 110.0

var _lean := 0.0
var _vel := 0.0


func _ready() -> void:
	super()
	z_index = -6
	add_to_group("airy")
	remove_from_group("lights")
	if picture == null:
		remove_from_group("usable")
	_lean = 0.0 if which == 7 else sin(global_position.x * 1.7) * 0.05


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < 20.0 and p.y < floor_y + 4.0 and p.y > global_position.y - 10.0


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position - at
	if which != 7 and d.length() < radius * 1.8:
		if absf(_vel) < 1.0:
			Game.sfx_at("school_paper", global_position, -20.0, 0.2, 1.2)
		_vel += (signf(d.x) * 0.5 + dir.x) * power * 7.0 * (1.0 - d.length() / (radius * 1.8))


func _process(dt: float) -> void:
	_time += dt
	if which == 7:
		return
	_vel += (-_lean * 60.0 - _vel * 1.8 + sin(_time * 0.8 + global_position.x) * 0.25) * dt
	_lean = clampf(_lean + _vel * dt, -0.7, 0.7)
	queue_redraw()


func _draw() -> void:
	var part := Rect2(which * 34, 0, 34, 26)
	if which == 7:
		draw_texture_rect_region(SHEET, Rect2(-17, 0, 34, 26), part)
		return
	draw_set_transform(Vector2(0, 1), _lean)
	draw_rect(Rect2(-16, 1, 34, 26), Color(0, 0, 0, 0.22))
	draw_texture_rect_region(SHEET, Rect2(-17, -1, 34, 26), part)
	draw_rect(Rect2(-1, -1, 2, 2), Color("#d5b875"))
	if picture and not read:
		draw_texture_rect(_glow, Rect2(-34, -24, 68, 68), false, Color(1.0, 0.92, 0.7, 0.16 + 0.08 * sin(_time * 2.4)))
