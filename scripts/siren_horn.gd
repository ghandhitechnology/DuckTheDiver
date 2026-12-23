class_name SirenHorn
extends Node2D
## The siren itself, on its post: a drum with slots that turns when it sounds, although nobody is winding it.
## Stands on a roof or a tower. Its position is the foot of the post.

const HORN := preload("res://art/siren_horn.png")
const SLOTS := Rect2(9, 13, 26, 11)

@export var post := 30.0

var _spin := 0.0
var _turn := 0.0


func _ready() -> void:
	z_index = -3


func _process(dt: float) -> void:
	var goal := 0.0
	var room := get_tree().current_scene as SwampRoom
	if room and (room.event == SwampRoom.WARNING or room.event == SwampRoom.RAIN):
		var since := room.event_t + (SirenClock.WARNING if room.event == SwampRoom.RAIN else 0.0)
		goal = smoothstep(2.4, 6.0, since) * (1.0 - smoothstep(10.0, 17.0, since))
	_spin = move_toward(_spin, goal, dt * 0.5)
	if _spin > 0.0 or goal > 0.0:
		_turn += dt * 46.0 * _spin
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-3, -post, 6, post), Color("#0e1a1e"))
	draw_rect(Rect2(-2, -post, 4, post), Color("#304b4e"))
	draw_rect(Rect2(-2, -post, 1, post), Color("#69877f"))
	var shiver := Vector2(roundf(sin(_turn * 1.7) * 0.6 * _spin), 0)
	var at := Vector2(-22, -post - 44) + shiver
	draw_texture(HORN, at)
	if _spin > 0.02:
		for i in 6:  # The slots run round and blur.
			var x := fposmod(_turn + i * 5.0, SLOTS.size.x - 2.0)
			draw_rect(Rect2(at + SLOTS.position + Vector2(roundf(x), 0), Vector2(1.0 + roundf(2.0 * _spin), SLOTS.size.y)), Color(0.42, 0.55, 0.5, 0.5))
