extends RefCounted
## Pulling things with the umbrella's handle: it gives way, it lets go, and it can never hold you.

var t: SceneTree


## Something to pull in the middle of the flat's floor, with the duck next to it.
func handle(look: String, way := 1, away := 20.0) -> Node2D:
	t.game.done.clear()
	await t.enter("radio_flat", 1000 + way * away, 298)
	var h: Node2D = load("res://scripts/pull_handle.gd").new()
	h.flag = "test_pull"
	h.look = look
	h.way = way
	h.position = Vector2(1000, 262 if look == "chain" else 270)
	t.room.add_child(h)
	t.duck.knows_tug = true
	await t.wait(0.1)
	return h


func direction(way: int) -> String:
	return "move_right" if way > 0 else "move_left"


func test_tug_has_to_be_learned() -> void:
	var h := await handle("chain")
	t.duck.knows_tug = false
	t.press_event("aim_up")
	await t.wait(0.2)
	t.check("a duck that doesn't know how can't hook on", t.duck.state == t.duck.S.FREE and h.use_text() == "IT WON'T BUDGE", h.use_text())
	t.duck.learn_tug()
	t.press_event("aim_up")
	await t.wait(0.2)
	t.check("once it knows, Up hooks on", t.duck.state == t.duck.S.TUG)


func test_tug_gives_way() -> void:
	for look: String in ["chain", "lever"]:
		for way: int in [1, -1]:
			var h := await handle(look, way, 20.0 if look == "chain" else -20.0)  # Even from the wrong side.
			t.press_event("aim_up")
			await t.wait(0.05)
			t.check("%s: not without pulling" % look, not t.game.done.has("test_pull") and t.duck.state == t.duck.S.TUG)
			Input.action_press(direction(way))
			var took := 0.0
			while took < 4.0 and not t.game.done.has("test_pull"):
				await t.wait(0.05)
				took += 0.05
			Input.action_release(direction(way))
			t.check("%s, way %d: it gives way" % [look, way], t.game.done.has("test_pull") and took > 0.9 and took < 2.2, snappedf(took, 0.01))
			t.check("and throws you back a little", t.duck.velocity.x * way > 60.0, t.duck.velocity)
			await t.wait(1.4)
			t.check("you are free again, unhurt, and it can't be pulled twice", t.duck.state == t.duck.S.FREE and t.duck.on_floor and t.duck.hp == 5 and not h.in_reach(h.global_position + Vector2(0, 30)), t.duck.S.keys()[t.duck.state])


func test_tug_jerks_help() -> void:
	var took := [0.0, 0.0]
	for tapping: int in [0, 1]:
		await handle("chain")
		t.press_event("aim_up")
		await t.wait(0.05)
		while took[tapping] < 4.0 and not t.game.done.has("test_pull"):
			Input.action_press("move_right")
			await t.wait(0.16)
			if tapping:
				Input.action_release("move_right")
				await t.wait(0.02)
			took[tapping] += 0.16 + 0.02 * tapping
		Input.action_release("move_right")
	t.check("jerking is quicker than leaning", took[1] < took[0] * 0.85 and took[1] > 0.4, took)


func test_tug_lets_go_at_once() -> void:
	for how: String in ["jump", "umbrella", "attack", "toward", "hit", "gone", "far"]:
		var h := await handle("chain")
		t.press_event("aim_up")
		await t.wait(0.1)
		Input.action_press("move_right")
		await t.wait(0.4)
		var held: bool = t.duck.state == t.duck.S.TUG and h.pulled > 0.1
		Input.action_release("move_right")
		match how:
			"toward": Input.action_press("move_left")
			"hit": t.duck.receive({"dir": Vector2.RIGHT, "damage": 1, "force": 1.0, "strain": 0.3, "at": t.duck.center()})
			"gone": h.free()
			"far": t.place(1140, 298)
			_: Input.action_press(how)
		await t.wait(0.06)
		t.check("%s lets go" % how, held and t.duck.state != t.duck.S.TUG and t.duck._tugged == null and not t.duck.umbrella.hooking, [held, t.duck.S.keys()[t.duck.state]])
		t.check("and it is not pulled loose", not t.game.done.has("test_pull"))
		if how == "jump":
			t.check("the jump really happens", t.duck.velocity.y < -200.0, t.duck.velocity.y)
		if how == "umbrella":
			t.check("the umbrella really opens", t.duck.umbrella.wants_open)
		for a: String in ["move_left", "jump", "umbrella", "attack"]:
			Input.action_release(a)
		await t.wait(1.0)
		if is_instance_valid(h):
			t.check("and it winds itself back in", h.pulled == 0.0, h.pulled)


func test_tug_never_pulls_you_off_your_feet() -> void:
	var h := await handle("chain")
	t.press_event("aim_up")
	await t.wait(6.0)
	t.check("hold on for as long as you like", t.duck.state == t.duck.S.TUG and t.duck.on_floor and absf(t.duck.global_position.x - 1000.0) < 60.0, t.duck.global_position)
	h.tug_end(false)
	t.duck.drop_tug()
	t.duck.drop_tug()  # Twice does no harm.
	await t.wait(0.1)
	t.check("letting go gives everything back", t.duck.state == t.duck.S.FREE and t.duck.pull == 0.0 and t.duck._tugged == null)


func rat_at(gap: float) -> Node2D:
	await t.enter("radio_flat", 1010, 298)
	var rat: Node2D = load("res://scripts/cap_rat.gd").new()
	rat.position = Vector2(1010 + gap, 299)
	rat.roam = 200.0
	t.room.add_child(rat)
	rat._wait = 9.0
	t.duck.face(int(signf(gap)))
	t.duck.knows_tug = true
	await t.wait(0.05)
	return rat


func test_tug_takes_a_rats_cap() -> void:
	var rat := await rat_at(-30.0)
	t.check("you can hook the cap", rat.in_reach(t.duck.global_position))
	t.press_event("aim_up")
	await t.wait(0.15)
	t.check("the rat hangs on to it", rat.mood == rat.M.HELD and t.duck.state == t.duck.S.TUG, rat.mood)
	Input.action_press("move_right")
	for i in 120:
		await t.physics_frame
		if not rat.cap_on:
			break
	Input.action_release("move_right")
	t.check("a short pull and it comes off", not rat.cap_on and rat.mood == rat.M.BARE)
	var from: float = t.duck.global_position.x
	for i in 200:
		await t.physics_frame
		if rat._cap_rest:
			break
	t.check("it flies over you and lands behind you", rat.cap_at.x > from + 15.0, rat.cap_at.x - from)
	t.check("and it cost you nothing", t.duck.hp == 5, t.duck.hp)
	rat = await rat_at(-30.0)
	t.press_event("aim_up")
	await t.wait(2.4)
	t.check("without a pull the rat wrenches itself free", rat.cap_on and rat.mood != rat.M.HELD and t.duck._tugged == null, rat.mood)


func test_tug_stays_out_of_a_fight() -> void:
	var rat := await rat_at(30.0)
	t.duck.knows_tug = false
	t.check("nothing changes until you learned it", not rat.in_reach(t.duck.global_position))
	t.duck.knows_tug = true
	t.press_event("aim_up")
	await t.wait(0.03)
	var hooked: bool = t.duck.state == t.duck.S.TUG
	Input.action_press("aim_up")  # Still held down.
	await t.tap("attack", 0.03)
	t.check("Up and Attack still leaps", hooked and t.duck.state == t.duck.S.SWING and t.duck.velocity.y < -150.0 and t.duck._tugged == null, [t.duck.S.keys()[t.duck.state], t.duck.velocity.y])
	Input.action_release("aim_up")
	await t.wait(0.8)
	rat = await rat_at(30.0)
	Input.action_press("aim_up")
	t.press_event("aim_up")
	await t.wait(0.03)
	Input.action_press("umbrella")
	await t.wait(0.12)
	t.check("and you can still open the umbrella", t.duck.umbrella.open > 0.3 and t.duck._tugged == null, t.duck.umbrella.open)
	Input.action_release("aim_up")
	Input.action_release("umbrella")
	rat = await rat_at(30.0)
	rat.go(rat.M.TAP)
	rat.t = 0.5
	await t.wait(0.1)
	t.check("a rat that is already coming can't be hooked", rat.mood == rat.M.BASH and not rat.in_reach(t.duck.global_position), rat.mood)


func test_tug_random_buttons_never_break_it() -> void:
	var broken := 0
	var hooked := 0
	for look: String in ["chain", "lever"]:
		var h := await handle(look)
		h.weight = 6.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for i in 1600:
			if i % 25 == 0 and t.duck.state == t.duck.S.FREE and t.duck.on_floor:
				if absf(t.duck.global_position.x - 1000.0) > 28.0:
					t.place(1000 + rng.randf_range(-25, 25), 298)
				h.use()
			if rng.randf() < 0.05:
				var a: String = t.ACTIONS[rng.randi() % t.ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			await t.physics_frame
			t.paused = false
			hooked += int(t.duck.state == t.duck.S.TUG)
			if not t.duck.global_position.is_finite() or not is_finite(t.duck.umbrella.angle) or not t.duck.umbrella.hook_at.is_finite() \
					or t.duck.global_position.y > 302.0 or (t.duck._tugged != null) != t.duck.umbrella.hooking:
				broken += 1
		for a: String in t.ACTIONS:
			Input.action_release(a)
		await t.tap("jump", 0.05)
		await t.wait(1.2)
		t.check("%s: afterwards you are free" % look, t.duck.state == t.duck.S.FREE and t.duck._tugged == null, t.duck.S.keys()[t.duck.state])
	t.check("it really was pulling", hooked > 200, hooked)
	t.check("and nothing broke", broken == 0, broken)
