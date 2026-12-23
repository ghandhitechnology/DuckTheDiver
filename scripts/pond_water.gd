class_name PondWater
extends Sewer
## One basin of the fish farm. Every basin has its own water level. A sluice can change it for a while, and the
## valve in the pump house (Game.done["ponds_low"]) changes it for good.

## How far down the water goes once the valve in the pump house has been turned. 0 stays as it is.
@export var falls := 0.0
## Never freezes, and nothing lives in it.
@export var steams := false

const SLOW := 7.0  ## Pixels a second that a level goes back to where it belongs.

var level := 0.0  ## Where the surface wants to be, in the world.
var bottom := 0.0
var held := false  ## A sluice decides about the level right now.
var _full := 0.0
var _steam := 0.0


func _ready() -> void:
	deep = true
	tint = Color("#0b242b") if not steams else Color("#1d3a36")
	shine_color = Color("#fcdb99") if not steams else Color("#dfe6b8")
	super()
	bottom = global_position.y + depth
	_full = global_position.y
	level = home()
	_move_to(level)


## Its level when nobody touches it.
func home() -> float:
	return _full + (falls if Game.done.has("ponds_low") else 0.0)


func _move_to(y: float) -> void:
	global_position.y = y
	depth = bottom - y


func _physics_process(dt: float) -> void:
	if not held:
		level = move_toward(level, home(), SLOW * dt)
	if absf(level - global_position.y) > 0.01:
		_move_to(level)


func _process(dt: float) -> void:
	super(dt)
	if not visible:
		return
	if absf(flow) > 30.0 and randf() < dt * absf(flow) * 0.12:
		var x := global_position.x + randf() * width
		poke(x, randf_range(-14, 14))
	if steams:
		_steam -= dt
		if _steam < 0.0:
			_steam = 0.09
			var x := global_position.x + randf_range(8.0, width - 8.0)
			Game.fx.breath(Vector2(x, surface_at(x) - 2.0), Vector2(randf_range(-5, 5), -26), 1, Color("#c8cbb0", 0.75))
			if randf() < 0.3:
				Game.fx.bubble(Vector2(x, surface_at(x)), Color("#cfe0b4"))


func _draw() -> void:
	_mesh_mat.set_shader_parameter("flow", flow)
	super()
