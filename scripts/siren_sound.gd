class_name SirenSound
extends Node
## What the siren sounds like, outside and inside. Every loop is only there while there is something to hear.
##
## Two sirens: an old hand-cranked one far away at the plant, and four seconds later a nearer one on the roof
## of the pump house, that somebody still winds or nobody does. Indoors all of it comes through the walls.

const FAR_AT := 0.0
const NEAR_AT := 2.6
const FROGS := ["siren_frog", "siren_frog", "siren_cricket", "siren_cricket", "siren_frog_low"]

var room: SwampRoom

var _loops := {}
var _call := AudioStreamPlayer.new()
var _answer := AudioStreamPlayer.new()
var _was := -1
var _frog := 1.0
var _flown := false
var _hiss := 0.0
var _inside := 0.0


func _ready() -> void:
	for l: String in ["siren_rain", "siren_roof", "siren_drum", "siren_smog"]:
		var p := AudioStreamPlayer.new()
		p.stream = Game.loop(l)
		p.volume_db = -80.0
		add_child(p)
		_loops[l] = p
	add_child(_call)
	add_child(_answer)
	_inside = 0.0 if room.siren else 1.0


func _play(l: String, much: float, loud: float, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _loops[l]
	p.volume_db = loud + linear_to_db(maxf(much, 0.0001))
	p.pitch_scale = pitch
	if much > 0.01 and not p.playing and not Game.muted:
		p.play(randf() * 3.0)
	elif much <= 0.01 and p.playing:
		p.stop()


## Walking into a room in the middle of it, the siren is already sounding.
func _wail(p: AudioStreamPlayer, file: String, from: float, loud: float) -> void:
	if Game.muted:
		return
	p.stream = load(Game.SOUND_DIR + file + ".wav")
	p.volume_db = loud
	if from < p.stream.get_length():
		p.play(maxf(0.0, from))


func step(dt: float) -> void:
	var t := room.event_t
	if room.event != _was:
		if room.event == SwampRoom.CALM:
			_call.stop()
			_answer.stop()
		_was = room.event
		_flown = false
		_frog = 0.6
		if room.event == SwampRoom.WARNING or (room.event == SwampRoom.RAIN and t < 6.0 and not _call.playing):
			var since := t + (SirenClock.WARNING if room.event == SwampRoom.RAIN else 0.0)
			_wail(_call, "siren_far" if room.siren else "siren_wall", since, -4.0 if room.siren else -5.0)
			_answer.stop()
	if room.event == SwampRoom.WARNING:
		if t > NEAR_AT and not _answer.playing and t < NEAR_AT + 3.0 and room.siren:
			_wail(_answer, "siren_near", t - NEAR_AT, -3.0)
		if room.siren and not _flown and t > 1.0 and t < 3.0:
			_flown = true
			Game.sfx("siren_birds", -3.0, 0.05)
	var roofed := 0.0 if room.siren else 1.0
	if room.siren and room.event != SwampRoom.CALM and room.under_roof(room.duck.center()):
		roofed = 0.75
	_inside = move_toward(_inside, roofed, dt * 2.5)
	var rain := room.rain_now()
	var hush := 0.35 if room.asleep else 1.0
	var duck := room.duck
	var drum := rain * (1.0 if duck.under_umbrella() and roofed < 0.5 else 0.0)
	_play("siren_rain", rain * (1.0 - _inside) * hush * (0.72 if drum > 0.0 else 1.0), -5.0)
	_play("siren_roof", rain * _inside * hush, -5.0 if room.siren else -8.0)
	_play("siren_drum", drum, -3.0, 0.97 + 0.05 * sin(t * 0.8))
	_play("siren_smog", room.smog_now() * (1.0 if room.siren else 0.0) * (1.0 if duck.burning == 2 else 0.5) * hush, -14.0)
	if room.siren and rain > 0.4 and duck.burning == 1:
		_hiss -= dt
		if _hiss < 0.0:
			_hiss = randf_range(0.12, 0.35)
			Game.sfx("siren_hiss", -12.0, 0.2)
	# One frog, then another, and then all of them.
	if room.event == SwampRoom.OVER or (room.event == SwampRoom.CALM and SirenClock.after < 9.0):
		if room.event == SwampRoom.CALM or t > 2.6:
			_frog -= dt
			if _frog < 0.0:
				var late := t if room.event == SwampRoom.OVER else 10.0
				_frog = randf_range(0.5, 1.1) * lerpf(2.0, 0.45, clampf((late - 2.6) / 7.0, 0.0, 1.0))
				var f: String = FROGS.pick_random()
				Game.sfx_at(f, duck.global_position + Vector2((1.0 if randf() < 0.5 else -1.0) * randf_range(120, 430), randf_range(-20, 40)), -9.0 if room.siren else -20.0, 0.12)
