class_name CityRoom
extends Room
## A street in Empty Windows: dusk, falling leaves, and houses that make small noises to themselves.

const FORE := preload("res://art/city_fore.png")
## Things you hear and never see: name, loudness, lowest and highest pitch.
const UNSEEN := [["creak", -17.0, 0.6, 0.9], ["creak", -19.0, 1.0, 1.4], ["clank", -25.0, 0.3, 0.5], ["drip", -16.0, 0.7, 1.1],
	["cloth", -15.0, 0.6, 0.9], ["tink", -24.0, 0.5, 0.8]]

var _heard_in := 6.0
var _falling: Array[Dictionary] = []


func _ready() -> void:
	super()
	Game.echo(0.1, 0.6)
	music.stream = Game.loop("street_wind")
	music.volume_db = -15.0
	if not Game.muted:
		music.play()
	for i in 26:
		_falling.append({"p": Vector2(randf() * 700, randf() * 420), "d": randf_range(0.7, 1.5), "w": randf() * 9.0, "c": Litter.TONES[i % 5]})


func _weather(dt: float) -> void:
	_heard_in -= dt
	if _heard_in < 0.0 and duck.hp > 0:
		_heard_in = randf_range(4.0, 11.0)
		var s: Array = UNSEEN.pick_random()
		Game.sfx_at(s[0], duck.global_position + Vector2((1.0 if randf() < 0.5 else -1.0) * randf_range(220, 460), randf_range(-160, 20)), s[1], 0.0, randf_range(s[2], s[3]))


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	for i in 3:  # The last sun comes in low, along the street.
		var y := 70.0 + i * 66.0 + sin(_shake_t * 0.11 + i * 2.0) * 14.0 - fposmod(corner.y * 0.1, 40.0)
		front.draw_colored_polygon(PackedVector2Array([corner + Vector2(640, y - 60), corner + Vector2(640, y - 34), corner + Vector2(0, y + 46), corner + Vector2(0, y - 6)]),
				Color(1.0, 0.76, 0.58, 0.022 + 0.012 * sin(_shake_t * 0.4 + i * 1.9)))
	for m in _motes:
		var p := Vector2(fposmod(m.p.x - corner.x * 0.75 * m.d - _shake_t * 6.0 * m.d, 640.0),
				fposmod(m.p.y - corner.y * 0.75 * m.d + sin(_shake_t * 0.7 + m.w) * 9.0 + _shake_t * 2.0, 360.0))
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.15 else 2.0)), Color(1.0, 0.88, 0.78, 0.14 + 0.2 * absf(sin(_shake_t * 0.9 + m.w))))
	for l in _falling:
		var p := Vector2(fposmod(l.p.x - corner.x * l.d - _shake_t * 15.0 * l.d + sin(_shake_t * 1.1 + l.w) * 16.0, 700.0) - 30.0,
				fposmod(l.p.y - corner.y * l.d + _shake_t * 24.0 * l.d, 420.0) - 30.0)
		var turn: Vector2 = Vector2.from_angle(sin(_shake_t * 1.7 + l.w) * 1.4 + l.w) * Vector2(2.6, 1.6) * l.d
		front.draw_line(corner + p - turn, corner + p + turn, Color(l.c, 0.8), 2.0)
	var x := -fposmod(corner.x * 1.3 + 420.0, 1280.0)  # Branches close to the camera, never in the way.
	while x < 640.0:
		front.draw_texture(FORE, (corner + Vector2(x, -112.0 - clampf(absf(corner.y) * 0.3, 0.0, 90.0))).round(), Color(1, 1, 1, 0.9))
		x += 1280.0
