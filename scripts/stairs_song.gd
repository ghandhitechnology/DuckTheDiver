class_name StairsSong
extends Song
## The radio, heard in the stairwell of its own house. Every floor you climb there is one ceiling less
## in the way, so it gets louder and you begin to hear the high notes. The howl still comes from outside.

const NEAR := 90.0  ## Right at the door.
const FAR := 1000.0  ## Down in the hall.


func _ready() -> void:
	super()
	if not _voices.is_empty():
		_voices[0].max_distance = 2100.0
		_voices[0].attenuation = 2.4


func _process(dt: float) -> void:
	super(dt)
	if _voices.is_empty() or Game.player == null:
		return
	var f := smoothstep(NEAR, FAR, _voices[0].global_position.distance_to(Game.player.global_position))
	_walls[0].cutoff_hz = 5200.0 * pow(480.0 / 5200.0, f)
