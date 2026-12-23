class_name StairsBolt
extends Node2D
## The bolt on the street door. It can only be opened from inside, and then the door stays open: a short
## cut from the street to the top of the house.
##
## Its position is the middle of the doorstep.

const FLAG := "stairs_open"
const HIGH := 27.0  ## Above the step, where a duckling can reach.
const IRON := [Color("#10161f"), Color("#2f3c4a"), Color("#687a88"), Color("#c4ced0")]
const DUSK := Color("#ffc48e")
const GLOW := preload("res://art/glow.png")

var slid := 0.0  ## 0 is shut, 1 is all the way back.
var _speed := 0.0
var _ajar := 0.0  ## How far the wind has pushed the door since.
var _time := 0.0


func _ready() -> void:
	z_index = -5
	add_to_group("usable")
	if Game.done.has(FLAG):
		slid = 1.0
		_ajar = 1.0


func use_text() -> String:
	return "{up}  SLIDE THE BOLT"


func in_reach(p: Vector2) -> bool:
	return not Game.done.has(FLAG) and absf(p.x - global_position.x) < 17.0 and absf(p.y - global_position.y) < 26.0


func use() -> void:
	Game.done[FLAG] = true
	Game.sfx_at("stairs_bolt", global_position + Vector2(0, -HIGH), 5.0, 0.0)
	Game.player.body.squash_vel += Vector2(5.0, -6.0)
	_speed = 0.6
	Game.save_game()


func _process(dt: float) -> void:
	_time += dt
	if slid < 1.0 and Game.done.has(FLAG):
		_speed += 9.0 * dt  # Rust holds it, then it lets go all at once.
		slid += _speed * dt
		if randf() < dt * 40.0:
			Game.fx.dust(global_position + Vector2(-6, -HIGH), 1, Vector2(0, 24))
		if slid >= 1.0:
			slid = 1.0
			Game.shake(0.4)
			Game.kick += Vector2(-1.6, 0)
			Game.fx.sparks(global_position + Vector2(-24, -HIGH), Vector2.LEFT, 7, Color("#ffd9a0"))
			Game.fx.dust(global_position, 14, Vector2(0, -20))
			get_tree().call_group("airy", "on_burst", global_position + Vector2(0, -20), 90.0, 0.8, Vector2(0, -0.4))
	elif slid >= 1.0:
		_ajar = move_toward(_ajar, 1.0, dt * 0.7)
	queue_redraw()


func _draw() -> void:
	if _ajar > 0.0:  # The evening comes in through the crack.
		var wide := roundf(5.0 * _ajar + 0.6 * sin(_time * 1.3) * _ajar)
		draw_rect(Rect2(0, -109, wide, 109), DUSK)
		draw_rect(Rect2(wide, -109, 1, 109), Color("#1d1518"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -109), Vector2(wide, -109), Vector2(wide + 62.0 * _ajar, 0), Vector2(-20.0 * _ajar, 0)]), Color(DUSK, 0.09))
		draw_texture_rect(GLOW, Rect2(-46, -104, 98, 118), false, Color(DUSK, 0.32 * _ajar))
	var y := -HIGH
	for x: float in [-23.0, -10.0, 9.0]:  # Two staples it runs in, and one it goes into.
		if x < 0.0 or _ajar <= 0.0:
			_iron(Rect2(x, y - 5, 5, 11), 1)
	var at := -26.0 - 17.0 * slid
	_iron(Rect2(at, y - 2, 42, 5), 2)
	_iron(Rect2(at + 8.0, y - 8, 4, 8), 2)
	for x: float in [-23.0, -10.0, 9.0]:
		if x < 0.0 or _ajar <= 0.0:
			draw_rect(Rect2(x + 1, y - 4, 1, 9), IRON[2])


func _iron(r: Rect2, tone: int) -> void:
	draw_rect(r.grow(1.0), IRON[0])
	draw_rect(r, IRON[tone])
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), IRON[3])
