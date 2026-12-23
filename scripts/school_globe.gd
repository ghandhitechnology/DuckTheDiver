class_name SchoolGlobe
extends Node2D
## A globe on the teacher's desk. Blow at it, or touch it, and the world goes round.
##
## Its position is the middle of its foot.

const GLOBE := preload("res://art/sc_globe.png")
const STAND := preload("res://art/sc_globe_stand.png")
const FRAMES := 24

var turn := 3.0
var speed := 0.0
var _tick := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = -3


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(0, -28) - at
	if d.length() < radius * 1.4 + 14.0:
		var push := dir.x if absf(dir.x) > 0.2 else signf(d.x) * 0.5
		speed += push * power * 26.0


func _process(dt: float) -> void:
	var duck := Game.player
	if duck and duck.center().distance_to(global_position + Vector2(0, -28)) < 20.0 and absf(duck.velocity.x) > 30.0:
		speed = move_toward(speed, duck.velocity.x * 0.12, 60.0 * dt)
	if absf(speed) < 0.05:
		speed = 0.0
		return
	speed -= speed * 0.34 * dt + signf(speed) * 0.5 * dt
	turn = fposmod(turn + speed * dt, FRAMES)
	_tick -= absf(speed) * dt
	if _tick <= 0.0:  # It clicks once every time round.
		_tick = FRAMES
		Game.sfx_at("tink", global_position, -27.0, 0.05, 1.7)
	queue_redraw()


func _draw() -> void:
	draw_texture(STAND, Vector2(-20, -47))
	draw_texture_rect_region(GLOBE, Rect2(-15, -44, 30, 30), Rect2(int(turn) % FRAMES * 30, 0, 30, 30))
	draw_line(Vector2(-7, -43), Vector2(-5, -40), Color("#ead7a2"), 1.0)
