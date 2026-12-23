extends RefCounted
## The title screen and the pause menu, with real button presses.

var t: SceneTree


func _press(action: String) -> void:
	t.press_event(action)
	for i in 6:
		await t.process_frame


func _until(scene: String) -> bool:
	for i in 900:
		await t.process_frame
		if t.current_scene and t.current_scene.scene_file_path.get_file() == scene + ".tscn":
			for k in 20:
				await t.process_frame
			t.room = t.current_scene
			t.duck = t.room.get_node("Duckling")
			return true
	return false


func test_menus_from_title_to_game_and_back() -> void:
	var saved: String = t.game.SAVE
	DirAccess.remove_absolute(saved)
	t.change_scene_to_file("res://scenes/title.tscn")
	if not await _until("title"):
		t.check("the title opens", false)
		return
	await _press("jump")
	t.check("a new game starts in the swamp", await _until("warm_place") and t.game.saving)
	await _press("pause")
	t.check("pause stops the game", t.paused)
	await _press("pause")
	t.check("and again goes on", not t.paused)
	t.duck.food = 9
	t.duck.respawn_at = Vector2(200, 299)
	await _press("pause")
	await _press("aim_up")
	await _press("jump")
	t.check("leaving brings you back to the title", await _until("title") and not t.game.saving and not t.paused)
	await _press("jump")
	t.check("and you can go on where you were", await _until("warm_place") and t.duck.food >= 9 and absf(t.duck.global_position.x - 200.0) < 6.0, [t.duck.global_position, t.duck.food])
	t.game.saving = false
	DirAccess.remove_absolute(saved)


func test_menus_restart_keeps_what_you_did() -> void:
	await t.enter("long_street", 300, 298)
	t.game.saving = true
	t.game.done["stairs_open"] = true
	t.duck.hp = 1
	t.game.restart_room()
	for i in 10:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("every egg is back and the bolt stays open", t.duck.hp == 5 and t.game.done.has("stairs_open"), t.duck.hp)
	t.game.saving = false
	DirAccess.remove_absolute(t.game.SAVE)
