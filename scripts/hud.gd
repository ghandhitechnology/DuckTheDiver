class_name Hud
extends CanvasLayer
## Health, food, notes and messages.

static var small: FontFile
static var body: FontFile
static var on_pad := false

var room: Node2D
var _note := ""
var _signed := ""
var _picture: Texture2D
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
var _boss_hp := 0.0
var _boss_shake := 0.0
var _place := ""
var _place_t := 99.0
var _place_sub := ""
var _black := 0.0
var _black_goal := 0.0
var _title := ""
var _title_sub := ""
var _title_t := 9.0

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
		"dash": ["SHIFT", "B"], "eat": ["V", "Y"], "up": ["UP", "UP"], "upkey": ["UP", "UP"], "down": ["DOWN", "DOWN"], "restart": ["R", "BACK"],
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
		if p.x < 640.0 and p.x + w > 0.0:  # Near the side of the screen it moves in, so all of it can be read.
			p.x = roundf(clampf(p.x, 4.0, maxf(4.0, 636.0 - w)))
		for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
			on.draw_string(f, p + o, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.03, 0.09, 0.12, color.a * 0.85))
		on.draw_string(f, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func show_note(text: String, signed_by: String, picture: Texture2D = null) -> void:
	_picture = picture
	_note = text
	_signed = "- " + signed_by.trim_prefix("- ") if signed_by != "" else ""
	_note_open = true
	_note_t = 0.0
	get_tree().paused = true


## A boss makes its entrance: black bars close in and its name opens across the screen.
func title_card(boss: String, line: String) -> void:
	_title = boss
	_title_sub = line
	_title_t = 0.0


## The duck's name for a place, letter by letter.
func place_card(place: String) -> void:
	_place = place
	_place_sub = ""
	_place_t = -0.9


## The end of a chapter: like the name of a place, with a quiet line under it.
func chapter_card(title: String, line: String) -> void:
	place_card(title)
	_place_sub = line


## Fades the whole screen to black (1) or back again (0).
func fade(goal: float) -> void:
	_black = 1.0 - goal
	_black_goal = goal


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
	_title_t += real
	_place_t += real
	_black = move_toward(_black, _black_goal, real * (2.2 if _black_goal > 0.0 else 1.1))
	_boss_shake = maxf(0.0, _boss_shake - real * 5.0)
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
	for hint: Hint in get_tree().get_nodes_in_group("hints"):
		if hint.shown > 0.01:
			label(view, hint.get_global_transform_with_canvas().origin, keys(hint.text), Color(1.0, 0.97, 0.86, hint.shown))
	if _title_t < 2.9:
		_draw_title()
	for i in duck.max_hp():
		_egg(Vector2(15 + i * 13, 16), i < duck.hp, _hp_pop if i == duck.hp else 0.0)
	for i in Duckling.MAX_FOOD:
		_seed(Vector2(12 + i * 7, 31), i < duck.food, _food_pop if i == duck.food - 1 else 0.0, duck.sick)
	# Energy stored in the umbrella.
	if duck.umbrella.tension > 0:
		for i in 3:
			var p := Vector2(21 + duck.max_hp() * 13 + i * 7, 16)
			view.draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color("#0a1a22"))
			view.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color("#ffcf4a") if i < duck.umbrella.tension else Color("#31525a"))
	_draw_boss()
	_draw_use(duck)
	if _banner_t > 0.0:
		var a := minf(1.0, minf(_banner_t, 5.0 - _banner_t) * 2.0)
		view.draw_rect(Rect2(0, 96, 640, 46), Color(0.02, 0.07, 0.09, 0.55 * a))
		label(view, Vector2(320, 119), _banner, Color(1.0, 0.9, 0.65, a), small, 16)
		label(view, Vector2(320, 133), keys(_banner_sub), Color(0.86, 0.92, 0.88, a))
	if _place_t > 0.0 and _place_t < 5.2:
		_draw_place()
	if _note_open:
		_draw_note()
	if _black > 0.0:
		view.draw_rect(Rect2(0, 0, 640, 360), Color(0.01, 0.015, 0.02, _black))


func _draw_place() -> void:
	const GAP := 5.0
	var wide := 0.0
	for ch in _place:
		wide += small.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + GAP
	var x := roundf(320.0 - (wide - GAP) / 2.0)
	var out := 1.0 - smoothstep(4.0, 5.1, _place_t)
	for i in _place.length():
		var a := smoothstep(i * 0.07, i * 0.07 + 0.7, _place_t) * out
		var p := Vector2(x, roundf(118.0 + 5.0 * (1.0 - a)))
		for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
			view.draw_string(small, p + o, _place[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.02, 0.05, 0.07, a * 0.8))
		view.draw_string(small, p, _place[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.95, 0.88, a))
		x += small.get_string_size(_place[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + GAP
	var line := (wide * 0.5 + 24.0) * smoothstep(0.5, 1.9, _place_t)
	view.draw_rect(Rect2(roundf(320.0 - line), 128, roundf(line * 2.0), 1), Color(0.95, 0.95, 0.88, 0.5 * out))
	if _place_sub != "":
		label(view, Vector2(320, 144), _place_sub, Color(1.0, 0.84, 0.56, smoothstep(1.4, 2.2, _place_t) * out))


func _draw_title() -> void:
	var open := smoothstep(0.0, 0.3, _title_t) * (1.0 - smoothstep(2.4, 2.9, _title_t))
	var bar := roundf(24.0 * open)
	view.draw_rect(Rect2(0, 0, 640, bar), Color("#04090c"))
	view.draw_rect(Rect2(0, 360 - bar, 640, bar), Color("#04090c"))
	if _title_t < 0.25:
		return
	var a := smoothstep(0.25, 0.45, _title_t) * (1.0 - smoothstep(2.2, 2.7, _title_t))
	var wide := 150.0 * (1.0 - pow(1.0 - clampf((_title_t - 0.25) / 0.6, 0.0, 1.0), 3.0))
	for side: float in [-1.0, 1.0]:  # A line that is thickest in the middle.
		for k in 3:
			view.draw_rect(Rect2(320.0 + minf(0.0, side * wide / (k + 1.0)), 84 - k * 0.5, wide / (k + 1.0), 1 + k), Color(1.0, 0.87, 0.6, a))
	label(view, Vector2(320, 74 + 6.0 * (1.0 - a)), _title, Color(1.0, 0.95, 0.84, a), small, 32)
	label(view, Vector2(320, 100), _title_sub, Color(1.0, 0.84, 0.56, a * smoothstep(0.5, 0.9, _title_t)))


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


func _seed(p: Vector2, full: bool, pop: float, sick := 0.0) -> void:
	if full and sick > 0.0:  # Poison eats them from the last one down.
		p.y += roundf(sin(_title_t * 30.0 + p.x) * sick)
	view.draw_rect(Rect2(p + Vector2(-2, -3), Vector2(5, 7)), Color("#0a1a22"))
	view.draw_rect(Rect2(p + Vector2(-1, -2), Vector2(3, 5)), (Color("#e8b04a").lerp(Color("#8fd13c"), sick) if full else Color("#1d3a42")).lerp(Color.WHITE, pop))
	if full:
		view.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 2)), Color("#fff0b8"))


func _draw_boss() -> void:
	var foe: Node2D = room.boss if room else null
	var on: bool = foe != null and foe.active() and foe.awake()
	_boss_shown = move_toward(_boss_shown, 1.0 if on else 0.0, 0.05)
	if _boss_shown <= 0.0 or foe == null:
		_boss_lag = 1.0
		return
	var a := _boss_shown
	if foe.hp < _boss_hp - 0.5:
		_boss_shake = minf(1.0, _boss_shake + (_boss_hp - foe.hp) * 0.07)
	_boss_hp = foe.hp
	var rattle := Vector2(sin(_title_t * 90.0), cos(_title_t * 77.0)) * 2.4 * _boss_shake
	var r := Rect2(Vector2(200, 340) + rattle.round(), Vector2(240, 4))
	var f := clampf(foe.hp / foe.max_hp, 0.0, 1.0)
	_boss_lag = maxf(f, _boss_lag - 0.004)
	view.draw_rect(r.grow(1), Color(0.03, 0.09, 0.12, 0.85 * a))
	view.draw_rect(Rect2(r.position, Vector2(r.size.x * _boss_lag, 4)), Color(1.0, 0.92, 0.75, a))
	view.draw_rect(Rect2(r.position, Vector2(r.size.x * f, 4)), Color(0.86, 0.3, 0.26, a).lerp(Color(1.0, 0.55, 0.3, a), foe.storm() * (0.5 + 0.5 * sin(_title_t * 7.0))))
	view.draw_rect(Rect2(r.position + Vector2(0, 0), Vector2(r.size.x * f, 1)), Color(1.0, 0.75, 0.65, 0.5 * a))
	for mark: float in foe.marks:
		view.draw_rect(Rect2(r.position + Vector2(roundf(240 * mark) - 1, -1), Vector2(1, 6)), Color(0.03, 0.09, 0.12, 0.9 * a))
	# Balance. When it runs out the boss falls over.
	var b := clampf(foe.poise / foe.max_poise, 0.0, 1.0)
	view.draw_rect(Rect2(260, 347, 120, 2), Color(0.03, 0.09, 0.12, 0.85 * a))
	view.draw_rect(Rect2(320 - 60 * b, 347, 120 * b, 2), Color(1.0, 0.82, 0.38, a))
	label(view, Vector2(320, 336), foe.title, Color(0.93, 0.95, 0.9, a))


func _draw_use(duck: Duckling) -> void:
	if duck.umbrella.seized:
		var held: Vector2 = view.get_viewport().get_canvas_transform() * (duck.global_position + Vector2(0, 16))
		label(view, held, keys("{dash}  TEAR FREE"), Color("#ffcf7a"))
		return
	if duck.state == Duckling.S.TUG and duck.pull < 0.1 and duck.state_t > 0.6 and duck.umbrella.hooking:
		var hooked: Vector2 = view.get_viewport().get_canvas_transform() * (duck.global_position + Vector2(0, -44))
		label(view, hooked, "< PULL" if duck.facing > 0 else "PULL >", Color("#ffcf7a"))
		return
	if room == null or duck.state != Duckling.S.FREE:
		return
	if duck.burning > 0 and not Game.done.has("dry_walk" if duck.burning == 1 else "climbed_out"):  # Only until it has understood.
		var wet: Vector2 = view.get_viewport().get_canvas_transform() * (duck.global_position + Vector2(0, -52))
		label(view, wet, keys("{open}  UNDER YOUR UMBRELLA" if duck.burning == 1 else "CLIMB OUT OF IT"), Color("#ffcf7a"))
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
	if _picture:  # A drawing fills the paper, with a line of text under it.
		var size := _picture.get_size()
		var sheet := Rect2((Vector2(320, 172) - size * 0.5 - Vector2(12, 12)).round() + Vector2(0, roundf((1.0 - f) * 24.0)), size + Vector2(24, 24 if _note == "" else 44))
		view.draw_rect(Rect2(sheet.position + Vector2(4, 5), sheet.size), Color(0, 0, 0, 0.4 * f))
		view.draw_rect(sheet, Color("#e9dfc2", f))
		view.draw_rect(Rect2(sheet.position, Vector2(sheet.size.x, 2)), Color("#fbf5de", f))
		view.draw_texture(_picture, sheet.position + Vector2(12, 12), Color(1, 1, 1, f))
		view.draw_string(body, sheet.position + Vector2(14, size.y + 32), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#2d3a40", f))
		return
	var lines := _note.split("\n")
	var h := 62.0 + lines.size() * 17.0
	var wide := 292.0
	for l in lines:  # The paper is as wide as the longest line.
		wide = maxf(wide, body.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 40.0)
	var r := Rect2(roundf(320 - wide / 2), roundf(180 - h / 2 + (1.0 - f) * 24.0), roundf(wide), h)
	view.draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.4 * f))
	view.draw_rect(r, Color("#e9dfc2", f))
	view.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color("#fbf5de", f))
	view.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x, 3)), Color("#b9ac88", f))
	view.draw_circle(r.position + Vector2(r.size.x - 44, h - 26), 15.0, Color("#d2c197", f))
	view.draw_circle(r.position + Vector2(r.size.x - 44, h - 26), 12.0, Color("#e3d7b5", f))
	for i in lines.size():
		view.draw_string(body, r.position + Vector2(20, 30 + i * 17), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#2d3a40", f))
	view.draw_string(body, r.position + Vector2(20, h - 16), _signed, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#8a4a3c", f))
