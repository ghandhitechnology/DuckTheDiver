extends RefCounted
## The first chapter in the order you play it, through its real doors, with a saved game.

var t: SceneTree


func _go(door: String, to: String) -> void:
	for m in t.get_nodes_in_group("mobs"):
		m.free()
	var there: bool = await t.through(door, to)
	t.check("%s leads on to %s" % [door, to], there, t.room.name)


func test_chapter_one_from_the_swamp_to_the_first_growth() -> void:
	var file: String = t.game.SAVE
	DirAccess.remove_absolute(file)
	await t._fresh()
	t.game.saving = true
	t.game.done["heron"] = true
	t.room.queue_free()
	await t.process_frame
	t.change_scene_to_file("res://scenes/heron_water.tscn")
	await t.wait(0.3)
	t.room = t.current_scene
	t.duck = t.room.duck
	await _go("Road", "long_street")
	var bolted: bool = await _stays_shut("StairwellDoor")
	t.check("the stairwell is bolted from the inside", bolted)
	await _go("OverRubble", "playground")
	await _go("Lines", "washing_lines")
	await _go("Stairs", "stairwell")
	await _go("Flat", "radio_flat")
	t.check("nobody is asleep there yet", t.get_nodes_in_group("usable").all(func(u): return not (u.get_script().resource_path.ends_with("flat_home.gd") and u.in_reach(u.global_position))))
	await _go("Stairs", "stairwell")
	t.room.get_node("Bolt").use()
	await t.wait(1.6)
	await _go("Street", "long_street")
	await _go("OverRubble", "playground")
	await _go("Stop", "last_stop")
	t.check("he is waiting", t.room.boss != null and not t.room.boss.awake())
	t.duck.learn_tug()  # The fight itself has its own tests.
	t.game.done["good_boy"] = true
	await _go("Yard", "playground")
	await _go("Street", "long_street")
	await _go("StairwellDoor", "stairwell")
	await _go("Flat", "radio_flat")
	var home: Node2D = t.room.get_node("Home")
	t.place(home.global_position.x, 298.0)
	home.use()
	for i in 4200:
		await t.physics_frame
		if t.duck.grown:
			break
	await t.wait(3.0)
	t.check("you wake up half grown", t.duck.grown and t.game.done.has("grown"))
	t.game.continue_game()
	for i in 20:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("and it is all in the saved game", t.duck.grown and t.duck.knows_tug and t.game.done.has("good_boy") and t.game.done.has("stairs_open"), t.game.done.keys())
	t.game.saving = false
	DirAccess.remove_absolute(file)


func _stays_shut(door: String) -> bool:
	var d: Node2D = t.room.get_node(door)
	var was := t.current_scene
	t.place(d.global_position.x, d.global_position.y - 2.0)
	await t.wait(0.15)
	t.press_event("aim_up")
	await t.wait(1.2)
	return t.current_scene == was
