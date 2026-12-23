class_name PipeRoom
extends Room
## The Long Throat: a room in the dark. It adds the light map, echoes, things you hear and never
## see, and shapes close to the camera.

@export var ambient := Color(0.18, 0.235, 0.25)
@export var mist := 0.13

var _dark := Dark.new()
var _heard_in := 5.0
var _air: Array[Dictionary] = []
var _hush := 0.0  ## Goes to 1 while the siren sounds, and everything else falls quiet.
var _sick := 0.0

const FORE_TOP := preload("res://art/pipe_fore_top.png")
const FORE_LOW := preload("res://art/pipe_fore_low.png")
## Far-off sounds: name, loudness, lowest and highest pitch.
const UNSEEN := [["skitter", -13.0, 0.5, 0.9], ["skitter", -11.0, 0.7, 1.2], ["creak", -13.0, 0.5, 0.8], ["groan", -12.0, 0.7, 1.1],
	["squelch", -15.0, 0.5, 0.7], ["clank", -19.0, 0.35, 0.5], ["splash", -17.0, 0.5, 0.7]]


func _ready() -> void:
	add_child(_dark)
	super()
	Game.echo(0.36)
	add_to_group("lights")
	music.stream = Game.loop("pipe_drone")
	music.volume_db = -11.0
	if not Game.muted:
		music.play()
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("darkness", 1.0)
	m.set_shader_parameter("ambient", Vector3(ambient.r, ambient.g, ambient.b))
	m.set_shader_parameter("mist", mist)
	m.set_shader_parameter("noise", preload("res://art/noise.png"))
	m.set_shader_parameter("light_map", _dark.texture)
	for i in 40:
		_air.append({"p": Vector2(randf() * 700, randf() * 400), "d": randf_range(0.6, 1.5), "w": randf() * 9.0})


## The duck is the one pale thing down here, and it gives off just enough light to see by.
func shine(on: Node2D, _seen: Rect2) -> void:
	if duck.hp > 0:
		Dark.glow(on, duck.center(), 138.0, Color("#dfe9e2"), 0.5)
		Dark.glow(on, duck.center(), 42.0, Color("#f6f2e4"), 0.4)
	if duck.umbrella.open > 0.4:
		Dark.glow(on, duck.canopy_center(), 46.0, Color("#ff9a80"), 0.34)
	if duck.umbrella.tension > 0:
		Dark.glow(on, duck.canopy_center(), 50.0, Color("#ffd070"), 0.2 * duck.umbrella.tension)


func _weather(dt: float) -> void:
	_hush = move_toward(_hush, 1.0 if Game.siren else 0.0, dt * 0.7)
	music.volume_db = lerpf(-11.0, -24.0, _hush)
	if _hush > 0.0:
		Music.hush(0.2, -16.0 * _hush)
	_heard_in -= dt
	if _heard_in < 0.0 and not Game.siren and duck.hp > 0:  # Always just out of sight.
		_heard_in = randf_range(3.5, 9.5)
		var s: Array = UNSEEN.pick_random()
		var side := -1.0 if randf() < 0.5 else 1.0
		Game.sfx_at(s[0], duck.global_position + Vector2(side * randf_range(260, 460), randf_range(-120, 20)), s[1], 0.0, randf_range(s[2], s[3]))


func _screen() -> void:
	super()
	var corner := camera.position - Vector2(320, 180)
	_dark.follow(corner)
	_sick = lerpf(_sick, duck.sick, 0.08)
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("view_corner", corner.round())
	m.set_shader_parameter("sick", _sick * (0.75 + 0.15 * sin(_shake_t * 5.0)))


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	for m in _air:  # Specks that only show where there is light.
		var p := Vector2(fposmod(m.p.x - corner.x * 0.8 * m.d + sin(_shake_t * 0.3 + m.w) * 14.0, 660.0) - 10.0,
				fposmod(m.p.y - corner.y * 0.8 * m.d - _shake_t * 3.0 * m.d, 380.0) - 10.0)
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.2 else 2.0)),
				Color(0.86, 0.95, 0.86, 0.15 + 0.4 * absf(sin(_shake_t * 0.6 + m.w))))
	var x := -fposmod(corner.x * 1.32, 1280.0)
	while x < 640.0:
		front.draw_texture(FORE_TOP, (corner + Vector2(x, -62.0 - clampf(corner.y * 0.3, -60.0, 60.0))).round())
		front.draw_texture(FORE_LOW, (corner + Vector2(x + 300.0, 308.0 - (corner.y - 74.0) * 0.5)).round())
		front.draw_texture(FORE_LOW, (corner + Vector2(x - 980.0, 308.0 - (corner.y - 74.0) * 0.5)).round())
		x += 1280.0
