class_name Hud
extends CanvasLayer
## Health, food, notes and messages.

static var small: FontFile
static var body: FontFile
static var on_pad := false

var room: Node2D
var _note := ""
var _signed := ""
var _note_t := 0.0
var _note_open := false
var _banner := ""
var _banner_sub := ""
var _banner_t := 0.0
var _food_pop := 0.0
var _last_food := 0
var _hp_pop := 0.0
var _last_hp := 5
var _boss_shown := 0.0
var _boss_lag := 1.0

@onready var view: Control = $View


func _ready() -> void:
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	small = load("res://fonts/silkscreen.woff2")
	body = load("res://fonts/vt323.woff2")
	view.draw.connect(_draw_view)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		on_pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		on_pad = true


## Swaps {names} for the buttons of whatever the player is holding.
static func keys(text: String) -> String:
	var map := {
		"move": ["ARROWS", "STICK"], "jump": ["Z", "A"], "attack": ["X", "X"], "open": ["C", "RT"],
		"dash": ["SHIFT", "B"], "eat": ["V", "Y"], "up": ["UP", "UP"], "down": ["DOWN", "DOWN"], "restart": ["R", "BACK"],
	}
	for k in map:
		text = text.replace("{%s}" % k, "[%s]" % map[k][1 if on_pad else 0])
	return text


static func label(on: CanvasItem, at: Vector2, text: String, color: Color, font: FontFile = null, size := 8) -> void:
	var f: FontFile = font if font else small
	if f == null:
		return
	var lines := text.split("\n")
	for i in lines.size():
		var w := f.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var p := Vector2(roundf(at.x - w / 2.0), roundf(at.y + i * (size + 3)))
		for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
			on.draw_string(f, p + o, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.03, 0.09, 0.12, color.a * 0.85))
		on.draw_string(f, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func show_note(text: String, signed_by: String) -> void:
	_note = text
	_signed = signed_by
	_note_open = true
	_note_t = 0.0
	get_tree().paused = true


func banner(title: String, sub := "") -> void:
	_banner = title
	_banner_sub = sub
	_banner_t = 5.0


func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	_note_t += real
	if _note_open and _note_t > 0.25 and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("aim_up")
			or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("umbrella")):
		_note_open = false
		get_tree().paused = false
	_banner_t -= real
	_food_pop = maxf(0.0, _food_pop - real * 4.0)
	_hp_pop = maxf(0.0, _hp_pop - real * 3.0)
	var duck := Game.player
	if duck:
		if duck.food != _last_food:
			_food_pop = 1.0
			_last_food = duck.food
		if duck.hp != _last_hp:
			_hp_pop = 1.0
			_last_hp = duck.hp
	view.queue_redraw()


func _draw_view() -> void:
	var duck := Game.player
	if duck == null:
		return
	for i in Duckling.MAX_HP:
		_egg(Vector2(15 + i * 13, 16), i < duck.hp, _hp_pop if i == duck.hp else 0.0)
	for i in Duckling.MAX_FOOD:
		_seed(Vector2(12 + i * 7, 31), i < duck.food, _food_pop if i == duck.food - 1 else 0.0)
	# Energy stored in the umbrella.
	if duck.umbrella.tension > 0:
		for i in 3:
			var p := Vector2(86 + i * 7, 16)
			view.draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color("#0a1a22"))
			view.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color("#ffcf4a") if i < duck.umbrella.tension else Color("#31525a"))
	_draw_boss()
	_draw_use(duck)
	if _banner_t > 0.0:
		var a := minf(1.0, minf(_banner_t, 5.0 - _banner_t) * 2.0)
		view.draw_rect(Rect2(0, 96, 640, 46), Color(0.02, 0.07, 0.09, 0.55 * a))
		label(view, Vector2(320, 119), _banner, Color(1.0, 0.9, 0.65, a), small, 16)
		label(view, Vector2(320, 133), keys(_banner_sub), Color(0.86, 0.92, 0.88, a))
	if _note_open:
		_draw_note()


func _egg(p: Vector2, full: bool, pop: float) -> void:
	var c := Color("#f7ead0") if full else Color("#1d3a42")
	var o := Color("#0a1a22")
	view.draw_rect(Rect2(p + Vector2(-5, -4), Vector2(10, 10)), o)
	view.draw_rect(Rect2(p + Vector2(-3, -7), Vector2(6, 14)), o)
	view.draw_rect(Rect2(p + Vector2(-4, -3), Vector2(8, 8)), c)
	view.draw_rect(Rect2(p + Vector2(-2, -6), Vector2(4, 12)), c)
	if full:
		view.draw_rect(Rect2(p + Vector2(-4, 2), Vector2(8, 3)), Color("#d9b98a"))
		view.draw_rect(Rect2(p + Vector2(-2, 4), Vector2(4, 2)), Color("#d9b98a"))
		view.draw_rect(Rect2(p + Vector2(0, -4), Vector2(2, 3)), Color.WHITE)
	elif pop > 0.0:
		view.draw_rect(Rect2(p + Vector2(-6, -8), Vector2(12, 16)), Color(1, 0.4, 0.3, pop))


func _seed(p: Vector2, full: bool, pop: float) -> void:
	view.draw_rect(Rect2(p + Vector2(-2, -3), Vector2(5, 7)), Color("#0a1a22"))
	view.draw_rect(Rect2(p + Vector2(-1, -2), Vector2(3, 5)), (Color("#e8b04a") if full else Color("#1d3a42")).lerp(Color.WHITE, pop))
	if full:
		view.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 2)), Color("#fff0b8"))


func _draw_boss() -> void:
	var foe: Heron = room.heron if room else null
	var on := foe != null and foe.active() and foe.state != Heron.S.SLEEP
	_boss_shown = move_toward(_boss_shown, 1.0 if on else 0.0, 0.05)
	if _boss_shown <= 0.0 or foe == null:
		_boss_lag = 1.0
		return
	var a := _boss_shown
	var r := Rect2(200, 340, 240, 4)
	var f := clampf(foe.hp / Heron.MAX_HP, 0.0, 1.0)
	_boss_lag = maxf(f, _boss_lag - 0.004)
	view.draw_rect(r.grow(1), Color(0.03, 0.09, 0.12, 0.85 * a))
	view.draw_rect(Rect2(r.position, Vector2(r.size.x * _boss_lag, 4)), Color(1.0, 0.92, 0.75, a))
	view.draw_rect(Rect2(r.position, Vector2(r.size.x * f, 4)), Color(0.86, 0.3, 0.26, a))
	# Balance. When it runs out the heron falls over.
	var b := clampf(foe.poise / Heron.MAX_POISE, 0.0, 1.0)
	view.draw_rect(Rect2(260, 347, 120, 2), Color(0.03, 0.09, 0.12, 0.85 * a))
	view.draw_rect(Rect2(320 - 60 * b, 347, 120 * b, 2), Color(1.0, 0.82, 0.38, a))
	label(view, Vector2(320, 336), "THE HERON", Color(0.93, 0.95, 0.9, a))


func _draw_use(duck: Duckling) -> void:
	if room == null or duck.state != Duckling.S.FREE:
		return
	if duck.umbrella.flipped:
		var at: Vector2 = view.get_viewport().get_canvas_transform() * (duck.global_position + Vector2(0, -52))
		label(view, at, keys("{attack}  WHIP IT BACK"), Color("#ffcf7a"))
		return
	for thing in get_tree().get_nodes_in_group("usable"):
		if thing.in_reach(duck.global_position):
			var p: Vector2 = view.get_viewport().get_canvas_transform() * (duck.global_position + Vector2(0, -44))
			label(view, p, keys(thing.use_text()), Color("#fff6da"))
			return


func _draw_note() -> void:
	var f := minf(1.0, _note_t * 7.0)
	view.draw_rect(Rect2(0, 0, 640, 360), Color(0.01, 0.05, 0.07, 0.62 * f))
	var lines := _note.split("\n")
	var h := 62.0 + lines.size() * 17.0
	var r := Rect2(174, roundf(180 - h / 2 + (1.0 - f) * 24.0), 292, h)
	view.draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.4 * f))
	view.draw_rect(r, Color("#e9dfc2", f))
	view.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color("#fbf5de", f))
	view.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x, 3)), Color("#b9ac88", f))
	view.draw_circle(r.position + Vector2(248, h - 26), 15.0, Color("#d2c197", f))
	view.draw_circle(r.position + Vector2(248, h - 26), 12.0, Color("#e3d7b5", f))
	for i in lines.size():
		view.draw_string(body, r.position + Vector2(20, 30 + i * 17), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#2d3a40", f))
	view.draw_string(body, r.position + Vector2(20, h - 16), _signed, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#8a4a3c", f))
