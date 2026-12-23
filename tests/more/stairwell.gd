extends RefCounted
## The stairwell: the way up, the way down, the bolt, and nowhere to get stuck.
##
## Everything here is done with the buttons a player has.

const INSIDE := Rect2(8, -640, 1044, 944)
const FLOORS := [300.0, 110.0, -80.0, -270.0, -460.0]

var t: SceneTree


# --------------------------------------------------------------------------- a small player

func dir(x: float) -> void:
	for a: Array in [["move_right", x > 0.0], ["move_left", x < 0.0]]:
		if a[1]:
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])


func step() -> float:
	await t.physics_frame
	return 1.0 / Engine.physics_ticks_per_second


func walk(x: float, limit := 6.0) -> void:
	while absf(t.duck.global_position.x - x) > 4.0 and limit > 0.0:
		dir(x - t.duck.global_position.x)
		limit -= await step()
	dir(0)


func ground(limit := 6.0) -> void:
	while not t.duck.is_on_floor() and limit > 0.0:
		limit -= await step()


## One jump onto something. Says if it got there.
func hop(x: float, y: float) -> bool:
	for tries in 4:
		Input.action_press("jump")
		var n := 0.0
		while n < 1.2 and not (t.duck.is_on_floor() and n > 0.2):
			dir(x - t.duck.global_position.x if absf(x - t.duck.global_position.x) > 5.0 else 0.0)
			n += await step()
			if n > 0.35:
				Input.action_release("jump")
		Input.action_release("jump")
		dir(0)
		await t.wait(0.08)
		if absf(t.duck.global_position.y - y) < 14.0:
			return true
	return false


func ride(x: float, y: float, limit := 9.0) -> bool:
	Input.action_press("umbrella")
	while t.duck.global_position.y > y and limit > 0.0:
		dir(x - t.duck.global_position.x if absf(x - t.duck.global_position.x) > 9.0 else 0.0)
		limit -= await step()
	return t.duck.global_position.y <= y


func glide(x: float, limit := 6.0) -> void:
	Input.action_press("umbrella")
	var n := 0.0
	while absf(t.duck.global_position.x - x) > 6.0 and n < limit and not (t.duck.is_on_floor() and n > 0.4):
		dir(x - t.duck.global_position.x)
		n += await step()
	dir(0)
	Input.action_release("umbrella")
	await ground()


func none() -> void:
	for a: String in t.ACTIONS:
		Input.action_release(a)


## Half grown: three pixels taller. Everything has to be roomy enough for that too.
func _grow() -> void:
	t.duck.grown = true
	var shape: CollisionShape2D = t.duck.get_node("Shape")
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 21)
	shape.shape = box
	shape.position.y = -10.5


func at(y: float, near := 6.0) -> bool:
	return absf(t.duck.global_position.y - y) < near


# --------------------------------------------------------------------------- the ways through

func test_stairwell_from_the_window_to_the_music() -> void:
	await t.enter("stairwell", 1034, -122)
	await walk(752)
	dir(-1)
	await t.wait(0.12)
	await glide(600)
	t.check("over the shaft to the broken stairs", at(15.0), t.duck.global_position)
	await _kitchen()
	await _top()


## From the half landing by the lift, up the stairs and through the kitchen.
func _kitchen() -> void:
	await walk(534, 2.0)
	await ground()
	await hop(480, -52)
	await walk(400)
	t.check("up the stairs to the second floor", at(-80.0), t.duck.global_position)
	await walk(330)
	await hop(312, -121)
	await hop(280, -137)
	await walk(236)
	await hop(200, -176)
	await hop(136, -208)
	await hop(100, -246)
	await hop(168, -270)
	t.check("over the dinner table and the television to the third", at(-270.0), t.duck.global_position)


## From the living room, over the lift, to the radio flat.
func _top() -> void:
	await walk(404)
	await walk(481, 3.0)
	await ground()
	await hop(536, -346)
	await walk(600)
	t.check("up to the last half landing", at(-365.0), t.duck.global_position)
	dir(1)
	await t.wait(0.35)
	dir(0)
	await ground()
	t.check("down onto the lift", t.room.get_node("Cabin").carries(t.duck), t.duck.global_position)
	await walk(690)
	t.check("the warm air carries it up", await ride(688, -590), t.duck.global_position)
	await glide(420)
	t.check("across to the top landing", at(-460.0), t.duck.global_position)
	await walk(400)
	var flat: Node2D = t.room.get_node("Flat")
	t.check("at the door", flat.in_reach(t.duck.global_position), t.duck.global_position)
	none()


func test_stairwell_every_floor_from_the_ground() -> void:
	# Without any warm air at all, as far as the third floor.
	await t.enter("stairwell", 420, 298)
	for z in t.get_nodes_in_group("wind"):
		z.remove_from_group("wind")
	Input.action_press("aim_up")
	await walk(590)
	none()
	t.check("walking up the stairs, no jump needed", at(205.0), t.duck.global_position)
	await walk(580)
	await hop(521, 167)
	await hop(466, 129)
	await walk(400)
	t.check("the first floor", at(110.0), t.duck.global_position)
	await walk(458, 2.0)
	await hop(492, 56)
	t.check("up on the gas pipe", at(56.0), t.duck.global_position)
	await walk(514)
	await hop(580, 15)
	t.check("the half landing above it", at(15.0, 12.0), t.duck.global_position)
	await _kitchen()


func test_stairwell_air_lifts_you_whenever_you_come() -> void:
	for late: float in [0.0, 1.2, 2.6, 3.9]:  # Four moments of its breath. Waiting has to be enough.
		await t.enter("stairwell", 688, 298)
		await t.wait(late)
		t.check("up from the cellar", await ride(688, -60.0, 12.0), t.duck.global_position)
		await glide(790, 4.0)
		t.check("and out on the second floor", at(-80.0), t.duck.global_position)
		none()
		t.place(690, -262)
		await t.wait(late)
		t.check("up from the lift", await ride(688, -590.0, 12.0), t.duck.global_position)
		none()


func test_stairwell_plants_are_a_ladder() -> void:
	await t.enter("stairwell", 870, -272)
	for l: Array in [[882, -308], [940, -341], [884, -374], [940, -407], [928, -434]]:
		t.check("leaf at %d" % l[1], await hop(l[0], l[1]), t.duck.global_position)
	await hop(1005, -460)
	t.check("up to the fourth floor", at(-460.0), t.duck.global_position)
	t.place(948, -380)
	await t.wait(1.6)
	var leaf: Node2D = t.room.get_node("Leaf2")
	t.check("a leaf nods under the duck", leaf.dip > 3.0 and t.duck.is_on_floor(), leaf.dip)


func test_stairwell_long_way_down() -> void:
	await t.enter("stairwell", 425, -462)
	dir(1)
	await t.wait(0.1)
	await t.tap("jump", 0.18)
	Input.action_press("umbrella")
	var n := 0.0
	var bumps := 0
	while n < 25.0 and t.duck.global_position.y < 196.0:
		var goal := 520.0
		for gap: Array in [[-320, 506], [-6, 508], [60, 544], [164, 494]]:  # The gaps in what is left of the stairs.
			if t.duck.global_position.y < gap[0]:
				goal = gap[1]
				break
		dir(goal - t.duck.global_position.x if absf(goal - t.duck.global_position.x) > 7.0 else 0.0)
		n += await step()
		bumps += int(t.duck.is_on_floor())
	t.check("one glide from the top to the hall", t.duck.global_position.y >= 196.0 and bumps == 0, "%.1f s, %d bumps" % [n, bumps])
	none()


# --------------------------------------------------------------------------- the bolt

func test_stairwell_bolt_opens_the_short_cut() -> void:
	await t.enter("long_street", 3455, 298)
	var out: Node2D = t.room.get_node("StairwellDoor")
	t.check("nobody gets in before", not out.open(), out.use_text())
	await t.enter("stairwell", 262, 298)
	var door: Node2D = t.room.get_node("Street")
	var bolt: Node2D = t.room.get_node("Bolt")
	t.check("the door says that it is bolted", door.in_reach(t.duck.global_position) and door.use_text() == "BOLTED", door.use_text())
	t.press_event("aim_up")
	await t.wait(0.4)
	t.check("and stays shut", not t.game.done.has("stairs_open") and t.current_scene == t.room)
	t.place(290, 298)
	await t.wait(0.1)
	t.press_event("aim_up")
	await t.wait(0.9)
	t.check("the bolt slides back", t.game.done.has("stairs_open") and bolt.slid >= 1.0, bolt.slid)
	t.check("and is out of the way", not bolt.in_reach(t.duck.global_position) and door.open(), door.use_text())
	t.check("out to the street", await t.through("Street", "long_street"))
	t.check("and back in", await t.through("StairwellDoor", "stairwell"))
	await t.enter("stairwell", 262, 298)
	t.check("it stays open", t.room.get_node("Bolt").slid == 1.0 and t.room.get_node("Street").open())


# --------------------------------------------------------------------------- nowhere to get stuck

func test_stairwell_nothing_traps_the_duck() -> void:
	for big: bool in [false, true]:
		await t.enter("stairwell", 690, -262)
		if big:
			_grow()
		await t.wait(0.2)
		t.duck.velocity.y = 380.0
		await t.wait(1.5)
		await walk(662)
		await hop(640, -245)
		dir(-1)
		await t.wait(0.4)
		dir(0)
		t.check("from the lift through the cage, without any air", t.duck.global_position.x < 630.0, t.duck.global_position)
		for x: float in [645, 731]:  # Pushed up against the lift from below, into both corners.
			t.place(x, -100)
			Input.action_press("umbrella")
			for i in 40:
				dir(x - 688.0)
				await t.wait(0.1)
			none()
			dir(1)
			await t.wait(1.2)
			none()
			await ground()
			t.check("out from under it", t.duck.global_position.y > -90.0, t.duck.global_position)
		t.place(29, -470)
		await t.wait(0.1)
		await ground()
		t.check("down the chute", at(300.0), t.duck.global_position)
		await walk(150)
		await walk(290)
		t.check("and out of the laundry", t.duck.global_position.x > 280.0, t.duck.global_position)
		t.place(66, -462)
		await t.wait(0.1)
		await walk(30, 1.0)
		await ground()
		t.check("in by the hatch", t.duck.global_position.y > 290.0 and t.duck.global_position.x < 60.0, t.duck.global_position)
		for k in 5:  # Every flat can be left, by its door or by the shaft.
			for x: float in ([1030.0] if k == 0 else [70.0 if k != 3 else 170.0, 1030.0 if k != 4 else 880.0]):
				t.place(x, FLOORS[k] - 2.0)
				await t.wait(0.1)
				await walk(400.0 if x < 500.0 else 690.0, 5.0)
				t.check("out of the %s flat on floor %d" % ["left" if x < 500.0 else "right", k], absf(t.duck.global_position.x - (400.0 if x < 500.0 else 690.0)) < 8.0, t.duck.global_position)


func test_stairwell_lift_drops_and_holds() -> void:
	await t.enter("stairwell", 690, -420)
	var cabin: Node2D = t.room.get_node("Cabin")
	var was: float = cabin.drop
	var most := 0.0
	for i in 240:
		await t.physics_frame
		most = maxf(most, cabin.drop)
	t.check("it drops a hand's width", most > 9.0 and most <= cabin.DEEPEST, most)
	await t.wait(3.0)
	t.check("then it hangs lower, with the duck on it", cabin.drop > was + 6.0 and cabin.drop < 14.0 and cabin.carries(t.duck), cabin.drop)
	t.place(800, -272)
	await t.wait(4.0)
	t.check("and comes back up", absf(cabin.drop) < 1.5, cabin.drop)


func test_stairwell_random_buttons_never_break_it() -> void:
	var spots := [Vector2(1034, -122), Vector2(690, -262), Vector2(688, 100), Vector2(500, -500), Vector2(236, -140), Vector2(120, 298), Vector2(29, -300), Vector2(930, -300), Vector2(400, 298)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for s: Vector2 in spots:
		await t.enter("stairwell", s.x, s.y, true)
		if rng.randf() < 0.5:
			_grow()
		var ok := true
		for i in 110:
			var a: String = t.ACTIONS[rng.randi() % t.ACTIONS.size()]
			if rng.randf() < 0.6:
				Input.action_press(a)
			else:
				Input.action_release(a)
			await t.wait(0.06)
			t.paused = false
			var p: Vector2 = t.duck.global_position
			ok = ok and is_finite(p.x) and INSIDE.has_point(p) and not t.duck.test_move(t.duck.global_transform.translated(Vector2(0, -1.0)), Vector2.ZERO)
			t.duck.hp = maxi(t.duck.hp, 3)
		none()
		t.check("still in the house, from %s" % s, ok, t.duck.global_position)


# --------------------------------------------------------------------------- what you find

func test_stairwell_notes_can_be_read() -> void:
	await t.enter("stairwell", 404, -272)
	var texts := []
	for n: Node2D in t.room.find_children("*", "Node2D", true, false):
		if not n is Note:
			continue
		var from: Vector2 = n.global_position
		t.place(from.x, from.y - 2.0)
		await t.wait(0.5)
		var on: Array = t.get_nodes_in_group("usable").filter(func(u): return u.in_reach(t.duck.global_position))
		t.check("a note within reach of the floor", t.duck.is_on_floor() and not on.is_empty() and on[0] == n, t.duck.global_position)
		t.press_event("aim_up")
		await t.process_frame
		await t.process_frame
		t.check("it opens", n.read and t.paused, n.text.left(24))
		texts.append(n.text)
		t.paused = false
		t.room.hud._note_open = false
	t.check("three of them", texts.size() == 3, texts.size())
	t.check("his words", "If he comes to your door, please send him up.\nSame dog, same flat.\nI'll wait as long as it takes." in texts)
	t.check("the neighbour's words", "Key is under the pot. Please water the plants.\nBack on Thursday." in texts)
	var picture: Texture2D = t.room.get_node("Drawing").picture
	t.check("and a drawing", picture != null and picture.get_size() == Vector2(220, 150))


func test_stairwell_loose_things_feel_you() -> void:
	await t.enter("stairwell", 236, -170)
	var dinner: Node2D = t.room.get_node("Dinner")
	var high := 0.0
	for i in 60:
		await t.physics_frame
		for x: Dictionary in dinner.things:
			high = maxf(high, x.h)
	t.check("the plates hop when you land on the table", high > 1.5, high)
	await walk(290, 3.0)
	await walk(180, 3.0)
	await walk(290, 3.0)
	await t.wait(0.5)
	t.check("and are still on something", dinner.things.all(func(x): return x.h < 1.0), dinner.things.map(func(x): return roundf(x.x)))
	t.place(410, 298)
	await t.wait(0.2)
	await t.tap("umbrella", 0.2)
	await t.wait(3.0)
	var letters: Node2D = t.room.get_node("Letters")
	t.check("letters fall out of the boxes", Array(letters._p).any(func(p): return p.y > -2.0))
	t.place(214, -340)
	var lamp: Node2D = t.room.get_node("SwingLamp5")
	var most := 0.0
	for i in 200:
		await t.physics_frame
		most = maxf(most, absf(lamp.angle))
	t.check("a lamp swings when you land under it", most > 0.03, most)
