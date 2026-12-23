class_name StairsChute
extends Node2D
## The laundry chute, from the bathroom on the top floor to a heap of sheets. It was made for sheets, but a
## duckling fits. It rattles all the way down, and the sheets catch you.
##
## Its position is the middle of its upper end.

const HALF := 17.0
const FAST := 90.0

@export var length := 800.0

var _in := false
var _spark := 0.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	var p := duck.global_position - global_position
	var inside := absf(p.x) < HALF and p.y > 0.0 and p.y < length + 4.0
	if inside and not _in and duck.velocity.y > FAST:
		_in = true
		Game.sfx_at("stairs_chute", duck.global_position, 1.0, 0.05)
	if not _in:
		return
	_spark -= dt
	if _spark < 0.0 and duck.velocity.y > FAST:  # It bumps from side to side.
		_spark = randf_range(0.1, 0.22)
		var side := 1.0 if randf() < 0.5 else -1.0
		Game.fx.dust(Vector2(global_position.x + side * (HALF - 2.0), duck.global_position.y), 2, Vector2(-side * 20.0, -30))
		Game.sfx_at("clank", duck.global_position, -22.0, 0.2, 1.5)
		duck.body.squash_vel += Vector2(side * 2.0, 0)
	if duck.is_on_floor() or not inside:
		_in = false
		if duck.is_on_floor() and p.y > length - 30.0:
			Game.sfx_at("cloth", duck.global_position, 0.0, 0.05, 0.8)
			Game.fx.dust(duck.global_position + Vector2(14, -8), 16, Vector2(26, -34))
			Game.burst(duck.global_position, 40.0, 0.7, Vector2(0.6, -0.6))
