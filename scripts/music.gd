extends Node
## Everything the orchestra plays. Always loaded, as "Music". The scores are in tools/music.
##
## A room says which piece belongs to it, and the music fades over from the last room, or simply goes
## on if it is the same piece. A boss brings its own: a beginning for its entrance, a piece for each
## half of the fight, and an ending.
##
## How it stays musical: a beginning or a turn already has the first notes of the next piece in it, and
## the next piece is started early, silent, so that both run together to the sample. Then one fades
## into the other while they play the same notes, and nobody can hear where that was.
##
## How it stays tidy: there is one list of players (Deck). Every change first sends all of them to
## silence and then names the ones that may sound, so nothing can be left over.

const DIR := "res://music/"
## Loudness, and what the change to the next piece needs to know. tools/music prints these lines.
##   joint   seconds after which the next piece begins, under the last ringing of this one
##   more    there is a second file (_more) with drums and voices for when the fight gets hot
##   leave   how many seconds before its end the room's own music comes back
##   clock   runs together with the radio in the city, whatever room you are in
##   over    a short sound on top of everything, which changes nothing else
const PIECES := {
	"heron_start": {"bpm": 126, "beats": 4, "loop": false, "joint": 3.8395},
	"heron_1": {"bpm": 126, "beats": 4, "loop": true, "more": true},
	"heron_turn": {"bpm": 168, "beats": 4, "loop": false, "joint": 4.3157},
	"heron_2": {"bpm": 168, "beats": 4, "loop": true},
	"heron_won": {"loop": false, "leave": 2.5},
	"good_boy_start": {"bpm": 96.774, "beats": 3, "loop": false, "joint": 5.6100},
	"good_boy_1": {"bpm": 96.774, "beats": 3, "loop": true, "more": true},
	"good_boy_turn": {"bpm": 96.774, "beats": 3, "loop": false, "joint": 5.6100},
	"good_boy_2": {"bpm": 193.548, "beats": 3, "loop": true},
	"good_boy_won": {"loop": false, "leave": 2.5},
	"grown": {"loop": false, "leave": 1.5},
	"hatch": {"loop": false, "leave": 3.5, "db": 2.0},
	"black_rain": {"bpm": 72, "beats": 4, "loop": true, "db": 2.0},
	"drowned": {"bpm": 80, "beats": 3, "loop": true, "db": 2.0},
	"title": {"bpm": 76, "beats": 3, "loop": true, "db": 2.0},
	"quiet_mud": {"bpm": 72, "beats": 3, "loop": true, "db": 2.0},
	"long_throat": {"bpm": 60, "beats": 4, "loop": true, "db": 2.0},
	"empty_windows": {"bpm": 96.7742, "beats": 3, "loop": true, "db": 2.0, "clock": true},
	"empty_inside": {"bpm": 96.7742, "beats": 3, "loop": true, "db": 2.0, "clock": true},
	"high_lines": {"bpm": 96.7742, "beats": 3, "loop": true, "db": 2.0, "clock": true},
	"last_stop": {"bpm": 96.7742, "beats": 3, "loop": true, "db": 2.0, "clock": true},
	"after_rain": {"bpm": 84, "beats": 3, "loop": true, "db": 2.0},
	"place": {"bpm": 60, "beats": 3, "loop": false, "over": true},
}
## What a boss plays. Pieces that do not exist yet are skipped.
##   start   once, when it wakes   |  first, second   loops   |  turn   once, over the change   |  won   once
const BOSSES := {
	"heron": {"start": "heron_start", "first": "heron_1", "turn": "heron_turn", "second": "heron_2", "won": "heron_won"},
	"good_boy": {"start": "good_boy_start", "first": "good_boy_1", "turn": "good_boy_turn", "second": "good_boy_2", "won": "good_boy_won"},
}

const SILENT := -60.0
const EARLY := 1.2  ## The next piece starts this many seconds before it is heard.
const SHARED := Vector2(0.2, 0.5)  ## A beginning holds this much of the next piece: whole until x, gone at y.
const BREATH := 0.03  ## Every beginning, turn and ending has this much silence before its first beat.
const AHEAD := 128.0 / 44100.0  ## Godot reads this much of a file before it plays it, and counts it as played.
const OPEN := 20000.0  ## Hz. The filter lets everything through.

var place := ""  ## The piece that belongs to this room.
var playing := ""  ## The piece you hear now, or the last one to begin.
var fight := ""  ## The boss that is being fought.
var half := 0
var volume := 0.0  ## dB on top of everything, for quiet moments.
var heat := 0.0  ## 0 to 1: how much of the second file you hear. Follows the duck's flow and the boss's balance.

var _decks: Array[Deck] = []
var _held := {}  ## Pieces that are kept loaded, so that a fight never starts with a hiccup.
var _waiting: Deck  ## The turn waits until this loop has come to _turn_at.
var _turn_at := 0.0
var _turn_ready: AudioStream
var _hush := 0.0  ## Seconds left of being quieter, for a hit or a whisper.
var _hush_db := 0.0
var _bus := 0
var _filter := AudioEffectLowPassFilter.new()
var _cutoff := OPEN
var _radio_db := 0.0
var _scene: Node
## The city's own time, in seconds. The radio, the howl and every piece with "clock" follow it. It is real
## time: it doesn't stop in the pause menu, and slow motion doesn't slow it down, because sound doesn't either.
var _city := 0.0
var _asked := false  ## A room has named its music since the last frame.


## One player with one piece. In a muted game it only pretends: its own clock runs, and nothing sounds.
class Deck:
	var player: AudioStreamPlayer
	var piece := ""
	var gain := 0.0  ## How loud it is, 0 to 1, and where that is going.
	var goal := 0.0
	var speed := 1.0
	var db := 0.0
	var length := 0.0
	var loops := false
	var joint := -1.0
	var leave := -1.0
	var next := ""  ## What follows at the joint, and the deck that already plays it in silence.
	var follower: Deck
	var ready: AudioStream  ## The next piece, loaded in time.
	var tied := false  ## This deck is such a follower.
	var layers: AudioStreamSynchronized
	var dry := false
	var clock := 0.0

	func on() -> bool:
		return piece != ""

	func at() -> float:
		return clock if dry or not player.playing else player.get_playback_position() - AHEAD

	func stop() -> void:
		player.stop()
		player.stream = null
		piece = ""
		next = ""
		follower = null
		ready = null
		layers = null
		tied = false
		gain = 0.0
		goal = 0.0

	func fade(to: float, seconds: float) -> void:
		goal = to
		speed = 1.0 / maxf(seconds, 0.001)

	func start(from: float) -> void:
		clock = from
		if not dry:
			player.play(from)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100  # After the room, so that it hears about changes in the same frame.
	AudioServer.add_bus()
	_bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(_bus, "Music")
	_filter.db = AudioEffectFilter.FILTER_12DB
	_filter.resonance = 0.4
	AudioServer.add_bus_effect(_bus, _filter)
	AudioServer.set_bus_effect_enabled(_bus, 0, false)
	for i in 6:
		var d := Deck.new()
		d.player = AudioStreamPlayer.new()
		d.player.bus = "Music"
		d.player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # A browser would unpack all of it first.
		add_child(d.player)
		_decks.append(d)


static func exists(piece: String) -> bool:
	return piece != "" and ResourceLoader.exists(DIR + piece + ".ogg")


## Every room calls this. "" is silence, which is a choice too. The siren of the swamp calls it as well, first
## with "", then with its own loop, then with what the room had: whatever comes back while it still rings goes
## on where it was, so walking into the next room in the middle of it can't be heard.
func enter(piece: String, seconds := 3.0) -> void:
	_asked = true
	place = piece
	_calm()
	_room_music(seconds)


func boss(id: String) -> void:
	if not BOSSES.has(id):
		return
	_calm()
	fight = id
	half = 1
	heat = 0.0
	var b: Dictionary = BOSSES[id]
	_all_quiet(0.4)
	var d := _begin(b.start, 1.0, 0.0)
	if d:
		_follow_with(d, b.first)
	else:
		_begin(b.first, 1.0, 0.05)


## The second half begins. It waits for the next bar if that is close, else for the next beat: the
## change never stumbles, and never comes long after the scream.
func turn() -> void:
	if fight == "" or half != 1:
		return
	half = 2
	_waiting = null
	for d in _decks:
		if d.on() and d.piece == playing and d.loops and not d.tied:
			_waiting = d
	if _waiting == null:  # Beaten half to death before its music had begun.
		_start_turn(0.0)
		return
	_turn_ready = _stream(BOSSES[fight].turn)
	var p: Dictionary = PIECES.get(playing, {})
	var beat: float = 60.0 / p.get("bpm", 120.0)
	var bar: float = beat * p.get("beats", 4)
	var here := _waiting.at()
	var left := bar - fposmod(here, bar)
	_turn_at = here + (left if left < 0.9 else beat - fposmod(here, beat))


func won() -> void:
	if fight == "":
		return
	var b: Dictionary = BOSSES[fight]
	_calm()
	_all_quiet(0.5)
	if not _begin(b.won, 1.0, 0.0):
		_room_music(5.0)


## The duck died, or left: back to the room's own music.
func lost() -> void:
	if fight != "":
		_calm()
		_room_music(3.0)


## One piece over everything, once, and then the room's own music again. For growing up.
func moment(piece: String) -> void:
	if fight != "" or not exists(piece):
		return
	_all_quiet(1.5)
	_begin(piece, 1.0, 0.0)


## A short sound on top, such as the one for a place's name.
func chime(piece: String) -> void:
	var was := playing
	_begin(piece, 1.0, 0.0)
	playing = was


## Where the radio's waltz is right now, in seconds since the city's music began.
func city_time() -> float:
	return _city


## Quieter for a moment, so that something else can be heard.
func hush(seconds: float, db := -12.0) -> void:
	_hush = maxf(_hush, seconds)
	_hush_db = db


## The pieces that can be heard now, or are on their way in. For the tests.
func sounding() -> Array[String]:
	var out: Array[String] = []
	for d in _decks:
		if d.on() and d.goal > 0.0:
			out.append(d.piece)
	return out


# --------------------------------------------------------------------------- playing

## The fight is over, or a new one starts: nothing that was planned may happen any more.
func _calm() -> void:
	fight = ""
	half = 0
	_waiting = null
	_turn_ready = null
	for d in _decks:
		d.next = ""
		d.follower = null
		if d.tied:  # It was never heard.
			d.stop()


func _all_quiet(seconds: float) -> void:
	for d in _decks:
		if d.on() and not PIECES.get(d.piece, {}).get("over", false):
			d.next = ""
			d.follower = null
			if d.tied:
				d.stop()
			else:
				d.fade(0.0, seconds)
	playing = ""


## Fades over to what belongs to the room. If it is still fading out from before, it just comes back.
func _room_music(seconds: float) -> void:
	var back: Deck
	for d in _decks:
		if d.on() and d.loops and d.piece == place and not d.tied:
			back = d
	_all_quiet(seconds)
	if back:
		back.fade(1.0, seconds * 0.5)
		playing = place
	else:
		_begin(place, 0.0, seconds)


## Starts a piece on a free deck. Returns null if there is no such piece.
func _begin(piece: String, gain: float, seconds: float, from := 0.0, s: AudioStream = null) -> Deck:
	if s == null:
		s = _stream(piece)
	if s == null:
		return null
	var d := _decks[0]
	for other in _decks:
		if not other.on():
			d = other
			break
		if not other.tied and (d.tied or other.gain < d.gain):
			d = other
	d.stop()
	var p: Dictionary = PIECES.get(piece, {})
	d.dry = Game.muted
	d.piece = piece
	d.length = s.get_length()
	d.loops = p.get("loop", true)
	d.db = p.get("db", 0.0)
	d.joint = p.get("joint", -1.0)
	d.leave = p.get("leave", -1.0)
	d.layers = s as AudioStreamSynchronized
	d.gain = gain
	d.fade(1.0, seconds)
	if p.get("clock", false):  # Runs together with the radio in the city, wherever you are.
		from = _city
	d.player.stream = s
	_loudness(d)
	d.start(fposmod(from, d.length) if d.loops else from)
	if d.goal > 0.0:
		playing = piece
	return d


func _stream(piece: String) -> AudioStream:
	var file: AudioStreamOggVorbis = load(DIR + piece + ".ogg") if exists(piece) else null
	if file == null:
		return null
	var p: Dictionary = PIECES.get(piece, {})
	var s: AudioStreamOggVorbis = file.duplicate()
	s.loop = p.get("loop", true)
	if not p.get("more", false) or not exists(piece + "_more"):
		return s
	var more: AudioStreamOggVorbis = load(DIR + piece + "_more.ogg").duplicate()
	more.loop = s.loop
	var both := AudioStreamSynchronized.new()
	both.stream_count = 2
	both.set_sync_stream(0, s)
	both.set_sync_stream(1, more)
	both.set_sync_stream_volume(1, SILENT)
	return both


func _follow_with(d: Deck, piece: String) -> void:
	d.ready = _stream(piece)
	d.next = piece if d.ready else ""
	if d.joint < 0.0:
		d.joint = d.length


## The next piece is started before anybody can hear it, at the place where it meets the joint. The
## sound must not move on while two places are compared, so AudioServer is locked around this.
func _lead_over(d: Deck) -> void:
	var here := d.at()
	if d.follower == null:
		if here < d.joint - EARLY:
			return
		var was := playing
		d.follower = _begin(d.next, 0.0, 1.0, here - d.joint, d.ready)
		playing = was
		if d.follower == null:
			d.next = ""
			return
		d.follower.tied = true
		d.follower.goal = 0.0
		return
	var f := d.follower
	var past := here - d.joint
	if past < SHARED.x * 0.5:  # Still silent, so there is time to put it right.
		var apart := wrapf(f.at() - past, -f.length * 0.5, f.length * 0.5)
		if absf(apart) > 0.002:
			f.start(fposmod(past, f.length))
	elif past >= SHARED.x:
		f.gain = clampf((past - SHARED.x) / (SHARED.y - SHARED.x), 0.0, 1.0)
		f.goal = 1.0
		playing = f.piece
		if past >= SHARED.y:
			f.tied = false
			d.next = ""
			d.follower = null


## from skips some of the breath before the first beat, so that the beat falls exactly on the old piece's.
func _start_turn(from: float) -> void:
	_waiting = null
	var b: Dictionary = BOSSES[fight]
	_all_quiet(0.12)
	var d := _begin(b.turn, 1.0, 0.0, from, _turn_ready)
	_turn_ready = null
	if d:
		_follow_with(d, b.second)
	else:
		_begin(b.second, 0.0, 0.3)


func _loudness(d: Deck) -> void:
	d.player.volume_db = d.db + maxf(-80.0, linear_to_db(maxf(d.gain, 0.0001)))


func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)  # Slow motion never bends the music.
	_city += real
	for d in _decks:  # What is really heard is always right. The clock follows it.
		if d.on() and not d.dry and d.player.playing and d.goal > 0.0 and PIECES.get(d.piece, {}).get("clock", false) and d.at() > 0.2:
			_city += wrapf(d.at() - fposmod(_city, d.length), -d.length * 0.5, d.length * 0.5) * minf(1.0, real * 4.0)
			break
	_watch_scene()
	_hush = maxf(0.0, _hush - real)
	if _waiting:
		AudioServer.lock()
		var left := wrapf(_turn_at - _waiting.at(), -_waiting.length * 0.5, _waiting.length * 0.5)
		if left <= BREATH:
			_start_turn(clampf(BREATH - left, 0.0, BREATH))
		AudioServer.unlock()
	for d in _decks:
		if d.on() and d.dry:
			d.clock = fposmod(d.clock + real, d.length) if d.loops else d.clock + real
	for d in _decks:
		if not d.on():
			continue
		if d.next != "":
			AudioServer.lock()
			_lead_over(d)
			AudioServer.unlock()
		if not d.tied:
			d.gain = move_toward(d.gain, d.goal, d.speed * real)
		_loudness(d)
		if d.layers:
			d.layers.set_sync_stream_volume(1, maxf(SILENT, linear_to_db(maxf(heat, 0.0001))))
		var over := not d.loops and (d.at() >= d.length if d.dry else not d.player.playing)
		if d.leave >= 0.0 and d.goal > 0.0 and d.at() > d.length - d.leave:
			d.leave = -1.0
			if fight == "":
				_all_quiet(4.0)
				_begin(place, 0.0, 4.0)
				d.fade(1.0, 1.0)  # It has its own last breath.
				playing = place if exists(place) else ""
		if over or (d.gain <= 0.0 and d.goal <= 0.0 and not d.tied):
			if playing == d.piece and over:
				playing = ""
			d.stop()
	_listen(real)


## The title screen has its own sound, and anything else that is not a room and asks for nothing is quiet.
func _watch_scene() -> void:
	var scene := get_tree().current_scene
	if scene != _scene and scene != null:
		_scene = scene
		if not _asked and not scene is Room:
			enter("")
		elif scene is Room:
			_hold.call_deferred(scene)
	_asked = false


## Loads what the boss of this room will need, and lets go of the last one's.
func _hold(room: Node) -> void:
	_held.clear()
	if Game.muted or not is_instance_valid(room) or room.get("boss") == null:
		return
	for piece: String in BOSSES.get(room.boss.id, {}).values():
		for file: String in [piece, piece + "_more"]:
			if exists(file):
				_held[file] = load(DIR + file + ".ogg")


## Follows the fight: hotter with every good move, muffled when the duck is nearly gone or everything
## holds its breath for the last blow, and quieter behind the pause menu.
func _listen(real: float) -> void:
	var duck := Game.player if is_instance_valid(Game.player) and Game.player.is_inside_tree() else null
	var room := get_tree().current_scene
	var want_heat := 0.0
	var cut := OPEN
	var db := volume + (_hush_db if _hush > 0.0 else 0.0)
	if fight != "" and duck:
		want_heat = smoothstep(0.2, 0.75, duck.flow)
		var foe: Variant = room.get("boss") if room else null
		if is_instance_valid(foe) and "poise" in foe and "max_poise" in foe:
			want_heat = maxf(want_heat, smoothstep(0.4, 0.85, 1.0 - foe.poise / maxf(1.0, foe.max_poise)))
	if duck and duck.is_physics_processing() and room is Room:
		if duck.hp <= 0:
			cut = 480.0
			db -= 6.0
		elif duck.state == Duckling.S.FINISH:
			cut = 750.0
			db -= 2.0
		elif duck.hp == 1:
			cut = 2300.0 if fight != "" else 4200.0
	if get_tree().paused:
		cut = minf(cut, 1500.0)
		db -= 7.0
	heat = move_toward(heat, want_heat, real * (0.9 if want_heat > heat else 0.22))
	# Down fast, up slowly. In steps of tones, because that is how it is heard.
	_cutoff = _cutoff * pow(cut / _cutoff, 1.0 - pow(0.002 if cut < _cutoff else 0.08, real))
	_filter.cutoff_hz = _cutoff
	AudioServer.set_bus_effect_enabled(_bus, 0, _cutoff < OPEN * 0.9)
	AudioServer.set_bus_volume_db(_bus, lerpf(AudioServer.get_bus_volume_db(_bus), db, 1.0 - pow(0.01, real)))
	_radio(real)


## The city's radio and the howl would play against the boss's own waltz, so they wait. The howl never
## comes back after he has been found.
func _radio(real: float) -> void:
	var busy := fight != ""
	for d in _decks:
		busy = busy or (d.on() and not d.loops and d.goal > 0.0 and not PIECES.get(d.piece, {}).get("over", false))
	_radio_db = move_toward(_radio_db, SILENT if busy else 0.0, real * (120.0 if busy else 24.0))
	for i in 2:
		var bus := AudioServer.get_bus_index("Song%d" % i)
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, SILENT if i == 1 and Game.done.has("good_boy") else _radio_db - (9.0 if get_tree().paused else 0.0))
