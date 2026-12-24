extends CanvasLayer
## The pause menu, and the settings that stay when the game is closed. Always loaded, as "Pause".

const FILE := "user://settings.json"

var volume := 8  ## 0 to 10.
var full := false
var open := false
var _a := 0.0
var _page := "main"
var _back := Control.new()
var _menu := Menu.new()
var _was_paused := false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	add_child(_back)
	add_child(_menu)
	_menu.middle = Vector2(320, 158)
	_menu.back.connect(_on_back)
	visible = false
	_load()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not open and in_a_room() and not get_tree().paused:
		show_menu()
		get_viewport().set_input_as_handled()


func in_a_room() -> bool:
	return get_tree().current_scene is Room


func show_menu() -> void:
	open = true
	visible = true
	get_tree().paused = true
	_main()


func hide_menu() -> void:
	open = false
	get_tree().paused = false


func _main(first := 0) -> void:
	_page = "main"
	_menu.middle.y = 158
	var last := {"text": "SAVE AND LEAVE", "run": _leave} if Game.saving else {"text": "BACK TO THE TITLE", "run": _leave}
	_menu.offer([{"text": "GO ON", "run": hide_menu}, {"text": "FIGHT AGAIN" if Game.only_boss != "" else "START THIS ROOM AGAIN", "run": _again},
			{"text": "SETTINGS", "run": _settings}, {"text": "CONTROLS", "run": _keys}, last], first)


func _settings() -> void:
	_page = "settings"
	_menu.offer(Menu.settings(_main.bind(2)))


func _keys() -> void:
	_page = "keys"
	_menu.middle.y = 296
	_menu.offer([{"text": "BACK", "run": _main.bind(3)}])


func _on_back() -> void:
	if not open:
		return
	if _page == "main":
		hide_menu()
	else:
		_main(2 if _page == "settings" else 3)


func _again() -> void:
	hide_menu()
	Game.restart_room()


func _leave() -> void:
	Game.save_game()
	hide_menu()
	Game.reset()
	Game.saving = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _process(dt: float) -> void:
	_a = move_toward(_a, 1.0 if open else 0.0, dt / maxf(Engine.time_scale, 0.001) * 6.0)
	visible = _a > 0.0
	_menu.shown = _a if open else 0.0
	_back.queue_redraw()


func _draw_back() -> void:
	_back.draw_rect(Rect2(0, 0, 640, 360), Color(0.01, 0.03, 0.05, 0.86 * _a))
	if not open:
		return
	Hud.label(_back, Vector2(320, 112), {"main": "PAUSED", "settings": "SETTINGS", "keys": "CONTROLS"}[_page], Color(1.0, 0.9, 0.65, _a), Hud.small, 16)
	if _page == "keys":
		Menu.draw_keys(_back, 150.0, _a)


# --------------------------------------------------------------------------- settings

func set_volume(v: int) -> void:
	volume = clampi(v, 0, 10)
	AudioServer.set_bus_volume_db(0, -4.0 + linear_to_db(pow(volume / 8.0, 1.6)) if volume > 0 else -80.0)
	_store()


func set_full(on: bool) -> void:
	full = on
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_store()


func set_shaking(on: bool) -> void:
	Game.shaking = 1.0 if on else 0.0
	_store()


var _loading := false

func _store() -> void:
	if _loading:
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"volume": volume, "full": full, "shaking": Game.shaking}))


func _load() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if d is Dictionary:
		_loading = true
		set_volume(int(d.get("volume", 8)))
		if d.get("full", false):
			set_full(true)
		set_shaking(d.get("shaking", 1.0) > 0.0)
		_loading = false
