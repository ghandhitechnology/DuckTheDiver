extends RefCounted
## The spitfish: its warning, its jet, and everything you can do about them. In the second basin of the fish ponds,
## which goes from 700 to 980. The surface is at 318 and the wall beside it at 300.

var t: SceneTree


func fish_and_duck(x := 860.0, duck_x := 690.0) -> Node2D:
	t.game.done["saw_spitfish"] = true
	await t.enter("fish_ponds", duck_x, 298)
	for f in t.get_nodes_in_group("pond_floats"):
		f.free()
	var fish: Node2D = t.add_mob("spitfish", x, 318)
	t.duck.hp = 5
	t.duck.face(1)
	await t.wait(0.1)
	return fish


## Runs until the fish does this, or time is up.
func until(what: Callable, limit := 8.0) -> bool:
	for i in int(limit * 120):
		if what.call():
			return true
		await t.physics_frame
	return false


func jet() -> Node2D:
	for j in t.get_nodes_in_group("jets"):
		if not j._over:
			return j
	return null


func test_spitfish_warns_then_spits() -> void:
	var fish := await fish_and_duck()
	var saw := await until(func(): return fish.mood == fish.M.AIM)
	t.check("it notices you from its pond", saw, fish.mood)
	var from: int = Engine.get_physics_frames()
	var eyes: bool = fish._eye_at[0] == fish._eye_at[1]
	await until(func(): return jet() != null, 2.0)
	var warned := (Engine.get_physics_frames() - from) / 120.0
	t.check("both eyes look at you first", eyes)
	t.check("the warning is long enough to act on", warned > 0.6 and warned < 0.9, warned)
	t.check("nothing has hurt you yet", t.duck.hp == 5, t.duck.hp)
	var was: float = t.duck.global_position.x
	await t.wait(1.0)
	t.check("the jet costs one egg", t.duck.hp == 4, t.duck.hp)
	t.check("and throws you back", t.duck.global_position.x < was - 15.0, t.duck.global_position.x - was)


func test_spitfish_jet_can_be_blocked() -> void:
	await fish_and_duck()
	Input.action_press("umbrella")
	await until(func(): return jet() != null)
	await t.wait(0.9)
	t.check("an open umbrella stops the jet", t.duck.hp == 5, t.duck.hp)
	t.check("and stores it", t.duck.umbrella.tension > 0, t.duck.umbrella.tension)
	Input.action_release("umbrella")


func test_spitfish_jet_can_be_sent_back() -> void:
	var fish := await fish_and_duck(830)
	await until(func(): return jet() != null)
	await until(func(): return jet() == null or jet().global_position.x < t.duck.global_position.x + 42.0, 1.0)
	Input.action_press("umbrella")
	await until(func(): return jet() != null and jet().returned, 0.6)
	t.check("a perfect parry sends it straight back", jet() != null and jet().returned and t.duck.hp == 5, t.duck.hp)
	await until(func(): return not fish.wet, 1.0)
	t.check("the fish is knocked out of the water", not fish.wet and fish.helpless, fish.mood)
	Input.action_release("umbrella")
	await t.wait(0.9)
	t.check("onto the bank on your side", fish.is_on_floor() and fish.global_position.x < 700.0, fish.global_position)
	t.check("where it can't hurt you", fish.touch_at(fish.center(), 5.0) == Vector2.INF)
	t.duck.food = 0
	for i in 16:
		if fish.dead:
			break
		var way := signf(fish.global_position.x - t.duck.global_position.x)
		t.duck.face(int(way))
		await t.tap("attack", 0.03)
		await t.wait(0.1)
	t.check("one combo is enough", fish.dead and t.duck.hp == 5, [fish.hp, t.duck.hp])
	await t.wait(2.2)
	t.check("it drops two meals", t.duck.food == 2, t.duck.food)
	t.duck.revive()
	t.check("and it is back after you slept", not fish.dead and fish.wet and fish.hp == fish.max_hp)


func test_spitfish_dives_when_you_come_close() -> void:
	for round in 4:
		await _dives()


func _dives() -> void:
	var fish := await fish_and_duck(850)
	await until(func(): return fish.mood == fish.M.LURK and fish._depth < 10.0, 4.0)
	fish._wait = 9.0
	t.place(fish.global_position.x - 40.0, 290)
	t.duck.invuln = 99.0
	var was: float = fish.global_position.x
	var gone := await until(func(): return fish.is_under(), 0.8)
	t.check("it dives when you come close", gone, fish._depth)
	t.check("nobody can hit it down there", fish.hit_circle(fish.center(), 20.0) == Vector2.INF and fish.nearest_point(Vector2.ZERO) == Vector2.INF)
	t.place(690, 298)
	var far := [0.0]
	var up := await until(func():
		far[0] = maxf(far[0], absf(fish.global_position.x - was))
		return fish.mood == fish.M.LURK and not fish.is_under(), 8.0)
	t.check("and comes up somewhere else in the same water", up and far[0] > 40.0 and fish.global_position.x > 700.0 and fish.global_position.x < 980.0, [far[0], fish.global_position.x])


func test_spitfish_stab_and_bloom_throw_it_out() -> void:
	var fish := await fish_and_duck(740)
	await until(func(): return fish.mood == fish.M.AIM)
	t.place(fish.global_position.x, fish.surface() - 46.0)
	Input.action_press("aim_down")
	await t.tap("attack", 0.04)
	var out := await until(func(): return not fish.wet, 0.7)
	Input.action_release("aim_down")
	t.check("a stab from above, right onto its eyes", out and fish.hp < fish.max_hp and t.duck.hp == 5, [fish.hp, t.duck.hp])
	t.check("bounces you off", t.duck.velocity.y < 0.0, t.duck.velocity.y)
	fish = await fish_and_duck(745)
	await until(func(): return fish.mood == fish.M.LURK and fish._depth < 10.0, 4.0)
	fish._wait = 9.0
	t.place(fish.global_position.x, fish.surface() - 46.0)
	Input.action_press("aim_down")
	await t.tap("umbrella", 0.12)
	out = await until(func(): return not fish.wet, 0.3)
	Input.action_release("aim_down")
	t.check("a bloom right over it does it too", out, fish.mood)


func test_spitfish_aim_is_settled_before_it_spits() -> void:
	var fish := await fish_and_duck(870, 690)
	await until(func(): return jet() != null)
	await t.tap("jump", 0.3)
	await t.wait(1.0)
	t.check("whoever jumps when it spits isn't hit", t.duck.hp == 5, t.duck.hp)
	# Over open water: it aims at where you are going to be.
	fish = await fish_and_duck(850)
	await until(func(): return not fish.is_under(), 3.0)
	var hits := 0
	for n in 4:
		fish.go(fish.M.LURK)
		fish._wait = 0.0
		fish.global_position.x = 860
		t.duck.hp = 5
		t.duck.invuln = 0.0
		t.place(716, 178)
		Input.action_press("umbrella")
		Input.action_press("move_right")
		for i in 260:
			await t.physics_frame
			if t.duck.hp < 5 or t.duck.on_floor:
				break
		hits += int(t.duck.hp < 5)
		Input.action_release("umbrella")
		Input.action_release("move_right")
		await t.wait(0.2)
	t.check("gliding over it in a straight line is dangerous", hits >= 2, hits)


func test_spitfish_lives_in_a_puddle() -> void:
	await t.enter("fish_ponds", 2380, 298)
	var puddle: Node2D = load("res://scripts/water.gd").new()
	puddle.position = Vector2(2490, 297)
	puddle.width = 36.0
	t.room.add_child(puddle)
	var fish: Node2D = t.add_mob("spitfish", 2508, 297)
	var stayed := true
	var spat := false
	for i in 1300:
		await t.physics_frame
		stayed = stayed and fish.global_position.x > 2488.0 and fish.global_position.x < 2528.0
		spat = spat or fish.mood == fish.M.GASP
	t.check("a puddle is enough for it", stayed and spat, fish.global_position)
	await until(func(): return fish.mood == fish.M.AIM)
	fish.throw_out(-1.0)
	await t.wait(1.0)
	t.check("out of the puddle it lies beside it", not fish.wet and fish.global_position.y > 260.0 and fish.global_position.y < 301.0, fish.global_position)


func test_spitfish_always_gets_home() -> void:
	for x: float in [720.0, 840.0, 960.0]:
		var fish := await fish_and_duck(x, 250)
		await t.wait(0.3)
		fish.global_position.y = fish.surface() + 9.0
		fish.throw_out(1.0 if x > 800.0 else -1.0)
		var lay: bool = not fish.wet
		var back := await until(func(): return fish.wet and fish.mood == fish.M.LURK, 14.0)
		t.check("from %d it finds back into the water" % x, back and lay, [fish.global_position, fish.mood])


func test_spitfish_ripples_are_honest() -> void:
	var fish := await fish_and_duck(860, 690)
	var worst := 0.0
	var many := 0
	var seen: Array = []
	for i in 1500:
		await t.process_frame
		if fish.wet and not fish._ripples.is_empty():
			var last: Vector2 = fish._ripples[-1]
			if last.y < 0.02:
				many += 1
				worst = maxf(worst, absf(last.x - fish.global_position.x))
	t.check("ripples start where it is, under water too", many > 15 and worst < 12.0, [many, worst])


func test_spitfish_random_buttons_never_break_it() -> void:
	var fish := await fish_and_duck(840, 760)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ok := true
	for i in 260:
		for a: String in t.ACTIONS:
			if rng.randf() < 0.3:
				Input.action_press(a)
			else:
				Input.action_release(a)
		if i % 40 == 0:
			t.duck.hp = 5
			t.place(rng.randf_range(690, 990), 290)
			if fish.dead:
				fish.come_back()
		await t.wait(0.08)
		ok = ok and fish.global_position.is_finite() and fish.global_position.y < 420.0 and absf(fish.global_position.x - 840.0) < 330.0 and fish._spine[4].distance_to(fish._spine[0]) < 30.0
	t.check("random buttons never break it", ok, fish.global_position)
