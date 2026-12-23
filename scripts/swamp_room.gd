class_name SwampRoom
extends Room
## A room in The Quiet Mud. Every few minutes the siren of the plant sounds: eight seconds of warning, then
## twenty of black rain that burns and smog that fills the low ground, and then it clears, and there is food
## everywhere. Under an open umbrella held up, under a roof (scripts/shelter.gd) and above `flood` you are safe.
##
## All rooms of the swamp share one clock (scripts/siren_clock.gd), so it goes on while you walk from one to the
## next. Never in a boss fight, never within ARRIVE seconds of coming into a room, and never before the duck has
## heard it for the first time (scripts/siren_lesson.gd).
##
## What other scripts may use:
##   event              CALM, WARNING, RAIN or OVER, and event_t, the seconds since it began
##   event_changed      a signal with the new event
##   start_siren()      begins it now
##   is_dry(point)      under a roof, or it isn't raining at all
##   in_smog(point)     too low to breathe
##   Game.siren         true from the first sound until the rain is over
##   the group "mobs"   siren(true) when animals should hide, siren(false) when they may come out
## The *_now() functions say how much there is of everything at this second. The sky and the sounds only read them.

signal event_changed(now: int)

enum { CALM, WARNING, RAIN, OVER }

const ARRIVE := 12.0
const SLEEP_SPEED := 11.0  ## How fast it passes while the duck sleeps.
const PIECE := "black_rain"

@export var siren := true  ## False where it never comes: indoors, and where a boss lives. There you only hear it.
## The smog rises up to this height, in world pixels. Below it nobody can breathe, except in a shelter.
@export var flood := 262.0

var event: int:
	get: return SirenClock.event
var event_t: float:
	get: return SirenClock.t

var sky: SirenSky
var sound: SirenSound
var asleep := false  ## The duck sleeps through it.

var _here := 0.0  ## Seconds since the duck came in.
var _piece := ""
var _mob_wait := 0.0
var _hidden := false
var _dry_for := 0.0
var _choked := false
var _moods := 0.0
var _food_out := false


func _ready() -> void:
	SirenClock.enter(scene_file_path, Game._wake_at != Vector2.INF)
	super()
	music.stream = Game.loop("wind")
	if not Game.muted:
		music.play()
	sound = SirenSound.new()
	sound.room = self
	add_child(sound)
	(post.material as ShaderMaterial).set_shader_parameter("noise", preload("res://art/noise.png"))
	_piece = track
	Game.siren = event == WARNING or event == RAIN
	if event != CALM:
		_follow_music()


# --------------------------------------------------------------------------- the clock

func start_siren() -> void:
	if event != CALM or _boss_near():
		return
	SirenClock.event = WARNING
	SirenClock.t = 0.0
	_begin()


## A boss brings weather of its own. While one is alive here, the siren stays out of it.
func _boss_near() -> bool:
	return boss != null and is_instance_valid(boss) and boss.active()


func _may_start() -> bool:
	return Game.done.has("heard_siren") and _here > ARRIVE and duck.hp > 0 and not _locked and not duck.dreaming \
			and duck.state != Duckling.S.FINISH


func _physics_process(dt: float) -> void:
	_here += dt
	if _boss_near():
		if event != CALM:
			SirenClock.rest()
			_begin()
		return
	if siren and sky == null and _here > 0.03:
		sky = SirenSky.new()
		add_child(sky)
		sky.setup(self)
	if event == CALM:
		SirenClock.step(dt)
		if Game.done.has("heard_siren"):
			SirenClock.wait -= dt
			if duck.state == Duckling.S.REST:  # A good night's sleep, and then some.
				SirenClock.wait = maxf(SirenClock.wait, 75.0)
			if SirenClock.wait <= 0.0 and _may_start():
				start_siren()
	else:
		_sleep()
		if SirenClock.step(dt * (SLEEP_SPEED if asleep else 1.0)):
			_begin()
	_feel(dt)
	_hide_animals(dt)
	if siren and event == OVER and event_t > 1.0 and not _food_out:
		_food_out = true
		SirenFood.come_out(self)


## Curled up in a nest it all passes over you, and you wake when it is over.
func _sleep() -> void:
	var now := duck.state == Duckling.S.REST and (event < OVER or event_t < 3.0)
	if now and not asleep and not duck.dreaming:
		asleep = true
		duck.dreaming = true
	elif not now and asleep:
		asleep = false
		duck.dreaming = false


func _begin() -> void:
	Game.siren = event == WARNING or event == RAIN
	_food_out = false
	if event == CALM and asleep:
		asleep = false
		duck.dreaming = false
	_follow_music()
	event_changed.emit(event)
	if event == OVER:
		_choked = false


## The room's piece leaves with the first sound of the siren, black_rain comes with the rain, and the room's own
## piece comes back when the first frogs have sung.
func _follow_music() -> void:
	var piece := track
	match event:
		WARNING: piece = ""
		RAIN: piece = PIECE
		OVER: piece = "" if event_t < 4.5 else _music()
		CALM: piece = _music()
	if piece != _piece:
		_piece = piece
		Music.enter(piece)


func _back_to_nest() -> void:
	SirenClock.rest()
	super()
	_piece = track
	_here = 0.0
	_begin()


# --------------------------------------------------------------------------- what it does

## Tells the duck what falls on it.
func _feel(dt: float) -> void:
	if event == OVER:
		_follow_music()
	var here := duck.center()
	var outside := siren and event != CALM
	var dry := not outside or is_dry(here)
	duck.rained_on = outside and not dry and ((event == WARNING and event_t > 3.5) or event == RAIN or (event == OVER and event_t < 2.0))
	duck.burning = 0
	if not outside or _here < 0.7 or duck.hp <= 0:
		return
	var falls := event == RAIN and event_t > 0.7 and event_t < 19.2
	if in_smog(here):
		duck.burning = 2
		_choked = true
	elif falls and not dry and not duck.under_umbrella():
		duck.burning = 1
	if falls and duck.under_umbrella() and not dry:
		_dry_for += dt
		if _dry_for > 3.0 and duck.burning == 0:
			Game.done["dry_walk"] = true  # It has understood.
	if _choked and duck.burning != 2 and event == RAIN:
		Game.done["climbed_out"] = true


## Animals run for cover. Whoever is caught outside shivers and grows weak.
func _hide_animals(dt: float) -> void:
	if not siren:
		return
	var goal := (event == WARNING and event_t > 0.7) or event == RAIN
	if goal != _hidden:
		_hidden = goal
		get_tree().call_group("mobs", "siren", goal)
	_mob_wait -= dt
	if _mob_wait > 0.0:
		return
	_mob_wait = 0.5
	var falls := event == RAIN and event_t > 0.7
	for m in get_tree().get_nodes_in_group("mobs"):
		if not m is Mob or m.dead or m is Spitfish:
			continue
		var caught: bool = falls and (not is_dry(m.center()) or in_smog(m.center())) and not m.get("hiding")
		m.set_meta("shivers", caught)
		if caught:
			m.hp = minf(m.hp, maxf(m.max_hp * 0.3, m.hp - m.max_hp * 0.045))


func is_dry(p: Vector2) -> bool:
	return rain_now() <= 0.0 and event != WARNING or under_roof(p)


## In a shelter, or with anything solid overhead.
func under_roof(p: Vector2) -> bool:
	for s: Shelter in get_tree().get_nodes_in_group("shelter"):
		if s.covers(p):
			return true
	var ray := PhysicsRayQueryParameters2D.create(p, p + Vector2(0, -520), 1)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func in_smog(p: Vector2) -> bool:
	if not siren or event < RAIN or smog_now() < 0.12 or p.y < smog_y() + 2.0 or (event == RAIN and event_t < 0.7):
		return false
	for s: Shelter in get_tree().get_nodes_in_group("shelter"):
		if s.covers(p):
			return false
	return sky == null or not sky.in_hole(p)


# --------------------------------------------------------------------------- how much of everything there is now

func _over(a: float, b: float, at: float) -> float:
	return smoothstep(a, b, at)


## Seconds since the first sound, through the warning and the rain.
func _since() -> float:
	return event_t + (SirenClock.WARNING if event == RAIN else 0.0)


## The light that has drained away, as a front that runs over the picture from the plant.
func dark_now() -> float:
	return 0.0 if event == CALM else 1.0 if event > WARNING else _over(1.2, 7.4, event_t)


## The light that has come back, as a front that runs out from the sun.
func clearing_now() -> float:
	return pow(clampf((event_t - 0.8) / 7.6, 0.0, 1.0), 1.5) if event == OVER else 0.0


func clouds_now() -> float:
	return 0.0 if event == CALM else 1.0 if event == OVER else clampf((_since() - 2.2) / 7.6, 0.0, 1.0)


func rain_now() -> float:
	match event:
		WARNING: return 0.05 * _over(6.6, 7.4, event_t)  # The first fat drops.
		RAIN: return lerpf(0.05, 1.0, _over(0.0, 1.8, event_t)) * (1.0 - 0.75 * _over(17.0, 20.0, event_t))
		OVER: return 0.25 * (1.0 - _over(0.0, 2.6, event_t))
	return 0.0


func smog_now() -> float:
	match event:
		WARNING: return 0.3 * _over(3.6, 8.0, event_t)
		RAIN: return lerpf(0.3, 1.0, _over(0.0, 6.0, event_t))
		OVER: return 1.0 - _over(0.4, 7.5, event_t)
	return 0.0


## The height of its surface, in the world.
func smog_y() -> float:
	var deep := clampf((sky.map.lowest if sky and sky.map else flood + 60.0) - flood + 14.0, 30.0, 170.0)
	return flood + deep * (1.0 - smog_now())


func wind_now() -> float:
	match event:
		WARNING: return _over(4.8, 7.4, event_t)
		RAIN: return 0.62 + 0.38 * sin(event_t * 0.7 + 1.5)
		OVER: return 1.0 - _over(0.0, 4.0, event_t)
	return 0.0


## 1 while everything holds its breath.
func hush_now() -> float:
	return _over(0.5, 2.0, event_t) * (1.0 - _over(4.4, 5.6, event_t)) if event == WARNING else 0.0


func alarm_now() -> float:
	return _over(0.0, 0.8, event_t) if event == WARNING else 1.0 if event == RAIN else 1.0 - _over(0.0, 2.0, event_t) if event == OVER else 0.0


func wet_now() -> float:
	match event:
		RAIN: return _over(0.0, 5.0, event_t)
		OVER: return 1.0
		CALM: return 1.0 - _over(0.0, 26.0, SirenClock.after)
	return 0.0


## Everything drips and glitters.
func gleam_now() -> float:
	return _over(0.8, 3.5, event_t) if event == OVER else 1.0 - _over(0.0, 16.0, SirenClock.after) if event == CALM else 0.0


func rainbow_now() -> float:
	return _over(3.2, 5.6, event_t) * (1.0 - _over(8.2, 10.0, event_t)) if event == OVER else 0.0


# --------------------------------------------------------------------------- looks

func _process(dt: float) -> void:
	super(dt)
	if sky:
		sky.step(camera.position - Vector2(320, 180), dt * (SLEEP_SPEED * 0.5 if asleep else 1.0))
		_shiver()


func _shiver() -> void:
	if event == CALM and _moods <= 0.0:
		return
	for m in get_tree().get_nodes_in_group("mobs"):
		if m is Mob and m.has_meta("shivers"):
			m.art.position.x = roundf(sin(_shake_t * 47.0 + m.position.x) * 0.9) if m.get_meta("shivers") else 0.0
	# Ponds go dark with the sky.
	_moods = dark_now() * (1.0 - clearing_now())
	for w in get_tree().get_nodes_in_group("water"):
		if w is MarshWater and not w is Sewer:
			w.mood(0.75 * _moods, 0.22 * rain_now(), 0.0)


func _gloom() -> float:
	return maxf(super(), dark_now() * (1.0 - clearing_now()))


func _weather(dt: float) -> void:
	super(dt)
	if event != CALM:
		music.volume_db = -20.0 - 40.0 * hush_now() + 8.0 * wind_now()
	sound.step(dt)


func _screen() -> void:
	super()
	var m: ShaderMaterial = post.material
	var corner := camera.position - Vector2(320, 180)
	var on := event != CALM and not _boss_near()
	m.set_shader_parameter("drain", 0.0 if not on else 1.0 if siren else 0.4 * dark_now() * (1.0 - clearing_now()))
	m.set_shader_parameter("sick", minf(0.8, duck.sick * 0.7) if duck.burning > 0 or duck.sick > 0.05 else 0.0)
	if not on:
		return
	var plant := sky.plant_at() if sky else Vector2(320, 180)
	m.set_shader_parameter("drain_from", Vector3(plant.x, plant.y, 860.0 * dark_now() if siren else 9999.0))
	m.set_shader_parameter("drain_back", Vector3(452.0, 208.0, 900.0 * clearing_now() if siren else 0.0))
	var under := Vector3(-999, 0, 0)
	if siren and rain_now() > 0.04 and duck.under_umbrella():
		var c := duck.canopy_center() - corner
		under = Vector3(c.x, c.y, duck.umbrella.canopy_radius())
	m.set_shader_parameter("under", under)
