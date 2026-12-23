class_name GoodBoyAsleep
extends Node2D
## The Good Boy after he has gone home. He sleeps with his head on a pair of old boots. The collar
## is gone, and there is a ring in the fur of his neck where it used to be. Sometimes he dreams.
##
## He is about 190 long and 60 high. The position is the floor under the middle of him.

const BOOTS := preload("res://art/dog_boots.png")
const BALL := preload("res://art/stop_ball.png")
const BREATH := 1.15  ## How fast he breathes. Slowly.

@export var flip := false  ## His head is on the right. Flipped, it is on the left.

var _body := StopDogBody.new()
var _time := 0.0
var _dream := 3.0  ## Seconds until the next one.
var _run := 0.0  ## Seconds left of running in his sleep.
var _snore := 0.0


func _ready() -> void:
	z_index = -3
	_body.dir = -1 if flip else 1
	_body.position.x = -14.0 * _body.dir
	_body.stage = 4
	_body.limp = 0.0
	_body.shut = 1.0
	_body.stiff = 0.5
	add_child(_body)
	_body.settle("asleep")
	_body.jaw = 0.0


func _physics_process(dt: float) -> void:
	_time += dt
	_run -= dt
	_dream -= dt
	if _dream < 0.0:
		_dream = randf_range(5.0, 13.0)
		if randf() < 0.5:
			_run = randf_range(0.8, 1.7)
			if _near():
				Game.sfx_at("dog_whine", global_position, -22.0, 0.05, 1.5)
		else:  # An ear, at a fly that isn't there.
			_body._ear_vel += randf_range(7.0, 12.0)
	_body.shut = 1.0
	_body.sad = 0.0
	_body.wag = 0.12 if _run > 0.0 else 0.0
	_body.chest_add = Vector2(0, sin(_time * BREATH) * 1.8)
	_body.hip_add = Vector2(0, sin(_time * BREATH - 0.5) * 0.9)
	_body.head_add = Vector2(0, sin(_time * BREATH) * -0.5)
	_body.step(dt)
	if _run > 0.0:  # He has caught up with the bus.
		for i in [0, 1, 3]:
			_body._feet[i] += Vector2(sin(_time * 19.0 + i * 1.7) * 3.0, -absf(sin(_time * 19.0 + i)) * 2.0)
	_snore -= dt
	if _snore < 0.0 and cos(_time * BREATH) > 0.95:
		_snore = 4.0
		if _near():
			Game.sfx_at("dog_sigh", global_position, -17.0, 0.05, 0.66)
	queue_redraw()


func _near() -> bool:
	return Game.player != null and global_position.distance_to(Game.player.global_position) < 360.0


func _draw() -> void:
	var way := float(_body.dir)
	draw_rect(Rect2(-92, -1, 184, 3), Color(0.02, 0.03, 0.06, 0.4))
	draw_texture(BALL, Vector2(way * -66.0 - 6.0, -13))
	draw_set_transform(Vector2(way * 83.0, 0), 0.0, Vector2(way, 1))
	draw_texture(BOOTS, Vector2(-20, -22))
	draw_set_transform(Vector2.ZERO)
