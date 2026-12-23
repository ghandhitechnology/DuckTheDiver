class_name BossStage
extends Node2D
## The stage of a boss fight: the light, the sky, the weather and the entrance around any boss.
##
## It lays its own evening over whatever background the room has, so it works in every room. The room
## makes one by itself for a boss that has the function stage_look(). In the boss's script:
##
##   var stage: BossStage                    the room fills this in. It is null in a room without one
##   func stage_look() -> Dictionary:        what should differ from LOOK below. {} is fine to begin with
##       return {"layers": [...], "sun": Vector2(300, 210), "rim": Color("#ffb070")}
##   func storm() -> float                   0 to 1. The room passes it on, and the weather follows
##   func rain_top(x: float) -> float        optional: where rain hits its back at x, or INF
##   func draw_shadow(on: Node2D) -> void    optional: draws the boss around (0, 0) between its feet,
##                                           for the giant shadow in the entrance. Pure red becomes an eye
##
## What the room does with it: darken() when the boss wakes, win() when it is beaten, clear() when the
## duck dies. What a boss calls itself, whenever it likes:
##
##   first_time()                 true until the duck has seen this entrance once. Then keep it short
##   prepare(seconds)             the entrance begins: no wind, black bars, the light goes, lamps go out
##   shadow(goal, seconds, color) raises the giant shadow on the mist in front of the sun, or sends it away.
##                                With a pale colour it is a memory instead of a shadow
##   look_at_point(at, pull)      the camera glides there. pull from 0 to 1. INF lets go again
##   reveal(at)                   the scream: everything loose is blown outwards and the bars open
##   gust(from_x, way, power)     a wall of wind crosses the arena. Reeds, water, rain and leaves follow it.
##                                It never pushes the duck; use the group "wind" for that
##   lightning(power, at)         light in the clouds. strike(at) is a real bolt that hits something
##   hold(seconds)                no lightning for a while, because something important is about to flash
##
## A room that brings its own sky and weather, like the city, sets "sky": null. Then nothing of the
## backdrop above is built, and the stage only adds what goes on top of it:
##
##   gloom          the whole room falls into the dark and only lights cut through it. "gloom" is how much
##                  in the first half, "gloom_storm" in the second, "ambient" the light that is left.
##                  Everything in the group "lights" shines in it, exactly as in the pipe (scripts/dark.gd)
##   dim            put it to any value to change the gloom slowly, for a moment that needs less or more light
##   remember(draw, seconds, color)    time stands still: everything behind the fighters is one quiet colour,
##                  and draw(on) paints a memory on it, (0, 0) on the ground in the middle. The boss should
##                  turn into a shape while memory is above 0
##   lift(at)       the light comes back, slowly. Call it when the boss has found peace
##
## Fighters stay readable: the middle of the picture is the brightest, the duck keeps its own light, rain
## and mist thin out around it, and it stays dry under its umbrella. Flashes are never closer together than
## about a second (Fx.may_flash).
##
## Places in LOOK are pixels on the screen, 640 x 360, with the ground at y 300. Colours run from dark to light.

const LOOK := {
	# The sky from top to horizon and on to the glow around the sun. 8 colours.
	"sky": ["#0a1824", "#0f2635", "#1a3a48", "#35505a", "#6d5c54", "#b0703f", "#e59a4c", "#ffd083"],
	"sky_storm": ["#060b13", "#0a1420", "#101f2d", "#1b303e", "#3a4a4c", "#75654c", "#b08548", "#e0b468"],
	# Clouds in the light that is left. 7 colours, the last ones only where the sun burns.
	"clouds": ["#0c1b28", "#16303f", "#2a4853", "#6b5450", "#b4683f", "#ee9f50", "#ffdb94"],
	"clouds_storm": ["#060c15", "#0d1925", "#182b39", "#35404a", "#6d564c", "#b0824c", "#e6bd76"],
	# Lightning. 6 colours.
	"cold": ["#070d16", "#132334", "#2a4056", "#567389", "#9db8c6", "#e4f0f2"],
	# Painted layers from far to near: picture, sideways speed, up and down speed, x, y, 4 colours, 4 colours in
	# the storm, how much haze lies in front of its foot (0 to 1), where on the picture that begins and ends, and
	# how strongly the sun burns on its edges, and how many pixels its tops lean in the storm. Speeds and places as in the room's backdrop, so nothing jumps.
	"layers": [
		[preload("res://art/bg_far.png"), 0.07, 0.05, 520.0, 0.0, ["#1b3643", "#2c4a55", "#7a5c4a", "#c98149"], ["#0f1d2a", "#1b2f3c", "#4d4b45", "#a0784a"], 1.0, 185.0, 262.0, 1.0, 0.0],
		[preload("res://art/bg_mid.png"), 0.2, 0.16, 60.0, 0.0, ["#122b37", "#1b3843", "#4a4c4c", "#8a634a"], ["#0a1620", "#11232f", "#2b3a40", "#64594a"], 0.72, 232.0, 300.0, 0.8, 0.0],
		[preload("res://art/bg_near.png"), 0.46, 0.42, 300.0, 0.0, ["#0a1b26", "#0f2833", "#17323d", "#2b4147"], ["#060d15", "#0a1722", "#101f2b", "#1c2c35"], 0.35, 262.0, 312.0, 0.25, 9.0],
	],
	# Little lights that go out one by one: a picture as large as the first layer. Null for none.
	"lamps": null,
	"tower": Vector2.INF,  ## A place on the first layer that lightning will hit once.
	"sun": Vector2(372, 216), "sun_size": 58.0,
	"sun_storm": Vector2(372, 258), "sun_size_storm": 42.0,
	"sun_home": Vector2(452, 208), "sun_size_home": 26.0,  ## Where it hangs in the room's own sky. It goes back there after the win.
	"disc": ["#ffcb70", "#f59a48", "#d4683a"], "disc_storm": ["#eeae58", "#cf8242", "#98563a"],  ## The sun, from its top to its foot.
	"rim": Color("#ffc27c"), "rim_storm": Color("#cfd9c8"),  ## The edge of light on the fighters.
	"mist": Color("#4c5a5e"), "mist_lit": Color("#d08a52"),
	"mist_storm": Color("#2c3f4a"), "mist_storm_lit": Color("#8f7450"),
	"ground": Color(0.62, 0.68, 0.78), "ground_storm": Color(0.42, 0.52, 0.66),  ## Multiplies ground, grass and props.
	"rain": Color(0.6, 0.72, 0.8, 0.5),
	"clouds_far": 1.0, "clouds_roof": 1.0, "clouds_low": 1.0,  ## 0 leaves one of the three kinds of cloud out.
	# What drifts through the air: ember, feather, leaf, seed, drop.
	"loose": ["ember", "seed", "ember", "feather"], "loose_storm": ["leaf", "leaf", "drop", "drop", "feather"], "loose_won": ["gold", "gold", "seed"],
	"feather": Color("#4b616d"), "leaf": Color("#4d5b3c"),
	"floor": 300.0,  ## Height of the arena's ground in the world.
	"gloom": 0.0, "gloom_storm": 0.0,
	"ambient": Color(0.5, 0.56, 0.72), "ambient_storm": Color(0.24, 0.3, 0.46),
	"halo": 0.1,  ## How much the air itself catches the light in the gloom.
	"own_light": Color("#dfe6ee"),  ## The little light that the duck and the boss carry with them.
	"grade": 0.22,  ## How much the screen shader drains the colours in the storm.
	"shadow_z": -91,
}
const TOWERS := preload("res://art/stage_towers.png")
const ROOF := preload("res://art/stage_ceiling.png")
const SCUD := preload("res://art/stage_scud.png")
const NOISE := preload("res://art/noise.png")
const VIEW := Vector2(640, 360)
const SCROLL := Vector3(1080, 100, 500)  ## Which part of the clouds you see first. The sun has a gap to itself.

var look := {}
var boss: Node2D
var room: Node2D
var air: StageAir

var dark := 0.0  ## How far the light has gone, from 0 to 1.
var storm := 0.0
var storm_goal := 0.0
var dawn := -1.0  ## Seconds since the win.
var hush := 0.0  ## 1 is no wind at all.
var flash := 0.0
var bolt := Vector2(320, 90)  ## Where the light of the last lightning comes from, on screen.
var focus := Vector2.INF  ## Where the camera should look.
var pull := 0.0
var bars := 0.0
var memory := 0.0  ## 1 while the boss remembers something.
var dim := -1.0  ## Below 0 the gloom follows the fight. Else it goes where this says.
var gloom := 0.0
var corner := Vector2.ZERO

var _own := true  ## It brings its own sky.
var _dark_goal := 0.0
var _dark: Dark
var _memory_left := 0.0
var _memory_draw := Callable()
var _memory_color := Color.WHITE
var _dark_speed := 0.4
var _hush_goal := 0.0
var _pull_goal := 0.0
var _bars_goal := 0.0
var _shadow := 0.0
var _shadow_goal := 0.0
var _shadow_speed := 1.0
var _flash_t := 9.0
var _flash_power := 0.0
var _next_flash := 6.0
var _hit_tower := false
var _burning := 0.0
var _swell := 0.0  ## The sun swells while the shadow stands in front of it.
var _wind := 0.0
var _fall := 0.0
var _drift := 0.0
var _scroll := SCROLL
var _time := 0.0
var _fronts: Array[Dictionary] = []
var _gust_in := 4.0
var _lamps_left := 1.0
var _bolts: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _tinted: Array[CanvasItem] = []
var _materials := {}
var _palette_was := -1.0
var _rain_sound := AudioStreamPlayer.new()
var _wind_sound := AudioStreamPlayer.new()
var _bolt_node := Node2D.new()
var _beam_node := Node2D.new()
var _shadow_node := Node2D.new()
var _bar_node := Control.new()
var _flat_node := Node2D.new()
var _memory_node := Node2D.new()
var _told := {}  ## What the shaders already know.
var _strips := {}  ## The three strips of cloud.


func setup(for_room: Node2D, for_boss: Node2D) -> void:
	room = for_room
	boss = for_boss
	look = LOOK.duplicate()
	look.merge(boss.stage_look(), true)
	_own = look.sky != null
	z_as_relative = false
	z_index = -99
	visible = false
	_build()
	air = StageAir.new()
	air.stage = self
	add_child(air)
	for c in room.get_children():
		if c is Node2D and not c in [boss, room.duck, room.front, room.backdrop, room.camera, self] and not c is Fx and not c is MarshWater and not c.is_in_group("mobs"):
			_tinted.append(c)
	for p: AudioStreamPlayer in [_rain_sound, _wind_sound]:
		p.volume_db = -80.0
		add_child(p)
	if not Game.muted and _own:
		_rain_sound.stream = Game.loop("stage_rain")
		_wind_sound.stream = Game.loop("stage_wind")


# --------------------------------------------------------------------------- what bosses and rooms call

func first_time() -> bool:
	return not Game._seen.has("met " + String(boss.id))


## The entrance begins. seconds is how long the light takes to go.
func prepare(seconds := 3.0) -> void:
	Game._seen["met " + String(boss.id)] = true
	_dark_goal = 1.0
	_dark_speed = 1.0 / seconds
	_hush_goal = 1.0
	_bars_goal = 1.0
	hold(seconds + 2.0)


## Straight into the dark, for a boss that wakes without an entrance.
func darken(seconds := 1.6) -> void:
	_dark_goal = 1.0
	_dark_speed = maxf(_dark_speed if dark > 0.0 else 0.0, 1.0 / seconds)
	_hush_goal = 0.0
	_bars_goal = 0.0
	dawn = -1.0


func shadow(goal: float, seconds := 1.5, color := Color(-1, 0, 0)) -> void:
	if goal > 0.0:
		_materials.shadow.set_shader_parameter("tint", color if color.r >= 0.0 else Color(look.clouds[0]).darkened(0.35))
		_materials.shadow.set_shader_parameter("hem", color.darkened(0.15) if color.r >= 0.0 else Color(look.clouds[1]))
	_shadow_goal = goal
	_shadow_speed = 1.0 / maxf(seconds, 0.01)


func look_at_point(at: Vector2, how_much := 1.0) -> void:
	if at == Vector2.INF:
		_pull_goal = 0.0
	else:
		focus = at
		_pull_goal = how_much


func reveal(at: Vector2) -> void:
	_hush_goal = 0.0
	hush = 0.0
	_bars_goal = 0.0
	dark = maxf(dark, 0.75)
	_dark_speed = maxf(_dark_speed, 1.0)
	_shadow_goal = 0.0
	_shadow_speed = 2.6
	gust(at.x, 1.0, 1.5)
	gust(at.x, -1.0, 1.5)
	air.blow_out(at, 420.0)
	if _own:
		_scatter(at)


## A wall of wind that starts at from_x and runs left (-1) or right (1).
func gust(from_x: float, way: float, power := 1.0) -> void:
	if _fronts.size() < 4:
		_fronts.append({"x": from_x, "way": way, "w": power, "gone": 0.0})


func hold(seconds: float) -> void:
	_next_flash = maxf(_next_flash, seconds)


## Light inside the clouds, far away. at is on screen.
func lightning(power := 0.6, at := Vector2.INF) -> bool:
	if not Game.fx.may_flash():
		return false
	bolt = at if at != Vector2.INF else Vector2(Game.fx.luck.randf_range(40, 600), Game.fx.luck.randf_range(50, 130))
	_flash_power = power
	_flash_t = 0.0
	get_tree().create_timer(Game.fx.luck.randf_range(0.35, 1.3)).timeout.connect(func(): Game.sfx("thunder_far", -13.0 + power * 6.0, 0.1, Game.fx.luck.randf_range(0.8, 1.15)))
	return true


## A bolt from the clouds down to a place on screen.
func strike(at: Vector2, power := 0.95) -> bool:
	if not Game.fx.may_flash():
		return false
	var from := Vector2(clampf(at.x + Game.fx.luck.randf_range(-90, 90), 20, 620), 30.0)
	bolt = from.lerp(at, 0.35)
	_flash_power = power
	_flash_t = 0.0
	_bolts.append({"pts": _fork(from, at, 34.0), "t": 0.42, "wide": 2.0})
	for i in 4:
		var p := from.lerp(at, Game.fx.luck.randf_range(0.15, 0.75))
		_bolts.append({"pts": _fork(p, p + Vector2(Game.fx.luck.randf_range(-80, 80), Game.fx.luck.randf_range(24, 80)), 16.0), "t": Game.fx.luck.randf_range(0.2, 0.32), "wide": 1.0})
	Game.sfx("thunder_near", -1.0, 0.05)
	return true


func win(at: Vector2) -> void:
	if not _own:  # Whoever lives here decides when it is over. See lift().
		hold(9.0)
		return
	dawn = 0.0
	storm_goal = 0.0
	_hush_goal = 1.0
	_shadow_goal = 0.0
	_bars_goal = 0.0
	_pull_goal = 0.0
	_fronts.clear()
	bolt = at
	for i: String in ["towers", "roof", "scud"]:
		_strips[i].mat.set_shader_parameter("tear_at", Vector2(clampf(at.x - corner.x, 160, 480), 96.0))


## The dark goes, slowly and for good.
func lift(seconds := 6.0) -> void:
	dawn = 0.0
	_hush_goal = 1.0
	_dark_goal = 0.0
	_dark_speed = 1.0 / seconds
	_bars_goal = 0.0
	_pull_goal = 0.0


## Everything stands still while the boss remembers. In real seconds.
func remember(draw_it: Callable, seconds := 1.2, color := Color("#8398ad")) -> void:
	_memory_draw = draw_it
	_memory_left = seconds
	_memory_color = color
	for part in ["tint", "hem"]:
		_materials.memory.set_shader_parameter(part, color.lerp(Color("#fff4dc"), 0.42))
	Game._impact_wait = maxf(Game._impact_wait, seconds + 0.6)  # Nothing else may flash meanwhile.
	Game.impact_left = 0.0


## Back to the calm evening, because the duck woke up at its nest.
func clear(new_boss: Node2D = null) -> void:
	if new_boss:
		boss = new_boss
	dark = 0.0
	_dark_goal = 0.0
	_dark_speed = 0.0
	storm = 0.0
	storm_goal = 0.0
	dawn = -1.0
	hush = 0.0
	_hush_goal = 0.0
	_shadow = 0.0
	_shadow_goal = 0.0
	_burning = 0.0
	_hit_tower = false
	_lamps_left = 1.0
	_scroll = SCROLL
	flash = 0.0
	_flash_t = 9.0
	pull = 0.0
	_pull_goal = 0.0
	bars = 0.0
	_bars_goal = 0.0
	_fronts.clear()
	_bolts.clear()
	_birds.clear()
	memory = 0.0
	_memory_left = 0.0
	dim = -1.0
	gloom = 0.0
	_set_gloom()
	_tint_all()


## How wild the air is at a place in the world. Only for things too light to matter.
func air_at(at: Vector2) -> Vector2:
	var x := -storm * (62.0 + 34.0 * sin(_time * 0.9 + at.x * 0.004)) * (1.0 - hush)
	for g in _fronts:
		var behind: float = (g.x - at.x) * g.way
		if behind > -10.0 and behind < 190.0:
			x += g.way * g.w * 210.0 * smoothstep(-10.0, 22.0, behind) * (1.0 - smoothstep(60.0, 190.0, behind))
	return Vector2(x, 0)


## How much of the sky has torn open after the win, in pixels.
func torn() -> float:
	if dawn < 0.0:
		return 0.0
	return 104.0 * smoothstep(0.6, 2.6, dawn) + 900.0 * pow(smoothstep(3.2, 8.5, dawn), 1.6)


# --------------------------------------------------------------------------- building

func _colors(list: Array) -> PackedColorArray:
	var out := PackedColorArray()
	for c in list:
		out.append(Color(c))
	return out


func _mat(key: String, shader: Shader, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	_materials[key] = m
	return m


func _rect(m: ShaderMaterial, z: int, size := VIEW) -> ColorRect:
	var r := ColorRect.new()
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = m
	r.z_as_relative = false
	r.z_index = z
	add_child(r)
	return r


func _build() -> void:
	_shadow_node.material = _mat("shadow", preload("res://shaders/stage_shadow.gdshader"), {"tint": Color(look.clouds[0]).darkened(0.35), "hem": Color(look.clouds[1])})
	_put(_shadow_node, look.shadow_z, _draw_shadow)
	var whole := ShaderMaterial.new()
	whole.shader = Fx.MATTER
	_flat_node.material = whole
	_memory_node.material = _mat("memory", preload("res://shaders/stage_shadow.gdshader"), {"low": 9999.0})
	_put(_flat_node, 3, func(): _flat_node.draw_rect(Rect2(-40, -40, 720, 440), Color(_memory_color, memory)))
	_put(_memory_node, 3, func(): if _memory_draw.is_valid(): _memory_draw.call(_memory_node))
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_bar_node.draw.connect(func():
		if bars > 0.0:
			_bar_node.draw_rect(Rect2(0, 0, 640, roundf(24.0 * bars)), Color("#04090c"))
			_bar_node.draw_rect(Rect2(0, 360.0 - roundf(24.0 * bars), 640, 40), Color("#04090c")))
	layer.add_child(_bar_node)
	if look.gloom_storm > 0.0 or look.gloom > 0.0:
		add_to_group("lights")
		_dark = Dark.new()
		add_child(_dark)
		_dark.rest(true)
	if _own:
		_build_sky()


func _put(n: Node2D, z: int, draw_it: Callable) -> void:
	n.z_as_relative = false
	n.z_index = z
	n.draw.connect(draw_it)
	add_child(n)


func _build_sky() -> void:
	_rect(_mat("sky", preload("res://shaders/stage_sky.gdshader"), {"noise": NOISE, "cold": _colors(look.cold)}), -99)
	var cloud: Shader = preload("res://shaders/stage_clouds.gdshader")
	for c: Array in [["towers", TOWERS, -98, look.clouds_far], ["roof", ROOF, -95, look.clouds_roof], ["scud", SCUD, -94, look.clouds_low]]:
		if c[3] <= 0.0:
			continue
		var size := Vector2(640, c[1].get_height())
		var m := _mat(c[0], cloud, {"cloud": c[1], "noise": NOISE, "size": size, "cold": _colors(look.cold), "torn_foot": 62.0 if c[0] == "towers" else 0.0})
		_strips[c[0]] = {"rect": _rect(m, c[2], size), "mat": m, "much": c[3]}
	var zs: Array[int] = [-97, -92, -90]
	for i in look.layers.size():
		var l: Array = look.layers[i]
		var n := Node2D.new()
		n.material = _mat("layer%d" % i, preload("res://shaders/stage_shade.gdshader"), {"haze": l[7], "haze_from": l[8], "haze_to": l[9], "rims": l[10], "sway": l[11]})
		n.z_as_relative = false
		n.z_index = zs[mini(i, 2)]
		n.draw.connect(_draw_layer.bind(n, l))
		add_child(n)
		n.name = "Layer%d" % i
		if i == 0 and look.lamps != null:
			var lamps := Node2D.new()
			lamps.material = _mat("lamps", preload("res://shaders/stage_lamps.gdshader"))
			lamps.z_as_relative = false
			lamps.z_index = -96
			lamps.name = "Lamps"
			lamps.draw.connect(_draw_strip.bind(lamps, look.lamps, l))
			add_child(lamps)
	_put(_bolt_node, -93, _draw_bolts)
	_put(_beam_node, 3, _draw_beam)
	var plus := CanvasItemMaterial.new()
	plus.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beam_node.material = plus
	var mist: Shader = preload("res://shaders/stage_mist.gdshader")
	_rect(_mat("mist_far", mist, {"noise": NOISE, "strength": 0.62}), -91)
	_rect(_mat("mist_near", mist, {"noise": NOISE, "strength": 0.5}), -4)
	var rain: Shader = preload("res://shaders/stage_rain.gdshader")
	_rect(_mat("rain_far", rain, {"noise": NOISE, "near": 0.0, "curtain": 0.85, "color": Color(look.rain).darkened(0.25)}), -3)
	_rect(_mat("rain_near", rain, {"noise": NOISE, "near": 1.0, "curtain": 0.5, "color": look.rain, "foot": 360.0}), 19)


# --------------------------------------------------------------------------- every frame

## The room calls this once the camera is in place.
func step(at: Vector2, dt: float) -> void:
	corner = at
	global_position = at
	var real := minf(dt / maxf(Engine.time_scale, 0.001), 0.05)
	_time += dt
	pull = move_toward(pull, _pull_goal, real * 1.1)
	bars = move_toward(bars, _bars_goal, real * 2.6)
	_bar_node.queue_redraw()
	_step_memory(real)
	if dark <= 0.0 and _dark_goal <= 0.0 and (_own or dawn < 0.0 or dawn > 24.0):
		hush = move_toward(hush, 0.0, real * 0.12)  # After a win the wind comes back by itself, after a while.
		visible = memory > 0.0 or bars > 0.0
		room.backdrop.visible = true
		if gloom > 0.0:
			gloom = 0.0
			_set_gloom()
		return
	visible = true
	dark = move_toward(dark, _dark_goal, dt * _dark_speed)
	hush = move_toward(hush, _hush_goal, real * 1.4)
	storm = move_toward(storm, storm_goal, dt * (0.34 if storm_goal > storm else 0.5))
	_shadow = move_toward(_shadow, _shadow_goal, dt * _shadow_speed)
	_swell = lerpf(_swell, _shadow_goal, 1.0 - pow(0.2, dt))
	var out := 1.0 - smoothstep(0.42, 0.98, dark)
	if dawn >= 0.0:
		dawn += dt
		if dawn > 1.8 and dawn < 12.0 and Game.fx.luck.randf() < dt * 11.0:  # Wet things catch the light.
			var x := corner.x + Game.fx.luck.randf() * 640.0
			Game.fx.glint(Vector2(x, air.top_at(x) - Game.fx.luck.randf_range(-3.0, 16.0)))
	_step_wind(dt)
	_step_birds(dt)
	air.step(dt)
	if not _own:
		_step_gloom(real)
		_step_shadow()
		_light_fighters(dark)
		return
	_step_lightning(dt)
	if out < _lamps_left:
		if int(out * 9.0) < int(_lamps_left * 9.0) and hush > 0.2:
			Game.sfx("lamp_out", -9.0 - 5.0 * Game.fx.luck.randf(), 0.12)
		_lamps_left = out
	_dress(dt)
	_tint_all()
	_sound(real)
	room.backdrop.visible = dark < 1.0 or dawn >= 0.0
	if dawn > 9.0:
		dark = 0.0
		_dark_goal = 0.0
		room.backdrop.visible = true
		visible = air.alive()


func _step_memory(real: float) -> void:
	_memory_left -= real
	memory = move_toward(memory, 1.0 if _memory_left > 0.0 else 0.0, real * (5.0 if _memory_left > 0.0 else 2.4))
	_flat_node.visible = memory > 0.0
	_memory_node.visible = memory > 0.0
	if memory > 0.0:
		_memory_node.position = Vector2(320, _ground())
		_materials.memory.set_shader_parameter("show", memory)
		_flat_node.queue_redraw()
		_memory_node.queue_redraw()
	else:
		_memory_draw = Callable()


func _step_gloom(real: float) -> void:
	var goal: float = lerpf(look.gloom, look.gloom_storm, storm) if dim < 0.0 else dim
	gloom = move_toward(gloom, goal * dark, real * (0.9 if goal * dark < gloom else 0.55))
	_set_gloom()


## Hands the dark and the picture of all lights to the screen shader.
func _set_gloom() -> void:
	if _dark == null:
		return
	var m: ShaderMaterial = room.post.material
	m.set_shader_parameter("darkness", smoothstep(0.0, 1.0, gloom) * (1.0 - memory))
	_dark.rest(gloom <= 0.0)
	if gloom <= 0.0:
		return
	var c: Color = look.ambient.lerp(look.ambient_storm, storm)
	var bright: float = room.backdrop.flash if "flash" in room.backdrop else 0.0
	c = c.lerp(Color(0.86, 0.92, 1.05), minf(0.6, bright * 0.8))  # Lightning lights up the whole street.
	m.set_shader_parameter("ambient", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("light_map", _dark.texture)
	m.set_shader_parameter("noise", NOISE)
	m.set_shader_parameter("mist", look.halo)
	m.set_shader_parameter("view_corner", corner.round())
	_dark.follow(corner)


## In the gloom both fighters give off just enough light to be seen.
func shine(on: Node2D, _seen: Rect2) -> void:
	var duck: Duckling = room.duck
	if duck.hp > 0:
		Dark.glow(on, duck.center(), 92.0, look.own_light, 0.62)
		Dark.glow(on, duck.center(), 34.0, look.own_light, 0.28)
	if duck.umbrella.tension > 0:
		Dark.glow(on, duck.canopy_center(), 50.0, Color("#ffd070"), 0.2 * duck.umbrella.tension)
	if is_instance_valid(boss) and boss.visible:
		var at: Vector2 = boss.global_position + Vector2(0, -52)
		Dark.glow(on, at, 170.0, look.own_light, 0.42)


func _step_shadow() -> void:
	_shadow_node.visible = _shadow > 0.0 and is_instance_valid(boss) and boss.has_method("draw_shadow")
	if _shadow_node.visible:
		_materials.shadow.set_shader_parameter("low", _ground() + 60.0)
		_materials.shadow.set_shader_parameter("show", smoothstep(0.0, 1.0, _shadow))
		_shadow_node.position = Vector2(boss.global_position.x - corner.x, _ground()).round()
		_shadow_node.queue_redraw()


func _step_wind(dt: float) -> void:
	_wind = lerpf(_wind, storm * (0.75 + 0.25 * sin(_time * 0.7)) * (1.0 - hush), 1.0 - pow(0.1, dt))
	for i in range(_fronts.size() - 1, -1, -1):
		var g := _fronts[i]
		var was: float = g.x
		g.x += g.way * 520.0 * dt
		g.gone += dt
		for w in get_tree().get_nodes_in_group("water"):
			if w.has_method("push_wave"):
				w.push_wave(was, g.x, 24.0 * g.w)
		if Game.fx.luck.randf() < dt * 30.0:
			if _own or storm > 0.4:
				Game.fx.spray(Vector2(g.x, look.floor - 3.0), Vector2(g.way * 190.0, -70.0), 2)
			else:
				Game.fx.dust(Vector2(g.x, look.floor), 1, Vector2(g.way * 120.0, -20.0))
		if g.gone > 1.7:
			_fronts.remove_at(i)
	if _own and storm > 0.6 and dawn < 0.0:
		_gust_in -= dt
		if _gust_in < 0.0:
			_gust_in = Game.fx.luck.randf_range(3.2, 6.5)
			gust(corner.x + 700.0, -1.0, Game.fx.luck.randf_range(0.7, 1.15))
			Game.sfx("stage_gust", -9.0, 0.12)
		if Game.fx.luck.randf() < dt * 1.6:
			Game.fx.gale(corner + Vector2(Game.fx.luck.randf_range(200, 560), Game.fx.luck.randf_range(60, 240)), -1.0, Game.fx.luck.randf_range(110, 220), Color("#a9bcc8", 0.6))
	_fall += dt * 560.0
	_drift += dt * (7.0 + 95.0 * _wind)
	_scroll += Vector3(0.5 + 3.0 * _wind, 3.0 + 13.0 * _wind, 9.0 + 58.0 * _wind) * dt


func _step_lightning(dt: float) -> void:
	_flash_t += dt
	flash = _flash_power * (_flash_t / 0.05 if _flash_t < 0.05 else exp(-(_flash_t - 0.05) * 4.6))
	if flash < 0.01:
		flash = 0.0
	for i in range(_bolts.size() - 1, -1, -1):
		_bolts[i].t -= dt
		if _bolts[i].t <= 0.0:
			_bolts.remove_at(i)
	_bolt_node.queue_redraw()
	_burning = move_toward(_burning, 1.0 if _hit_tower and dawn < 0.0 else 0.0, dt * 0.8)
	if storm < 0.55 or dawn >= 0.0:
		return
	_next_flash -= dt
	if _next_flash > 0.0:
		return
	if not _hit_tower and look.tower != Vector2.INF and storm > 0.95:
		var top := _on_layer(0, look.tower)
		if top.x > 30.0 and top.x < 610.0 and strike(top):
			_hit_tower = true
			Game.shake(0.3)
			_next_flash = Game.fx.luck.randf_range(5.0, 8.0)
			return
	if Game.fx.luck.randf() < 0.35:
		var x := Game.fx.luck.randf_range(30, 610)
		if strike(Vector2(x, _ground() - 62.0), 0.8):
			_next_flash = Game.fx.luck.randf_range(5.0, 9.0)
	elif lightning(Game.fx.luck.randf_range(0.4, 0.7)):
		_next_flash = Game.fx.luck.randf_range(3.5, 7.0)


## Where the ground is on screen.
func _ground() -> float:
	return look.floor - corner.y


func _on_layer(i: int, at: Vector2) -> Vector2:
	var l: Array = look.layers[i]
	return Vector2(fposmod(at.x - corner.x * l[1] - l[3], 1280.0), at.y + l[4] - corner.y * l[2]).round()


## Hands the light of this moment to all the shaders.
func _dress(_dt: float) -> void:
	var s := smoothstep(0.0, 1.0, storm)
	var sun: Vector2 = look.sun.lerp(look.sun_storm, s) + Vector2(0, -16.0 * _swell - corner.y * 0.04)
	var size: float = lerpf(look.sun_size, look.sun_size_storm, s) * (1.0 + 0.62 * _swell)
	var home := smoothstep(2.6, 5.6, dawn)
	sun = sun.lerp(look.sun_home, home)
	size = lerpf(size, look.sun_size_home, home)
	var tear := torn()
	var hole: Vector2 = _strips.values()[0].mat.get_shader_parameter("tear_at") if dawn >= 0.0 and not _strips.is_empty() else Vector2.ZERO
	var wipe := Vector3(hole.x, hole.y + 60.0, maxf(0.0, tear - 150.0) * 1.25) if tear > 150.0 else Vector3(0, 0, -1)
	var open := minf(1.0, dark * 1.02)
	var common := {}  # Only what has changed since the last frame.
	for v: Array in [["sun", sun.round()], ["bolt", bolt], ["flash", flash], ["wipe", wipe]]:
		if _told.get(v[0]) != v[1]:
			_told[v[0]] = v[1]
			common[v[0]] = v[1]
	for key: String in _materials:
		var m: ShaderMaterial = _materials[key]
		for k: String in common:
			m.set_shader_parameter(k, common[k])
	var sky: ShaderMaterial = _materials.sky
	sky.set_shader_parameter("sun_size", size)
	sky.set_shader_parameter("show", smoothstep(0.0, 0.5, open))
	sky.set_shader_parameter("sun_glow", lerpf(0.46, 0.4, s) + 0.1 * _swell)
	sky.set_shader_parameter("beams", lerpf(0.24, 0.1, s) + 0.2 * _swell)
	var tops := {"towers": [lerpf(112.0, -2.0, s), smoothstep(0.2, 0.7, open), _scroll.x + corner.x * 0.03], "roof": [lerpf(-176.0, -34.0, s), 1.0, _scroll.y + corner.x * 0.05],
		"scud": [lerpf(40.0, 74.0, s), smoothstep(0.25, 0.85, storm), _scroll.z + corner.x * 0.12]}
	for key: String in _strips:
		var v: Array = tops[key]
		var strip: Dictionary = _strips[key]
		strip.rect.position.y = roundf(v[0] - corner.y * 0.05)
		strip.rect.visible = v[1] > 0.0 and strip.rect.position.y > -strip.rect.size.y
		strip.mat.set_shader_parameter("top", strip.rect.position.y)
		strip.mat.set_shader_parameter("show", v[1] * strip.much)
		strip.mat.set_shader_parameter("scroll", v[2])
		strip.mat.set_shader_parameter("tear", tear)
		strip.mat.set_shader_parameter("sun_power", lerpf(1.0, 0.8, s))
		strip.mat.set_shader_parameter("fill", lerpf(0.3, 0.46, s))
		strip.mat.set_shader_parameter("moon_power", 0.9 * s)
		strip.mat.set_shader_parameter("moon", Vector2(150.0 - corner.x * 0.02, 34.0) if key != "towers" else Vector2(210.0, 70.0))
	for i in look.layers.size():
		var m: ShaderMaterial = _materials["layer%d" % i]
		m.set_shader_parameter("show", [smoothstep(0.25, 0.62, open), smoothstep(0.42, 0.8, open), smoothstep(0.58, 0.95, open)][mini(i, 2)])
		m.set_shader_parameter("sun_power", look.layers[i][10] * lerpf(1.0, 0.5, s))
		if look.layers[i][11] > 0.0:
			m.set_shader_parameter("wind", _wind)
			for k in 2:
				var g := _fronts[k] if k < _fronts.size() else {}
				m.set_shader_parameter(["front_a", "front_b"][k], Vector3(g.x - corner.x, g.way, g.w) if not g.is_empty() else Vector3.ZERO)
		get_node("Layer%d" % i).queue_redraw()
	if _materials.has("lamps"):
		_materials.lamps.set_shader_parameter("left", _lamps_left)
		$Lamps.queue_redraw()
	var duck_at := Vector2(room.duck.global_position.x, room.duck.global_position.y - 14.0) - corner
	for key: String in ["mist_far", "mist_near"]:
		var m: ShaderMaterial = _materials[key]
		m.set_shader_parameter("tint", look.mist.lerp(look.mist_storm, s))
		m.set_shader_parameter("lit", look.mist_lit.lerp(look.mist_storm_lit, s))
		m.set_shader_parameter("drift", _drift * (0.5 if key == "mist_far" else 1.0) + corner.x * (0.3 if key == "mist_far" else 1.0))
		m.set_shader_parameter("strength", (0.62 if key == "mist_far" else 0.66) * smoothstep(0.4, 1.0, open) * (1.0 + 0.35 * s + 0.4 * _shadow))
		m.set_shader_parameter("sun_power", lerpf(1.0, 0.6, s))
		m.set_shader_parameter("from", _ground() - (130.0 if key == "mist_far" else 68.0))
		m.set_shader_parameter("to", _ground())
	_materials.rain_far.set_shader_parameter("foot", _ground())
	var wet := smoothstep(0.3, 1.0, storm) * (1.0 - smoothstep(0.0, 1.6, dawn))
	var u: Umbrella = room.duck.umbrella
	var dry := Vector3(-999, 0, 0)
	if u.open > 0.5 and not u.flipped and room.duck.aim_dir().y < -0.3:
		var c: Vector2 = room.duck.canopy_center() - corner
		dry = Vector3(c.x, c.y, u.canopy_radius() + 1.0)
	var lean := 0.16 + 0.5 * _wind + 0.22 * clampf(absf(air_at(corner + Vector2(320, 200)).x) / 200.0, 0.0, 1.0)
	for key: String in ["rain_far", "rain_near"]:
		var m: ShaderMaterial = _materials[key]
		m.set_shader_parameter("amount", wet)
		m.set_shader_parameter("fall", _fall)
		m.set_shader_parameter("slant", snappedf(lean, 0.02))
		m.set_shader_parameter("corner", corner)
		m.set_shader_parameter("dry", dry)
		m.set_shader_parameter("clear_at", duck_at)
	for n in get_children():
		if n is ColorRect and n.material in [_materials.rain_far, _materials.rain_near]:
			n.visible = wet > 0.0
	if absf(s - _palette_was) > 0.02 or (s in [0.0, 1.0] and s != _palette_was):
		_palette_was = s
		sky.set_shader_parameter("sky", _between(look.sky, look.sky_storm, s))
		var discs := _between(look.disc, look.disc_storm, s)
		for i in 3:
			sky.set_shader_parameter(["disc", "disc_low", "disc_foot"][i], discs[i])
		for key: String in _strips:
			_strips[key].mat.set_shader_parameter("warm", _between(look.clouds, look.clouds_storm, s))
		for i in look.layers.size():
			_materials["layer%d" % i].set_shader_parameter("shade", _between(look.layers[i][5], look.layers[i][6], s))
			_materials["layer%d" % i].set_shader_parameter("rim", Color(look.sky[6]).lerp(Color(look.sky_storm[6]), s))
	_shadow_node.visible = _shadow > 0.0 and boss != null and is_instance_valid(boss) and boss.has_method("draw_shadow")
	if _shadow_node.visible:
		var rise := smoothstep(0.0, 1.0, _shadow)
		_shadow_node.position = Vector2(lerpf(boss.global_position.x - corner.x, sun.x, 0.6), _ground() + 30.0).round()
		_shadow_node.scale = Vector2.ONE * lerpf(1.2, 2.55, rise)
		_materials.shadow.set_shader_parameter("show", minf(1.0, _shadow * 1.5))
		_shadow_node.queue_redraw()
	_beam_node.queue_redraw()


func _between(a: Array, b: Array, f: float) -> PackedColorArray:
	var out := PackedColorArray()
	for i in a.size():
		out.append(Color(a[i]).lerp(Color(b[i]), f))
	return out


## Light on everything that is not a fighter. Lightning brightens it for a moment.
func _tint_all() -> void:
	if not _own:
		return
	var on := dark * (1.0 - smoothstep(3.6, 7.5, dawn))
	var c := Color.WHITE.lerp(look.ground.lerp(look.ground_storm, storm), smoothstep(0.2, 1.0, on))
	c = c.lerp(Color(0.95, 1.05, 1.15), minf(0.6, flash * 0.75))
	c.a = 1.0
	var behind := Color(c.r * lerpf(1.0, 0.62, on), c.g * lerpf(1.0, 0.66, on), c.b * lerpf(1.0, 0.74, on))
	for n in _tinted:
		if is_instance_valid(n):
			n.modulate = behind if n.z_index < -2 and n.z_index > -9 else c  # Signs and chains step back.
	Game.fx.tint = Color.WHITE.lerp(c, 0.7)
	for w in get_tree().get_nodes_in_group("water"):
		if w.has_method("mood"):
			w.mood(on, storm * on, flash)
	_light_fighters(on)


func _light_fighters(on: float) -> void:
	if boss and is_instance_valid(boss):
		for who: Node2D in [boss, room.duck]:
			var rig: CanvasItem = who.get_node_or_null("Rig")
			if rig and rig.material is ShaderMaterial:
				var rim: Color = Color("#ffdb99").lerp(look.rim.lerp(look.rim_storm, storm), on)
				rig.material.set_shader_parameter("rim", rim.lerp(Color("#e8f4ff"), minf(1.0, flash * 1.4)))
				if who == boss:
					rig.material.set_shader_parameter("rim_amount", lerpf(0.42, 0.72, on))


func _sound(real: float) -> void:
	if Game.muted:
		return
	for s: Array in [[_rain_sound, smoothstep(0.3, 1.0, storm) * (1.0 - smoothstep(0.0, 2.0, dawn)), -13.0], [_wind_sound, maxf(0.35 * dark, storm) * (1.0 - hush) * (1.0 - smoothstep(0.0, 2.0, dawn)), -12.0]]:
		var p: AudioStreamPlayer = s[0]
		if s[1] > 0.01 and not p.playing:
			p.play()
		p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(0.0001, s[1])) + s[2], 1.0 - pow(0.02, real))
		if s[1] <= 0.01 and p.playing and p.volume_db < -58.0:
			p.stop()


# --------------------------------------------------------------------------- drawing

func _draw_layer(n: Node2D, l: Array) -> void:
	_draw_strip(n, l[0], l)
	var y: float = roundf(l[4] - corner.y * l[2]) + l[0].get_height() - 1.0
	if y < 360.0:
		n.draw_rect(Rect2(0, y, 640, 400), Color.WHITE)


func _draw_strip(n: Node2D, tex: Texture2D, l: Array) -> void:
	var x := -fposmod(corner.x * l[1] + l[3], 1280.0)
	var y: float = l[4] - corner.y * l[2]
	while x < 640.0:
		n.draw_texture(tex, Vector2(x, y).round())
		x += 1280.0


func _draw_shadow() -> void:
	if boss and is_instance_valid(boss):
		boss.draw_shadow(_shadow_node)


## A crooked line between two places.
func _fork(a: Vector2, b: Vector2, wild: float) -> PackedVector2Array:
	var pts := PackedVector2Array([a, b])
	while wild > 1.6:
		var more := PackedVector2Array()
		for i in pts.size() - 1:
			more.append(pts[i])
			more.append(pts[i].lerp(pts[i + 1], Game.fx.luck.randf_range(0.35, 0.65)) + (pts[i + 1] - pts[i]).normalized().orthogonal() * Game.fx.luck.randf_range(-wild, wild) * 0.5)
		more.append(pts[-1])
		pts = more
		wild *= 0.55
	return pts


func _draw_bolts() -> void:
	for b in _bolts:
		var on: bool = b.t > 0.24 or fmod(b.t, 0.06) > 0.02
		var pts: PackedVector2Array = b.pts
		if b.t > 0.16:
			_bolt_node.draw_polyline(pts, Color("#567389"), b.wide + 4.0)
			_bolt_node.draw_polyline(pts, Color("#9db8c6"), b.wide + 2.0)
		_bolt_node.draw_polyline(pts, Color("#f6fbff") if on else Color("#9db8c6"), b.wide)
	if _burning > 0.0:  # The tower that was hit keeps burning.
		var top := _on_layer(0, look.tower)
		for i in 9:
			var f := fposmod(_time * (0.9 + i * 0.07) + i * 0.37, 1.0)
			var p := top + Vector2(sin(i * 2.4) * 3.0 - f * (4.0 + 26.0 * _wind), 2.0 - f * (10.0 + 5.0 * sin(i * 1.7)))
			var r := roundf(3.0 * (1.0 - f) * _burning)
			if r > 0.0:
				_bolt_node.draw_rect(Rect2((p - Vector2(r, r) * 0.5).round(), Vector2(r, r)), [Color("#ffe6a0"), Color("#ffab4a"), Color("#c25a35")][mini(2, int(f * 3.0))])
		var g := 20.0 + 3.0 * sin(_time * 13.0)
		_bolt_node.draw_texture_rect(preload("res://art/glow.png"), Rect2(top - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(1.0, 0.55, 0.25, 0.4 * _burning))
	for b in _birds:
		if b.wait > 0.0:
			continue
		var p: Vector2 = b.p.round()
		var up := roundf(sin(b.t * 19.0 + b.w) * 1.6)
		_bolt_node.draw_rect(Rect2(p, Vector2(2, 1)), Color(look.clouds[0]))
		_bolt_node.draw_rect(Rect2(p + Vector2(-2, -up), Vector2(2, 1)), Color(look.clouds[0]))
		_bolt_node.draw_rect(Rect2(p + Vector2(2, -up), Vector2(2, 1)), Color(look.clouds[0]))


## Small flying things leave the trees all at once.
func _scatter(at: Vector2) -> void:
	for i in 26:
		var from := Vector2(Game.fx.luck.randf_range(20, 620), Game.fx.luck.randf_range(214, 262))
		var way := signf(from.x - (at.x - corner.x)) if Game.fx.luck.randf() < 0.85 else -1.0
		_birds.append({"p": from, "v": Vector2(way * Game.fx.luck.randf_range(46, 110), Game.fx.luck.randf_range(-78, -40)), "t": 0.0, "w": Game.fx.luck.randf() * TAU, "wait": absf(from.x - at.x + corner.x) * 0.0016})


func _step_birds(dt: float) -> void:
	for i in range(_birds.size() - 1, -1, -1):
		var b := _birds[i]
		if b.wait > 0.0:
			b.wait -= dt
			continue
		b.t += dt
		b.p += (b.v + Vector2(sin(b.t * 5.0 + b.w) * 16.0, cos(b.t * 3.7 + b.w) * 20.0)) * dt
		if b.t > 6.0 or b.p.y < -10.0:
			_birds.remove_at(i)


## After the win: one shaft of light through the hole in the clouds, then many.
func _draw_beam() -> void:
	if dawn < 0.7:
		return
	var hole: Vector2 = _strips.values()[0].mat.get_shader_parameter("tear_at") if not _strips.is_empty() else Vector2(320, 90)
	var on := smoothstep(0.7, 2.2, dawn) * (1.0 - smoothstep(6.5, 9.0, dawn))
	for i in 5:
		var late := 1.0 if i == 0 else smoothstep(2.4 + i * 0.25, 3.6 + i * 0.3, dawn)
		var x: float = hole.x + [0.0, -74.0, 80.0, -140.0, 150.0][i]
		var wide: float = [30.0, 14.0, 18.0, 11.0, 12.0][i] * (0.7 + 0.3 * sin(_time * 0.4 + i))
		var foot := Vector2(x + (x - hole.x) * 0.5 - 24.0, _ground() + 2.0)
		var top := Vector2(x + 26.0, -12.0)
		for k in 3:
			var w: float = wide * [1.0, 0.72, 0.4][k]
			_beam_node.draw_colored_polygon(PackedVector2Array([top - Vector2(w * 0.5, 0), top + Vector2(w * 0.5, 0), foot + Vector2(w * 1.25, 0), foot - Vector2(w * 1.25, 0)]),
					Color(1.0, 0.84, 0.52, 0.075 * on * late))
