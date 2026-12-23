class_name Song
extends Node2D
## Two halves of one song. A radio plays a waltz with gaps in it, and from the other end of the city
## something answers in exactly those gaps. Both start on the same frame and are equally long.
##
## The radio is where this node stands. The further away you are, the more walls it comes through.

@export var howl_from := Vector2(1900, 380)  ## Seen from here.
@export var radio_db := 2.0
@export var howl_db := 1.0
@export_range(0.05, 1.0) var muffle := 1.0  ## Below 1 there is a thick wall between you and the street.

var _voices: Array[AudioStreamPlayer2D] = []
var _walls: Array[AudioEffectLowPassFilter] = []


func _ready() -> void:
	if Game.muted:
		return
	process_mode = Node.PROCESS_MODE_ALWAYS  # Nobody can pause a radio. It only gets quieter.
	for v: Array in [["radio_waltz", Vector2.ZERO, 4300.0, 1.5, radio_db], ["howl", howl_from, 7600.0, 2.0, howl_db]]:
		var bus := "Song%d" % _voices.size()
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectLowPassFilter.new())
		_walls.append(AudioServer.get_bus_effect(AudioServer.get_bus_index(bus), 0))
		var p := AudioStreamPlayer2D.new()
		p.stream = Game.loop(v[0])
		p.position = v[1]
		p.max_distance = v[2]
		p.attenuation = v[3]
		p.volume_db = v[4]
		p.panning_strength = 0.6
		p.bus = bus
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # Or a browser would leave out the walls.
		add_child(p)
		_voices.append(p)
	if Game.done.has("good_boy"):  # He is home. Nobody has to call for anybody any more.
		_voices[0].volume_db = -80.0
		_voices[1].volume_db = -80.0
	for p in _voices:  # Goes on where it was in the last room.
		p.play(fposmod(Music.city_time(), _voices[0].stream.get_length()))


func _process(_dt: float) -> void:
	if _voices.is_empty() or Game.player == null:
		return
	for i in 2:
		var far := _voices[i].global_position.distance_to(Game.player.global_position)
		_walls[i].cutoff_hz = lerpf(6500.0, 620.0, smoothstep(120.0, 2600.0 if i == 0 else 5200.0, far)) * muffle
