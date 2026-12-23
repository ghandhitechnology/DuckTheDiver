class_name ReedsEyes
extends Node2D
## Something small that lives in the water and has never seen a duck. It looks. Come closer, and there is
## only a ring where it was.
##
## Its position is where the water is.

const FAR := 74.0

var _up := 0.0
var _wait := 0.0
var _time := 0.0
var _blink := 2.0


func _ready() -> void:
	z_index = 16
	_time = global_position.x * 0.7
	_wait = fmod(_time, 2.0)


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 460.0:
		return
	_time += dt
	_wait -= dt
	_blink -= dt
	if _blink < -0.12:
		_blink = randf_range(1.0, 4.0)
	var far := duck.center().distance_to(global_position)
	if _up > 0.3 and (Game.siren or far < FAR and duck.velocity.length() > 15.0):
		_up = 0.0
		_wait = randf_range(3.0, 6.0)
		Game.sfx_at("reeds_plip", global_position, -13.0, 0.2)
		get_tree().call_group("water", "poke", global_position.x, 34.0)
		Game.fx.drops(global_position, 3, 0.35)
	elif _wait < 0.0 and far > FAR + 14.0 and not Game.siren:
		_up = move_toward(_up, 1.0, dt * 1.6)
	queue_redraw()


func _draw() -> void:
	if _up < 0.1 or Game.player == null:
		return
	var y := roundf(3.0 - 5.0 * _up + 0.6 * sin(_time * 1.5))
	var look := signf(Game.player.global_position.x - global_position.x)
	for x: float in [-3.0, 2.0]:
		draw_rect(Rect2(x - 1.0, y - 1.0, 4, 4), Color("#1a3a38"))
		if _blink > 0.0:
			draw_rect(Rect2(x, y, 2, 2), Color("#e9d98a"))
			draw_rect(Rect2(x + (1.0 if look > 0.0 else 0.0), y, 1, 2), Color("#14201e"))
	draw_rect(Rect2(-4, y + 2.0, 10, 2), Color("#24504a"))
