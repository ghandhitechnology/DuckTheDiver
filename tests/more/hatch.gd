extends RefCounted
## The hatching: the first minute of a new game.

const BUTTONS := ["jump", "attack", "umbrella", "dash", "eat", "move_left", "move_right", "aim_up", "aim_down"]

var t: SceneTree
var h: Node2D


## A new game, as the title screen starts it.
func _new() -> void:
	t.game.done.clear()
	t.game._seen.clear()
	t.game._carry = {}
	t.game._wake_at = Vector2.INF
	for a: String in BUTTONS:
		Input.action_release(a)
	if t.current_scene:
		t.current_scene.queue_free()
		await t.process_frame
	t.game.reset()
	t.room = load("res://scenes/warm_place.tscn").instantiate()
	t.root.add_child(t.room)
	t.current_scene = t.room
	t.duck = t.room.duck
	h = t.room.hatch
	await t.process_frame


## Lets it run until it is over. Returns how long that took. `every` is how often a button is pressed.
func _run(every := 0.0, buttons: Array = BUTTONS, limit := 60.0) -> float:
	var clock := 0.0
	var next := 0.0
	var i := 0
	while h.on and clock < limit:
		await t.physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		clock += dt
		next -= dt
		if every > 0.0 and next <= 0.0 and not h._own:
			next = every
			t.press_event(buttons[i % buttons.size()])
			i += 1
	return clock


func _whole(what: String) -> void:
	await t.wait(0.4)
	t.check(what + ": it has hatched, and that is remembered", t.game.done.has("hatched") and not h.on)
	t.check(what + ": the real duckling stands on the ground", t.duck.visible and t.duck.is_physics_processing() and t.duck.on_floor and t.duck.state == t.duck.S.FREE, t.duck.global_position)
	t.check(what + ": the umbrella is its own, and shut", t.duck.umbrella.visible and t.duck.umbrella.open < 0.3 and not t.duck.umbrella.wants_open, t.duck.umbrella.open)
	t.check(what + ": the camera and the light are back", t.room.camera.zoom == Vector2.ONE and t.room.post.material.get_shader_parameter("darkness") == 0.0 and t.room.hud.view.modulate.a == 1.0)
	t.check(what + ": the lamp burns and the shell lies beside the nest", t.room.get_node("Nest").power == 1.0 and t.room.get_node("Nest").shells)
	var x: float = t.duck.global_position.x
	Input.action_press("move_right")
	await t.wait(0.4)
	Input.action_release("move_right")
	t.check(what + ": you can walk", t.duck.global_position.x > x + 20.0, t.duck.global_position.x - x)
	Input.action_press("jump")
	await t.wait(0.15)
	t.check(what + ": and jump", t.duck.global_position.y < 285.0, t.duck.global_position.y)
	Input.action_release("jump")
	await t.wait(0.6)
	Input.action_press("umbrella")
	await t.wait(0.3)
	t.check(what + ": and open it", t.duck.umbrella.is_shield())
	Input.action_release("umbrella")


func test_hatch_at_a_calm_pace() -> void:
	await _new()
	t.check("it starts black, with nobody in sight", h.on and h._veil == 1.0 and not t.duck.visible and t.room.hud.view.modulate.a == 0.0)
	var secs := await _run(1.0)
	t.check("a calm hatching takes about half a minute", secs > 22.0 and secs < 40.0, secs)
	await _whole("calm")


func test_hatch_with_every_single_button() -> void:
	for b: String in BUTTONS:
		await _new()
		await _run(0.5, [b])
		t.check("[%s] hatches you" % b, t.game.done.has("hatched") and not h.skipped and h.pushes == h.PUSHES)


func test_hatch_follows_the_music() -> void:
	await _new()
	while h._since_flare < 0.0:
		await t.physics_frame
	var burst := 0.0
	var fell := 0.0
	var next := 0.4
	while h.phase < h.P.SIT:
		await t.physics_frame
		next -= 1.0 / Engine.physics_ticks_per_second
		if next < 0.0 and h.phase == h.P.EGG:
			next = 0.95
			t.press_event("jump")
		if burst == 0.0 and h.phase >= h.P.WET:
			burst = h._since_flare
		if fell == 0.0 and h.phase >= h.P.TIPPED:
			fell = h._since_flare
	t.check("the shell breaks on its note", absf(burst - 9.0) < 0.35, burst)
	t.check("and you fall over where the music stops", absf(fell - 14.0) < 0.5, fell)


func test_hatch_in_a_hurry() -> void:
	await _new()
	var secs := await _run(0.07)
	t.check("whoever hammers is out much sooner, but still sees all of it", secs > 9.0 and secs < 23.0 and not h.skipped, secs)
	await _whole("fast")


func test_hatch_when_nobody_presses_anything() -> void:
	await _new()
	var secs := await _run(0.0)
	t.check("it gets out alone if it has to", t.game.done.has("hatched") and secs < 45.0, secs)
	await _whole("alone")


func test_hatch_can_be_skipped_at_any_time() -> void:
	for wait_for: Array in [["eat", 0.3], ["dash", 3.0], ["eat", 8.0], ["dash", 16.0], ["eat", 22.0]]:
		await _new()
		var clock := 0.0
		while clock < wait_for[1]:
			await t.physics_frame
			clock += 1.0 / Engine.physics_ticks_per_second
		Input.action_press(wait_for[0])
		await t.wait(1.7)
		Input.action_release(wait_for[0])
		t.check("holding %s at %.1f s skips it" % wait_for, not h.on and h.skipped and t.game.done.has("hatched"))
	await _whole("skipped")


func test_hatch_only_once() -> void:
	await _new()
	t.game.saving = true
	await _run(0.3)
	t.game.restart_room()
	for i in 10:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("starting the room again doesn't hatch you twice", not t.room.hatching() and t.duck.visible and t.duck.is_physics_processing())
	t.game.continue_game()
	for i in 10:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("and neither does going on", not t.room.hatching() and t.duck.is_physics_processing(), t.game.done.keys())
	t.game.saving = false
	DirAccess.remove_absolute(t.game.SAVE)


func test_hatch_leaves_old_games_alone() -> void:
	# Saved before there was a hatching: somewhere else, with progress.
	for old: Array in [["long_street", Vector2(-128, 298), {"heron": true}], ["warm_place", Vector2(400, 299), {}], ["warm_place", Vector2(112, 299), {"heron": true}]]:
		await t.enter("long_street", 300, 298)
		t.game.saving = true
		t.game.done = old[2].duplicate()
		var f := FileAccess.open(t.game.SAVE, FileAccess.WRITE)
		f.store_string(JSON.stringify({"scene": "res://scenes/%s.tscn" % old[0], "x": old[1].x, "y": old[1].y, "duck": {"hp": 3, "food": 5, "knows_long_thrust": true, "knows_tug": false, "grown": false},
				"done": old[2], "seen": {}, "minutes": 40.0}))
		f.close()
		t.game.continue_game()
		for i in 12:
			await t.process_frame
		t.room = t.current_scene
		t.duck = t.room.duck
		t.check("an old game in %s goes on as it was" % old[0], t.duck.visible and t.duck.is_physics_processing() and t.duck.hp == 3 and absf(t.duck.global_position.x - old[1].x) < 6.0, t.duck.global_position)
		if old[0] == "long_street":  # And walking home doesn't start it either.
			t.game.travel("res://scenes/warm_place.tscn", "Reeds")
			await t.wait(1.2)
			t.room = t.current_scene
			t.check("and you come home as you are", t.room.name == "WarmPlace" and not t.room.hatching() and t.game.done.has("hatched"))
	t.game.saving = false
	DirAccess.remove_absolute(t.game.SAVE)


func test_hatch_left_in_the_middle_starts_again() -> void:
	await _new()
	t.game.saving = true
	await t.wait(3.0)
	t.game.save_game()  # This is what the pause menu does when you leave.
	t.game.saving = false
	t.game.continue_game()
	for i in 12:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("you are in the egg again", t.room.hatching(), t.game.done.keys())
	t.game.saving = false
	DirAccess.remove_absolute(t.game.SAVE)


func test_hatch_survives_random_buttons_and_the_pause_menu() -> void:
	for run in 3:
		seed(run + 40)
		await _new()
		var clock := 0.0
		while h.on and clock < 45.0:
			var b: String = BUTTONS.pick_random()
			if randf() < 0.5:
				t.press_event(b)
			elif b != "eat" and b != "dash":
				Input.action_press(b)
			if randf() < 0.06:
				t.press_event("pause")
				await t.process_frame
				await t.process_frame
				t.press_event("pause")
				await t.process_frame
			var wait := randf_range(0.02, 0.4)
			await t.wait(wait)
			clock += wait
			Input.action_release(b)
		for a: String in BUTTONS:
			Input.action_release(a)
		t.paused = false
		await t.wait(1.5)
		t.check("nothing breaks it (%d)" % run, not h.on and t.game.done.has("hatched") and t.duck.visible and t.duck.is_physics_processing() and t.duck.hp > 0, clock)


## The nest at home, later.
func test_hatch_home_is_a_nest_like_any_other() -> void:
	t.game.done["hatched"] = true
	await t.enter("warm_place", 112, 298)
	t.duck.hp = 2
	t.duck.food = 6
	t.press_event("aim_up")
	await t.wait(1.2)
	t.check("you can sleep under the lamp", t.duck.state == t.duck.S.REST and t.duck.hp == t.duck.max_hp() and t.duck.food == 2, t.duck.hp)
	Input.action_press("move_right")
	await t.wait(1.0)
	Input.action_release("move_right")
	t.check("and get up again", t.duck.global_position.x > 150.0, t.duck.global_position.x)


func test_hatch_home_is_too_small_for_a_grown_duck() -> void:
	t.game.done["hatched"] = true
	t.game.done["grown"] = true
	await t.enter("warm_place", 112, 298)
	t.duck.grown = true
	t.duck.food = 8
	var nest: Node2D = t.room.get_node("Nest")
	nest.use()
	await t.wait(1.5)
	t.check("it lies in there, and it is a tight fit", t.duck.state == t.duck.S.REST and nest._worn > 0.4, nest._worn)
	var far := 0.0
	Input.action_press("move_right")
	for i in 120:
		await t.physics_frame
		far = maxf(far, nest._stuck)
	Input.action_release("move_right")
	await t.wait(1.0)
	t.check("the nest comes along for a bit, and then it lets go", far > 20.0 and nest._stuck == 0.0 and nest._lift == 0.0 and t.duck.global_position.x > 150.0, [far, nest._stuck])


func test_hatch_room_things_to_find() -> void:
	t.game.done["hatched"] = true
	await t.enter("warm_place", 226, 298)
	for goal: Array in [[226.0, 264.0], [300.0, 226.0]]:  # Crate, table.
		Input.action_press("jump")
		await t.wait(0.12)
		Input.action_press("move_right")
		await t.wait(0.3 if goal[1] < 250.0 else 0.0)
		Input.action_release("jump")
		await t.wait(0.5)
		Input.action_release("move_right")
		await t.wait(0.2)
		if goal[1] > 250.0:
			t.place(232, goal[1] - 1.0)
			await t.wait(0.1)
		t.check("two jumps lead to the note", absf(t.duck.global_position.y - goal[1]) < 3.0, t.duck.global_position)
	var note: Node2D = t.room.get_node("Note")
	t.check("the note lies on the table", absf(note.global_position.y - 226.0) < 2.0 and note.signed_by == "- M., night shift")
	t.place(372, 225)
	t.duck.face(1)
	await t.wait(0.1)
	await t.tap("attack")
	await t.wait(3.5)
	t.check("a watering can still waters", t.game.done.has("warm_flower"))
