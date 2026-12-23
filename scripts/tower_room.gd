class_name TowerRoom
extends SwampRoom
## The watchtower. You climb out of the swamp, through a bank of mist and into the evening light. Step out on
## the roof at the top, and the picture draws back until the whole world lies there. Sit still for a while,
## and forty-one birds cross the sun.

const ABOVE := 46.0
const BELOW := -52.0  ## While you fall, the picture looks where you are going.
const RISES := 118.0  ## How far the picture lifts when you stand on the roof.
const STILL := 4.5  ## Seconds without moving before the flock comes.

@export var roof_y := -1034.0
@export var roof_left := 380.0
@export var roof_right := 620.0

var view: TowerView
var _falling_for := 0.0
var _gaze := ABOVE
var _out_for := 0.0  ## Seconds on the roof.
var _still_for := 0.0
var _flown := false
var _veil := ColorRect.new()
var _paint := ShaderMaterial.new()
var _high := AudioStreamPlayer.new()


func _ready() -> void:
	super()
	view = backdrop.view
	_paint.shader = preload("res://shaders/tower_mist.gdshader")
	_paint.set_shader_parameter("noise", preload("res://art/noise.png"))
	_paint.set_shader_parameter("bank", 0.34)
	_veil.material = _paint
	_veil.size = Vector2(640, 360)
	_veil.z_index = 40
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_high.stream = Game.loop("tower_wind")
	_high.volume_db = -70.0
	add_child(_high)
	if not Game.muted:
		_high.play()


## On the roof of the hide?
func on_roof() -> bool:
	var p := duck.global_position
	return p.y < roof_y + 4.0 and p.y > roof_y - 90.0 and p.x > roof_left and p.x < roof_right


func _wanted() -> Vector2:
	var goal := super()
	if view:
		goal.y -= RISES * smoothstep(0.0, 1.0, view.open)
	return Vector2(goal.x, clampf(goal.y, bounds.position.y + 180.0, bounds.end.y - 180.0))


func _process(dt: float) -> void:
	var down := not duck.is_on_floor() and duck.velocity.y > 40.0
	_falling_for = minf(1.0, _falling_for + dt) if down else maxf(0.0, _falling_for - dt * 4.0)
	_gaze = lerpf(_gaze, BELOW if _falling_for > 0.45 else ABOVE, 1.0 - pow(0.14, dt))
	look_up = _gaze
	_look_out(dt)
	var corner := camera.position - Vector2(320, 180)
	_veil.global_position = corner
	_veil.visible = corner.y < TowerView.LOW.y + 60.0 and corner.y > TowerView.LOW.x - 420.0
	_paint.set_shader_parameter("top", TowerView.LOW.x - corner.y)
	_paint.set_shader_parameter("bottom", TowerView.LOW.y - corner.y)
	_paint.set_shader_parameter("slide", corner.x * 2.4 + 311.0)
	super(dt)
	var up := clampf((300.0 - duck.global_position.y) / 1300.0, 0.0, 1.0)
	_high.volume_db = lerpf(-34.0, -9.0, sqrt(up)) - 9.0 * smoothstep(0.2, 1.0, view.open)
	_high.pitch_scale = 0.9 + 0.2 * up


func _look_out(dt: float) -> void:
	var out := on_roof() and duck.is_on_floor()
	_out_for = _out_for + dt if out else 0.0
	view.open = move_toward(view.open, 1.0 if _out_for > 0.35 or (view.open > 0.2 and on_roof()) else 0.0, dt * (0.34 if out else 0.7))
	var goal := 0.0
	if event == WARNING:
		goal = 0.25
	elif event == RAIN:
		goal = 1.0
	view.smog = move_toward(view.smog, goal, dt * (0.09 if goal > view.smog else 0.2))
	_still_for = _still_for + dt if out and view.open > 0.9 and duck.velocity.length() < 3.0 and event == CALM else 0.0
	if _still_for > STILL and view.flock < 0.0 and not _flown:
		_flown = true  # Once every time you climb up here.
		view.flock = 0.0
		Game.sfx("tower_flock", -8.0, 0.0)
		Game.done["saw_flock"] = true
