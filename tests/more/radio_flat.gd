extends RefCounted
## The flat of M. and his daughter: what you find before and after the dog has come home.

const LAST_NOTE := "She won't sleep without him, so I came back.\nHe isn't here.\nI'll leave the radio on.\nHe always comes home for this song."

var t: SceneTree


func test_radio_flat_waits_for_him() -> void:
	await t.enter("radio_flat", 60, 298)
	var home: Node2D = t.room.get_node("Home")
	t.check("he isn't here", home.get_node_or_null("GoodBoyAsleep") == null and not home.in_reach(home.global_position))
	t.check("the radio is playing", t.room.get_node("Radio").playing)
	var last: Array = t.room.get_children().filter(func(n): return n is Note and n.signed_by == "M., night shift")
	t.check("his last note says what it has to", last.size() == 1 and last[0].text == LAST_NOTE)
	t.check("there is a nest", t.room.get_children().any(func(n): return n is Nest))
	var song: Node2D = t.room.get_node("Song")
	t.check("the song comes from the radio", absf(song.position.x - t.room.get_node("Radio").position.x) < 10.0, song.position)
	t.check("nobody else lives here", t.get_nodes_in_group("mobs").is_empty())


func test_radio_flat_can_be_walked_through() -> void:
	for grown: bool in [false, true]:
		await t.enter("radio_flat", 60, 298)
		t.duck.grown = grown
		Input.action_press("move_right")
		await t.wait(10.0)
		Input.action_release("move_right")
		t.check("from the door to the lamp", t.duck.global_position.x > 1160.0 and t.duck.global_position.y > 295.0, t.duck.global_position)
		Input.action_press("move_left")
		await t.wait(10.2)
		Input.action_release("move_left")
		t.check("and back", t.duck.global_position.x < 40.0, t.duck.global_position)


func test_radio_flat_desk_and_drawings() -> void:
	await t.enter("radio_flat", 470, 298)
	Input.action_press("jump")
	await t.wait(0.12)
	Input.action_press("move_right")
	await t.wait(0.5)
	Input.action_release("move_right")
	Input.action_release("jump")
	await t.wait(0.4)
	t.check("one jump takes you onto her desk", absf(t.duck.global_position.y - 256.0) < 2.0, t.duck.global_position)
	var drawings: Array = t.room.get_children().filter(func(n): return n is Note and n.picture != null)
	t.check("two drawings can be looked at closely", drawings.size() == 2, drawings.size())


func test_radio_flat_once_he_is_home() -> void:
	t.game.done["good_boy"] = true
	await t.enter("radio_flat", 60, 298)
	var home: Node2D = t.room.get_node("Home")
	var dog: Node2D = home.get_node_or_null("GoodBoyAsleep")
	t.check("he is home", dog != null)
	t.check("with his head by the boots", dog != null and dog.flip and dog.global_position.x - 95.0 > t.room.get_node("Man").global_position.x + 20.0)
	t.check("the radio is silent", not t.room.get_node("Radio").playing)


func test_radio_flat_sleep_grows_you_once() -> void:
	t.game.done["good_boy"] = true
	await t.enter("radio_flat", 990, 298)
	var home: Node2D = t.room.get_node("Home")
	t.duck.food = 0
	t.duck.hp = 2
	t.check("you can sleep there even with nothing to eat", home.in_reach(t.duck.global_position) and "SLEEP BESIDE HIM" in home.use_text(), home.use_text())
	t.press_event("aim_up")
	await t.wait(1.2)
	t.check("you curl up against him", t.duck.state == t.duck.S.REST and home.t > 0.0 and absf(t.duck.global_position.x - home.global_position.x - home.SPOT) < 3.0, t.duck.global_position)
	await t.tap("jump", 0.1)
	Input.action_press("move_left")
	await t.wait(3.0)
	Input.action_release("move_left")
	t.check("nothing wakes you too early", t.duck.state == t.duck.S.REST and not t.duck.grown)
	await t.wait(14.6)
	t.check("then you grow", t.duck.state == t.duck.S.GROW, t.duck.S.keys()[t.duck.state])
	await t.wait(4.6)
	t.check("half grown, with all six eggs", t.duck.grown and t.game.done.has("grown") and t.duck.hp == 6 and t.duck.state == t.duck.S.FREE, t.duck.hp)
	await t.wait(2.6)
	t.check("the chapter ends quietly", t.room.hud._place == "THE DUCKLING" and t.room.hud._place_sub == "END OF THE FIRST CHAPTER", [t.room.hud._place, t.room.hud._place_sub])
	t.check("you wake up here from now on", absf(t.duck.respawn_at.x - home.global_position.x) < 30.0, t.duck.respawn_at)
	t.place(850, 298)
	await t.wait(0.2)
	t.place(1040, 298)
	await t.wait(0.2)
	t.check("he is no soft touch: sleeping costs food again", home.use_text() == "TOO HUNGRY TO SLEEP", home.use_text())
	t.duck.food = 6
	t.duck.hp = 3
	t.press_event("aim_up")
	await t.wait(1.0)
	t.check("and he works like a nest", t.duck.state == t.duck.S.REST and t.duck.food == 2 and t.duck.hp == 6 and home.t < 0.0, [t.duck.food, t.duck.hp])
	await t.tap("jump", 0.1)
	await t.wait(0.4)
	t.check("without another long sleep", t.duck.state == t.duck.S.FREE and t.duck.body.stage == 1.0)


func test_radio_flat_random_buttons_never_break_it() -> void:
	var bad := 0
	for start: float in [120.0, 480.0, 700.0, 1050.0]:
		t.game.done.clear()
		if start > 1000.0:
			t.game.done["good_boy"] = true
		await t.enter("radio_flat", start, 298)
		t.duck.grown = start > 600.0
		t.duck.knows_tug = true
		var rng := RandomNumberGenerator.new()
		rng.seed = int(start)
		for i in 1000:
			if rng.randf() < 0.09:
				var a: String = t.ACTIONS[rng.randi() % t.ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			await t.physics_frame
			t.paused = false
			var p: Vector2 = t.duck.global_position
			if not p.is_finite() or p.x < 12.0 or p.x > 1188.0 or p.y > 303.0 or p.y < 92.0:
				bad += 1
		for a: String in t.ACTIONS:
			Input.action_release(a)
	t.check("the duck stays in the flat", bad == 0, bad)
