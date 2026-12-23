extends RefCounted
## The supermarket: the way round, what stays shut and what stays open.

const LANDING := Vector2(1535, 402)

var t: SceneTree


func _enter(x := 148.0, y := 298.0, mobs := false) -> void:
	await t.enter("supermarket", x, y, mobs)


func _walk(x: float, limit := 6.0) -> bool:
	for i in int(limit * 120.0):
		var gap: float = x - t.duck.global_position.x
		if absf(gap) < 4.0:
			break
		Input.action_release("move_left" if gap > 0.0 else "move_right")
		Input.action_press("move_right" if gap > 0.0 else "move_left")
		await t.physics_frame
	Input.action_release("move_left")
	Input.action_release("move_right")
	return absf(x - t.duck.global_position.x) < 12.0


## One jump that lands at x, y.
func _hop(x: float, y: float) -> bool:
	for tries in 3:
		Input.action_press("jump")
		await _walk(x, 0.3)
		await t.wait(0.2)
		Input.action_release("jump")
		await _walk(x, 0.9)
		await t.wait(0.35)
		if absf(t.duck.global_position.y - y) < 4.0:
			return true
	return false


func _glide(x: float, limit := 6.0) -> void:
	Input.action_press("umbrella")
	for i in int(limit * 120.0):
		var gap: float = x - t.duck.global_position.x
		Input.action_release("move_left" if gap > 0.0 else "move_right")
		if absf(gap) < 5.0 or (i > 60 and t.duck.on_floor):
			break
		Input.action_press("move_right" if gap > 0.0 else "move_left")
		await t.physics_frame
	Input.action_release("move_left")
	Input.action_release("move_right")


func test_shop_can_be_walked_all_the_way_round() -> void:
	await _enter()
	t.check("to the tills", await _walk(712) and await _hop(740, 255))
	await t.wait(1.2)
	t.check("the belt carries you to the cash register", t.duck.global_position.x > 770.0, t.duck.global_position.x)
	t.check("past the dog food", await _walk(1235, 9.0))
	var up := true
	for step: Vector2 in [Vector2(1235, 260), Vector2(1235, 220), Vector2(1210, 180), Vector2(1230, 140), Vector2(1240, 100)]:
		up = up and await _hop(step.x, step.y)
	t.check("up the first shelves", up, t.duck.global_position)
	t.check("along the gallery", await _walk(1850, 9.0) and absf(t.duck.global_position.y - 100.0) < 3.0, t.duck.global_position)
	for step: Vector2 in [Vector2(1900, 60), Vector2(1940, 20), Vector2(1920, -20), Vector2(1930, -60)]:
		up = up and await _hop(step.x, step.y)
	t.check("and over the tops", up, t.duck.global_position)
	await _walk(1980)
	Input.action_press("move_right")
	await t.tap("jump", 0.22)
	await _glide(2300)
	await t.wait(1.5)
	t.check("the warm air under the tree carries you up", t.duck.global_position.y < -60.0, t.duck.global_position)
	await _glide(2868, 9.0)
	Input.action_release("umbrella")
	await t.wait(0.6)
	t.check("to the nest over the freezer", t.duck.global_position.distance_to(Vector2(2868, 104)) < 50.0, t.duck.global_position)
	await _walk(2600)
	await t.wait(0.6)
	t.check("back below the shelves", await _walk(1720, 14.0) and absf(t.duck.global_position.y - 300.0) < 4.0, t.duck.global_position)
	await _walk(1500, 5.0)
	await t.wait(0.4)
	t.check("down to the cellar", absf(t.duck.global_position.y - 404.0) < 3.0, t.duck.global_position)
	for step: Vector2 in [Vector2(1452, 378), Vector2(1414, 352), Vector2(1376, 326), Vector2(1346, 300)]:
		up = up and await _hop(step.x, step.y)
	t.check("and up the steps again", up, t.duck.global_position)
	t.check("out through the flap", await _walk(1250) and t.game.done.has("shop_gate"), t.duck.global_position)
	t.check("and home", await _walk(148, 14.0), t.duck.global_position)


func test_shop_storeroom_needs_the_tug_and_stays_open() -> void:
	await _enter(LANDING.x, LANDING.y)
	t.duck.knows_tug = false
	t.press_event("aim_up")
	await t.wait(0.1)
	await _walk(1480, 1.5)
	t.check("without the tug nothing gives", not t.game.done.has("shop_shutter"))
	await _walk(1700, 2.0)
	t.check("and there is no way in", t.duck.global_position.x < 1592.0, t.duck.global_position)
	await _enter(LANDING.x, LANDING.y, true)  # The sacks belong to the animals: sleeping fills them.
	t.duck.knows_tug = true
	t.press_event("aim_up")
	await t.wait(0.2)
	Input.action_press("move_left")
	for i in 600:
		if t.game.done.has("shop_shutter"):
			break
		await t.physics_frame
	Input.action_release("move_left")
	t.check("with it the shutter goes up", t.game.done.has("shop_shutter"))
	await t.wait(1.8)
	t.check("you can walk in", await _walk(1760, 6.0), t.duck.global_position)
	t.check("the wall in front of the room melts away", t.room.get_node("Cover").shown < 0.1, t.room.get_node("Cover").shown)
	t.duck.food = 2
	await _walk(1755, 2.0)
	for i in 3:
		t.duck.face(1)
		await t.tap("attack")
		await t.wait(0.3)
	await t.wait(1.5)
	t.check("there is plenty to eat", t.duck.food >= 6, t.duck.food)
	await _enter(1650, 402)
	t.check("it is still open when you come back", t.room.get_node("Shutter").open >= 1.0 and await _walk(1560, 5.0), t.duck.global_position)


func test_shop_hole_never_lets_you_down() -> void:
	t.game.done["shop_shutter"] = true
	await _enter(2080, 498)
	t.check("the hole says so", t.room.get_node("Belly").use_text() == "TOO DARK TO GO DOWN")
	t.press_event("aim_up")
	await t.wait(1.0)
	t.check("and nothing happens", t.current_scene.name == "Supermarket" and absf(t.duck.global_position.y - 500.0) < 3.0, t.duck.global_position)


func test_shop_flap_swings_one_way() -> void:
	await _enter(1290, 298)
	await _walk(1400, 1.6)
	t.check("you can't get in through the flap", t.duck.global_position.x < 1322.0 and not t.game.done.has("shop_gate"), t.duck.global_position)
	t.check("but you see the shutter from here", 1590.0 - t.room.camera.position.x < 320.0 and LANDING.y - t.room.camera.position.y < 180.0, t.room.camera.position)
	await _enter(1346, 298)
	await _walk(1290, 2.0)
	t.check("from the inside it opens", t.duck.global_position.x < 1310.0, t.duck.global_position)
	await _enter(1290, 298)
	await _walk(1350, 2.0)
	t.check("and stays open for good", t.duck.global_position.x > 1335.0, t.duck.global_position)


func test_shop_note_says_what_he_wrote() -> void:
	await _enter(888, 254)
	var note: Node2D = t.room.get_node("Note")
	t.check("word for word", note.text == "Took one bag of dog food. Nobody here to pay.\nI will come by on Monday." and note.signed_by == "M., night shift", note.text)
	t.check("in reach from the till", note.in_reach(t.duck.global_position), t.duck.global_position)


func test_shop_cans_fall_and_come_to_rest() -> void:
	await _enter(2160, 298)
	var cans: Node2D = t.room.get_node("Cans")
	await _walk(2250, 3.0)
	t.check("a tower of cans falls when you run into it", cans.moving() > 3, cans.moving())
	t.place(2600, 298)
	await t.wait(9.0)
	t.check("and lies still in the end", cans.moving() == 0, cans.moving())
	var lost: int = Array(cans._p).filter(func(p): return p.y > 301.0).size()
	t.check("on the floor", lost == 0, lost)


func test_shop_trolley_rolls_when_you_land_on_it() -> void:
	await _enter(2300, 298)
	var trolley: Node2D = t.room.get_node("Trolley")
	var from := trolley.global_position.x
	t.place(from - 34.0, 200)
	t.duck.velocity = Vector2(120, 0)
	Input.action_press("move_right")
	await t.wait(0.3)
	Input.action_release("move_right")
	await t.wait(1.6)
	t.check("it rolls a little", trolley.global_position.x - from > 6.0, trolley.global_position.x - from)
	t.check("and takes you along", absf(t.duck.global_position.x - trolley.global_position.x) < 46.0 and absf(t.duck.global_position.y - 232.0) < 3.0, t.duck.global_position)


func test_shop_random_buttons_break_nothing() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	t.game.done["shop_shutter"] = true
	for start: Vector2 in [Vector2(560, 298), Vector2(1700, 98), Vector2(2120, 298), Vector2(1800, 498)]:
		await _enter(start.x, start.y, true)
		t.duck.knows_tug = true
		var held := 0.0
		var worst := 0.0
		var lost := false
		for i in 260:
			for a: String in t.ACTIONS:
				if a != "aim_up" and r.randf() < 0.3:
					if Input.is_action_pressed(a):
						Input.action_release(a)
					else:
						Input.action_press(a)
			if r.randf() < 0.06 and t.duck.state != 14:
				t.press_event("aim_up")
			await t.wait(0.1)
			if t.current_scene == null or t.current_scene.name != "Supermarket":
				break  # It found the door.
			if t.paused:  # Reading the note.
				t.paused = false
				t.room.hud._note_open = false
			held = held + 0.1 if t.duck.umbrella.seized else 0.0
			worst = maxf(worst, held)
			var p: Vector2 = t.duck.global_position
			lost = lost or p.x < 0.0 or p.x > 2940.0 or p.y > 510.0 or p.y < -380.0
		for a: String in t.ACTIONS:
			Input.action_release(a)
		t.check("from %s: never lost, never stuck in a hug" % start, not lost and worst < 1.8, [t.duck.global_position, worst])
