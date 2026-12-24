extends Node
## Shared helpers: hit stop, slow motion, camera shake, wind, shoves of air and sound.

const SOUND_DIR := "res://audio/"
const SAVE := "user://last_migration.json"
const FIRST_ROOM := "res://scenes/warm_place.tscn"
## The swamp was one room once. Games saved there go on in the rooms that took its place.
const OLD_SWAMP := "res://scenes/test_room.tscn"

## For a page that is only about one boss: where it sets you down, and what you would have done and
## learned by then. The game starts there with  -- --boss=good_boy  and nothing is saved.
const BOSSES := {
	"good_boy": {"scene": "res://scenes/last_stop.tscn", "at": Vector2(1150, 298), "done": ["hatched", "heard_siren", "heron"],
			"duck": {"hp": 5, "food": 8, "knows_long_thrust": true, "knows_tug": false, "grown": false}},
}

var player: Duckling
var fx: Fx
var trauma := 0.0
var muted := false
var shaking := 1.0  ## 0 turns screen shake off.

## What the duck carries from one room into the next.
var _carry := {}
var _entered := {}  ## The same, as it was when you came into this room.
var _wake_at := Vector2.INF  ## Set while a saved game loads.
var saving := false  ## Only a game started from the title screen is saved.
var minutes := 0.0
var only_boss := ""  ## The boss this game is only about, or empty for the whole journey.
var _arriving := ""
var _travelling := false
var time := 0.0  ## Seconds of game time. Slows down with everything else.
var siren := false  ## The factory is about to flush its waste.
var done := {}  ## Everything that stays changed: bosses you have beaten, doors you have opened.
var _seen := {}  ## Places whose names have been shown.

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
var _far: Array[AudioStreamPlayer2D] = []  ## Voices that come from a place in the world.
var _next_far := 0
var _reverb := AudioEffectReverb.new()
var _sounds := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_steps = steps_for(DisplayServer.screen_get_refresh_rate())
	Engine.physics_ticks_per_second = _steps
	# Keeps several loud hits at once from distorting.
	AudioServer.set_bus_volume_db(0, -4.0)
	AudioServer.add_bus_effect(0, _reverb)
	echo(0.0)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	for i in 12:
		var p := AudioStreamPlayer2D.new()
		p.max_distance = 700.0
		p.attenuation = 1.6
		p.panning_strength = 1.6
		add_child(p)
		_far.append(p)
	for i in 14:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)


func _physics_process(delta: float) -> void:
	time += delta
	minutes += delta / 60.0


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
	siren = false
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


## A sound with a place in the world. It is quieter far away and comes from its own side.
func sfx_at(sound: String, at: Vector2, volume_db := 0.0, wobble := 0.06, pitch := 1.0) -> void:
	if muted:
		return
	if not _sounds.has(sound):
		_sounds[sound] = load(SOUND_DIR + sound + ".wav")
	var p := _far[_next_far]
	_next_far = (_next_far + 1) % _far.size()
	p.stream = _sounds[sound]
	p.global_position = at
	p.volume_db = volume_db - 6.0
	p.pitch_scale = pitch * randf_range(1.0 - wobble, 1.0 + wobble)
	p.play()


## A sound that repeats without a gap.
func loop(sound: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load(SOUND_DIR + sound + ".wav").duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


## How much every sound echoes, from 0 outdoors to about 0.4 in a huge pipe.
func echo(wet: float, size := 0.85) -> void:
	_reverb.wet = wet
	_reverb.dry = 1.0 - wet * 0.35
	_reverb.room_size = size
	_reverb.damping = 0.45
	_reverb.hipass = 0.12
	_reverb.predelay_msec = 55.0
	AudioServer.set_bus_effect_enabled(0, 0, wet > 0.0)


## Tells everything with ears that something made a sound, and how far away it can be heard.
func noise(at: Vector2, reach: float) -> void:
	get_tree().call_group("ears", "heard", at, reach)


## True where the light is strong enough that things from the dark stay away.
func is_lit(point: Vector2) -> bool:
	for source in get_tree().get_nodes_in_group("safe_light"):
		if source.covers(point):
			return true
	return false


# --------------------------------------------------------------------------- from room to room

## Fades out and comes out of the door with that name in another room.
func travel(scene: String, door: String) -> void:
	if _travelling:
		return
	_travelling = true
	_carry = _pack()
	_arriving = door
	get_tree().paused = true
	get_tree().call_group("hud", "fade", 1.0)
	await get_tree().create_timer(0.6, true, false, true).timeout
	reset()
	get_tree().paused = false
	_travelling = false
	get_tree().change_scene_to_file(scene)


func _pack() -> Dictionary:
	var bag := {}
	for key: String in Duckling.CARRIED:
		bag[key] = player.get(key)
	return bag


## Every room calls this once it is ready.
func settle_in(place: String) -> void:
	_entered = {}
	if not _carry.is_empty():
		_entered = _carry
		for key: String in _carry:
			player.set(key, _carry[key])
		_carry = {}
		if _wake_at != Vector2.INF:
			player.global_position = _wake_at
			player.respawn_at = _wake_at
			_wake_at = Vector2.INF
		else:
			for door in get_tree().get_nodes_in_group("doors"):
				if String(door.name) == _arriving:
					door.welcome(player)
					player.respawn_at = player.global_position
		get_tree().call_group("hud", "fade", 0.0)
		save_game()
	if place != "" and not _seen.has(place):
		_seen[place] = true
		get_tree().call_group("hud", "place_card", place)
		Music.chime("place")


## Which boss the game was asked to start with, if any.
static func boss_in(args: PackedStringArray) -> String:
	for a in args:
		if a.begins_with("--boss=") and BOSSES.has(a.trim_prefix("--boss=")):
			return a.trim_prefix("--boss=")
	return ""


## Sets you down right before a boss. Your own journey is neither read nor changed.
func fight(id: String) -> void:
	var b: Dictionary = BOSSES[id]
	reset()
	get_tree().paused = false
	saving = false
	only_boss = id
	done = {}
	for thing: String in b.done:
		done[thing] = true
	_carry = b.duck.duplicate()
	_wake_at = b.at
	get_tree().change_scene_to_file(b.scene)


## Starts this room again the way you came in, with every egg. What you have done stays done.
func restart_room() -> void:
	if only_boss != "":
		fight(only_boss)
		return
	reset()
	get_tree().paused = false
	if not saving:  # Trying out one room in the editor: everything is new again.
		done.clear()
	if not _entered.is_empty():
		_carry = _entered
		if saving:  # What you learned in here stays with you too, and so does growing up.
			for key: String in ["knows_long_thrust", "knows_tug", "grown"]:
				_carry[key] = player.get(key)
		_carry.hp = Duckling.MAX_HP + int(_carry.get("grown", false))
	get_tree().reload_current_scene()


# --------------------------------------------------------------------------- saving

## Saves at every nest, every door and every beaten boss. You go on from the last safe place.
func save_game() -> void:
	if not saving or player == null or get_tree().current_scene == null:
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"scene": get_tree().current_scene.scene_file_path, "x": player.respawn_at.x, "y": player.respawn_at.y,
			"duck": _pack(), "done": done, "seen": _seen, "minutes": minutes}))


## The saved game, or an empty dictionary if there is none that can be read.
func read_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if d is Dictionary and d.has("scene") and d.has("duck") and ResourceLoader.exists(d.scene):
		return d
	return {}


func new_game() -> void:
	done = {}
	_seen = {}
	minutes = 0.0
	saving = true
	get_tree().change_scene_to_file(FIRST_ROOM)


func continue_game() -> void:
	var d := read_save()
	if d.is_empty():
		new_game()
		return
	done = d.done
	_seen = d.seen
	minutes = d.get("minutes", 0.0)
	saving = true
	_carry = d.duck
	for key: String in ["hp", "food"]:  # JSON only knows fractions.
		_carry[key] = int(_carry[key])
	_wake_at = Vector2(d.x, d.y)
	if d.scene == OLD_SWAMP:
		done["hatched"] = true
		_wake_at = Vector2.INF
		_arriving = "Road" if done.has("heron") else "Nest"
		d.scene = "res://scenes/%s.tscn" % ("heron_water" if done.has("heron") else "warm_place")
	get_tree().change_scene_to_file(d.scene)


## Shortest distance from a point to a line segment.
static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
