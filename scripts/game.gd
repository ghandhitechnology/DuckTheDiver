extends Node
## Shared helpers: hit stop, slow motion, camera shake, wind, shoves of air and sound.

const SOUND_DIR := "res://audio/"

var player: Duckling
var fx: Fx
var trauma := 0.0
var muted := false

## Seconds left of an impact frame: the picture turns into two flat colours for an instant.
var impact_left := 0.0

## Pushes the camera a few pixels the way a hit went. The room turns it into movement.
var kick := Vector2.ZERO

var _impact_wait := 0.0
var _steps := 120  ## Physics steps per second at normal speed.
var _stop_left := 0.0
var _ease_left := 0.0
var _ease_for := 0.0
var _slow_left := 0.0
var _slow_for := 0.0
var _slow_scale := 1.0
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _sounds := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_steps = steps_for(DisplayServer.screen_get_refresh_rate())
	Engine.physics_ticks_per_second = _steps
	# Keeps several loud hits at once from distorting.
	AudioServer.set_bus_volume_db(0, -4.0)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	for i in 14:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)


func _process(delta: float) -> void:
	# Hit stop and slow motion must run out in real time, not in slowed time.
	var real := delta / maxf(Engine.time_scale, 0.001)
	_slow_left = maxf(0.0, _slow_left - real)
	var scale := 1.0
	if _slow_left > 0.0:  # Slow motion melts back to full speed.
		scale = lerpf(1.0, _slow_scale, smoothstep(0.0, _slow_for * 0.55, _slow_left))
	if _stop_left > 0.0:
		_stop_left -= real
		scale = 0.02
	elif _ease_left > 0.0:  # And a frozen hit eases out of the freeze.
		_ease_left -= real
		scale *= lerpf(1.0, 0.25, clampf(_ease_left / _ease_for, 0.0, 1.0))
	Engine.time_scale = scale
	# Slowed time needs finer steps, or it would look like a slideshow.
	Engine.physics_ticks_per_second = _steps * (2 if scale < 0.75 and _slow_left > 0.0 else 1)
	trauma = maxf(0.0, trauma - real * 1.9)
	impact_left -= real
	_impact_wait -= real


## A whole number of physics steps for every screen refresh, so movement is even on any monitor.
static func steps_for(refresh_rate: float) -> int:
	if not (refresh_rate >= 30.0 and refresh_rate <= 400.0):
		return 120  # Unknown screen, or one that reports nonsense.
	return roundi(refresh_rate) * ceili(119.0 / refresh_rate)


## Freezes the action for a moment so a hit can be felt.
func hitstop(seconds: float) -> void:
	if seconds < _stop_left:
		return
	_stop_left = seconds
	_ease_for = clampf(seconds, 0.01, 0.1)
	_ease_left = _ease_for


## For the very biggest hits only. Never more than about one a second, so it can't strobe.
func impact(seconds := 0.06) -> void:
	if _impact_wait <= 0.0:
		impact_left = seconds
		_impact_wait = 0.9


func slow(seconds: float, scale: float) -> void:
	_slow_left = maxf(_slow_left, seconds)
	_slow_for = _slow_left
	_slow_scale = scale


## A one or two pixel rattle for whatever is being hit while time stands still.
func rattle() -> Vector2:
	if _stop_left <= 0.0:
		return Vector2.ZERO
	return Vector2(2.0 if Engine.get_frames_drawn() % 4 < 2 else -2.0, 0.0)


func shake(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)


func reset() -> void:
	_stop_left = 0.0
	_ease_left = 0.0
	_slow_left = 0.0
	trauma = 0.0
	impact_left = 0.0
	kick = Vector2.ZERO
	Engine.time_scale = 1.0


## Total wind at a point, in pixels per second.
func wind_at(point: Vector2) -> Vector2:
	var total := Vector2.ZERO
	for source in get_tree().get_nodes_in_group("wind"):
		total += source.wind_at(point)
	return total


## A shove of air. Grass, water, insects, particles and projectiles all react to it.
func burst(center: Vector2, radius: float, power: float, dir := Vector2.ZERO) -> void:
	for node in get_tree().get_nodes_in_group("airy"):
		node.on_burst(center, radius, power, dir)


func sfx(sound: String, volume_db := 0.0, wobble := 0.06, pitch := 1.0) -> void:
	if muted:
		return
	if not _sounds.has(sound):
		_sounds[sound] = load(SOUND_DIR + sound + ".wav")
	var v := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	v.stream = _sounds[sound]
	v.volume_db = volume_db - 6.0
	v.pitch_scale = pitch * randf_range(1.0 - wobble, 1.0 + wobble)
	v.play()


## Shortest distance from a point to a line segment.
static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
