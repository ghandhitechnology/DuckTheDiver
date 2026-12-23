class_name SchoolRoom
extends CityRoom
## The school. Nothing lives here and nothing sings here. The wind stays outside, water drips, and
## now and then the bell moves.

const INDOORS := [["school_lap", -19.0, 0.6, 0.9], ["drip", -13.0, 0.6, 1.1], ["creak", -22.0, 0.7, 1.1], ["school_paper", -23.0, 0.7, 0.9]]

@onready var window: SchoolView = get_node_or_null("View")


func _ready() -> void:
	super()
	Game.echo(0.2, 0.7)
	music.stream = Game.loop("school_wind")
	music.volume_db = -11.0
	if not Game.muted:
		music.play()


## At the window the picture comes to rest on what is out there.
func _wanted() -> Vector2:
	var at := super()
	if window == null or window.gaze <= 0.0:
		return at
	return at.lerp(window.middle() + Vector2(0, 34.0), smoothstep(0.0, 1.0, window.gaze) * 0.85)


func _weather(dt: float) -> void:
	_heard_in -= dt
	if _heard_in < 0.0 and duck.hp > 0:
		_heard_in = randf_range(5.0, 13.0)
		var s: Array = INDOORS.pick_random()
		Game.sfx_at(s[0], duck.global_position + Vector2((1.0 if randf() < 0.5 else -1.0) * randf_range(160, 420), randf_range(-120, 40)), s[1], 0.0, randf_range(s[2], s[3]))


## Only dust in here, and it hardly moves.
func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	for m in _motes:
		var p := Vector2(fposmod(m.p.x - corner.x * 0.85 * m.d + sin(_shake_t * 0.2 + m.w) * 10.0, 640.0),
				fposmod(m.p.y - corner.y * 0.85 * m.d + sin(_shake_t * 0.3 + m.w) * 8.0 + _shake_t * 1.6 * m.d, 360.0))
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.2 else 2.0)), Color(1.0, 0.86, 0.68, 0.1 + 0.2 * absf(sin(_shake_t * 0.5 + m.w))))
