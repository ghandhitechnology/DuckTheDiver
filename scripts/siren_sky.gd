class_name SirenSky
extends Node2D
## Everything you see of the siren, from the horizon to the glass of the picture: the clouds that roll in from
## the plant, black rain in three depths, the smog and its surface, what the rain leaves behind, and the clearing.
## The small moving things (splashes, rings, the curtain around the umbrella, birds) are in siren_bits.gd, and the
## light draining out of the picture is in shaders/post.gdshader.
##
## Nothing in here remembers anything. Every frame it asks the room what time it is (event and event_t) and
## paints that moment, so it is right whichever room you walk into, and gone at once when the siren is.

const AIR := preload("res://art/sky_air.png")
const NOISE := preload("res://art/noise.png")
const GLOW := preload("res://art/glow.png")
const SCUD := preload("res://art/stage_scud.png")
const CLOUDS: Array[Color] = [Color("#121a1b"), Color("#202a28"), Color("#353f38"), Color("#525a4a"), Color("#777b5b"), Color("#9f9f6c"), Color("#c6c081"), Color("#ede4a4")]
const RAGS: Array[Color] = [Color("#0d1415"), Color("#162021"), Color("#222c29"), Color("#323b34"), Color("#4a5142"), Color("#6f7252"), Color("#9c9867")]
const SMOG: Array[Color] = [Color("#2c3a14"), Color("#4d6120"), Color("#76892f"), Color("#a2ae45"), Color("#cdd467")]
const SICK_FOG := Color("#a8a862")
const LAMPS: Array[Vector2] = [Vector2(891, 71), Vector2(913, 95), Vector2(701, 113)]  ## On the far painting.
const PLANT := Vector2(850, 262)  ## The foot of its chimneys, on the same painting.
const RAINBOW: Array[Color] = [Color("#e8806a"), Color("#f0b46a"), Color("#eedd84"), Color("#9fcf9a"), Color("#86b4cf"), Color("#a594c4")]

var room: SwampRoom
var map: SirenMap
var bits: SirenBits
var corner := Vector2.ZERO
var view := Rect2()  ## In the world. Empty outdoors.

var _far: Backdrop
var _deck: ColorRect
var _rags: ColorRect
var _lamps := Node2D.new()
var _bow := Node2D.new()
var _flock: SkySwarm
var _flock_from := Vector2.ZERO
var _rain: Array[ColorRect] = []
var _smog: Array[ColorRect] = []
var _wet: ColorRect
var _glass := Node2D.new()
var _runs: Array[Dictionary] = []  ## Drops that run down the glass of the picture.
var _fall := 0.0
var _drift := 0.0
var _time := 0.0
var _holes: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _next_hole := 0
var _fog_was: Array[Color] = []
var _luck := RandomNumberGenerator.new()


## With a `view` it only happens behind that window, for rooms that you watch it from (scripts/pump_room.gd).
func setup(for_room: SwampRoom, through := Rect2()) -> void:
	room = for_room
	view = through
	_luck.seed = 11
	z_as_relative = false
	add_to_group("airy")
	add_to_group("lights")
	if not view.has_area():
		map = SirenMap.new(room, room.flood)
	if room.backdrop is Backdrop:
		_far = room.backdrop
		_deck = _sheet(_far, preload("res://shaders/siren_deck.gdshader"), 0, {"air": AIR, "cloud": PackedColorArray(CLOUDS)})
		_far.move_child(_deck, 1)
		_bow.material = ShaderMaterial.new()
		_bow.material.shader = Fx.MATTER
		_bow.draw.connect(_draw_bow)
		_far.add_child(_bow)
		_far.move_child(_bow, 2)
		_lamps.draw.connect(_draw_lamps)
		_far.add_child(_lamps)
		_far.move_child(_lamps, 5)
		_rags = _sheet(_far, preload("res://shaders/stage_clouds.gdshader"), 0, {"cloud": SCUD, "noise": NOISE, "size": Vector2(640, 120), "warm": PackedColorArray(RAGS), "fill": 0.32, "sun_power": 0.5})
		_rags.size = Vector2(640, 120)
		_far.move_child(_rags, 7)
		_flock = SkySwarm.make("flock", 70, Color("#16303a"))
		_far.add_child(_flock)
		for f in _far._fogs:
			_fog_was.append((f.material as ShaderMaterial).get_shader_parameter("tint"))
	visible = false
	if view.has_area():
		_build_view()
		return
	var plan := Vector2(map.from, map.count)
	for near: float in [0.0, 1.0]:
		_rain.append(_sheet(self, preload("res://shaders/siren_rain.gdshader"), -11 if near < 0.5 else 19, {"noise": NOISE, "map": map.texture, "plan": plan, "near": near}))
	for front: float in [0.0, 1.0]:
		_smog.append(_sheet(self, preload("res://shaders/siren_smog.gdshader"), -11 if front < 0.5 else 17, {"noise": NOISE, "map": map.texture, "plan": plan, "front": front, "tones": PackedColorArray(SMOG)}))
	_wet = _sheet(self, preload("res://shaders/siren_wet.gdshader"), 3, {"noise": NOISE, "map": map.texture, "plan": plan})
	bits = SirenBits.new()
	bits.sky = self
	add_child(bits)
	var layer := CanvasLayer.new()
	layer.layer = 6  # Over the finished picture, under the texts.
	add_child(layer)
	_glass.draw.connect(_draw_glass)
	layer.add_child(_glass)


## Nothing gets in here: no map, no splashes, and no drops on the picture. The window has its own.
func _build_view() -> void:
	var open := Image.create_empty(1, 1, false, Image.FORMAT_RGBAF)
	open.set_pixel(0, 0, Color(99999.0, 99999.0, 60.0, 1.0))
	var everywhere := ImageTexture.create_from_image(open)
	for near: float in [0.0, 1.0]:
		_rain.append(_sheet(self, preload("res://shaders/siren_rain.gdshader"), -11, {"noise": NOISE, "map": everywhere, "near": near}))
	_smog.append(_sheet(self, preload("res://shaders/siren_smog.gdshader"), -11, {"noise": NOISE, "map": everywhere, "front": 0.0, "tones": PackedColorArray(SMOG)}))


func _sheet(on: Node, shader: Shader, z: int, values: Dictionary) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = shader
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	r.material = m
	if z != 0:
		r.z_as_relative = false
		r.z_index = z
	r.visible = false
	on.add_child(r)
	return r


func _exit_tree() -> void:
	if Game.fx and Game.fx.siren == self:
		Game.fx.siren = null


# --------------------------------------------------------------------------- what others ask

## The wind of the siren, for grass and everything else that weighs nothing. First it drops, then it comes back
## the other way, towards the plant.
func air_at(at: Vector2) -> Vector2:
	var much := room.wind_now()
	return Vector2(much * (150.0 + 60.0 * sin(_time * 1.1 + at.x * 0.005) + 40.0 * sin(_time * 2.7 + at.x * 0.013)), 0.0)


## A bloom tears the smog open. Small gusts only stir it.
func on_burst(at: Vector2, radius: float, power: float, _dir: Vector2) -> void:
	if power < 0.7 or room.smog_now() <= 0.0:
		return
	_holes[_next_hole] = Vector4(at.x, at.y, minf(100.0, radius * 1.25), 1.0)
	_next_hole = (_next_hole + 1) % 4


func in_hole(at: Vector2) -> bool:
	for h in _holes:
		if h.w > 0.35 and at.distance_to(Vector2(h.x, h.y)) < h.z * h.w:
			return true
	return false


## Where the smoke of the plant and its light come from, on the screen.
func plant_at() -> Vector2:
	var x := fposmod(PLANT.x - corner.x * 0.07 - 520.0, 1280.0)
	return Vector2(x if x < 960.0 else x - 1280.0, PLANT.y - corner.y * 0.05)


func shine(on: Node2D, seen: Rect2) -> void:
	var much := room.smog_now()
	if much > 0.1:
		var y := room.smog_y()
		if y < seen.end.y:
			Dark.strip(on, PackedVector2Array([Vector2(seen.position.x, y), Vector2(seen.end.x, y)]), PackedFloat32Array([0.3 * much, 0.3 * much]), 60.0, 200.0, Color("#b9c84a"))


# --------------------------------------------------------------------------- every frame

## The room calls this once the camera is in place. `dt` runs faster while the duck sleeps through it.
func step(at: Vector2, dt: float) -> void:
	corner = at
	global_position = at
	_time += dt
	var on := room.event != SwampRoom.CALM or room.wet_now() > 0.0
	if on != visible:
		visible = on
		_glass.visible = on
		for n: CanvasItem in [_deck, _rags, _lamps, _bow, _flock]:
			if n:
				n.visible = on
		if not on:
			_leave()
	if not on:
		return
	if map:
		Game.fx.siren = self
		map.refresh(at.x)
	var rain := room.rain_now()
	_fall += dt * 520.0
	for i in 4:
		_holes[i].w = maxf(0.0, _holes[i].w - dt * 0.95)
	_step_far(dt)
	for r in _rain:
		r.visible = rain > 0.0
		_fit(r)
	if rain > 0.0:
		var dry := Vector3(-999, 0, 0)
		var u: Umbrella = room.duck.umbrella
		if room.duck.under_umbrella():
			var c := room.duck.canopy_center() - at
			dry = Vector3(c.x, c.y, u.canopy_radius() + 1.0)
		for r in _rain:
			var m: ShaderMaterial = r.material
			m.set_shader_parameter("amount", rain)
			m.set_shader_parameter("fall", _fall)
			m.set_shader_parameter("corner", at)
			m.set_shader_parameter("dry", dry)
	_step_smog()
	if map == null:
		return
	_step_wet()
	bits.step(dt)
	_step_glass(dt, rain)


## Behind a window only that much of it is painted.
func _fit(r: ColorRect) -> void:
	if view.has_area():
		var part := Rect2(view.position - corner, view.size).intersection(Rect2(0, 0, 640, 360))
		r.position = part.position
		r.size = part.size
		r.visible = r.visible and part.size.x > 1.0


func _step_far(dt: float) -> void:
	if _far == null:
		return
	var come := room.clouds_now()
	var gone := room.clearing_now()
	_drift += dt * 0.021
	_deck.visible = come > 0.0 and gone < 1.0
	_rags.visible = _deck.visible and come > 0.5
	if _deck.visible:
		var m: ShaderMaterial = _deck.material
		m.set_shader_parameter("front", come)
		m.set_shader_parameter("back", gone * 760.0)
		m.set_shader_parameter("plant", plant_at())
		m.set_shader_parameter("drift", _drift)
		m.set_shader_parameter("slide", corner.x * 0.05)
	if _rags.visible:
		var m: ShaderMaterial = _rags.material
		_rags.position.y = roundf(lerpf(-120.0, 6.0, smoothstep(0.5, 1.0, come)) - 130.0 * smoothstep(0.0, 0.5, gone) - corner.y * 0.06)
		m.set_shader_parameter("top", _rags.position.y)
		m.set_shader_parameter("scroll", corner.x * 0.1 - _time * 26.0)
		m.set_shader_parameter("sun", plant_at())
	var sick := come * (1.0 - gone)
	for i in _far._fogs.size():
		var m: ShaderMaterial = _far._fogs[i].material
		var was := _fog_was[i]
		m.set_shader_parameter("tint", was.lerp(SICK_FOG, sick))
		m.set_shader_parameter("strength", [0.34, 0.3, 0.26][i] * lerpf(1.0, 1.55, maxf(sick, room.smog_now())))
	_lamps.queue_redraw()
	_bow.visible = gone > 0.0
	if _bow.visible:
		_bow.queue_redraw()
	# The birds are up and away before anybody else has understood.
	var age := room.event_t - 1.1 if room.event == SwampRoom.WARNING else 99.0
	_flock.visible = age > 0.0 and age < 7.5
	if _flock.visible:
		if _flock_from == Vector2.ZERO:
			_flock_from = Vector2(_luck.randf_range(200, 460), 0.0)
		_flock.paint.set_shader_parameter("amount", 1.0)
		_flock.paint.set_shader_parameter("start", Vector2(_flock_from.x, 276.0 - corner.y * 0.42))
		_flock.paint.set_shader_parameter("age", age * 1.5)


func _step_smog() -> void:
	var much := room.smog_now()
	var y := room.smog_y()
	for r in _smog:
		r.visible = much > 0.0 and y - 30.0 < corner.y + 360.0
		_fit(r)
		if not r.visible:
			continue
		var m: ShaderMaterial = r.material
		m.set_shader_parameter("show", smoothstep(0.0, 0.3, much))
		m.set_shader_parameter("surface", y)
		m.set_shader_parameter("duck", room.duck.center())
		m.set_shader_parameter("corner", corner)
		var holes := PackedVector4Array()
		for h in _holes:
			holes.append(Vector4(h.x, h.y, h.z, smoothstep(0.0, 0.6, h.w)))
		m.set_shader_parameter("holes", holes)
		var roofs := PackedVector4Array()
		for s: Shelter in get_tree().get_nodes_in_group("shelter"):
			if roofs.size() < 6 and Rect2(corner, Vector2(640, 360)).intersects(Rect2(s.global_position, s.size)):
				roofs.append(Vector4(s.global_position.x, s.global_position.y, s.size.x, s.size.y))
		m.set_shader_parameter("roof_count", roofs.size())
		roofs.resize(6)
		m.set_shader_parameter("roofs", roofs)


func _step_wet() -> void:
	var wet := room.wet_now()
	_wet.visible = wet > 0.0
	if not _wet.visible:
		return
	var m: ShaderMaterial = _wet.material
	m.set_shader_parameter("corner", corner)
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("gleam", room.gleam_now())
	var dry := Vector3(-9999, 0, 0)
	if room.duck.under_umbrella() and room.rain_now() > 0.0:
		var c := room.duck.canopy_center()
		dry = Vector3(c.x, c.y, room.duck.umbrella.canopy_radius())
	m.set_shader_parameter("dry", dry)


## Puts back everything that was only borrowed.
func _leave() -> void:
	_runs.clear()
	if bits:
		bits.clear()
	_flock_from = Vector2.ZERO
	if Game.fx.siren == self:
		Game.fx.siren = null
	if _far:
		for i in _far._fogs.size():
			var m: ShaderMaterial = _far._fogs[i].material
			m.set_shader_parameter("tint", _fog_was[i])
			m.set_shader_parameter("strength", [0.34, 0.3, 0.26][i])


# --------------------------------------------------------------------------- drawing

## The warning lights on the chimneys, slow and all together.
func _draw_lamps() -> void:
	var much := room.alarm_now()
	if much <= 0.0:
		return
	var beat := pow(0.5 + 0.5 * sin(_time * 3.4), 1.5)
	var at := plant_at() - PLANT
	for l in LAMPS:
		var p := (at + l).round()
		var r := lerpf(12.0, 44.0, beat) * much
		_lamps.draw_texture_rect(GLOW, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.24, 0.12, (0.25 + 0.75 * beat) * much))
		_lamps.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.42, 0.28, much))


## Thin, and only for a moment. You are not even sure you saw it.
func _draw_bow() -> void:
	var much := room.rainbow_now()
	if much <= 0.0:
		return
	var at := Vector2(170.0 - corner.x * 0.03, 330.0 - corner.y * 0.05)
	for i in RAINBOW.size():
		_bow.draw_arc(at, 236.0 - i * 2.0, PI * 1.02, PI * 1.98, 64, Color(RAINBOW[i], 0.2 * much), 2.0)


## Drops on the glass of the picture. They cling, let go and run. Never in the middle, where you are looking.
func _step_glass(dt: float, rain: float) -> void:
	var open := 1.0 if not room.is_dry(room.duck.center()) else 0.35
	if rain > 0.3 and _runs.size() < 13 and _luck.randf() < dt * 3.2 * rain * open:
		var x := _luck.randf_range(6, 634)
		var duck_x := room.duck.global_position.x - corner.x
		if absf(x - duck_x) > 105.0:
			_runs.append({"p": Vector2(x, _luck.randf_range(-6, 170)), "from": 0.0, "go": 0.0, "wait": _luck.randf_range(0.1, 0.9), "size": _luck.randi_range(3, 5), "t": 0.0, "trail": PackedVector2Array()})
			_runs[-1].from = _runs[-1].p.y
	for i in range(_runs.size() - 1, -1, -1):
		var r := _runs[i]
		r.t += dt
		r.wait -= dt
		if r.wait < 0.0:
			r.go = minf(r.go + dt * 420.0, 90.0 + r.size * 46.0)
			if _luck.randf() < dt * 2.6:  # It catches on something.
				r.wait = _luck.randf_range(0.08, 0.5)
				r.go = 0.0
				r.p.x += _luck.randi_range(-1, 1)
		r.p.y += r.go * dt
		if r.trail.is_empty() or r.p.distance_to(r.trail[-1]) > 7.0:
			r.trail.append(r.p.round())
			if r.trail.size() > 12:
				r.trail.remove_at(0)
		if r.p.y > 372.0 or r.t > 7.0 or (rain <= 0.0 and r.t > 3.0):
			_runs.remove_at(i)
	if not _runs.is_empty() or rain > 0.0 or room.event == SwampRoom.OVER:
		_glass.queue_redraw()


func _draw_glass() -> void:
	for r in _runs:
		var fade := 1.0 - smoothstep(5.0, 7.0, r.t)
		var trail: PackedVector2Array = r.trail
		for k in range(1, trail.size()):  # The wet way it came, with the light on one side of it.
			var a := float(k) / trail.size() * fade
			var tall := trail[k].y - trail[k - 1].y
			_glass.draw_rect(Rect2(trail[k - 1].x - 1.0, trail[k - 1].y, 2.0, tall), Color(0.02, 0.035, 0.04, 0.55 * a))
			_glass.draw_rect(Rect2(trail[k - 1].x + 1.0, trail[k - 1].y, 1.0, tall), Color(0.78, 0.8, 0.62, 0.14 * a))
		var p: Vector2 = r.p.round()
		var s: float = r.size
		var ink := Color(0.015, 0.03, 0.035, 0.84 * fade)
		_glass.draw_rect(Rect2(p + Vector2(-floorf(s * 0.5), -s), Vector2(s, s)), ink)
		_glass.draw_rect(Rect2(p + Vector2(-floorf(s * 0.5) + 1.0, -s - 2.0), Vector2(s - 2.0, s + 3.0)), ink)
		_glass.draw_rect(Rect2(p + Vector2(0.0, -s), Vector2(1, 2)), Color(0.82, 0.85, 0.68, 0.85 * fade))
		_glass.draw_rect(Rect2(p + Vector2(-1.0, -1.0), Vector2(2, 1)), Color(0.5, 0.55, 0.42, 0.5 * fade))
