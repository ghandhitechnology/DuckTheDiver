extends Node2D
## The title screen: the swamp at dusk, your flock high overhead with one place empty, and you.

const NAME := "LAST MIGRATION"
const FLOCK := 41

var _time := 0.0
var _birds: Array[Dictionary] = []
var _menu := Menu.new()
var _page := "main"
var _sure := false
var _going := 0.0  ## Counts up while the screen fades, before the game starts.
var _then := Callable()

@onready var backdrop: Node2D = $Backdrop
@onready var duck: Duckling = $Duckling
@onready var over: Control = $Over/View


static var _asked := false  ## Coming back to the title later shows the title.


func _ready() -> void:
	Game.reset()
	Game.echo(0.0)
	Game.saving = false
	Game.only_boss = ""
	var boss := "" if _asked else Game.boss_in(OS.get_cmdline_user_args())
	_asked = true
	if boss != "":
		visible = false
		over.hide()
		set_process(false)
		Game.fight.call_deferred(boss)
		return
	over.draw.connect(_draw_over)
	$Over.add_child(_menu)
	_menu.middle = Vector2(168, 196)
	_menu.back.connect(func(): if _page != "main": _main())
	duck.face(-1)
	_flock()
	_main()
	Music.enter("title")
	if not Game.muted:
		$Wind.stream = Game.loop("wind")
		$Wind.play()


## Two long arms behind a leader. One bird is missing from the shorter arm, near the end.
func _flock() -> void:
	for i in FLOCK + 1:
		var side := -1.0 if i % 2 else 1.0
		var row := (i + 1) / 2
		if i == 36:
			continue
		_birds.append({"at": Vector2(row * 11.0, row * 4.6 * side + (row * 1.3 if side > 0.0 else 0.0)), "w": randf() * TAU, "f": randf_range(7.0, 8.4)})


func _main(first := 0) -> void:
	_page = "main"
	_sure = false
	_menu.middle = Vector2(168, 196)
	var list: Array[Dictionary] = []
	if not Game.read_save().is_empty():
		list.append({"text": "GO ON", "run": _leave.bind(Game.continue_game)})
	list.append({"text": "NEW GAME", "run": _new_game})
	list.append({"text": "SETTINGS", "run": func(): _page = "settings"; _menu.offer(Menu.settings(_main.bind(list.size() - 3)))})
	list.append({"text": "CONTROLS", "run": func(): _page = "keys"; _menu.middle = Vector2(360, 292); _menu.offer([{"text": "BACK", "run": _main.bind(list.size() - 2)}])})
	if not OS.has_feature("web"):
		list.append({"text": "QUIT", "run": func(): get_tree().quit()})
	_menu.offer(list, first)


func _new_game() -> void:
	if Game.read_save().is_empty() or _sure:
		_leave(Game.new_game)
		return
	_sure = true  # Somebody's journey is about to be lost, so ask once.
	_menu.offer([{"text": "NO, KEEP IT", "run": _main.bind(1)}, {"text": "YES, START OVER", "run": _new_game}])


func _leave(then: Callable) -> void:
	if _going == 0.0:
		_going = 0.01
		Music.enter("")
		_then = then


func _process(dt: float) -> void:
	_time += dt
	backdrop.follow(Vector2(420.0 + sin(_time * 0.05) * 60.0, 10), dt)
	$Camera.position = backdrop.global_position + Vector2(320, 180)
	$Stage.position.x = backdrop.global_position.x
	duck.global_position = Vector2(backdrop.global_position.x + 492.0, 310)
	over.queue_redraw()
	if _going > 0.0:
		_going += dt * 1.4
		_menu.shown = maxf(0.0, 1.0 - _going * 2.0)
		if _going > 1.25:
			_going = -99.0
			_then.call()


func _draw_over() -> void:
	# The flock, going the way it always goes.
	var head := Vector2(380.0 - fposmod(_time * 7.0 + 0.0, 1100.0) + (1100.0 if fposmod(_time * 7.0, 1100.0) > 640.0 else 0.0), 58.0 + sin(_time * 0.21) * 5.0)
	for b in _birds:
		var p: Vector2 = head + b.at + Vector2(sin(_time * 0.7 + b.w) * 1.6, sin(_time * 0.9 + b.w * 2.0) * 1.3)
		var wing := sin(_time * b.f + b.w) * 2.6
		var c := Color("#22323c", 0.95)
		over.draw_line(p, p + Vector2(4, -wing), c, 1.0)
		over.draw_line(p, p + Vector2(-4 + absf(wing) * 0.4, -wing), c, 1.0)
		over.draw_rect(Rect2(p.round() - Vector2(2, 0), Vector2(4, 1)), c)
	var a := smoothstep(0.2, 1.6, _time)
	if _page != "keys":
		var x := 36.0
		for i in NAME.length():
			var f := smoothstep(0.3 + i * 0.06, 1.1 + i * 0.06, _time)
			var p := Vector2(x, roundf(128.0 + 8.0 * (1.0 - f)))
			for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(2, 2)]:
				over.draw_string(Hud.small, p + o, NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(0.03, 0.09, 0.12, 0.75 * f))
			over.draw_string(Hud.small, p, NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.97, 0.88, f))
			x += Hud.small.get_string_size(NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 2.0
			if NAME[i] == " ":
				x -= 8.0
		var line := (x - 38.0) * smoothstep(0.9, 2.2, _time)
		over.draw_rect(Rect2(37, 140, roundf(line), 1), Color(1.0, 0.9, 0.7, 0.6 * a))
	else:
		over.draw_rect(Rect2(140, 118, 440, 150), Color(0.01, 0.05, 0.07, 0.72))
		Menu.draw_keys(over, 146.0, 1.0)
	if _sure:
		Hud.label(over, Vector2(168, 172), "YOUR LAST JOURNEY WILL BE GONE", Color(1.0, 0.75, 0.55, 1.0))
	if _going > 0.0 or _time < 0.8:
		over.draw_rect(Rect2(0, 0, 640, 360), Color(0.01, 0.015, 0.02, clampf(_going if _going > 0.0 else 1.0 - _time / 0.8, 0.0, 1.0)))
	elif _going < 0.0:
		over.draw_rect(Rect2(0, 0, 640, 360), Color(0.01, 0.015, 0.02))
