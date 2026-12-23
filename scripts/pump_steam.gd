class_name PumpSteam
extends WindZone
## Steam from a broken joint. While the valve is shut it only sizzles. Once it is open it blows as strong as a
## chimney, and an open umbrella goes up with it. It breathes, but never for long.

@export var flag := "pump_steam"

var _puffs: Array[Dictionary] = []
var _hiss := 0.0


func _ready() -> void:
	super()
	z_index = 4
	_motes.clear()
	for i in 34:
		_puffs.append({"f": i / 34.0, "x": randf_range(-0.5, 0.5), "w": randf() * TAU, "r": randf_range(0.7, 1.3)})
	strength = 1.0 if Game.done.has(flag) else 0.0


func running() -> bool:
	return Game.done.has(flag)


func _physics_process(dt: float) -> void:
	_clock += dt
	var goal := 0.0
	if running():
		goal = 1.0 if fmod(_clock, 6.6) < 5.4 else 0.0
	strength = move_toward(strength, goal, dt * (2.4 if goal > strength else 1.6))
	_hiss -= dt
	if _hiss < 0.0 and Game.player and absf(Game.player.global_position.x - global_position.x) < 460.0:
		_hiss = 1.25 if strength > 0.5 else randf_range(1.6, 3.4)
		Game.sfx_at("pump_steam", global_position + Vector2(size.x * 0.5, size.y - 30.0), -9.0 if strength > 0.5 else -23.0, 0.05, 0.9 if strength > 0.5 else 1.5)


func _process(dt: float) -> void:
	for p in _puffs:
		p.f = fposmod(p.f + dt * (0.22 + 0.75 * strength) * p.r, 1.0)
	queue_redraw()


func _draw() -> void:
	var much := lerpf(0.12, 1.0, strength)
	for tone in 2:
		for p in _puffs:
			var up: float = p.f * lerpf(0.13, 1.0, strength)
			if p.x + 0.5 > much:
				continue
			var at := Vector2(size.x * 0.5 + p.x * size.x * (0.2 + 0.75 * minf(1.0, up * 2.0)) + sin(p.w + up * 9.0) * 4.0, size.y - 6.0 - up * size.y)
			var r: float = (2.5 + 11.0 * sqrt(up)) * p.r * smoothstep(1.0, 0.7, p.f) * (1.0 - 0.34 * tone)
			if r > 1.0:
				draw_circle((at + Vector2(tone * 1.5, -tone * 1.5)).round(), roundf(r), Color(0.76, 0.82, 0.75, 0.2 + 0.07 * tone))
	if strength > 0.05:
		for i in 10:  # And quick thin streaks, so that you see which way it goes.
			var y := fposmod(i * 37.0 - _clock * 290.0, size.y)
			var x := size.x * (0.12 + 0.76 * fposmod(i * 0.618, 1.0))
			draw_line(Vector2(x, y).round(), Vector2(x, minf(size.y, y + 11.0)).round(), Color(0.95, 0.97, 0.9, 0.3 * strength * smoothstep(0.0, 40.0, y)), 1.0)
	# The burst joint itself.
	draw_rect(Rect2(size.x * 0.5 - 11, size.y - 8, 22, 8), Color("#20353a"))
	draw_rect(Rect2(size.x * 0.5 - 11, size.y - 8, 22, 1), Color("#69877f"))
	draw_rect(Rect2(size.x * 0.5 - 7, size.y - 11, 14, 3), Color("#876631"))
	draw_rect(Rect2(size.x * 0.5 - 7, size.y - 11, 14, 1), Color("#d3af60"))
