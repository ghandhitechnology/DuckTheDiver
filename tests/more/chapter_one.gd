extends RefCounted
## The first chapter in the order you play it, through its real doors, with a saved game.

var t: SceneTree


func _go(door: String, to: String) -> void:
	for m in t.get_nodes_in_group("mobs"):
		m.free()
	var there: bool = await t.through(door, to)
	t.check("%s leads on to %s" % [door, to], there, t.room.name)


## Walks out through the side of the room, with the button held down until the next room is there.
func _walk(side: String, to: String) -> void:
	for m in t.get_nodes_in_group("mobs"):
		m.free()
	var edge: Node2D = t.room.get_node(side)
	t.place(edge.global_position.x - edge.edge * 50.0, edge.global_position.y - 2.0)
	var key := "move_right" if edge.edge > 0 else "move_left"
	Input.action_press(key)
	var there := false
	for i in 900:
		await t.process_frame
		if t.current_scene and t.current_scene.scene_file_path.get_file() == to + ".tscn":
			there = true
			break
	Input.action_release(key)
	t.room = t.current_scene
	t.duck = t.room.duck
	await t.wait(0.4)
	t.check("walking on from there you reach " + to, there, t.room.name)


func test_chapter_one_from_the_egg_to_the_road() -> void:
	var file: String = t.game.SAVE
	DirAccess.remove_absolute(file)
	await t._fresh()
	t.room.queue_free()
	await t.process_frame
	SirenClock.rest()
	t.game.new_game()
	await t.wait(0.5)
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("a new game begins in the egg", t.room.name == "WarmPlace" and t.room.hatch.on)
	Input.action_press("eat")
	await t.wait(1.7)
	Input.action_release("eat")
	await t.wait(1.0)
	t.check("then you are out of it", t.game.done.has("hatched") and not t.room.hatch.on)
	await _walk("Reeds", "reeds")
	t.check("no siren before the first one", t.room.event == SwampRoom.CALM)
	var lesson: Node2D = t.room.get_node("SirenLesson")
	t.place(lesson.global_position.x - 20.0, lesson.global_position.y - 2.0)
	await t.wait(0.5)
	t.check("the first siren sounds where the reeds end", t.room.event == SwampRoom.WARNING and t.game.done.has("heard_siren"))
	t.duck.invuln = 60.0
	await _walk("Ponds", "fish_ponds")
	t.check("and goes on in the next room", t.room.event != SwampRoom.CALM, t.room.event)
	SirenClock.rest()
	t.room._begin()
	await _go("Tower", "watchtower")
	var counter: Node2D = t.room.get_node("Counter")
	t.place(counter.global_position.x, counter.global_position.y - 2.0)
	await t.wait(0.3)
	t.press_event("aim_up")
	await t.wait(1.0)
	t.check("the counter is yours", t.game.done.has("counter"))
	await _go("Down", "fish_ponds")
	await _go("Pumps", "pump_house")
	t.game.done["ponds_low"] = true  # The way to the valve has its own tests.
	await _go("Out", "fish_ponds")
	await _walk("Village", "drowned_village")
	await _walk("Water", "heron_water")
	t.check("the heron is there", t.heron != null or t.room.boss != null)
	t.check("the road is shut", not t.room.get_node("Road").open())
	t.game.done["heron"] = true
	await _go("Road", "long_street")
	t.game.continue_game()
	for i in 20:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("and all of it is in the saved game", t.room.name == "LongStreet" and ["hatched", "heard_siren", "counter", "ponds_low", "heron"].all(func(f): return t.game.done.has(f)), t.game.done.keys())
	t.game.saving = false
	DirAccess.remove_absolute(file)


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
