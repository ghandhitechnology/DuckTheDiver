extends Node
## Everything the orchestra plays. Always loaded, as "Music". The scores are in tools/music.
##
## A room says which piece belongs to it, and the music fades over from the last room, or simply goes
## on if it is the same piece. A boss brings its own: a beginning for its entrance, a piece for each
## half of the fight, and an ending. Changes in a fight happen on the beat.

const DIR := "res://music/"
## Loudness, and what the change to the next piece needs to know. tools/music prints these lines.
const PIECES := {
}
## What a boss plays. Pieces that do not exist yet are skipped.
##   start   once, when it wakes   |  first, second   loops   |  turn   once, over the change   |  won   once
const BOSSES := {
	"heron": {"start": "heron_start", "first": "heron_1", "turn": "heron_turn", "second": "heron_2", "won": "heron_won"},
	"good_boy": {"start": "good_boy_start", "first": "good_boy_1", "turn": "good_boy_turn", "second": "good_boy_2", "won": "good_boy_won"},
}

var place := ""  ## The piece that belongs to this room.
var playing := ""
var fight := ""  ## The boss that is being fought.
var half := 0
var volume := 0.0  ## dB on top of everything, for quiet moments.

var _voices: Array[AudioStreamPlayer] = []
var _goal: Array[float] = []
var _speed: Array[float] = []
var _now := 0
var _over := AudioStreamPlayer.new()  ## Beginnings, turns and endings, on top of the loops.
var _hush := 0.0  ## Seconds left of being quieter, for a hit or a whisper.
var _hush_db := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	for i in 3:
		var v := AudioStreamPlayer.new()
		v.bus = "Music"
		v.volume_db = -80.0
		add_child(v)
		_voices.append(v)
		_goal.append(-80.0)
		_speed.append(20.0)
	_over.bus = "Music"
	add_child(_over)


static func exists(piece: String) -> bool:
	return piece != "" and ResourceLoader.exists(DIR + piece + ".ogg")


## Every room calls this. "" is silence, which is a choice too.
func enter(piece: String) -> void:
	place = piece
	fight = ""
	half = 0
	_cross(piece, 3.0)


func boss(id: String) -> void:
	if not BOSSES.has(id):
		return
	fight = id
	half = 1
	var b: Dictionary = BOSSES[id]
	_cross("", 0.4)
	var wait := 0.0
	if _once(b.start):
		wait = _over.stream.get_length() - 0.02
	_later(wait, func(): if fight == id and half == 1: _cross(b.first, 0.05))


## The second half begins. It waits for the next bar, so the change never stumbles.
func turn() -> void:
	if fight == "" or half != 1:
		return
	half = 2
	var id := fight
	var b: Dictionary = BOSSES[id]
	_later(_to_next_bar(), func():
		if fight != id:
			return
		if _once(b.turn):
			_cross("", 0.15)
			_later(_over.stream.get_length() - 0.02, func(): if fight == id: _cross(b.second, 0.05))
		else:
			_cross(b.second, 0.3))


func won() -> void:
	if fight == "":
		return
	var b: Dictionary = BOSSES[fight]
	fight = ""
	_cross("", 0.6)
	var wait := 4.0
	if _once(b.won):
		wait = _over.stream.get_length() + 1.0
	_later(wait, func(): if fight == "" and playing == "": _cross(place, 5.0))


## The duck died, or left: back to the room's own music.
func lost() -> void:
	if fight != "":
		fight = ""
		_over.stop()
		_cross(place, 3.0)


## Quieter for a moment, so that something else can be heard.
func hush(seconds: float, db := -12.0) -> void:
	_hush = maxf(_hush, seconds)
	_hush_db = db


# --------------------------------------------------------------------------- playing

func _cross(piece: String, seconds: float) -> void:
	if piece == playing and piece != "":
		return
	_goal[_now] = -80.0
	_speed[_now] = 60.0 / maxf(seconds, 0.01)
	playing = piece if exists(piece) and not Game.muted else ""
	if playing == "":
		return
	_now = (_now + 1) % _voices.size()
	var v := _voices[_now]
	var s: AudioStreamOggVorbis = load(DIR + piece + ".ogg").duplicate()
	s.loop = PIECES.get(piece, {}).get("loop", true)
	v.stream = s
	_goal[_now] = PIECES.get(piece, {}).get("db", 0.0)
	_speed[_now] = 60.0 / maxf(seconds, 0.01)
	v.volume_db = _goal[_now] if seconds < 0.2 else -50.0
	# Pieces with "clock" run together with the radio in the city, wherever you are.
	v.play(fposmod(Game.minutes * 60.0, s.get_length()) if PIECES.get(piece, {}).get("clock", false) else 0.0)


func _once(piece: String) -> bool:
	if not exists(piece) or Game.muted:
		return false
	_over.stream = load(DIR + piece + ".ogg")
	_over.volume_db = PIECES.get(piece, {}).get("db", 0.0)
	_over.play()
	return true


func _to_next_bar() -> float:
	var p: Dictionary = PIECES.get(playing, {})
	if not p.has("bpm") or not _voices[_now].playing:
		return 0.0
	var bar: float = 60.0 / p.bpm * p.beats
	return bar - fmod(_voices[_now].get_playback_position() + AudioServer.get_time_since_last_mix(), bar)


## In real time: slow motion never bends the music.
func _later(seconds: float, what: Callable) -> void:
	if seconds <= 0.02:
		what.call()
	else:
		get_tree().create_timer(seconds, true, false, true).timeout.connect(what)


func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	_hush = maxf(0.0, _hush - real)
	for i in _voices.size():
		var v := _voices[i]
		if not v.playing:
			continue
		v.volume_db = move_toward(v.volume_db, _goal[i], _speed[i] * real)
		if v.volume_db <= -60.0 and _goal[i] <= -80.0:
			v.stop()
	var bus := AudioServer.get_bus_index("Music")
	var want := volume + (_hush_db if _hush > 0.0 else 0.0) + (-7.0 if get_tree().paused else 0.0)
	AudioServer.set_bus_volume_db(bus, lerpf(AudioServer.get_bus_volume_db(bus), want, 1.0 - pow(0.01, real)))
