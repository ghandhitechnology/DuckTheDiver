extends RefCounted
## Every door in Empty Windows leads where it says, and back.

const EDGES := [["warm_place", "Reeds", "reeds", "Nest"], ["reeds", "Ponds", "fish_ponds", "Reeds"], ["fish_ponds", "Village", "drowned_village", "Ponds"],
	["drowned_village", "Water", "heron_water", "Village"]]
const SWAMP := [["fish_ponds", "Tower", "watchtower", "Down"], ["fish_ponds", "Pumps", "pump_house", "Out"]]
const DOORS := [["long_street", "Shop", "supermarket", "Front"], ["long_street", "OverRubble", "playground", "Street"],
	["long_street", "StairwellDoor", "stairwell", "Street"], ["playground", "Lines", "washing_lines", "Yard"],
	["playground", "School", "school", "Gate"], ["playground", "Stop", "last_stop", "Yard"],
	["washing_lines", "Stairs", "stairwell", "Lines"], ["stairwell", "Flat", "radio_flat", "Stairs"]]

var t: SceneTree


func test_city_doors_lead_there_and_back() -> void:
	await _both_ways(DOORS)


func test_swamp_doors_lead_there_and_back() -> void:
	await _both_ways(SWAMP)


func test_swamp_edges_are_walked_across() -> void:
	t.game.done["hatched"] = true
	t.game.done["heard_siren"] = true
	for e: Array in EDGES:
		for way: Array in [e, [e[2], e[3], e[0], e[1]]]:
			await t.enter(way[0], 100, 290)
			var side: Node2D = t.room.get_node(way[1])
			t.place(side.global_position.x - side.edge * 60.0, side.global_position.y - 2.0)
			await t.wait(0.2)
			Input.action_press("move_right" if side.edge > 0 else "move_left")
			var there := false
			for i in 900:
				await t.process_frame
				if t.current_scene and t.current_scene.scene_file_path.get_file() == way[2] + ".tscn":
					there = true
					break
			await t.wait(0.4)
			Input.action_release("move_right")
			Input.action_release("move_left")
			t.room = t.current_scene
			t.duck = t.room.duck
			var at: Node2D = t.room.get_node_or_null(way[3])
			t.check("%s: walk on into %s" % [way[0], way[2]], there and at != null and absf(at.global_position.x - t.duck.global_position.x) < 160.0 and t.duck.on_floor, t.duck.global_position)
			t.check("and you don't fall straight back", t.current_scene.scene_file_path.get_file() == way[2] + ".tscn")


func _both_ways(doors: Array) -> void:
	for d: Array in doors:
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
