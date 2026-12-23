class_name ReedsHint
extends Hint
## How to eat, for somebody who has just been hurt and has something in its stomach. Anybody else never
## sees it.

const FOR := 9.0  ## Seconds after it could have helped.

var _left := FOR


func _ready() -> void:
	super()
	if Game.done.has("knows_eating"):
		queue_free()


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	global_position = duck.global_position + Vector2(0, -64)
	var now := duck.hp > 0 and duck.hp < duck.max_hp() and duck.food >= Duckling.HEAL_COST and duck.on_floor and duck.state in [Duckling.S.FREE, Duckling.S.EAT]
	if now:
		_left -= dt
	shown = move_toward(shown, 1.0 if now and _left > 0.0 else 0.0, dt * 3.0)
	if duck.state == Duckling.S.EAT and duck.state_t > 0.6 or _left <= -1.0:
		Game.done["knows_eating"] = true
		set_process(false)
		shown = 0.0
