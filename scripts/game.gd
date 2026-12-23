extends Node
## Shared helpers: hit stop, slow motion, camera shake, wind, shoves of air and sound.

const SOUND_DIR := "res://audio/"

var player: Duckling
var fx: Fx
var trauma := 0.0
var muted := false

var _stop_left := 0.0
var _slow_left := 0.0
var _slow_scale := 1.0
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _sounds := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	_stop_left = maxf(0.0, _stop_left - real)
	_slow_left = maxf(0.0, _slow_left - real)
	if _stop_left > 0.0:
		Engine.time_scale = 0.02
	elif _slow_left > 0.0:
		Engine.time_scale = _slow_scale
	else:
		Engine.time_scale = 1.0
	trauma = maxf(0.0, trauma - real * 1.9)


## Freezes the action for a moment so a hit can be felt.
func hitstop(seconds: float) -> void:
	_stop_left = maxf(_stop_left, seconds)


func slow(seconds: float, scale: float) -> void:
	_slow_left = maxf(_slow_left, seconds)
	_slow_scale = scale


func shake(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)


func reset() -> void:
	_stop_left = 0.0
	_slow_left = 0.0
	trauma = 0.0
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


func sfx(sound: String, volume_db := 0.0, wobble := 0.06) -> void:
	if muted:
		return
	if not _sounds.has(sound):
		_sounds[sound] = load(SOUND_DIR + sound + ".wav")
	var v := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	v.stream = _sounds[sound]
	v.volume_db = volume_db - 6.0
	v.pitch_scale = randf_range(1.0 - wobble, 1.0 + wobble)
	v.play()


## Shortest distance from a point to a line segment.
static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
