class_name PondWater
extends Sewer
## One basin of the fish farm. Every basin has its own water level. A sluice can change it for a while, and the
## valve in the pump house (Game.done["ponds_low"]) changes it for good.

## How far down the water goes once the valve in the pump house has been turned. 0 stays as it is.
@export var falls := 0.0
## Height of the walls around it, in the world.
@export var rim := 300.0
## Never freezes, and nothing lives in it.
@export var steams := false

const WALL := preload("res://art/fill_concrete.png")
const SLOW := 7.0  ## Pixels a second that a level goes back to where it belongs.

var level := 0.0  ## Where the surface wants to be, in the world.
var bottom := 0.0
var held := false  ## A sluice decides about the level right now.
var _full := 0.0
var _steam := 0.0
var _far := Node2D.new()
var _reeds := {}
var _dark := 0.0


func _ready() -> void:
	deep = true
	tint = Color("#0b242b") if not steams else Color("#1d3a36")
	shine_color = Color("#fcdb99") if not steams else Color("#dfe6b8")
	super()
	bottom = global_position.y + depth
	_full = global_position.y
	level = home()
	_move_to(level)
	_far.z_as_relative = false
	_far.z_index = -12
	_far.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_far)
	_far.draw.connect(_draw_far_wall)
	_find_reeds.call_deferred()


## The reeds that stand in it go up and down with it.
func _find_reeds() -> void:
	for g in get_tree().get_nodes_in_group("airy"):
		if g is Grass and g.global_position.x > global_position.x - 4.0 and g.global_position.x + g.width < global_position.x + width + 4.0 and absf(g.global_position.y - _full) < 14.0:
			_reeds[g] = g.global_position.y - _full
	_move_to(global_position.y)


## Its level when nobody touches it.
func home() -> float:
	return _full + (falls if Game.done.has("ponds_low") else 0.0)


func _move_to(y: float) -> void:
	global_position.y = y
	depth = bottom - y
	_far.queue_redraw()
	for g: Node2D in _reeds:
		g.global_position.y = y + _reeds[g]


func _physics_process(dt: float) -> void:
	if not held:
		level = move_toward(level, home(), SLOW * dt)
	if absf(level - global_position.y) > 0.01:
		_move_to(level)


func _process(dt: float) -> void:
	super(dt)
	if not visible:
		return
	_darken()
	if absf(flow) > 30.0 and randf() < dt * absf(flow) * 0.12:
		var x := global_position.x + randf() * width
		poke(x, randf_range(-14, 14))
	if steams:
		_steam -= dt
		if _steam < 0.0:
			_steam = 0.07
			var x := global_position.x + randf_range(8.0, width - 8.0)
			Game.fx.breath(Vector2(x, surface_at(x) - 2.0), Vector2(randf_range(-5, 5), -34), 1, Color("#d3d3b4"))
			if randf() < 0.22:
				Game.fx.smoke(Vector2(x, surface_at(x) - 4.0), 1, 5.0, Color("#a9b39c"), 34.0)
			if randf() < 0.3:
				Game.fx.bubble(Vector2(x, surface_at(x)), Color("#cfe0b4"))


## When the siren sounds, the ponds go dark with the sky.
func _darken() -> void:
	var room := get_tree().current_scene as SwampRoom
	if room == null:
		return
	var dark := room.dark_now() * (1.0 - room.clearing_now())
	if dark == _dark and dark == 0.0:
		return
	_dark = dark
	_rough = 0.25 * room.rain_now()
	_mesh_mat.set_shader_parameter("deep", tint.lerp(Color("#070f16"), 0.8 * dark))
	_mesh_mat.set_shader_parameter("shine", shine_color.lerp(Color("#93a49a"), 0.85 * dark))


func _draw() -> void:
	_mesh_mat.set_shader_parameter("flow", flow)
	super()


## The wall on the other side. The water has left its marks on it, one for every dry summer.
func _draw_far_wall() -> void:
	var top := rim + 1.0 - global_position.y
	var tall := bottom - rim
	var at := Vector2(global_position.x, rim)
	_far.draw_texture_rect_region(WALL, Rect2(0, top, width, tall), Rect2(at * 0.5, Vector2(width, tall)), Color(0.62, 0.7, 0.68))
	_far.draw_rect(Rect2(0, top, width, 2), Color("#8a9a80"))
	_far.draw_rect(Rect2(0, top + 2, width, 2), Color("#0f262c"))
	var full := _full - global_position.y
	var white := Color("#c2c4a2") if steams else Color("#6d7f62")
	for k in 3:
		_far.draw_rect(Rect2(0, full + 1.0 + k * 9.0 + k * k * 3.0, width, 2 - int(k > 0)), Color(white, 0.55 - k * 0.12))
	for i in int(width / 17.0):  # Weed that hangs where the water used to be.
		var x := i * 17.0 + fposmod(i * 7.7 + at.x * 0.3, 11.0)
		_far.draw_rect(Rect2(x, full, 1 + i % 2, 4 + (i * 13) % 15), Color("#3b5a43", 0.8) if not steams else Color("#b5b894", 0.5))
