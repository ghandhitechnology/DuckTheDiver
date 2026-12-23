extends RefCounted
## The pigeon gang: they take food and never eggs, never without a warning, one at a time, and every
## answer with the umbrella works.

var t: SceneTree


## The room with one pigeon in it (or all of them), the duck standing on the work line with some food.
func _scene(food: int, alone := true) -> Node2D:
	await t.enter("washing_lines", 1060, 60, true)
	var gang := t.get_nodes_in_group("pigeons")
	for p: Node2D in gang:
		if alone and p != gang[0]:
			p.free()
	t.duck.food = food
	gang[0]._next_theft = 0.0
	await t.wait(0.4)
	return gang[0]


func _until(p: Node2D, mood: int, limit := 8.0) -> bool:
	var left := limit
	while left > 0.0:
		await t.physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second
		if not is_instance_valid(p) or p.mood == mood:
			return is_instance_valid(p)
	return false


## Waits for the swoop, and then until it is this close.
func _until_close(p: Node2D, reach: float) -> bool:
	if not await _until(p, p.M.SWOOP):
		return false
	for i in 300:
		await t.physics_frame
		if p.mood != p.M.SWOOP:
			return false
		if p.center().distance_to(t.duck.center()) < reach:
			return true
	return false


func _ways(p: Node2D) -> void:  # Straight at the duck, so that a test doesn't hang on a loop.
	p._quirk = 0.3
	p._dizzy = 99.0


func test_pigeon_steals_food_and_never_eggs() -> void:
	var p := await _scene(6)
	t.check("it has not called yet", p.mood == p.M.SIT)
	t.check("it warns first", await _until(p, p.M.WARN), p.mood)
	var called: float = t.game.time
	t.check("nothing is gone during the warning", t.duck.food == 6)
	t.check("then it swoops", await _until(p, p.M.SWOOP))
	t.check("the warning is long enough to answer", t.game.time - called > 0.6, t.game.time - called)
	t.check("it takes two seeds from a full belly", await _until(p, p.M.FLEE) and t.duck.food == 4 and p.loot == 2, [t.duck.food, p.loot])
	t.check("and no egg, and it doesn't throw you off the line", t.duck.hp == 5 and t.duck.state == t.duck.S.FREE and t.room.get_node("Work")._mode == 3, t.duck.hp)
	t.check("it sits down with it, far from you", await _until(p, p.M.EAT) and p.global_position.distance_to(t.duck.global_position) > 90.0, p.global_position)
	t.duck.food = 0
	t.check("it eats it and gets fat", await _until(p, p.M.SIT, 9.0) and p.fat == 2 and p.loot == 0, [p.fat, p.loot])
	await t.wait(3.0)
	t.check("without food you are not interesting", p.mood == p.M.SIT, p.mood)


func test_pigeon_never_takes_what_is_not_there() -> void:
	var p := await _scene(1)
	await _until(p, p.M.FLEE)
	t.check("one seed is all it gets", t.duck.food == 0 and p.loot == 1, [t.duck.food, p.loot])
	p.come_back()
	t.duck.food = 3
	p._next_theft = 0.0
	if await _until(p, p.M.SWOOP):
		t.duck.food = 0  # Eaten while it was on its way.
		await t.wait(2.0)
	t.check("nothing is taken from an empty belly", t.duck.food == 0 and p.loot == 0 and t.duck.hp == 5, [t.duck.food, p.loot])


func test_pigeon_one_at_a_time() -> void:
	await _scene(10, false)
	var most := 0
	var thefts := 0
	var last := 10
	var quickest := 99.0
	var since := 99.0
	for i in 2300:
		await t.physics_frame
		since += 1.0 / Engine.physics_ticks_per_second
		var busy := 0
		for p: Node2D in t.get_nodes_in_group("pigeons"):
			busy += int(p.mood in [p.M.WARN, p.M.SWOOP])
		most = maxi(most, busy)
		if t.duck.food < last:
			thefts += 1
			quickest = minf(quickest, since)
			since = 0.0
		last = t.duck.food
	t.check("never two at once", most == 1, most)
	t.check("more than one of them comes, with time in between", thefts >= 2 and quickest > 2.0, [thefts, quickest])
	t.check("and all of it costs no egg", t.duck.hp == 5, t.duck.hp)


func test_pigeon_gives_it_back_when_beaten() -> void:
	var p := await _scene(4)
	await _until(p, p.M.FLEE)
	t.check("it has a seed", p.loot == 1 and t.duck.food == 3, p.loot)
	t.duck.food = 0
	p.global_position = t.duck.global_position + Vector2(24, -4)
	p.take_hit({"damage": 4.0, "poise": 2.0, "at": p.center(), "dir": Vector2(1, 0), "power": 0.7, "kind": "swing"})
	t.check("the first hit makes it drop your food", p.loot == 0 and not p.dead)
	await t.wait(1.6)
	t.check("and the food comes back to you", t.duck.food == 1, t.duck.food)
	p.global_position = t.duck.global_position + Vector2(24, -4)
	for i in 3:
		p.take_hit({"damage": 4.0, "poise": 2.0, "at": p.center(), "dir": Vector2(1, 0), "power": 0.7, "kind": "swing"})
	t.check("one combo beats it", p.dead)
	await t.wait(1.6)
	t.check("and its own food is yours too", t.duck.food == 1 + p.meals, [t.duck.food, p.meals])
	p.come_back()
	t.check("sleeping brings it back, hungry", not p.dead and p.fat == 0 and p.loot == 0 and p.visible)


func test_pigeon_can_be_bloomed_away() -> void:
	var p := await _scene(6)
	_ways(p)
	var close: bool = await _until_close(p, 58.0)
	Input.action_press("aim_up")
	Input.action_press("umbrella")
	await t.wait(0.12)
	t.check("a bloom sends it tumbling", close and p.mood == p.M.TUMBLE and t.duck.food == 6, [close, p.mood, t.duck.food])
	Input.action_release("umbrella")
	Input.action_release("aim_up")
	t.check("and it flies back to a perch", await _until(p, p.M.SIT, 9.0) and not p.helpless)


func test_pigeon_can_be_parried_and_blocked() -> void:
	for how: String in ["parry", "block"]:
		var p := await _scene(6)
		await _until(p, p.M.SWOOP)
		p.set_physics_process(false)
		t.duck.face(1)
		Input.action_press("umbrella")
		await t.wait(0.02 if how == "parry" else 0.7)
		# Straight from the front, a hand's width before the canopy.
		p.global_position = t.duck.global_position + Vector2(62 if how == "block" else 34, 0)
		p._heading = PI
		p._pace = 240.0
		p._turn = 0.0
		p._was_at = p.center()
		p.remove_from_group("airy")  # The bloom alone would do it too.
		p.set_physics_process(true)
		await t.wait(0.3)
		t.check("%s: it keeps its beak off your food" % how, t.duck.food == 6 and t.duck.hp == 5, [t.duck.food, t.duck.hp])
		t.check("%s: and it falls over" % how, p.mood == p.M.TUMBLE or p.t < 0.3, p.mood)
		Input.action_release("umbrella")
		await t.wait(0.3)


func test_pigeon_can_be_dodged() -> void:
	var p := await _scene(6)
	_ways(p)
	await _until_close(p, 40.0)
	await t.tap("dash")
	await t.wait(0.8)
	t.check("dashing through the swoop keeps your food", t.duck.food == 6 and p.mood != p.M.FLEE, [t.duck.food, p.mood])
	var stolen := 0
	for i in 5:  # Out of the way at the last moment, without the umbrella.
		p.come_back()
		p._next_theft = 0.0
		t.duck.food = 6
		t.place(1130, 40)
		if await _until_close(p, 90.0):
			var way := "move_left" if p.velocity.x > 0.0 else "move_right"  # Under it, not along with it.
			Input.action_press(way)
			await t.wait(0.7)
			Input.action_release(way)
		stolen += int(t.duck.food < 6)
	t.check("running underneath it often does too", stolen <= 3, stolen)


func test_pigeon_sitting_hurts_and_flying_does_not() -> void:
	var p := await _scene(0)
	p.global_position = p._home
	await t.wait(0.3)
	t.check("a sitting one can be touched", p.touch_at(p.center(), 5.0) != Vector2.INF)
	for mood: int in [p.M.SWOOP, p.M.FLEE, p.M.HOP, p.M.TUMBLE]:
		p.mood = mood
		t.check("not in mood %d" % mood, p.touch_at(p.center(), 5.0) == Vector2.INF)


func test_pigeon_is_thrown_off_a_line() -> void:
	var p := await _scene(0)
	p.come_back()
	await t.wait(0.4)
	var l: Node2D = t.room.get_node("Socks")
	t.check("it sits on the line", p._line == l and p.mood == p.M.SIT)
	t.place(l.global_position.x + 220.0, l.global_position.y + l.rest_at(220.0) - 60.0)
	await t.wait(0.5)
	t.check("you land on it, and off it goes", p._line == null and p.mood == p.M.HOP, p.mood)
	t.check("and you keep your eggs", t.duck.hp == 5)


## Pigeons also live where there are no lines. They must find a perch there and come back.
func test_pigeon_without_a_line() -> void:
	await t.enter("long_street", 1200, 298)
	var p: Node2D = load("res://scripts/pigeon.gd").new()
	p.position = Vector2(1290, 298)
	t.room.add_child(p)
	t.duck.food = 5
	p._next_theft = 0.0
	await t.wait(0.5)
	t.check("it stays where it was put", p.global_position.distance_to(Vector2(1290, 298)) < 6.0, p.global_position)
	t.check("it steals there too", await _until(p, p.M.FLEE, 12.0) and t.duck.food < 5, t.duck.food)
	t.check("and finds somewhere to sit", await _until(p, p.M.EAT, 9.0), p.global_position)
	t.duck.food = 0
	await t.wait(9.0)
	t.check("then it calms down", p.mood == p.M.SIT, p.mood)


func test_pigeon_random_buttons() -> void:
	await _scene(6, false)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var worst := 0
	for i in 260:
		var a: String = t.ACTIONS[r.randi() % 8]
		if r.randf() < 0.6:
			Input.action_press(a)
		else:
			Input.action_release(a)
		await t.wait(0.06)
		t.duck.hp = 5
		if i % 40 == 0:
			t.place(r.randf_range(1000, 1380), r.randf_range(-160, 40))
			t.duck.food = 6
		for p: Node2D in t.get_nodes_in_group("pigeons"):
			var at := p.global_position
			if is_nan(at.x) or not t.room.bounds.grow(200.0).has_point(at) or p.loot < 0 or p.loot > 2 or t.duck.food < 0:
				worst += 1
	t.check("random buttons never break them", worst == 0, worst)
