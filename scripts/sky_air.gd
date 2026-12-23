class_name SkyAir
extends Node2D
## The air between you and the city: bars of low sun, dust, leaves, fireflies, rain, and the wet
## street that mirrors it all. It sits on the screen and the room tells it what the weather does.

const STREET := "road"
const LIGHT := preload("res://shaders/sky_light.gdshader")

var storm := 0.0
var tear := 0.0  ## The clouds have opened, and one beam comes down.
var tear_at := 0.0  ## Where it lands, in the room.
var after := 0.0
var indoors := 0.0
var wind := 1.0

var _mood := "street"
var _gone := 0.0
var _swarms := {}
var _streets: Array[Rect2] = []
var _houses: Array[House] = []
var _light := ColorRect.new()
var _light_paint := ShaderMaterial.new()
var _fronts: Array[Array] = []  ## Every house with the light that falls on its front: house, picture, paint.
var _wet := ColorRect.new()
var _wet_paint := ShaderMaterial.new()
var _copy := BackBufferCopy.new()


## Looks around the room once, for streets that can get wet and houses you can go into.
func settle(room: Node, mood: String) -> void:
	_mood = mood
	for n in room.find_children("*", "StaticBody2D", true, false):
		if n is Solid and n.look == STREET and not n.one_way and n.visible and n.size.x > 200.0 and mood != "inside":
			_streets.append(Rect2(n.global_position, n.size))
	for n in room.find_children("*", "Node2D", true, false):
		if n is House:
			if not n.only_front:
				_houses.append(n)
			var r := ColorRect.new()
			var m := ShaderMaterial.new()
			_overlay(r, m, LIGHT, -8 if n.only_front else 19)
			r.size = Vector2(n.width, n.height())
			m.set_shader_parameter("glow", 0.15)
			_fronts.append([n, r, m])
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_screen(_copy, 19)
	_overlay(_wet, _wet_paint, preload("res://shaders/sky_wet.gdshader"), 19)
	_overlay(_light, _light_paint, LIGHT, 19)
	_light.size = Vector2(640, 360)
	var low := mood in ["street", "yard", "stop"]
	_swarm("dust", 70, Color("#ffe0c4"), 60)
	_swarm("leaf", 34 if mood != "inside" else 10, Color(1, 1, 1, 0.85), 60)
	_swarm("seed", 16 if mood != "inside" else 5, Color("#d8c8bc", 0.7), 60)
	if low:
		_swarm("firefly", 16 if mood != "yard" else 30, Color("#d3df86"), 17)
	if mood != "inside":
		_swarm("rain", 150, Color("#aebfd2", 0.42), 60, 1.15)
		_swarms["rain_mid"] = SkySwarm.make("rain", 220, Color("#93a5bd", 0.34), 0.8)
		_screen(_swarms["rain_mid"], -9)


func _screen(n: CanvasItem, z: int) -> void:
	n.z_as_relative = false
	n.z_index = z
	add_child(n)


func _overlay(r: ColorRect, m: ShaderMaterial, shader: Shader, z: int) -> void:
	m.shader = shader
	m.set_shader_parameter("air", CityBackdrop.AIR)
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen(r, z)


func _swarm(kind: String, count: int, tint: Color, z: int, near := 1.0) -> void:
	_swarms[kind] = SkySwarm.make(kind, count, tint, near)
	_screen(_swarms[kind], z)


func follow(corner: Vector2, dt: float) -> void:
	global_position = corner
	_gone += dt * 15.0 * wind * (1.0 + 5.0 * storm)
	var goal := 1.0 if _mood == "inside" else 0.0
	for h in _houses:
		if h.shown < 0.5:
			goal = 1.0
	indoors = move_toward(indoors, goal, dt * 2.5)
	var out := 1.0 - indoors
	_swarms["dust"].many((1.0 - storm) * (0.6 + 0.4 * _light_now()))
	_swarms["leaf"].many((0.55 + 0.45 * storm) * (0.35 + 0.65 * out))
	_swarms["seed"].many((1.0 - storm) * (0.4 + 0.6 * out))
	if _swarms.has("firefly"):
		_swarms["firefly"].many((1.0 - storm) * (0.3 + 0.7 * out))
		if not _streets.is_empty():
			_swarms["firefly"].paint.set_shader_parameter("ground", _streets[0].position.y)
	if _swarms.has("rain"):
		_swarms["rain"].many(storm * (0.12 + 0.88 * out))
		_swarms["rain_mid"].many(storm)
	for k: String in _swarms:
		_swarms[k].follow(corner, _gone)
	var sun := _light_now()
	_shine(_light_paint, corner, corner, sun, 0.0)
	_light_paint.set_shader_parameter("indoors", indoors)
	_light_paint.set_shader_parameter("shaft", Vector3(tear_at - corner.x, tear * (1.0 - storm), 74.0))
	var seen := Rect2(corner, Vector2(640, 360))
	for f in _fronts:
		var h: House = f[0]
		var at := h.global_position - Vector2(0, h.height())
		f[1].visible = h.shown > 0.02 and seen.intersects(Rect2(at, f[1].size))
		if f[1].visible:
			f[1].position = at - corner
			_shine(f[2], corner, at, sun * h.shown, 0.42 * h.shown * (1.0 - 0.7 * storm))
	_wade(corner)


func _shine(m: ShaderMaterial, corner: Vector2, spot: Vector2, sun: float, shade: float) -> void:
	m.set_shader_parameter("corner", corner)
	m.set_shader_parameter("spot", spot)
	m.set_shader_parameter("sun", sun)
	m.set_shader_parameter("shade", shade)


func _light_now() -> float:
	return {"high": 0.8, "inside": 0.8}.get(_mood, 1.0) * lerpf(1.0, 1.5, after) * (1.0 - storm)


func _wade(corner: Vector2) -> void:
	var seen := false
	for s in _streets:
		var part := s.intersection(Rect2(corner, Vector2(640, 360)))
		if part.size.x > 8.0 and s.position.y > corner.y and s.position.y < corner.y + 358.0:
			_wet.position = Vector2(part.position.x, s.position.y) - corner
			_wet.size = Vector2(part.size.x, 40.0)
			_wet_paint.set_shader_parameter("surface", s.position.y - corner.y)
			_wet_paint.set_shader_parameter("corner_x", corner.x)
			_wet_paint.set_shader_parameter("wet", storm)
			seen = true
			break
	_wet.visible = seen
	_copy.visible = seen


## Where drops land. Null means there is no street on the screen.
func street_y(corner: Vector2) -> Variant:
	for s in _streets:
		if s.position.y > corner.y and s.position.y < corner.y + 360.0:
			return s.position.y
	return null
