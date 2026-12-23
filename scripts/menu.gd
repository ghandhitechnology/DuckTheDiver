class_name Menu
extends Control
## A short list of choices, for the title screen and the pause menu. It works with keys, a gamepad
## and the mouse.
##
## Every choice is a dictionary: text, and one of
##   run      a function to call when it is chosen
##   change   a function that gets -1 or 1, with value: a function that returns the text beside it

signal back

const GAP := 23.0
const SIZE := 16
const BRIGHT := Color(1.0, 0.95, 0.84)
const DIM := Color(0.8, 0.85, 0.83)

var choices: Array[Dictionary] = []
var at := 0
var middle := Vector2(320, 190)
var shown := 1.0
var _time := 0.0
var _hop := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Hud.small == null:
		Hud.small = load("res://fonts/silkscreen.woff2")


func offer(list: Array[Dictionary], first := 0) -> void:
	choices = list
	at = clampi(first, 0, list.size() - 1)
	_hop = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or choices.is_empty() or shown <= 0.0:
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_mouse(event)
		return
	if not event.is_pressed() or (event.is_echo() and not (event.is_action("move_left") or event.is_action("move_right"))):
		return
	var used := true
	if event.is_action_pressed("aim_up"):
		_move(-1)
	elif event.is_action_pressed("aim_down"):
		_move(1)
	elif event.is_action_pressed("move_left", true) and choices[at].has("change"):
		_change(-1)
	elif event.is_action_pressed("move_right", true) and choices[at].has("change"):
		_change(1)
	elif event.is_action_pressed("jump") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		_choose()
	elif event.is_action_pressed("pause") or event.is_action_pressed("dash"):
		back.emit()
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


func _mouse(event: InputEventMouse) -> void:
	for i in choices.size():
		if absf(event.position.x - middle.x) < 130.0 and absf(event.position.y - _line(i) + 6.0) < GAP * 0.5:
			if i != at:
				_move(i - at)
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				if choices[i].has("change"):
					_change(1 if event.position.x > middle.x else -1)
				else:
					_choose()
				get_viewport().set_input_as_handled()
			return


func _move(by: int) -> void:
	at = posmod(at + by, choices.size())
	_hop = 1.0
	Game.sfx("tink", -16.0, 0.03, 0.8)


func _change(by: int) -> void:
	choices[at].change.call(by)
	_hop = 0.5
	Game.sfx("tink", -12.0, 0.0, 1.0)


func _choose() -> void:
	if choices[at].has("change"):
		_change(1)
	elif choices[at].has("run"):
		Game.sfx("tink", -9.0, 0.0, 1.3)
		choices[at].run.call()


func _line(i: int) -> float:
	return roundf(middle.y + i * GAP)


func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	_time += real
	_hop = maxf(0.0, _hop - real * 5.0)
	queue_redraw()


func _draw() -> void:
	for i in choices.size():
		var c := choices[i]
		var on := i == at
		var text: String = c.text
		if c.has("value"):
			text += "  < %s >" % c.value.call() if on else "    %s" % c.value.call()
		var p := Vector2(middle.x, _line(i) - (roundf(2.0 * sin(_hop * PI)) if on else 0.0))
		Hud.label(self, p, text, Color(BRIGHT if on else DIM, shown * (1.0 if on else 0.8)), Hud.small, SIZE)
		if on:  # Two small feathers point at it.
			var w := Hud.small.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x * 0.5 + 12.0 + sin(_time * 4.0) * 1.5
			for side: float in [-1.0, 1.0]:
				var q := p + Vector2(side * w, -5)
				draw_line(q, q + Vector2(side * 6, -1), Color(1, 1, 1, shown), 2.0)
				draw_line(q + Vector2(side * 4, -1), q + Vector2(side * 8, -3), Color(1.0, 0.85, 0.6, shown), 1.0)


# --------------------------------------------------------------------------- pages that both menus have

## Sound, picture and shaking. `done` is what the last line does.
static func settings(done: Callable) -> Array[Dictionary]:
	return [
		{"text": "SOUND", "value": func(): return str(Pause.volume), "change": func(by: int): Pause.set_volume(Pause.volume + by)},
		{"text": "FULL SCREEN", "value": func(): return "ON" if Pause.full else "OFF", "change": func(_by: int): Pause.set_full(not Pause.full)},
		{"text": "SCREEN SHAKE", "value": func(): return "ON" if Game.shaking > 0.0 else "OFF", "change": func(_by: int): Pause.set_shaking(Game.shaking == 0.0)},
		{"text": "BACK", "run": done},
	]


const KEYS := [["MOVE AND AIM", "ARROWS OR WASD", "LEFT STICK"], ["JUMP", "Z OR SPACE", "A"], ["ATTACK", "X OR J", "X"], ["UMBRELLA", "C OR K", "RT OR RB"],
	["DASH", "SHIFT OR L", "B"], ["EAT TO HEAL", "V OR I  (HOLD)", "Y"], ["READ, SLEEP, DOORS", "UP", "UP"], ["PAUSE", "ESC", "START"]]

static func draw_keys(on: CanvasItem, top: float, a: float) -> void:
	var y := top
	for k: Array in KEYS:
		var x := 172.0
		for i in 3:
			on.draw_string(Hud.small, Vector2(x, y), k[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(DIM if i == 0 else BRIGHT, a))
			x += 128.0
		y += 15.0
