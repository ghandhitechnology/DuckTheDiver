class_name CounterBox
extends Node2D
## The counter of the dead worker: a small yellow box that dangles from the handle of the umbrella on its strap.
## It clicks where something is wrong, and that is all it does.
##
## The duck always has one of these. It feels the radiation in every room, but it can only be seen and heard once
## Game.done["counter"] is set. Clicks come at random, like real ones: one every few seconds where all is well, and
## closer and closer together beside something hot, until they run into each other.

const STRAP := 7.0
const QUIET := 0.35  ## Clicks a second where nothing is wrong.
const LOUD := 46.0  ## And right beside the hottest thing there is.
const CRACKLE := 0.62  ## From this heat on, single clicks are no longer enough.

var heat := 0.0  ## 0 to 1.
var film := 0.0  ## The same without the weather: how much of it gets on the picture.
var clicks := 0  ## How many there have been, for the tests.

var duck: Duckling
var _at := Vector2.INF
var _was := Vector2.INF
var _tilt := 0.0
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _steady := AudioStreamPlayer.new()
var _needle := 0.0
var _blink := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = 9
	top_level = true
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/siren_click_%d.wav" % (i % 3))
		add_child(p)
		_players.append(p)
	_steady.stream = Game.loop("siren_crackle")
	_steady.volume_db = -80.0
	add_child(_steady)


static func carried() -> bool:
	return Game.done.has("counter")


static func hot_things(p: Vector2, tree: SceneTree) -> float:
	var h := 0.0
	for s in tree.get_nodes_in_group("hot"):
		h = maxf(h, s.heat_at(p))
	return h


## How hot it is at a place: everything in the group "hot", the smog, and the rain.
static func heat_at(p: Vector2, tree: SceneTree) -> float:
	var h := hot_things(p, tree)
	var room := tree.current_scene as SwampRoom
	if room and room.event != SwampRoom.CALM:
		var rain := room.rain_now()
		if room.siren:
			h = maxf(h, 0.2 * room.alarm_now())
			h = maxf(h, rain * (0.22 if room.under_roof(p) else 0.5))
			if room.smog_now() > 0.1:
				h = maxf(h, 0.85 * room.smog_now() * clampf(1.0 - (room.smog_y() - p.y) / 46.0, 0.0, 1.0))
		else:
			h = maxf(h, 0.16 * maxf(rain, 0.5 * room.alarm_now()))
	return clampf(h, 0.0, 1.0)


## Clicks a second at that heat.
static func rate(h: float) -> float:
	return QUIET + (LOUD - QUIET) * pow(h, 1.9)


func _physics_process(dt: float) -> void:
	heat = lerpf(heat, heat_at(duck.center(), get_tree()), 1.0 - pow(0.02, dt))
	film = lerpf(film, hot_things(duck.center(), get_tree()), 1.0 - pow(0.1, dt))
	if not carried():
		return
	_swing(dt)
	var many := rate(heat) * dt
	if randf() < 1.0 - exp(-many):
		_click()
	_needle = lerpf(_needle, heat + randf_range(-0.08, 0.08), 1.0 - pow(0.001, dt))
	_blink -= dt
	var steady := smoothstep(CRACKLE - 0.12, 1.0, heat)
	if steady > 0.01 and not _steady.playing and not Game.muted:
		_steady.play(randf() * 2.0)
	elif steady <= 0.01 and _steady.playing:
		_steady.stop()
	_steady.volume_db = -11.0 + linear_to_db(maxf(steady, 0.0001))


func _click() -> void:
	clicks += 1
	_blink = 0.05
	if Game.muted:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.volume_db = randf_range(-17.0, -11.0) - 4.0 * smoothstep(0.3, 0.8, heat)
	p.pitch_scale = randf_range(0.93, 1.08)
	p.play()


## A weight on a string. It has no idea what the duck is doing and has to come along.
func _swing(dt: float) -> void:
	var hold := duck.hand() + duck.to_world_dir(duck.umbrella.handle_end())
	if _at == Vector2.INF or _at.distance_to(hold) > 60.0:
		_at = hold + Vector2(0, STRAP)
		_was = _at
	var v := (_at - _was) * (1.0 - 1.5 * dt)
	_was = _at
	_at += v + (Vector2(0, 900.0) + Game.wind_at(_at) * 2.2) * dt * dt
	for i in 2:
		_at = hold + (_at - hold).limit_length(STRAP)
	if duck.on_floor and _at.y > duck.global_position.y - 2.0:
		_at.y = duck.global_position.y - 2.0
	_tilt = lerp_angle(_tilt, (_at - hold).angle() - PI / 2.0, 1.0 - pow(0.0001, dt))
	if absf(heat) > CRACKLE:
		_at += Vector2(randf_range(-0.2, 0.2), 0)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not carried() or _at == Vector2.INF or duck.state in [Duckling.S.DEAD, Duckling.S.REST]:
		return
	var hold := duck.hand() + duck.to_world_dir(duck.umbrella.handle_end())
	draw_line(hold, _at, Color("#2a2f2c"), 1.0)
	paint(self, _at + Vector2(0, 1.0), _tilt, _needle, _blink > 0.0)


## The box itself, hanging from its top edge.
static func paint(on: CanvasItem, at: Vector2, tilt: float, needle: float, lit: bool) -> void:
	on.draw_set_transform(at.round(), snappedf(tilt, 0.2))
	on.draw_rect(Rect2(-4, -1, 8, 7), Color("#1b1c18"))
	on.draw_rect(Rect2(-3, 0, 6, 5), Color("#d9a92e"))
	on.draw_rect(Rect2(-3, 0, 6, 1), Color("#f6d468"))
	on.draw_rect(Rect2(-2, 1, 4, 2), Color("#efe9d2"))
	on.draw_rect(Rect2(-2 + roundf(clampf(needle, 0.0, 1.0) * 3.0), 1, 1, 2), Color("#a5282c"))
	on.draw_rect(Rect2(1, 4, 1, 1), Color("#ff6a3c") if lit else Color("#6b4a1c"))
	on.draw_set_transform(Vector2.ZERO, 0.0)
