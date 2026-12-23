extends RefCounted
## The school: safe, quiet, and you always get out of the water again.

const TALL := 21.0

var t: SceneTree


func _go(x: float, y: float, tall := false) -> void:
	await t.enter("school", x, y, true)
	if tall:
		t.duck.grown = true
		var s: CollisionShape2D = t.duck.get_node("Shape")
		s.shape = s.shape.duplicate()
		s.shape.size = Vector2(10, TALL)
		s.position.y = -TALL * 0.5
	t.place(x, y)
	await t.wait(0.1)


func _free_all() -> void:
	for a: String in t.ACTIONS:
		Input.action_release(a)


func _step() -> float:
	await t.physics_frame
	return 1.0 / Engine.physics_ticks_per_second


func _to(x: float, limit := 6.0) -> bool:
	var left := limit
	while absf(t.duck.global_position.x - x) > 4.0 and left > 0.0:
		Input.action_release("move_left" if x > t.duck.global_position.x else "move_right")
		Input.action_press("move_right" if x > t.duck.global_position.x else "move_left")
		left -= await _step()
	Input.action_release("move_left")
	Input.action_release("move_right")
	return left > 0.0


func test_yard_school_is_empty_and_quiet() -> void:
	await _go(88, 298)
	t.check("no animals", t.get_nodes_in_group("mobs").is_empty() and t.get_nodes_in_group("touchy").is_empty())
	t.check("and no song", not t.room.get_children().any(func(n): return n is Song))


func test_yard_school_from_the_gate_to_the_window_and_back() -> void:
	for tall: bool in [false, true]:
		await _go(88, 298, tall)
		t.check("down the stairs and into the water", await _to(620, 9.0) and t.duck.afloat, t.duck.global_position)
		t.check("across it and out", await _to(1030, 14.0) and t.duck.global_position.y <= 300.1, t.duck.global_position)
		t.check("up to the landing", await _to(1184, 4.0) and absf(t.duck.global_position.y - 212.0) < 1.0, t.duck.global_position)
		Input.action_press("jump")
		Input.action_press("move_left")
		await t.wait(0.35)
		Input.action_release("jump")
		await t.wait(1.4)
		_free_all()
		t.check("one jump, and up to the top floor", absf(t.duck.global_position.y - 110.0) < 1.0, t.duck.global_position)
		t.check("through the classroom", await _to(362, 9.0), t.duck.global_position)
		Input.action_press("jump")
		Input.action_press("move_left")
		await t.wait(0.4)
		_free_all()
		await t.wait(0.4)
		await _to(214, 3.0)
		t.check("onto the window sill", absf(t.duck.global_position.y - 68.0) < 1.0, t.duck.global_position)
		await t.wait(2.4)
		t.check("the picture comes to rest on what is out there", t.room.window.gaze > 0.95 and absf(t.room.camera.position.x - t.room.window.middle().x) < 60.0, t.room.camera.position)
		await _to(38, 4.0)
		await t.wait(1.2)
		await _to(88, 3.0)
		t.check("and down through the floor, back to the gate", t.room.get_node("Gate").in_reach(t.duck.global_position), t.duck.global_position)
		t.check("without a scratch", t.duck.hp == 5)


func test_yard_school_water_can_be_left() -> void:
	for x: float in [500, 540, 600, 660, 720, 780, 840, 900, 960, 1000]:
		await _go(x, 316, int(x) % 200 == 0)
		var way := "move_left" if int(x) % 120 == 0 else "move_right"
		if int(x) % 100 == 0:  # From high up, as hard as it gets.
			t.place(x, 180)
			Input.action_press("aim_down")
			await t.tap("dash")
			Input.action_release("aim_down")
		await t.wait(0.6)
		var deep: float = t.duck.global_position.y
		Input.action_press(way)
		var left := 12.0
		while left > 0.0 and t.duck.global_position.y > 300.5:
			left -= await _step()
		_free_all()
		t.check("from %d out on the %s" % [x, "left" if way == "move_left" else "right"], left > 0.0 and deep < 345.0, [t.duck.global_position, deep])


func test_yard_school_water_is_clean_and_floats_a_boat() -> void:
	await _go(700, 312)
	await t.wait(0.4)
	Input.action_press("aim_down")
	Input.action_press("umbrella")
	await t.wait(1.2)
	Input.action_release("aim_down")
	t.check("the umbrella makes a boat", t.duck.boating)
	var x: float = t.duck.global_position.x
	Input.action_press("move_right")
	await t.wait(2.0)
	t.check("that goes where you want", t.duck.global_position.x - x > 60.0, t.duck.global_position.x - x)
	t.check("and the water is only water", t.duck.food == 6 and t.duck.hp == 5 and t.duck.sick == 0.0, [t.duck.food, t.duck.hp])


func test_yard_school_table_is_a_raft() -> void:
	await _go(640, 290, true)
	await t.wait(0.8)
	var table: SchoolFloat = t.room.get_node("Floating")
	t.check("you can stand on a floating table", t.duck.is_on_floor() and not t.duck.afloat and t.duck.global_position.y < 322.0, t.duck.global_position)
	var x := table.global_position.x
	table.speed = 30.0
	await t.wait(1.0)
	t.check("and it takes you along", table.global_position.x - x > 8.0 and absf(t.duck.global_position.x - table.global_position.x) < 50.0, [table.global_position.x - x, t.duck.global_position])
	t.place(table.global_position.x, 334)  # Come up under it.
	await t.wait(0.6)
	await t.tap("jump", 0.25)
	await t.wait(0.8)
	t.check("coming up under it you are never stuck", t.duck.global_position.y < 331.0, t.duck.global_position)
	for i in 30:
		t.game.burst(Vector2(randf_range(500, 1000), 316), 60.0, 2.0, Vector2(randf_range(-1, 1), 0))
		await t.wait(0.12)
	var ok := true
	for f: SchoolFloat in t.get_nodes_in_group("school_float"):
		ok = ok and f.global_position.x > 480.0 and f.global_position.x < 1004.0 and absf(f.global_position.y - 322.0) < 26.0
	t.check("nothing floats away through a wall", ok)


func test_yard_school_paper_planes() -> void:
	await _go(700, 108)
	var planes := t.get_nodes_in_group("school_planes")
	var longest := 0.0
	var ok := true
	for k in 14:
		t.place([700, 600, 780, 640, 560, 480, 420][k % 7], 108.0)
		t.duck.face(1 if k % 3 else -1)
		await t.tap("umbrella", 0.2)
		for i in 160:
			await _step()
			for p: SchoolPlane in planes:
				if p.flying:
					longest = maxf(longest, p._air)
				var at := p.global_position
				ok = ok and at.is_finite() and at.x > 60.0 and at.x < 1070.0 and at.y > -80.0 and at.y < 300.0
	t.check("they fly when the umbrella opens, and for a long time", longest > 2.0, longest)
	t.check("and never leave the top floor", ok and planes.all(func(p): return p.global_position.y < 111.0), planes.map(func(p): return p.global_position.round()))
	var globe: SchoolGlobe = t.room.get_node("Globe")
	t.place(430, 54)
	t.duck.face(1)
	await t.wait(0.2)
	await t.tap("umbrella", 0.2)
	t.check("the globe turns when you blow at it", absf(globe.speed) > 1.0, globe.speed)


func test_yard_school_what_there_is_to_read() -> void:
	await _go(604, 108)
	var board: Note = t.room.get_node("Board")
	t.check("the blackboard says what it said", board.text.replace("\n", " ") == "For Monday: draw something you saw this week." and board.signed_by == "", board.text)
	t.check("and can be read from the floor", board.in_reach(t.duck.global_position))
	var usable := 0
	var empty := 0
	for n in t.room.get_children():
		if n is SchoolDrawing:
			usable += int(n.is_in_group("usable"))
			empty += int(n.which == 7)
	t.check("one drawing to look at, and one empty place", usable == 1 and empty == 1, [usable, empty])


func test_yard_school_bell_rings() -> void:
	await _go(452, 298)
	var bell: SchoolBell = t.room.get_node("Bell")
	bell.on_burst(bell.global_position + Vector2(-20, 34), 60.0, 1.0, Vector2.RIGHT)
	var far := 0.0
	for i in 200:
		await _step()
		far = maxf(far, absf(bell.angle))
	t.check("the bell swings when the air moves", far > 0.2 and far < 1.31, far)


func test_yard_school_random_buttons_never_break_it() -> void:
	var lost := 0
	var broken := 0
	for start: Vector2 in [Vector2(88, 298), Vector2(420, 298), Vector2(700, 316), Vector2(1000, 316), Vector2(1180, 210), Vector2(900, 108), Vector2(500, 108), Vector2(200, 66)]:
		await _go(start.x, start.y, int(start.x) % 200 == 0)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(start.x)
		for i in 850:
			if rng.randf() < 0.09:
				var a: String = t.ACTIONS[rng.randi() % t.ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			await t.physics_frame
			t.paused = false
			var p: Vector2 = t.duck.global_position
			if not p.is_finite() or not is_finite(t.duck.umbrella.angle):
				broken += 1
			if p.x < 12.0 or p.x > 1226.0 or p.y > 470.0 or p.y < -70.0:
				lost += 1
		_free_all()
	t.check("the numbers stay sane in the school", broken == 0, broken)
	t.check("the duck never falls out of it", lost == 0, lost)
	t.check("and nothing in there ever hurts", t.duck.hp == 5, t.duck.hp)
