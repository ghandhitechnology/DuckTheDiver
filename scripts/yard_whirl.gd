@tool
class_name YardWhirl
extends WindZone
## The air above the merry-go-round. It has no breath of its own: the faster the merry-go-round goes,
## the harder it climbs. The leaves show it long before it can carry you.

const COUNT := 64
const TONES: Array[Color] = [Color("#d9a44a"), Color("#b8803c"), Color("#c9b45e"), Color("#9a9258"), Color("#e0b86a")]
const PULL := 34.0  ## It draws you gently towards its middle, so you don't fall out by accident.

var spin := 0.0
var _leaf: Array[Dictionary] = []
var _near := Node2D.new()
var _clock2 := 0.0
var _voice: AudioStreamPlayer2D


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	z_index = 2
	_near.z_index = 10
	_near.z_as_relative = false
	add_child(_near)
	_near.draw.connect(func(): _leaves(_near, true))
	_motes.clear()
	for i in COUNT:  # x is the place on the circle, y the height above the ground.
		_leaf.append({"a": randf() * TAU, "r": randf_range(24, size.x * 0.5 + 16.0), "y": 0.0, "va": 0.0, "vy": 0.0, "t": randf() * TAU,
			"g": randf_range(0.7, 1.35), "c": TONES[i % TONES.size()], "still": true})
	for i in 76:
		_motes.append(Vector3(randf() * TAU, randf() * size.y, randf_range(0.5, 1.0)))
	if not Game.muted:
		_voice = AudioStreamPlayer2D.new()
		_voice.stream = Game.loop("yard_whirl")
		_voice.volume_db = -60.0
		_voice.max_distance = 900.0
		_voice.position = Vector2(size.x * 0.5, size.y - 60.0)
		add_child(_voice)
		_voice.play()


func wind_at(point: Vector2) -> Vector2:
	var w := super(point)
	if w == Vector2.ZERO or strength < 0.05:
		return w
	var x := (to_local(point).x - size.x * 0.5) / (size.x * 0.5)
	if to_local(point).y > size.y * fade_at_end:
		w.x = -x * PULL * strength
	return w


## The radius of the column at a height above the ground.
func _wide(y: float) -> float:
	return size.x * 0.5 * (0.62 + 0.38 * smoothstep(0.0, size.y, y))


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	var duck := Game.player
	if _voice:
		_voice.volume_db = lerpf(-46.0, -9.0, sqrt(strength)) if strength > 0.01 else -70.0
		_voice.pitch_scale = 0.72 + 0.4 * clampf(absf(spin) / 4.0, 0.0, 1.3)
	if duck == null or absf(duck.global_position.x - global_position.x - size.x * 0.5) > 620.0:
		return
	_clock2 += dt
	var up := strength * -wind.y * 0.86
	var stir := clampf((absf(spin) - 0.35) * 0.8, 0.0, 1.0)  # They wake up before the air can carry you.
	for l in _leaf:
		if l.still:
			if stir > 0.0 and randf() < stir * dt * 1.6:
				l.still = false
				l.vy = randf_range(10, 40) * stir
			continue
		var swirl: float = spin * 1.15 * l.g if l.y < 40.0 else spin * (0.8 + 0.5 * l.g)
		l.va = lerpf(l.va, swirl, 1.0 - pow(0.02, dt))
		l.vy += ((up * l.g if l.y < size.y - 30.0 else -30.0) - 26.0 * (1.0 - strength * 0.8) + sin(_clock2 * 2.0 + l.t) * 16.0 * stir - l.vy) * 1.8 * dt
		l.a += l.va * dt
		l.y += l.vy * dt
		l.t += (4.0 + absf(l.va) * 1.6) * dt
		var goal: float = _wide(l.y) * (0.45 + 0.5 * l.g * 0.7)
		l.r = lerpf(l.r, goal, 1.0 - pow(0.35, dt * maxf(0.12, stir)))
		if l.y <= 0.0 and l.vy < 0.0:
			l.y = 0.0
			l.vy = 0.0
			if stir < 0.15:
				l.still = true
				l.va = 0.0
			else:
				l.vy = randf_range(4, 26) * stir
		elif l.y > size.y - 14.0 and randf() < dt * 1.2:  # Thrown off at the top. It comes down somewhere else.
			l.y = 0.0
			l.vy = 0.0
			l.a = randf() * TAU
			l.r = size.x * 0.5
	for i in _motes.size():
		var m := _motes[i]
		m.x += spin * 0.9 * dt
		m.y = fposmod(m.y + (30.0 + up * 1.5) * m.z * dt, size.y)
		_motes[i] = m
	queue_redraw()
	_near.queue_redraw()


func _place(a: float, r: float, y: float) -> Vector2:
	return Vector2(size.x * 0.5 + cos(a) * r, size.y - y - sin(a) * r * YardRoundabout.LEAN)


func _leaves(on: Node2D, near: bool) -> void:
	for l in _leaf:
		if (sin(l.a) < 0.0) != near:
			continue
		var p := _place(l.a, l.r, l.y).round()
		var d: Vector2 = Vector2.from_angle(l.t) * Vector2(3.0, 0.9 if l.still else 2.2)
		on.draw_line(p - d, p + d, l.c.darkened(0.0 if near else 0.3), 2.0)
	if strength < 0.02:
		return
	for m in _motes:  # The same thin streaks as over a warm grate, but these ones go round.
		if (sin(m.x) < 0.0) != near:
			continue
		var f := clampf(m.y / 40.0, 0.0, 1.0) * clampf((size.y - m.y) / (size.y * fade_at_end), 0.0, 1.0) * strength
		var r := _wide(m.y) * (0.35 + 0.65 * m.z)
		var last := _place(m.x, r, m.y)
		for k in 3:
			var q := _place(m.x - spin * 0.045 * (k + 1), r, m.y - (3.0 + 4.0 * m.z) * (k + 1) * 0.6)
			on.draw_line(last, q, Color(1.0, 0.93, 0.74, (0.42 if near else 0.24) * f * (1.0 - k * 0.27)), 1.0)
			last = q


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.9, 0.6, 0.12))
		return
	if strength > 0.02:  # A little of the evening light gets caught in it.
		for i in 3:
			var w := size.x * (0.5 - i * 0.12)
			draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5 - w * 0.7, size.y), Vector2(size.x * 0.5 + w * 0.7, size.y),
					Vector2(size.x * 0.5 + w, size.y * 0.3), Vector2(size.x * 0.5 - w, size.y * 0.3)]), Color(1.0, 0.8, 0.5, 0.02 * strength))
	_leaves(self, false)
