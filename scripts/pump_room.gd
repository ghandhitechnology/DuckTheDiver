class_name PumpRoom
extends SwampRoom
## The pump house over the ponds. The siren never gets in here, so this is the place to watch it from: it all
## happens behind the big window, for real, while you sit on the sill and stay dry.
##
## It is dim. Light comes from the window, a desk lamp and a bulb that still hang on the one pump that turns, and
## get a little brighter with every beat of it.

const WINDOW := Rect2(262, 58, 236, 112)
const G_LOW := 296.0
const GOLD := Color("#ffcf94")
const SICK := Color("#b9b778")
const NEARBY := [["drip", -15.0, 0.6, 1.1], ["creak", -18.0, 0.5, 0.8], ["clank", -26.0, 0.4, 0.7], ["pump_steam", -27.0, 1.1, 1.5]]

@export var ambient := Color(0.47, 0.51, 0.51)

var beat := 0.0  ## 1 when the pump has just struck, then it fades. pump_engine.gd sets it.
var trembling := 0.0  ## The siren is on this roof. When it sounds, everything shakes a little.

var _dark := Dark.new()
var _specks: Array[Dictionary] = []
var _heard_in := 5.0
var _dust := 0.0
var _show := 0.0  ## Seconds left in which the camera looks out of the window.


func _ready() -> void:
	add_child(_dark)
	super()
	Game.echo(0.16, 0.6)
	add_to_group("lights")
	music.stream = Game.loop("pump_hum")
	music.volume_db = -17.0
	if not Game.muted:
		music.play()
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("darkness", 1.0)
	m.set_shader_parameter("ambient", Vector3(ambient.r, ambient.g, ambient.b))
	m.set_shader_parameter("mist", 0.15)
	m.set_shader_parameter("light_map", _dark.texture)
	sky = SirenSky.new()
	add_child(sky)
	sky.setup(self, WINDOW)
	for v in find_children("*", "PumpValve", true, false):
		v.opened.connect(_on_opened.bind(v))
	for i in 30:
		_specks.append({"p": Vector2(randf() * 700, randf() * 400), "d": randf_range(0.6, 1.4), "w": randf() * 9.0})


## The steam, or the water. For the water the camera goes to the window, so that you see what you have done.
func _on_opened(valve: PumpValve) -> void:
	Game.shake(0.3)
	Game.sfx_at("groan", valve.global_position, -8.0, 0.05, 1.3)
	if valve.flag == "pump_steam":
		Game.sfx_at("pump_steam", valve.global_position, 0.0)
		Game.fx.smoke(Vector2(1120, G_LOW), 9, 34.0, Color("#b4bfb4"), 60.0)
		return
	Game.save_game()
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	Game.sfx("pump_drain", -1.0)
	Music.hush(6.0, -9.0)
	_show = 5.2
	await get_tree().create_timer(4.7).timeout
	if is_inside_tree():
		hud.banner("THE PONDS SINK BY A HAND", "OUTSIDE, SOMETHING COMES OUT OF THE WATER")


func _wanted() -> Vector2:
	if _show > 0.0:
		return Vector2(clampf(WINDOW.get_center().x, bounds.position.x + 320, bounds.end.x - 320), bounds.position.y + 180.0)
	return super()


## The colour and the strength of the day behind the window.
func daylight() -> Color:
	var gone := dark_now() * (1.0 - clearing_now())
	var c := GOLD.lerp(SICK, gone)
	c.a = lerpf(1.0, 0.44, gone)
	return c


func shine(on: Node2D, seen: Rect2) -> void:
	if duck.hp > 0:
		Dark.glow(on, duck.center(), 150.0, Color("#e4e2d6"), 0.42)
		Dark.glow(on, duck.center(), 42.0, Color("#fbf4e4"), 0.36)
	if duck.umbrella.open > 0.4:
		Dark.glow(on, duck.canopy_center(), 46.0, Color("#ff9a80"), 0.28)
	if duck.umbrella.tension > 0:
		Dark.glow(on, duck.canopy_center(), 50.0, Color("#ffd070"), 0.2 * duck.umbrella.tension)
	var door := daylight()
	if seen.grow(160.0).has_point(Vector2(67, 250)):  # And a little of it through the gap between the doors.
		on.draw_rect(Rect2(62, 196, 10, 95), Color(0.24, 0.23, 0.22))
		Dark.glow(on, Vector2(67, 262), 96.0, door, 0.55 * door.a)
		Dark.beam(on, Vector2(67, 270), Vector2(116, 304), 40.0, 90.0, door, 0.5 * door.a, 0.4 * door.a)
	if not seen.grow(300.0).intersects(WINDOW):
		return
	var out := lerpf(0.27, 0.15, dark_now() * (1.0 - clearing_now()))
	on.draw_rect(WINDOW, Color(out, out, out))  # Outside it is as bright as it is.
	var day := daylight()
	var c := WINDOW.get_center()
	Dark.glow(on, c, 210.0, day, 0.5 * day.a)
	Dark.beam(on, c + Vector2(20, 10), Vector2(c.x + 190.0, 306.0), 190.0, 270.0, day, 0.3 * day.a, 0.75 * day.a)


func _physics_process(dt: float) -> void:
	super(dt)
	_show -= dt
	beat = maxf(0.0, beat - dt * 2.4)
	var sounding := _over(2.4, 5.5, _since()) * (1.0 - _over(9.0, 14.0, _since())) if event == WARNING or event == RAIN else 0.0
	trembling = move_toward(trembling, sounding, dt * 0.8)
	if trembling > 0.1:
		Game.trauma = maxf(Game.trauma, 0.15 * trembling)
		_dust -= dt
		if _dust < 0.0:
			_dust = 0.16
			Game.fx.dust(Vector2(duck.global_position.x + randf_range(-300, 300), -22), 1, Vector2(0, 50))


func _weather(dt: float) -> void:
	super(dt)
	music.volume_db = -17.0 + 3.0 * beat
	music.pitch_scale = 1.0
	_heard_in -= dt
	if _heard_in < 0.0 and duck.hp > 0:
		_heard_in = randf_range(4.0, 10.0)
		var s: Array = NEARBY.pick_random()
		Game.sfx_at(s[0], duck.global_position + Vector2((1.0 if randf() < 0.5 else -1.0) * randf_range(220, 460), randf_range(-160, 20)), s[1], 0.0, randf_range(s[2], s[3]))


func _screen() -> void:
	super()
	var corner := camera.position - Vector2(320, 180)
	_dark.follow(corner)
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("view_corner", corner.round())
	if event != CALM:
		m.set_shader_parameter("drain", 0.24 * dark_now() * (1.0 - clearing_now()))


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	for m in _specks:
		var p := Vector2(fposmod(m.p.x - corner.x * 0.85 * m.d + sin(_shake_t * 0.3 + m.w) * 14.0, 660.0) - 10.0,
				fposmod(m.p.y - corner.y * 0.85 * m.d + _shake_t * 3.0 * m.d, 380.0) - 10.0)
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.15 else 2.0)),
				Color(1.0, 0.94, 0.8, 0.1 + 0.3 * absf(sin(_shake_t * 0.6 + m.w))))
