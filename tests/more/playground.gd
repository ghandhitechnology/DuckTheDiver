extends RefCounted
## The playground: what turns, swings, slides and tips is fun to be on and never a trap.

const ROOM := Rect2(-2, -900, 2604, 1208)
const TALL := 21.0  ## The half-grown duck. It has to fit everywhere.

var t: SceneTree


func _go(x: float, y: float, mobs := false, tall := false) -> void:
	await t.enter("playground", x, y, mobs)
	if tall:
		_grow()
	t.place(x, y)
	await t.wait(0.1)


func _grow() -> void:
	t.duck.grown = true
	var s: CollisionShape2D = t.duck.get_node("Shape")
	s.shape = s.shape.duplicate()
	s.shape.size = Vector2(10, TALL)
	s.position.y = -TALL * 0.5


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


# --------------------------------------------------------------------------- the merry-go-round

func test_yard_playground_roundabout_is_the_way_up() -> void:
	for tall: bool in [false, true]:
		await _go(1560, 298, false, tall)
		await _to(1650)
		for again in 3:  # And it can be done as often as you like.
			Input.action_press("umbrella")
			var took := 0.0
			while t.duck.global_position.y > -262.0 and took < 12.0:
				took += await _step()
			t.check("an open umbrella is enough to get up there", took < 9.0, took)
			t.check("and the wind never breaks it", not t.duck.umbrella.flipped)
			Input.action_press("move_right")
			var left := 3.0
			while t.duck.global_position.x < 1812.0 and left > 0.0:
				left -= await _step()
			_free_all()
			await t.wait(0.6)
			t.check("the duck stands on the balcony", absf(t.duck.global_position.y + 250.0) < 1.0 and t.duck.is_on_floor(), t.duck.global_position)
			await _to(1862)
			t.check("and the door is right there", t.room.get_node("Lines").in_reach(t.duck.global_position))
			await _to(1740, 2.0)  # Back over the edge, and once more.
			await t.wait(2.4)
			await _to(1670)


func test_yard_playground_roundabout_shows_what_it_does() -> void:
	await _go(1650, 286)
	var r: YardRoundabout = t.room.get_node("Roundabout")
	t.check("it stands still at first", absf(r.spin) < 0.01 and r.whirl.strength == 0.0, r.spin)
	Input.action_press("umbrella")
	await t.wait(1.0)
	t.check("the leaves circle before the air can carry anything", r.spin > 0.7 and r.whirl.strength < 0.3 and r.whirl._leaf.any(func(l): return not l.still), [r.spin, r.whirl.strength])
	Input.action_release("umbrella")
	var fast := r.spin
	await t.wait(0.4)
	var x: float = t.duck.global_position.x
	await t.wait(0.5)
	t.check("it takes the duck round with it", absf(t.duck.global_position.x - x) > 4.0, t.duck.global_position.x - x)
	await t.wait(24.0)
	t.check("and stops again by itself", absf(r.spin) < fast * 0.2 and r.whirl.strength < 0.01, r.spin)
	t.check("the duck is still on it", absf(t.duck.global_position.x - r.global_position.x) < 84.0, t.duck.global_position)


func test_yard_playground_roundabout_is_pushed_from_anywhere() -> void:
	var how := {"standing beside it": Vector2(1572, 298), "a bloom": Vector2(1640, 286), "a hit": Vector2(1610, 286), "gliding past": Vector2(1500, 180)}
	for k: String in how:
		await _go(how[k].x, how[k].y)
		var r: YardRoundabout = t.room.get_node("Roundabout")
		match k:
			"standing beside it":
				t.duck.face(1)
				Input.action_press("umbrella")
				await t.wait(1.5)
			"a bloom":
				await t.tap("umbrella", 0.12)
				await t.wait(0.1)
			"a hit":
				t.duck.face(1)
				await t.tap("attack")
				await t.wait(0.3)
			"gliding past":
				Input.action_press("umbrella")
				Input.action_press("move_right")
				await t.wait(1.6)
		t.check("%s makes it turn" % k, absf(r.spin) > 0.15, r.spin)
		_free_all()


func test_yard_playground_roundabout_never_holds_you() -> void:
	await _go(1680, 286)
	var r: YardRoundabout = t.room.get_node("Roundabout")
	r.spin = YardRoundabout.FASTEST
	await t.wait(3.0)
	t.check("at full speed the duck still stands on it", absf(t.duck.global_position.x - 1680.0) < 84.0 and t.duck.global_position.y < 290.0, t.duck.global_position)
	t.check("you can walk off it on the right", await _to(1810, 4.0), t.duck.global_position)
	r.spin = -YardRoundabout.FASTEST
	t.check("and across it to the left", await _to(1540, 6.0), t.duck.global_position)


# --------------------------------------------------------------------------- swings, slides, the seesaw

func test_yard_playground_swings() -> void:
	for k in ["Swing", "Swing2"]:
		await _go(0, 0)
		var s: YardSwing = t.room.get_node(k)
		t.place(s.global_position.x, s.global_position.y + s.length - 20.0)
		await t.wait(0.4)
		t.check("the duck stands on %s" % k, s.rider == t.duck)
		Input.action_press("move_right")
		var far := 0.0
		var off := 0.0
		for i in 900:
			await _step()
			far = maxf(far, absf(s.angle))
			if s.rider:
				off = maxf(off, absf(t.duck.global_position.y - s.global_position.y - s._body.position.y))
		t.check("leaning makes it go high, but not over the top", far > 0.7 and far < 1.4, far)
		t.check("and the duck never slips through", off < 5.0 and s.rider == t.duck, off)
		while not (s.turn > 0.6 and s.angle > 0.1):
			await _step()
		var from: float = t.duck.global_position.x
		await t.tap("jump", 0.2)
		t.check("letting go keeps the speed", t.duck.velocity.x > 200.0, t.duck.velocity.x)
		Input.action_press("umbrella")
		await t.wait(2.5)
		t.check("so you fly a long way", t.duck.global_position.x - from > 220.0 and ROOM.has_point(t.duck.global_position), t.duck.global_position)
		t.check("in one piece", not t.duck.umbrella.flipped and t.duck.hp == 5 and absf(t.duck.rig.rotation) < 0.01)
		_free_all()
	for way: String in ["jump", "dash", "drop"]:  # There is always a way off.
		await _go(498, 246)
		await t.wait(0.3)
		if way == "drop":
			Input.action_press("aim_down")
		else:
			Input.action_press("move_right")
		await t.tap("dash" if way == "dash" else "jump", 0.12)
		await t.wait(0.7)
		t.check("%s gets you off the swing" % way, t.room.get_node("Swing").rider == null, t.duck.global_position)
		_free_all()


func test_yard_playground_slides() -> void:
	for from: Vector2 in [Vector2(100, 106), Vector2(150, 110), Vector2(270, 212), Vector2(824, 170), Vector2(880, 190), Vector2(960, 200)]:
		await _go(from.x, from.y, false, from.x > 800.0)
		var turned := 0.0
		var low := 0.0
		for i in 420:
			await _step()
			turned = maxf(turned, absf(t.duck.rig.rotation))
			low = maxf(low, t.duck.global_position.y)
		t.check("from %s you slide on your belly, down to the ground" % from, turned > 0.6 and absf(t.duck.global_position.y - 300.0) < 1.0, [turned, t.duck.global_position])
		t.check("and get up again", absf(t.duck.rig.rotation) < 0.01 and low < 301.0 and ROOM.has_point(t.duck.global_position))
	await _go(824, 170)
	await t.wait(0.35)
	await t.tap("jump", 0.1)
	t.check("you can jump off half way", not t.duck.is_on_floor() and t.duck.velocity.y < 0.0, t.duck.velocity)


func test_yard_playground_rubble_can_be_climbed() -> void:
	await _go(420, 298, false, true)
	for at: Vector2 in [Vector2(362, 262), Vector2(306, 220), Vector2(248, 178), Vector2(192, 138), Vector2(98, 108)]:
		for tries in 4:
			Input.action_press("jump")
			await t.wait(0.06)
			var left := 1.0
			while left > 0.0 and not (t.duck.is_on_floor() and left < 0.8):
				var dx: float = at.x - t.duck.global_position.x
				Input.action_release("move_left")
				Input.action_release("move_right")
				if absf(dx) > 5.0:
					Input.action_press("move_right" if dx > 0.0 else "move_left")
				left -= await _step()
			_free_all()
			if absf(t.duck.global_position.y - at.y) < 3.0:
				break
		t.check("the ledge at %s" % at, absf(t.duck.global_position.y - at.y) < 3.0, t.duck.global_position)
	await _to(74)
	t.check("back at the way over the rubble", t.room.get_node("Street").in_reach(t.duck.global_position), t.duck.global_position)


func test_yard_playground_seesaw_throws() -> void:
	await _go(1888, 252, true)
	var s: YardSeesaw = t.room.get_node("Seesaw")
	var rat: CapRat = null
	for m in t.get_nodes_in_group("mobs"):
		if m is CapRat and absf(m.global_position.x - 2095.0) < 30.0:
			rat = m
	t.check("a rat sits on one end", rat != null and s._on.has(rat) and s.angle > 0.15, s.angle)
	Input.action_press("move_right")
	Input.action_press("jump")
	await t.wait(0.33)
	Input.action_release("jump")
	var top := 999.0
	for i in 200:
		if t.duck.global_position.x > 1942.0:
			Input.action_release("move_right")
		await _step()
		top = minf(top, rat.global_position.y)
	t.check("land on the other end, and it flies", top < 230.0, top)
	t.check("without its cap", not rat.cap_on)
	_free_all()
	await _go(1944, 250)
	s = t.room.get_node("Seesaw")
	await t.wait(0.6)
	s._land(t.duck, 85.0, 420.0)  # Something heavy comes down on the far end.
	top = 999.0
	for i in 60:
		await _step()
		top = minf(top, t.duck.global_position.y)
	t.check("the duck can be the one that flies", top < 215.0 and top > 80.0, top)
	await t.wait(1.5)
	t.check("and lands on its feet", t.duck.is_on_floor() and t.duck.hp == 5, t.duck.global_position)


func test_yard_playground_seesaw_never_crushes() -> void:
	await _go(2090, 298, false, true)
	var s: YardSeesaw = t.room.get_node("Seesaw")
	for k in 5:  # Standing under it while it goes up and down.
		t.place(2020.0 + [74.0, 40.0, -40.0, -74.0, 0.0][k], 298.0)
		for i in 160:
			if i % 40 == 0:
				s.turn = 9.0 if i % 80 == 0 else -9.0
			await _step()
		var at: Vector2 = t.duck.global_position
		t.check("under or on the beam, never in the ground", at.y <= 300.5 and at.y > 60.0, at)
		t.check("and you can walk away", await _to(at.x + (110.0 if k < 2 else -110.0), 5.0), t.duck.global_position)


func test_yard_playground_loose_things_stay() -> void:
	await _go(1950, 298)
	for n: String in ["Ball", "Bucket", "Spade", "Star", "Car"]:
		var b: YardLoose = t.room.get_node(n)
		var moved := 0.0
		var home := b.global_position
		var ok := true
		for i in 40:
			t.place(clampf(b.global_position.x + 60.0, 1000.0, 2400.0), 298.0)
			t.game.burst(b.global_position + Vector2(randf_range(-12, 12), 8), 60.0, randf_range(0.6, 2.2), Vector2(randf_range(-1, 1), -0.2))
			await t.wait(0.15)
			moved = maxf(moved, b.global_position.distance_to(home))
			ok = ok and b.global_position.is_finite() and b.global_position.x > b.from_x - 30.0 and b.global_position.x < b.to_x + 30.0 and b.global_position.y < 330.0 and b.global_position.y > -160.0
		await t.wait(1.6)
		t.check("%s flies about but stays in its place" % n, ok and moved > 15.0 and b.global_position.y < 301.0, [moved, b.global_position])


func test_yard_playground_from_one_end_to_the_other() -> void:
	await _go(460, 298, false, true)
	t.check("a grown duck can walk all the way to the last stop", await _to(2562, 24.0), t.duck.global_position)
	t.check("the door is there", t.room.get_node("Stop").in_reach(t.duck.global_position))
	t.check("and so is a nest on the way", t.room.get_node("Nest").global_position.x > 2200.0)


func test_yard_playground_random_buttons_never_break_it() -> void:
	var lost := 0
	var broken := 0
	for start: Vector2 in [Vector2(100, 106), Vector2(498, 246), Vector2(824, 170), Vector2(1100, 298), Vector2(1660, 284), Vector2(1840, -252), Vector2(1960, 260), Vector2(2350, 298)]:
		await _go(start.x, start.y, true, int(start.x) % 200 == 0)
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
			if not p.is_finite() or not is_finite(t.duck.umbrella.angle) or not is_finite(t.duck.rig.rotation):
				broken += 1
			if p.x < -2.0 or p.x > 2602.0 or p.y > 306.0 or p.y < -900.0:
				lost += 1
		_free_all()
	t.check("the numbers stay sane in the playground", broken == 0, broken)
	t.check("the duck never falls out of it", lost == 0, lost)
