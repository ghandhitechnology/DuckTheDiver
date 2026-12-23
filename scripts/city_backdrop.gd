class_name CityBackdrop
extends Node2D
## Everything behind Empty Windows: the sky, the plant where it all began, and thousands of windows,
## one of which is lit.
##
## All of it is drawn by a few shaders over the paintings of tools/make_sky_art.py. The paintings hold
## numbers instead of colours, so the hour and the weather can change at any time (sky_palette.gd).
##
## A room picks one of the moods, or leaves it on "auto" and gets the one that suits its name.

## The layers from back to front: painting, speed sideways and up, where the painting starts at the
## street, its first row that isn't empty, colours, how much air is in front of it, and where its mist
## begins, ends, and how thick it is.
const LAYERS := {
	"plant": {"art": preload("res://art/sky_plant.png"), "speed": Vector2(0.03, 0.035), "at": Vector2(206, -8), "tones": "town", "air": 0.2, "mist": Vector3(170, 290, 0.9), "once": true},
	"far": {"art": preload("res://art/city_far.png"), "speed": Vector2(0.05, 0.05), "at": Vector2(-40, 164), "tones": "town", "air": 0.3, "mist": Vector3(40, 150, 0.6)},
	"sea": {"art": preload("res://art/city_sea.png"), "speed": Vector2(0.09, 0.09), "at": Vector2(-250, 104), "top": 47, "tones": "town", "air": 0.16, "mist": Vector3(70, 210, 0.62)},
	"mid": {"art": preload("res://art/city_mid.png"), "speed": Vector2(0.16, 0.16), "at": Vector2(-300, -70), "top": 76, "tones": "town", "air": 0.0, "mist": Vector3(230, 470, 0.7)},
	"stop": {"art": preload("res://art/city_stop.png"), "speed": Vector2(0.1, 0.1), "at": Vector2(-30, 108), "tones": "town", "air": 0.1, "mist": Vector3(90, 250, 0.4)},
	"verge": {"art": preload("res://art/city_verge.png"), "speed": Vector2(0.36, 0.38), "at": Vector2(-60, 32), "top": 58, "tones": "near", "air": 0.0, "mist": Vector3(200, 300, 0.4)},
	"yard": {"art": preload("res://art/city_yard.png"), "speed": Vector2(0.36, 0.38), "at": Vector2(-230, -44), "top": 110, "tones": "near", "air": 0.0, "mist": Vector3(260, 440, 0.45)},
	"near": {"art": preload("res://art/city_near.png"), "speed": Vector2(0.36, 0.38), "at": Vector2(-120, -56), "top": 150, "tones": "near", "air": 0.0, "mist": Vector3(290, 440, 0.45)},
}
## What you see from where. lift: how high above the street the room is. wind: how hard it blows.
## cover: how much of the sky is closed. banks: how many of the low clouds are left. cloud: how far the
## great cloud has moved out of the way.
const MOODS := {
	"street": {"layers": ["plant", "far", "sea", "mid", "near"], "lift": 0.0, "wind": 1.0},
	"high": {"layers": ["plant", "far", "sea", "mid"], "lift": 260.0, "wind": 2.4, "cover": 0.3, "cloud": 190.0},
	"yard": {"layers": ["plant", "far", "sea", "mid", "yard"], "lift": 0.0, "wind": 0.8},
	"stop": {"layers": ["plant", "stop", "verge"], "lift": 0.0, "wind": 1.5, "cover": 0.28, "cloud": 150.0, "banks": 0.5},
	"inside": {"layers": ["plant", "far", "sea", "mid", "near"], "lift": 0.0, "wind": 0.7},
}
const ROOMS := {"washing_lines": "high", "playground": "yard", "last_stop": "stop", "stairwell": "inside",
	"radio_flat": "inside", "supermarket": "inside", "school": "inside"}
## Rooms in or right beside the house with the lit window. From there you can't see it far away as well.
const AT_HOME := ["washing_lines", "stairwell", "radio_flat"]

const AIR := preload("res://art/sky_air.png")
const STARS := preload("res://art/sky_stars.png")
const BANKS := preload("res://art/sky_banks.png")
const TOWER := preload("res://art/sky_tower.png")
const WHEEL := preload("res://art/sky_wheel.png")
const BIG_WHEEL := preload("res://art/sky_wheel_big.png")
const GLOW := preload("res://art/glow.png")
const SKY := preload("res://shaders/sky.gdshader")
const CLOUD := preload("res://shaders/sky_cloud.gdshader")
const TOWN := preload("res://shaders/sky_town.gdshader")
const PLUME := preload("res://shaders/sky_plume.gdshader")
const RAIN := preload("res://shaders/sky_rain.gdshader")
const HORIZON := 270.0  ## Where the sky ends at street level, in screen pixels.
const MOUTH := Vector2(214, 96)  ## Where the plume leaves the tower, in the painting of the plant.

## A flash behind the plant. The thunder comes later.
signal lightning
## A flock of birds has taken off somewhere over there.
signal birds_rose(at: Vector2)

## Where the lit window is on the middle layer, or nowhere if it is below zero.
@export var lit := Vector2(720, 196)
## Where the room is. "auto" looks it up in ROOMS, and "after" is the street on the golden evening.
@export_enum("auto", "street", "high", "yard", "stop", "inside", "after") var mood := "auto"

var storm := 0.0  ## 0 is a calm evening, 1 is heavy rain. Change it whenever you like.
var after := 0.0  ## 1 is the evening after the dog has gone home.
var tear := 0.0  ## How far the clouds have torn open after a storm.
var tear_x := 380.0  ## Where, on the screen.
var flash := 0.0  ## How bright the lightning is right now.
var wind := 1.0

## Everything far away moves so slowly that it is only painted again when it has moved a whole pixel,
## or a few times a second for the clouds.
var _far_view := SubViewport.new()
var _far_moved := Vector2.INF
var _far_wait := 0
var _rule := {}
var _sky: ShaderMaterial
var _clouds: Array[ShaderMaterial] = []
var _town := {}
var _plume: ShaderMaterial
var _rain: ColorRect
var _far_life: Node2D
var _lives: Array[Node2D] = []
var _real: Array[Node] = []  ## The lit window itself, if it is in this room.
var _flock := SkySwarm.make("flock", 130, Color.BLACK)
var _lone := SkySwarm.make("lone", 5, Color.BLACK)
var _bats := SkySwarm.make("bat", 7, Color.BLACK)
var _flock_age := 99.0
var _flock_wait := 9.0
var _flock_from := 0.0  ## Where they sat.
var _time := 0.0
var _drift := 0.0
var _painted := Vector3(-1, -1, -1)  ## What the colours were last mixed for.
var _low := 1.0  ## 1 on the street, 0 high above the roofs.
var _into: Node  ## Where new layers go.
var _worst := 0.0  ## How bad the storm has been.
var _open_for := 0.0
var _next_flash := 3.0
var _flash_t := 9.0
var _flash_x := 300.0
var _wheel := 0.0
var _breeze := 20.0
var _tones: PackedVector3Array
var _haze: Vector3


func _ready() -> void:
	z_index = -100
	var room := owner.scene_file_path.get_file().get_basename() if owner else ""
	if mood == "auto":
		mood = ROOMS.get(room, "street")
	if room in AT_HOME:
		lit = Vector2(-1, -1)
	if mood == "after" or Game.done.has("good_boy"):
		after = 1.0
	_rule = MOODS.get(mood, MOODS["street"])
	wind = _rule.wind
	_far_view.size = Vector2i(640, 360)
	_far_view.disable_3d = true
	_far_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_far_view)
	var far := Node2D.new()
	far.draw.connect(func(): far.draw_texture(_far_view.get_texture(), Vector2.ZERO))
	add_child(far)
	_into = _far_view
	_sky = _sheet(SKY)
	_sky.set_shader_parameter("stars", STARS)
	_cloud(BANKS, true, 1.2, 4.4)
	_cloud(TOWER, false, 0.9, 5.6)
	_plume = _sheet(PLUME)
	for l: String in _rule.layers:
		if LAYERS[l].speed.x > 0.05 and _into == _far_view:  # From here on it moves too much to be a still.
			_into = self
			_rain = _sheet(RAIN).get_meta("on")
			add_child(_lone)
		_layer(l)
		match l:
			"plant": _cloud(BANKS, true, 0.9, 5.4)
			"far": _life(_draw_far_life)
			"sea":
				if mood == "yard":
					_life(_draw_big_wheel)
			"mid":
				_life(_draw_mid_life)
				add_child(_flock)
			"stop":
				_life(_draw_stop_life)
				add_child(_flock)
	add_child(_bats)
	if _rule.layers.has("near"):  # The bats fly behind the nearest houses.
		move_child(_bats, _bats.get_index() - 1)
	_paint()
	if owner:
		_real = owner.find_children("*", "LitWindow", true, false)


## A picture as big as the screen, made by a shader.
func _sheet(shader: Shader) -> ShaderMaterial:
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("air", AIR)
	m.set_meta("on", r)
	r.material = m
	_into.add_child(r)
	return m


func _cloud(art: Texture2D, repeats: bool, base: float, light: float) -> void:
	var m := _sheet(CLOUD)
	m.set_shader_parameter("painting", art)
	m.set_shader_parameter("size", art.get_size())
	m.set_shader_parameter("repeats", repeats)
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("lit", light)
	_clouds.append(m)


func _layer(l: String) -> void:
	var d: Dictionary = LAYERS[l]
	var m := _sheet(TOWN)
	m.set_shader_parameter("painting", d.art)
	m.set_shader_parameter("size", d.art.get_size())
	m.set_shader_parameter("repeats", not d.has("once"))
	m.set_shader_parameter("mist_top", d.mist.x)
	m.set_shader_parameter("mist_low", d.mist.y)
	m.set_shader_parameter("wind", _rule.wind)
	_town[l] = m


## Something small that is drawn anew all the time: windows, wheels, curtains.
func _life(draw_it: Callable) -> void:
	var n := Node2D.new()
	n.draw.connect(draw_it.bind(n))
	_into.add_child(n)
	if _into == _far_view:
		_far_life = n
	else:
		_lives.append(n)


## Mixes the colours for this hour, this weather and this height. Low down the air is warm and thick.
func _paint() -> void:
	_painted = Vector3(after, storm, _low)
	var cloud := SkyPalette.mixed("cloud", after, storm)
	_tones = SkyPalette.mixed("town", after, storm)
	var near := SkyPalette.mixed("near", after, storm)
	var middle := _tones.duplicate()
	for i in 8:
		middle[i] = _tones[i].lerp(near[i], 0.5)
	var haze := SkyPalette.mixed("haze", after, storm)
	var wrong := SkyPalette.one("wrong", after, storm)
	for i in 2:
		haze[i] = haze[i].lerp(SkyPalette.one("sun", after, storm), [0.3, 0.17][i] * _low)
	_haze = haze[0]
	_sky.set_shader_parameter("low", _low)
	_sky.set_shader_parameter("sky", SkyPalette.mixed("sky", after, storm))
	_sky.set_shader_parameter("cloud", cloud)
	_sky.set_shader_parameter("sun_color", SkyPalette.one("sun", after, storm))
	_sky.set_shader_parameter("star_color", SkyPalette.one("star", after, storm))
	_sky.set_shader_parameter("wrong_color", wrong)
	_sky.set_shader_parameter("cover", lerpf(_rule.get("cover", 0.37) * lerpf(1.0, 0.65, after), 1.0, storm))
	_sky.set_shader_parameter("beams", lerpf(lerpf(1.0, 1.3, after), 0.0, storm))
	_sky.set_shader_parameter("starlight", lerpf(1.0, 0.8, after) * (1.0 - storm))
	_sky.set_shader_parameter("wrong", lerpf(1.0, 0.25, after))
	for i in _clouds.size():
		_clouds[i].set_shader_parameter("cloud", cloud)
		_clouds[i].set_shader_parameter("lit", [4.4, 5.6, 5.4][i] * lerpf(1.0, 0.55, storm))
		var left: float = 1.0 if i == 1 else _rule.get("banks", 1.0)
		_clouds[i].set_shader_parameter("solid", lerpf(1.0, [0.75, 0.9, 0.55][i], after * (1.0 - storm)) * lerpf(left, 1.0, storm))
	_plume.set_shader_parameter("color", wrong)
	_plume.set_shader_parameter("strength", lerpf(1.0, 0.3, after))
	for l: String in _town:
		var m: ShaderMaterial = _town[l]
		var d: Dictionary = LAYERS[l]
		var close: bool = d.tones == "near"
		m.set_shader_parameter("tones", near if close else middle if l == "mid" else _tones)
		m.set_shader_parameter("haze", haze[1] if close else haze[0].lerp(haze[1], {"plant": 0.4, "mid": 0.55}.get(l, 0.0)))
		m.set_shader_parameter("mist_all", d.air * lerpf(lerpf(1.0, 0.7, after), 1.35, storm))
		m.set_shader_parameter("mist_most", d.mist.z * lerpf(lerpf(1.0, 0.72, after), 1.15, storm))
		m.set_shader_parameter("wrong_color", wrong)
		m.set_shader_parameter("glitter", lerpf(1.0, 1.4, after) * (1.0 - storm))
		m.set_shader_parameter("wrong", lerpf(0.85, 0.35, after))
	for swarm: Array in [[_flock, 0, 0.12], [_lone, 2, 0.3], [_bats, 0, 0.1]]:
		var c := _tones[swarm[1]].lerp(_haze, swarm[2])
		swarm[0].paint.set_shader_parameter("tint", Color(c.x, c.y, c.z))
	_lone.many(1.0 - smoothstep(0.2, 0.7, storm))
	if _rain:
		_rain.visible = storm > 0.01 or after < 0.6
		_rain.material.set_shader_parameter("color", SkyPalette.tones("dusk", "cloud")[5].lerp(SkyPalette.tones("storm", "sky")[8], storm))
		_rain.material.set_shader_parameter("amount", maxf(storm, 0.55 * (1.0 - after)))
		_rain.material.set_shader_parameter("everywhere", smoothstep(0.0, 0.7, storm))


## How high above the street you are, in pixels.
func height() -> float:
	return _rule.lift - global_position.y


func follow(corner: Vector2, dt: float) -> void:
	_time += dt
	global_position = corner
	_weather(dt)
	var climb: float = _rule.lift - corner.y
	_low = 1.0 - smoothstep(60.0, 620.0, climb)
	if absf(_painted.x - after) + absf(_painted.y - storm) + absf(_painted.z - _low) * 0.3 > 0.012:
		_paint()
	_drift += dt * (0.0011 * wind + 0.006 * storm)
	var sun := Vector2(404.0 - corner.x * 0.03, HORIZON + climb * 0.035)
	var plant := Vector2(LAYERS.plant.at) - Vector2(corner.x * 0.03, -climb * 0.035)
	_sky.set_shader_parameter("sun", sun.round())
	_sky.set_shader_parameter("climb", climb)
	_sky.set_shader_parameter("slide", corner.x * 0.02)
	_sky.set_shader_parameter("drift", _drift)
	_sky.set_shader_parameter("flash", flash)
	_sky.set_shader_parameter("flash_x", _flash_x)
	_sky.set_shader_parameter("plume", plant + MOUTH + Vector2(-46, -92))
	_sky.set_shader_parameter("moon", Vector2(536.0 - corner.x * 0.01, -70.0 + climb * 0.17).round())
	_sky.set_shader_parameter("tear", Vector3(tear_x, 84.0, tear))
	for i in _clouds.size():
		var at: Vector2 = [Vector2(corner.x * 0.012 + _drift * 1500.0, -40.0 + climb * 0.012),
				Vector2(corner.x * 0.016 + 372.0 + _rule.get("cloud", 0.0) - 40.0 * sin(_drift * 2.0), 6.0 - climb * 0.026),
				Vector2(corner.x * 0.034 + _drift * 3400.0 + 500.0, -132.0 - climb * 0.03)][i]
		_clouds[i].set_shader_parameter("scroll", at.floor())
		_clouds[i].set_shader_parameter("flash", flash)
		_clouds[i].set_shader_parameter("flash_x", _flash_x)
		_clouds[i].set_shader_parameter("sun", sun)
	_plume.set_shader_parameter("mouth", (plant + MOUTH).round())
	for l: String in _town:
		var d: Dictionary = LAYERS[l]
		var m: ShaderMaterial = _town[l]
		m.set_shader_parameter("scroll", _scroll(l, corner))
		m.set_shader_parameter("drift", _drift)
		m.set_shader_parameter("flash", flash)
		m.set_shader_parameter("flash_x", _flash_x)
		m.set_shader_parameter("sun_x", sun.x)
		if d.speed.x > 0.05:  # The empty air above the roofs costs nothing.
			var r: ColorRect = m.get_meta("on")
			var top := clampf(d.get("top", 0.0) - _scroll(l, corner).y, 0.0, 360.0)
			r.visible = top < 360.0
			if r.position.y != top:
				r.position.y = top
				r.size.y = 360.0 - top
				m.set_shader_parameter("top", top)
	if _rain and _rain.visible:
		_rain.material.set_shader_parameter("slide", corner.x * 0.07)
		_rain.material.set_shader_parameter("under", 118.0 - corner.x * 0.016 - _rule.get("cloud", 0.0))
	_fly(corner, climb, dt)
	var moved := _scroll("far", corner) + _scroll("plant", corner) * 7.0
	_wheel += dt * wind * (0.35 + 0.35 * sin(_time * 0.23) + storm)
	_far_wait -= 1
	if moved != _far_moved or _far_wait < 0 or flash > 0.02:
		_far_moved = moved
		_far_wait = 4
		if _far_life:
			_far_life.queue_redraw()
		_far_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	for n in _lives:
		n.queue_redraw()


## Birds, now and then. They don't fly in heavy rain. The bats only live up here.
func _fly(corner: Vector2, climb: float, dt: float) -> void:
	_flock_age += dt
	_flock_wait -= dt
	if _flock_wait < 0.0 and storm < 0.2:
		_flock_wait = randf_range(34.0, 70.0)
		_flock_age = 0.0
		_flock_from = corner.x * 0.16 + randf_range(360.0, 600.0)
		birds_rose.emit(Vector2(corner.x * 0.84 + _flock_from, corner.y + 60.0))
	_flock.visible = _flock_age < 30.0
	if _flock.visible:
		_flock.paint.set_shader_parameter("age", _flock_age)
		_flock.paint.set_shader_parameter("start", Vector2(_flock_from - corner.x * 0.16, 226.0 + climb * 0.1))
	_lone.follow(Vector2(corner.x, -climb), 0.0)
	_bats.many(smoothstep(330.0, 520.0, climb) * (1.0 - smoothstep(0.2, 0.7, storm)))
	_bats.follow(Vector2(corner.x, -climb), 0.0)


## Which pixel of a painting is in the top left corner of the screen.
func _scroll(l: String, corner: Vector2) -> Vector2:
	var d: Dictionary = LAYERS[l]
	return Vector2(corner.x * d.speed.x - d.at.x, (corner.y - _rule.lift) * d.speed.y - d.at.y).round()


## Storms close the sky, and when one ends it tears open. Lightning is slow and soft, and never closer
## together than a few seconds.
func _weather(dt: float) -> void:
	if after < 1.0 and Game.done.has("good_boy") and storm < 0.05:
		after = move_toward(after, 1.0, dt * 0.07)
	_worst = maxf(_worst, storm)
	if _worst > 0.6 and storm < _worst - 0.1:
		_open_for = 14.0
		if storm < 0.05:
			_worst = 0.0
	_open_for -= dt
	tear = move_toward(tear, 1.0 if _open_for > 0.0 and storm < 0.8 else 0.0, dt * (0.5 if _open_for > 0.0 else 0.12))
	_flash_t += dt
	if storm > 0.5:
		_next_flash -= dt
		if _next_flash < 0.0 and Game._impact_wait <= 0.0:  # Never right after another flash.
			_next_flash = randf_range(5.0, 11.0)
			_flash_t = 0.0
			_flash_x = randf_range(170.0, 520.0)
			lightning.emit()
	flash = exp(-_flash_t * 2.6) * smoothstep(0.0, 0.1, _flash_t) if _flash_t < 3.0 else 0.0


## The big wheel turns a little when the wind is up.
func _draw_far_life(n: Node2D) -> void:
	_turn(n, WHEEL, "far", Vector2(1172, 60), Vector2(47, 51), 0.42)


func _draw_big_wheel(n: Node2D) -> void:
	_turn(n, BIG_WHEEL, "sea", Vector2(424, 2), Vector2(131, 141), 0.0)


func _turn(n: Node2D, art: Texture2D, l: String, at: Vector2, size: Vector2, air: float) -> void:
	at -= _scroll(l, global_position)
	at.x = fposmod(at.x + size.x, 1280.0) - size.x
	if at.x < 640.0:
		var c := _tones[2].lerp(_haze, air)
		n.draw_texture_rect_region(art, Rect2(at, size), Rect2(size.x * (int(_wheel) % 8), 0, size.x, size.y), Color(c.x, c.y, c.z))


## From the last stop you can still see the window, very small, at the edge of the city.
func _draw_stop_life(n: Node2D) -> void:
	if lit.x <= 0.0:
		return
	var p := Vector2(226, 91) - _scroll("stop", global_position)
	p.x = fposmod(p.x + 20.0, 1280.0) - 20.0
	n.draw_rect(Rect2(p, Vector2(3, 4)), Color("#ffcf86"))
	n.draw_texture_rect(GLOW, Rect2(p - Vector2(10, 9), Vector2(22, 22)), false, Color(1.0, 0.74, 0.42, 0.55 * _flicker()))


## There is only one lit window in the city, so the far one is dark while you stand in front of it.
func _real_one_near() -> bool:
	for w in _real:
		if is_instance_valid(w) and w.global_position.distance_to(global_position + Vector2(320, 180)) < 520.0:
			return true
	return false


func _flicker() -> float:
	return 0.9 + 0.1 * sin(_time * 7.0) * sin(_time * 1.7)


## The one lit window, moths that have found it, and a curtain that moves in one of the dark ones.
func _draw_mid_life(n: Node2D) -> void:
	var s := _scroll("mid", global_position)
	_breeze -= get_process_delta_time()
	if _breeze < 0.0:
		_breeze = randf_range(18.0, 40.0)
	if _breeze < 7.0:
		var q := Vector2(fposmod(103.0 - s.x, 1280.0), 218.0 - s.y)
		var out := sin(_breeze / 7.0 * PI)
		var c := _tones[5]
		for i in 5:
			var w := sin(_time * 3.1 - i * 0.9) * out
			n.draw_rect(Rect2(q.x + i, roundf(q.y + w), 1, 5.0 + roundf(out * 2.0 + w)), Color(c.x, c.y, c.z))
	if lit.x <= 0.0 or _real_one_near():
		return
	var p := Vector2(lit.x - global_position.x * 0.16, lit.y - 70.0 - (global_position.y - _rule.lift) * 0.16).round()
	if p.x < -60.0 or p.x > 700.0 or p.y > 400.0:
		return
	n.draw_rect(Rect2(p, Vector2(9, 11)), Color("#ffcf86"))
	n.draw_rect(Rect2(p + Vector2(5, 4), Vector2(3, 7)), Color("#7a4a3a"))
	n.draw_rect(Rect2(p + Vector2(4, 0), Vector2(1, 11)), Color("#b5744a"))
	n.draw_texture_rect(GLOW, Rect2(p - Vector2(24, 23), Vector2(58, 58)), false, Color(1.0, 0.74, 0.42, 0.62 * _flicker()))
	for i in 3:
		var a := _time * (1.3 + i * 0.37) + i * 2.1
		n.draw_rect(Rect2((p + Vector2(4.0 + sin(a) * (9.0 + 3.0 * sin(a * 0.31)), 5.0 + sin(a * 1.7 + i) * 7.0)).round(), Vector2.ONE), Color(1.0, 0.86, 0.6, 0.8))
