@tool
class_name LinesGust
extends WindZone
## A gust that comes through between the blocks every few seconds. The washing feels it first, so you
## can see it coming: whatever hangs in the wind asks seen_at() instead of wind_at().
##
## breath is seconds on and seconds off, as in every wind zone.

const AHEAD := 0.9  ## Seconds between the washing and you.
const RUSH := 1500.0  ## How fast the front of the gust crosses the washing.

var _streaks: Array[Vector4] = []  ## Place, speed and length.


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_motes.clear()
	strength = 0.0
	for i in int(size.x * size.y / 9000.0):
		_streaks.append(Vector4(randf() * size.x, randf() * size.y, randf_range(0.7, 1.5), randf_range(14.0, 46.0)))


## How hard it blows at a moment of its clock, from 0 to 1.
func _level(at: float) -> float:
	var now := fposmod(at, breath.x + breath.y)
	return smoothstep(0.0, 0.4, now) * (1.0 - smoothstep(breath.x, breath.x + 0.7, now))


func _inside(p: Vector2, soft: float) -> float:
	return clampf(minf(p.x, size.x - p.x) / soft, 0.0, 1.0) * clampf(minf(p.y, size.y - p.y) / soft, 0.0, 1.0)


## It only gets hold of you while you hold an open umbrella up to it. That keeps every bounce on a line
## and every bloom jump as high as in still air.
func wind_at(point: Vector2) -> Vector2:
	var duck := Game.player
	if duck and point.distance_squared_to(duck.center()) < 4.0 \
			and (duck.umbrella.open < 0.12 or (duck.velocity.y < 0.0 and duck.aim_dir().y > 0.3)):
		return Vector2.ZERO
	return wind * _inside(to_local(point), 36.0) * strength


## What the washing feels. It sways a little outside the gust too.
func seen_at(point: Vector2) -> Vector2:
	var p := to_local(point)
	var near := _inside(p + Vector2(60, 60), 120.0) if p.x > -60.0 and p.y > -60.0 else 0.0
	var way := p.x if wind.x > 0.0 else size.x - p.x
	return wind * near * _level(_clock + AHEAD - clampf(way, 0.0, size.x) / RUSH)


## Seconds until you feel the next one. 0 while it blows.
func wait() -> float:
	var now := fposmod(_clock, breath.x + breath.y)
	return 0.0 if now < breath.x else breath.x + breath.y - now


func _physics_process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	var was := fposmod(_clock + AHEAD, breath.x + breath.y)
	_clock += dt
	strength = _level(_clock)
	if fposmod(_clock + AHEAD, breath.x + breath.y) < was and Game.player:
		# It is heard where it is closest to you.
		var at := Game.player.global_position
		var near := Vector2(clampf(at.x, global_position.x, global_position.x + size.x), clampf(at.y, global_position.y, global_position.y + size.y))
		Game.sfx_at("line_gust", near - wind.normalized() * 60.0, 1.0)


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	for i in _streaks.size():
		var m := _streaks[i]
		m.x += wind.x * m.z * 1.6 * dt * (0.1 + strength)
		m.y += wind.y * m.z * 1.6 * dt * (0.1 + strength)
		if m.x < 0.0 or m.x > size.x or m.y < 0.0 or m.y > size.y:
			m = Vector4((0.0 if wind.x > 0.0 else size.x) if randf() < 0.6 else randf() * size.x, randf() * size.y, m.z, m.w)
		_streaks[i] = m
	if strength > 0.4 and randf() < dt * 5.0 and Game.player:
		var at := Game.player.global_position + Vector2(randf_range(-300, 300), randf_range(-160, 160))
		if Rect2(global_position, size).has_point(at):
			Game.fx.feathers(at, wind * 0.9, 1, Litter.TONES.pick_random())
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 1, 1, 0.12))
		draw_line(size * 0.5, size * 0.5 + wind * 0.4, Color(0.7, 1, 1, 0.6), 2.0)
	if strength < 0.02:
		return
	var way := wind.normalized()
	var up := way.orthogonal()
	for m in _streaks:
		var p := Vector2(m.x, m.y)
		var f := strength * _inside(p, 70.0)
		var bend := up * sin(m.x * 0.02 + m.y) * 2.4
		draw_line(p.round(), (p - way * m.w * 0.5 + bend).round(), Color(1.0, 0.95, 0.84, 0.3 * f), 1.0)
		draw_line((p - way * m.w * 0.5 + bend).round(), (p - way * m.w).round(), Color(1.0, 0.95, 0.84, 0.14 * f), 1.0)
