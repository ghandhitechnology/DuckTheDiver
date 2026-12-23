class_name CounterPickup
extends Node2D
## The counter, still where its owner put it down, and still counting. You hear it before you see it.
## Lies on the ground at its position. Gone for good once the duck has it.

var _click := 1.0
var _time := randf() * 5.0
var _lit := 0.0
var _taken := -1.0


func _ready() -> void:
	z_index = 3
	if Game.done.has("counter"):
		queue_free()
		return
	add_to_group("usable")
	add_to_group("lights")


func use_text() -> String:
	return "{up}  TAKE IT"


func in_reach(p: Vector2) -> bool:
	return _taken < 0.0 and absf(p.x - global_position.x) < 20.0 and absf(p.y - global_position.y) < 26.0


## A quiet moment: everything else holds its breath, and it clicks.
func use() -> void:
	_taken = 0.0
	Game.done["counter"] = true
	Game.sfx("tink", -12.0, 0.0, 0.7)
	Game.sfx("cloth", -12.0, 0.05, 1.2)
	Music.hush(4.5, -14.0)
	Game.fx.ring(global_position + Vector2(0, -5), 22.0)
	Game.player.body.squash_vel += Vector2(3.0, -5.0)
	Game.player.umbrella.jolt(5.0)
	get_tree().call_group("hud", "banner", "IT CLICKS WHERE SOMETHING IS WRONG", "")
	Game.save_game()


func shine(on: Node2D, seen: Rect2) -> void:
	if seen.has_point(global_position) and _taken < 0.0:
		Dark.glow(on, global_position + Vector2(0, -4), 30.0, Color("#ffd98a"), 0.5 + (0.4 if _lit > 0.0 else 0.0))


func _process(dt: float) -> void:
	_time += dt
	_lit -= dt
	if _taken >= 0.0:
		_taken += dt
		if _taken > 0.6:
			queue_free()
		queue_redraw()
		return
	_click -= dt
	if _click < 0.0:
		_click = -log(maxf(0.02, randf())) * 0.75
		_lit = 0.06
		Game.sfx_at("siren_click_%d" % (randi() % 3), global_position, -3.0, 0.06)
	queue_redraw()


func _draw() -> void:
	if _taken >= 0.0:
		return
	draw_texture_rect(preload("res://art/glow.png"), Rect2(-18, -20, 36, 32), false, Color(1.0, 0.82, 0.42, 0.22 + 0.1 * sin(_time * 2.2)))
	# The strap lies in a loop beside it.
	draw_arc(Vector2(-7, -2), 4.0, PI * 0.9, TAU, 9, Color("#2a2f2c"), 1.0)
	draw_line(Vector2(-11, -1), Vector2(-3, 0), Color("#2a2f2c"), 1.0)
	CounterBox.paint(self, Vector2(1, -6), 0.18, 0.25 + 0.1 * sin(_time * 7.0), _lit > 0.0)
	for x: float in [-9.0, -5.0, 6.0, 8.0]:  # Thirty years of grass have grown around it.
		draw_line(Vector2(x, 0), Vector2(x + sin(_time * 1.4 + x) * 1.5, -5.0 - absf(fmod(x * 7.3, 4.0))), Color("#7b8450"), 1.0)
