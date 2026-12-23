extends RefCounted
## Every door in Empty Windows leads where it says, and back.

const DOORS := [["long_street", "Shop", "supermarket", "Front"], ["long_street", "OverRubble", "playground", "Street"],
	["long_street", "StairwellDoor", "stairwell", "Street"], ["playground", "Lines", "washing_lines", "Yard"],
	["playground", "School", "school", "Gate"], ["playground", "Stop", "last_stop", "Yard"],
	["washing_lines", "Stairs", "stairwell", "Lines"], ["stairwell", "Flat", "radio_flat", "Stairs"]]

var t: SceneTree


func test_city_doors_lead_there_and_back() -> void:
	for d: Array in DOORS:
		t.game.done["stairs_open"] = true
		await t.enter(d[0], 100, 290)
		var there: bool = await t.through(d[1], d[2])
		var at: Node2D = t.room.get_node_or_null(d[3]) if there else null
		t.check("%s: %s leads to %s" % [d[0], d[1], d[2]], at != null and at.global_position.distance_to(t.duck.global_position) < 40.0, t.duck.global_position)
		if at == null:
			continue
		var back: bool = await t.through(d[3], d[0])
		at = t.room.get_node(d[1]) if back else null
		t.check("%s: %s leads back" % [d[2], d[3]], at != null and at.global_position.distance_to(t.duck.global_position) < 40.0, t.duck.global_position)


func test_saved_game_goes_on_where_you_slept() -> void:
	await t.enter("stairwell", 300, 298)
	t.game.saving = true
	t.duck.respawn_at = Vector2(300, 298)
	t.duck.food = 7
	t.duck.knows_tug = true
	t.game.done["stairs_open"] = true
	t.game.save_game()
	t.game.done.clear()
	t.duck.food = 1
	t.game.continue_game()
	for i in 10:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	await t.wait(0.2)
	t.check("the same room and place", t.room.name == "Stairwell" and absf(t.duck.global_position.x - 300.0) < 4.0, t.duck.global_position)
	t.check("the same duck", t.duck.food == 7 and t.duck.knows_tug, t.duck.food)
	t.check("and what was open is still open", t.game.done.has("stairs_open"), t.game.done)
	t.game.saving = false
	DirAccess.remove_absolute(t.game.SAVE)
