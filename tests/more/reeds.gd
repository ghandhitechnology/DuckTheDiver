extends RefCounted
## The reeds, the first walk of the game: everything it teaches can really be done where it is taught.

const BUTTONS := ["jump", "attack", "umbrella", "dash", "eat", "move_left", "move_right", "aim_up", "aim_down"]

var t: SceneTree


func _enter(x: float, y: float, mobs := false) -> void:
	t.game.done["hatched"] = true
	t.game.done["heard_siren"] = true
	await t.enter("reeds", x, y, mobs)
	await t.wait(0.3)


func _run(way: int) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	if way != 0:
		Input.action_press("move_right" if way > 0 else "move_left")


func _stop() -> void:
	for a: String in BUTTONS:
		Input.action_release(a)


## Has the duck gone through a door or out of the side of the room? Then it waits until it is on the other side:
## a room that is still on its way out would take the next test's room with it.
func _left() -> bool:
	var was: Variant = t.room
	while t.game._travelling:
		await t.process_frame
	for i in 5:
		await t.process_frame
	if is_instance_valid(was) and t.current_scene == was:
		return false
	for i in 60:
		if t.current_scene:
			break
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	return true


func test_reeds_cattails_burst() -> void:
	await _enter(512, 238)
	t.duck.face(1)
	await t.tap("attack")
	await t.wait(0.35)
	t.check("one swing makes a cloud", t.room.fluff._p.size() > 15, t.room.fluff._p.size())
	await t.wait(3.0)
	t.check("that hangs in the air for seconds", t.room.fluff._p.size() > 15, t.room.fluff._p.size())
	await t.wait(8.0)
	t.check("and is gone in the end", t.room.fluff._p.is_empty(), t.room.fluff._p.size())
	t.place(728, 238)
	await t.wait(0.2)
	await t.tap("umbrella", 0.2)
	await t.wait(0.2)
	t.check("a bloom does it too", t.room.fluff._p.size() > 15, t.room.fluff._p.size())


func test_reeds_scarecrow_swings_and_has_a_hat() -> void:
	await _enter(630, 238)
	var crow: Node2D = t.room.get_node("Scarecrow")
	t.duck.face(1)
	await t.tap("attack")
	var most := 0.0
	for i in 40:
		await t.physics_frame
		most = maxf(most, absf(crow.angle))
	t.check("it swings when it is hit", most > 0.12, most)
	t.check("it never hurts", t.duck.hp == 5)
	for i in 8:
		await t.tap("attack")
		await t.wait(0.2)
	t.check("and loses its hat", not crow._hat_on)


func test_reeds_thicket_slows_you_and_a_dash_does_not_care() -> void:
	await _enter(1044, 260)
	_run(1)
	var clock := 0.0
	while t.duck.global_position.x < 1120.0 and clock < 6.0:
		await t.physics_frame
		clock += 1.0 / Engine.physics_ticks_per_second
	_stop()
	t.check("you get through on foot, slowly", clock > 0.9 and clock < 4.0, clock)
	await _enter(1040, 260)
	_run(1)
	await t.wait(0.1)
	await t.tap("dash")
	await t.wait(0.3)
	t.check("a dash goes right through", t.duck.global_position.x > 1100.0, t.duck.global_position.x)
	t.check("and leaves down in the air", t.room.fluff._p.size() > 6, t.room.fluff._p.size())
	_stop()


func test_reeds_glide_over_the_wide_water() -> void:
	await _enter(1284, 184)
	_run(1)
	await t.wait(0.05)
	Input.action_press("jump")
	await t.wait(0.24)
	Input.action_release("jump")
	Input.action_press("umbrella")
	var boat: Node2D = t.room.get_node("Boat")
	var on_deck := false
	for i in 500:
		await t.physics_frame
		if t.duck.global_position.x > boat.global_position.x - 20.0:
			_run(0)
		if boat._on:
			on_deck = true
			break
	_stop()
	t.check("a glide from the high boards ends in the boat", on_deck, t.duck.global_position)
	await t.wait(1.0)
	t.check("which carries you", t.duck.global_position.y < 292.0, t.duck.global_position)
	var tilt: float = 0.0
	t.place(boat.global_position.x + 45.0, 240.0)
	for i in 90:
		await t.physics_frame
		tilt = maxf(tilt, boat._tilt)
	t.check("and leans to the side you land on", tilt > 0.05, tilt)


func test_reeds_across_the_water_without_the_boat() -> void:
	await _enter(1240, 298)
	_run(1)
	for i in 1200:
		await t.physics_frame
		if t.duck.is_on_wall() and t.duck.on_floor:
			Input.action_press("jump")
		elif t.duck.velocity.y > 0.0:
			Input.action_release("jump")
		if t.duck.global_position.x > 1700.0:
			break
	_stop()
	t.check("you can also wade", t.duck.global_position.x > 1700.0 and t.duck.global_position.y < 266.0, t.duck.global_position)


func test_reeds_planks_dip() -> void:
	await _enter(1232, 150)
	var walk: Node2D = t.room.get_node("Walk2")
	var most := 0.0
	for i in 60:
		await t.physics_frame
		for y: float in walk._y:
			most = maxf(most, y)
	t.check("a plank gives way under you", most > 1.5, most)
	t.check("but holds you", absf(t.duck.global_position.y - 186.0) < 6.0, t.duck.global_position.y)


func test_reeds_warm_air_leads_out_of_the_pit() -> void:
	await _enter(1856, 346)
	Input.action_press("umbrella")
	await t.wait(1.6)
	t.check("warm air lifts you above the block", t.duck.global_position.y < 160.0, t.duck.global_position.y)
	_run(1)
	await t.wait(0.7)
	_stop()
	await t.wait(0.5)
	t.check("and you land on it, or on the hut", t.duck.on_floor and t.duck.global_position.y < 178.0, t.duck.global_position)
	# And back out on the left without any air at all.
	t.place(1752, 346)
	await t.wait(0.2)
	Input.action_press("jump")
	await t.wait(0.5)
	Input.action_release("jump")
	await t.wait(0.2)
	t.check("the drain's step is in reach", absf(t.duck.global_position.y - 306.0) < 3.0, t.duck.global_position)
	Input.action_press("jump")
	_run(-1)
	await t.wait(0.6)
	_stop()
	await t.wait(0.3)
	t.check("and then the bank", absf(t.duck.global_position.y - 262.0) < 3.0, t.duck.global_position)


func test_reeds_storks_nest_needs_a_bloom() -> void:
	await _enter(1930, 80)
	t.check("you can stand on the hut", absf(t.duck.global_position.y - 82.0) < 3.0, t.duck.global_position.y)
	Input.action_press("jump")
	var top := 999.0
	for i in 90:
		await t.physics_frame
		top = minf(top, t.duck.global_position.y)
	Input.action_release("jump")
	t.check("a jump is not enough", top > 10.0, top)
	await t.wait(0.4)
	Input.action_press("jump")
	await t.wait(0.3)
	Input.action_press("aim_down")
	Input.action_press("umbrella")
	await t.wait(0.3)
	Input.action_release("aim_down")
	Input.action_release("umbrella")
	Input.action_release("jump")
	await t.wait(0.9)
	t.check("a bloom jump is", t.duck.global_position.y < 0.0 and t.duck.on_floor, t.duck.global_position)
	t.place(1856, 346)
	await t.wait(0.2)
	Input.action_press("umbrella")
	await t.wait(2.2)
	_run(1)
	await t.wait(0.9)
	_stop()
	await t.wait(0.5)
	t.check("and the warm air leads onto the hut", absf(t.duck.global_position.y - 82.0) < 3.0, t.duck.global_position)


func test_reeds_parry_the_crab() -> void:
	await _enter(2262, 260, true)
	t.room.get_node("Wasp").free()
	var crab: Node2D = t.room.get_node("TinCrab2")
	t.duck.face(1)
	var done := false
	for i in 1400:
		await t.physics_frame
		if crab.charging and absf(crab.global_position.x - t.duck.global_position.x) < 42.0:
			Input.action_press("umbrella")
		if crab.helpless:
			done = true
			break
	Input.action_release("umbrella")
	t.check("opening in time throws it on its back", done and t.duck.hp == 5, t.duck.hp)


func test_reeds_bells_throw_you_up() -> void:
	await _enter(2480, 260)
	t.place(2552, 190)
	Input.action_press("aim_down")
	await t.tap("attack")
	var top := 999.0
	for i in 90:
		await t.physics_frame
		if t.duck.velocity.y < 0.0:
			top = minf(top, t.duck.global_position.y)
	Input.action_release("aim_down")
	t.check("coming down on a buoy throws you high", top < 206.0, top)


func test_reeds_hint_about_eating_only_when_it_helps() -> void:
	await _enter(2300, 260)
	var hint: Node2D = t.room.get_node("HintEat")
	await t.wait(0.5)
	t.check("not while you are well", hint.shown == 0.0)
	t.duck.hp = 3
	t.duck.food = 6
	await t.wait(0.6)
	t.check("but when you are hurt and have food", hint.shown > 0.9, hint.shown)
	Input.action_press("eat")
	await t.wait(1.0)
	Input.action_release("eat")
	t.check("doing it heals, and it is never said again", t.duck.hp == 4 and t.game.done.has("knows_eating"), t.duck.hp)


func test_reeds_drain_leads_down_and_back() -> void:
	await _enter(1786, 346)
	var down: bool = await t.through("Drain", "long_throat")
	t.check("the drain leads into the pipe", down)
	var up: bool = await t.through("Mud", "reeds")
	t.check("and back", up and t.duck.global_position.distance_to(t.room.get_node("Drain").global_position) < 40.0, t.duck.global_position)


func test_reeds_notes_say_what_they_should() -> void:
	await _enter(2756, 298)
	var notice: Node2D
	for n in t.get_nodes_in_group("usable"):
		if n is Note and n.signed_by != "":
			notice = n
	t.check("the plant's third notice", notice.text == "KEEP CLEAR WHEN THE SIREN SOUNDS.\nLow ground fills first.\nIf you can't get inside, get up high." and notice.signed_by == "- posted by the plant, 3rd notice", notice.text)
	t.check("is in reach", notice.in_reach(t.duck.global_position))
	var lesson: Node2D = t.room.get_node("SirenLesson")
	t.check("and stands just before the first siren", lesson.global_position.x - notice.global_position.x > 20.0 and lesson.global_position.x - notice.global_position.x < 160.0)
	t.check("which comes in the last third", lesson.global_position.x > t.room.bounds.end.x * 0.66)


## The first siren of the game. A new player hears it, looks around, and runs for the roof ahead or for the hill
## behind it. Both have to work, even for somebody who first stands there for a while.
func test_reeds_first_siren_is_fair() -> void:
	for plan: Array in [["the boat", 0.8], ["the boat", 4.5], ["the hill", 0.8], ["the hill", 3.5]]:
		t.game.done.clear()  # Nobody has heard it yet.
		t.game.done["hatched"] = true
		SirenClock.rest()
		await t.enter("reeds", 2756, 298)
		t.duck.food = 5
		_run(1)
		for i in 200:
			await t.physics_frame
			if t.room.event == SwampRoom.WARNING:
				break
		_run(0)
		t.check("it sounds when you walk past the notice", t.room.event == SwampRoom.WARNING and t.game.done.has("heard_siren"), t.duck.global_position.x)
		await t.wait(plan[1])
		var goal := 2960.0 if plan[0] == "the boat" else 3108.0
		var clock := 0.0
		_run(1)
		while t.duck.global_position.x < goal and clock < 8.0:
			await t.physics_frame
			clock += 1.0 / Engine.physics_ticks_per_second
			if t.duck.is_on_wall() and t.duck.on_floor:
				Input.action_press("jump")
			elif t.duck.velocity.y > 0.0:
				Input.action_release("jump")
		_stop()
		if plan[0] == "the hill":
			Input.action_press("aim_up")
			Input.action_press("umbrella")
		for i in 6000:
			await t.physics_frame
			if t.room.event == SwampRoom.OVER and t.room.event_t > 3.0:
				break
		_stop()
		t.check("%s, %.1f s late: every egg is still there" % plan, t.duck.hp == 5 and t.duck.food >= 5, [t.duck.hp, t.duck.food, clock])
	SirenClock.rest()


## Is the duck out of the rain's reach and of the smog's?
func _dry() -> bool:
	return t.duck.center().y < t.room.flood - 2.0 and t.duck.on_floor or t.get_nodes_in_group("shelter").any(func(s): return s.covers(t.duck.center()))


func test_reeds_dry_places_are_close_everywhere() -> void:
	await _enter(100, 298)
	var worst := 0.0
	var where := 0.0
	for x: float in [40, 100, 160, 220, 280, 320, 1190, 1240, 1300, 1360, 1420, 1470, 1610, 1660, 1790, 1830, 1890, 2520, 2570, 2620, 2680, 2740, 2810, 2850, 3030]:
		var best := 99.0
		for way: int in [1, -1]:
			t.place(x, 296.0 if x < 1745 or x > 1900 else 346.0)
			await t.wait(0.15)
			var clock := 0.0
			_run(way)
			var held := 0.0
			while clock < 7.0 and not _dry() and t.current_scene == t.room and t.duck.global_position.x > 30.0:
				await t.physics_frame
				clock += 1.0 / Engine.physics_ticks_per_second
				held -= 1.0 / Engine.physics_ticks_per_second
				if t.duck.is_on_wall() and t.duck.on_floor and held < -0.1:
					Input.action_press("jump")
					held = 0.4
				elif held < 0.0:
					Input.action_release("jump")
				if t.duck.last_wind.y < -100.0:
					Input.action_press("umbrella")
			_stop()
			if OS.has_environment("SHOW"):
				print("    %d %+d  %.2f s  %s" % [x, way, clock, t.duck.global_position])
			if _dry():
				best = minf(best, clock)
			elif t.duck.global_position.x <= 30.0:  # Home is dry too.
				best = minf(best, clock)
			await t.wait(0.05)
		if best > worst:
			worst = best
			where = x
	t.check("never more than six seconds from a dry place or high ground", worst < 6.0, [worst, where])


func test_reeds_without_a_fight() -> void:
	await _enter(60, 298, true)
	t.duck.food = 0
	Input.action_press("move_right")
	var clock := 0.0
	var held := 0.0
	var last := 0.0
	var stuck := 0.0
	while clock < 80.0 and t.current_scene == t.room:
		await t.physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		clock += dt
		held -= dt
		if t.duck.hp <= 0:
			break
		var over := false  # Jumps over whoever is in the way.
		for m in t.get_nodes_in_group("mobs"):
			var d: float = m.global_position.x - t.duck.global_position.x
			if not m.dead and d > 0.0 and d < (78.0 if m.charging else 38.0) and absf(m.global_position.y - t.duck.global_position.y) < 30.0:
				over = true
		if t.duck.on_floor and held < -0.08 and (t.duck.is_on_wall() or over):
			Input.action_press("jump")
			held = 0.3
		elif held < 0.0:
			Input.action_release("jump")
		if t.duck.last_wind.y < -100.0 and t.duck.global_position.y > 150.0:
			Input.action_press("umbrella")
		elif t.duck.on_floor or t.duck.global_position.y < 150.0:
			Input.action_release("umbrella")
		if t.duck.global_position.x > last + 4.0:
			last = t.duck.global_position.x
			stuck = 0.0
		stuck += dt
	_stop()
	var out := await _left()
	t.check("somebody who never fights gets through", out and t.room.scene_file_path.ends_with("fish_ponds.tscn"), [clock, last])


func test_reeds_survives_random_buttons() -> void:
	for start: Array in [[200, 298], [700, 238], [1250, 184], [1540, 280], [1856, 340], [1960, 174], [2350, 260], [2620, 290], [2950, 296]]:
		seed(int(start[0]))
		await _enter(start[0], start[1], true)
		var ok := true
		var clock := 0.0
		while clock < 9.0 and t.current_scene == t.room:
			var b: String = BUTTONS.pick_random()
			if randf() < 0.75:
				Input.action_press(b)
			var wait := randf_range(0.03, 0.35)
			await t.wait(wait)
			clock += wait
			if t.game._travelling or t.current_scene != t.room:
				break
			if randf() < 0.7:
				Input.action_release(b)
			var p: Vector2 = t.duck.global_position
			ok = ok and p.is_finite() and p.x > -20.0 and p.x < 3330.0 and p.y < 360.0
		_stop()
		if await _left():
			t.check("random buttons from %d led into %s" % [start[0], t.room.name], ok, t.duck.global_position)
		else:
			t.check("random buttons from %d" % start[0], ok, t.duck.global_position)
	t.game.reset()
