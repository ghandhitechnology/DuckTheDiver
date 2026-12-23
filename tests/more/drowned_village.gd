extends RefCounted
## The drowned village: you can cross it both ways with real buttons, nothing in it ever holds you, and
## wherever the siren finds you, somewhere dry or high is close.

const W := 312.0
const SURE := 25.0  ## Tall enough to reach every ledge that the room needs.

var t: SceneTree


func _go(x: float, high: float, grown := false, mobs := false) -> void:
	t.game._seen["THE QUIET MUD"] = true
	await t.enter("drowned_village", x, W - high, mobs)
	t.duck.grown = grown
	if "siren" in t.room:
		t.room.siren = false
	t.place(x, W - high)
	await t.wait(0.1)


func _free_all() -> void:
	for a: String in t.ACTIONS:
		Input.action_release(a)


func _step() -> float:
	await t.physics_frame
	return 1.0 / Engine.physics_ticks_per_second


func _dir(x: float) -> void:
	for a: Array in [["move_right", x > 0.0], ["move_left", x < 0.0]]:
		if a[1]:
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])


func _high() -> float:
	return W - t.duck.global_position.y


## Walks or swims to x. True if it got there.
func _to(x: float, limit := 7.0) -> bool:
	var left := limit
	while absf(t.duck.global_position.x - x) > 4.0 and left > 0.0:
		_dir(x - t.duck.global_position.x)
		left -= await _step()
	_dir(0.0)
	return left > 0.0


## One jump towards x. Tries again if it doesn't come down there.
func _hop(x: float, high := -INF, tries := 5) -> bool:
	for k in tries:
		Input.action_press("jump")
		var n := 0.0
		while n < 1.4 and not (t.duck.on_floor and n > 0.22):
			_dir(x - t.duck.global_position.x if absf(t.duck.global_position.x - x) > 4.0 else 0.0)
			n += await _step()
			if n > 0.32:
				Input.action_release("jump")
		Input.action_release("jump")
		_dir(0.0)
		await t.wait(0.08)
		if high == -INF or _high() > high - 6.0:
			return true
	return false


func _down(limit := 4.0) -> void:
	while not t.duck.on_floor and limit > 0.0:
		limit -= await _step()


func _ride_up(x: float, high: float, limit := 6.0) -> bool:
	Input.action_press("umbrella")
	while _high() < high and limit > 0.0:
		_dir(x - t.duck.global_position.x if absf(t.duck.global_position.x - x) > 9.0 else 0.0)
		limit -= await _step()
	return limit > 0.0


func _glide(x: float, limit := 8.0) -> void:
	Input.action_press("umbrella")
	await t.wait(0.1)
	while absf(t.duck.global_position.x - x) > 5.0 and limit > 0.0 and not t.duck.is_on_floor():
		_dir(x - t.duck.global_position.x)
		limit -= await _step()
	_dir(0.0)
	Input.action_release("umbrella")
	await _down()


func _sail(b: VillageBoat, x: float, limit := 16.0) -> bool:
	var way := signf(x - b.global_position.x)
	_dir(way)
	await t.wait(0.05)
	_dir(0.0)
	Input.action_press("umbrella")
	while (x - b.global_position.x) * way > 4.0 and limit > 0.0:
		limit -= await _step()
	Input.action_release("umbrella")
	await t.wait(0.1)
	return limit > 0.0


# --------------------------------------------------------------------------- the way through

func test_drowned_village_from_the_ponds_to_the_heron() -> void:
	for grown: bool in [false, true]:
		var who := "half grown" if grown else "small"
		await _go(50, 16, grown)
		await _to(252)
		var a: VillageBoat = t.room.get_node("BoatA")
		await _hop(a.global_position.x)
		t.check("%s: into the first boat" % who, a.carries(t.duck), t.duck.global_position)
		t.check("%s: it sails" % who, await _sail(a, a.to_x - 44.0), a.global_position.x)
		t.check("%s: onto the firewood and the eave" % who, await _hop(536, 34) and await _hop(556, 50), _high())
		t.check("%s: over the blue house" % who, await _to(806, 9.0) and _high() > 50.0, t.duck.global_position)
		await _to(818, 2.0)
		await _hop(868)
		await _to(890, 2.0)
		await _hop(936, 50)
		t.check("%s: onto the green house" % who, _high() > 48.0, t.duck.global_position)
		await _to(984, 3.0)
		await _down()
		t.check("%s: a running duck gets over the rotten floor" % who, await _to(1152, 4.0) and _high() > 58.0, t.duck.global_position)
		await _to(1218, 3.0)
		await _hop(1250, 60)
		await _to(1268, 3.0)
		await _hop(1326, 60)
		var up: bool = await _to(1492, 8.0)
		await t.wait(0.8)
		t.check("%s: up the well sweep, and it sets you down" % who, up and _high() < 104.0 and _high() > 50.0, t.duck.global_position)
		await _to(1540, 4.0)
		await _down()
		t.check("%s: up the fallen tower" % who, await _to(1772, 9.0) and _high() > 148.0, t.duck.global_position)
		await _to(1908, 6.0)
		await _down()
		t.check("%s: down to the pier" % who, _high() < 16.0 and _high() > 10.0, t.duck.global_position)
		t.press_event("aim_up")
		await t.wait(0.4)
		var b: VillageBoat = t.room.get_node("BoatB")
		await _hop(b.global_position.x)
		t.check("%s: across the wide water in the wind it rang for" % who, await _sail(b, b.to_x - 44.0, 9.0), b.global_position.x)
		await _hop(2580, 14)
		await _to(2598, 2.0)
		await _hop(2626, 30)
		await _hop(2646, 50)
		t.check("%s: over the house of Number 4" % who, await _to(2790, 7.0) and _high() > 176.0, t.duck.global_position)
		await _to(2872, 4.0)
		await _down()
		await t.wait(0.2)
		for k in 4:
			await _hop(2914)
			if t.duck.global_position.x > 2900.0:
				break
		await _to(2946, 3.0)
		await _hop(2990)
		t.check("%s: up in the warm air of the sunken house" % who, await _ride_up(3015, 226.0), t.duck.global_position)
		await _glide(3210)
		t.check("%s: onto the last house" % who, await _to(3222, 5.0) and _high() > 100.0, t.duck.global_position)
		await _to(3300, 3.0)
		await _down()
		t.check("%s: there is a nest under its roof" % who, await _to(3178, 5.0) and t.room.get_node("Nest").in_reach(t.duck.global_position), t.duck.global_position)
		await _to(3294, 4.0)
		await _hop(3330, 60)
		await _hop(3350)
		t.check("%s: and the heron's shore" % who, await _to(3470, 5.0), t.duck.global_position)
		t.check("%s: without a scratch" % who, t.duck.hp == 5, t.duck.hp)


func test_drowned_village_and_all_the_way_back() -> void:
	for grown: bool in [false, true]:
		var who := "half grown" if grown else "small"
		await _go(3470, 16, grown)
		await _to(3382)
		await _hop(3346, 50)
		await _to(3300, 3.0)
		await _down()
		await t.wait(0.2)
		if _high() < 70.0:
			await _to(3306, 2.0)
			await _hop(3304, 80)
		await _hop(3262, 100)
		t.check("%s: over the last house" % who, await _to(3222, 5.0) and _high() > 138.0, t.duck.global_position)
		await _to(3092, 6.0)
		await _hop(3040)
		await _to(2970, 4.0)
		await _hop(2946, 50)
		await _to(2892, 4.0)
		await _down()
		await t.wait(0.2)
		if _high() < 90.0:
			await _to(2880, 2.0)
			await _hop(2880, 92)
		await _hop(2852, 118)
		t.check("%s: up out of the attic of Number 4" % who, await _to(2790, 5.0) and _high() > 176.0, t.duck.global_position)
		await _to(2600, 9.0)
		await _down()
		await _to(2580, 3.0)
		t.press_event("aim_up")
		await t.wait(0.4)
		var b: VillageBoat = t.room.get_node("BoatB")
		t.check("%s: the boat waits on this side" % who, b.global_position.x > 2480.0, b.global_position.x)
		await _hop(b.global_position.x)
		t.check("%s: across the wide water" % who, await _sail(b, b.from_x + 44.0, 9.0), b.global_position.x)
		await _hop(1896, 12)
		await _to(1874, 3.0)
		t.check("%s: up the side of the church" % who, await _hop(1856, 42) and await _hop(1870, 72) and await _hop(1856, 110) and await _hop(1822, 148), _high())
		await _to(1716, 4.0)
		await _to(1440, 9.0)
		await _to(1424, 4.0)
		t.check("%s: onto the island" % who, await _hop(1400, 6), t.duck.global_position)
		await _to(1318, 4.0)
		await _hop(1290, 32)
		await _hop(1268, 50)
		await _to(1236, 3.0)
		await _down()
		t.check("%s: through the green house" % who, await _to(1036, 4.0) and _high() > 58.0, t.duck.global_position)
		await _to(986, 3.0)
		await _hop(956, 60)
		await _to(930, 3.0)
		await _hop(888)
		await _hop(856)
		await _hop(816, 46)
		t.check("%s: over the blue house" % who, await _to(686, 6.0) and _high() > 138.0, t.duck.global_position)
		await _to(552, 6.0)
		await _down()
		await t.wait(0.3)
		var a: VillageBoat = t.room.get_node("BoatA")
		await _hop(a.global_position.x)
		if a.carries(t.duck):
			await _sail(a, a.from_x + 44.0)
		await _hop(248, 12)
		t.check("%s: home at the ponds" % who, await _to(60, 6.0), t.duck.global_position)
		t.check("%s: without a scratch" % who, t.duck.hp == 5, t.duck.hp)


## Out of every stretch of water there is a way that needs no boat.
func test_drowned_village_water_lets_you_go() -> void:
	for p: Array in [[300, 250, 14.0], [500, 536, 34.0], [820, 868, 5.0], [930, 888, 5.0], [1100, 1050, 21.0], [1280, 1290, 34.0], [1424, 1402, 6.0],
			[1980, 1904, 12.0], [2300, 2250, 34.0], [2500, 2574, 12.0], [2948, 2972, 14.0], [3092, 3066, 14.0], [3358, 3386, 12.0]]:
		await _go(p[0], 40, int(p[0]) % 200 == 0)
		await t.wait(1.0)
		await _to(p[1] + (18.0 if p[1] < p[0] else -18.0), 5.0)
		t.check("from the water at %d up to %d" % [p[0], p[1]], await _hop(p[1], p[2]), t.duck.global_position)


# --------------------------------------------------------------------------- boats

func test_drowned_village_boats_stay_and_come_back() -> void:
	await _go(2184, 40)
	for n: String in ["BoatA", "BoatB"]:
		var b: VillageBoat = t.room.get_node(n)
		var ok := true
		for i in 50:
			t.place(clampf(b.global_position.x + randf_range(-60, 60), b.from_x, b.to_x), W - 60.0)
			t.game.burst(b.global_position + Vector2(randf_range(-20, 20), -6), 70.0, randf_range(0.6, 2.6), Vector2(randf_range(-1, 1), 0))
			await t.wait(0.12)
			ok = ok and b.global_position.is_finite() and b.global_position.x >= b.from_x + 40.9 and b.global_position.x <= b.to_x - 40.9 and absf(b.global_position.y - W) < 20.0
		t.check("%s never leaves its water" % n, ok, b.global_position)
	var boat: VillageBoat = t.room.get_node("BoatB")
	t.place(1500, W - 200.0)
	await t.wait(6.5)
	t.check("the boat waits on your side: the left", boat.global_position.x < boat.from_x + 90.0, boat.global_position.x)
	t.place(3222, W - 150.0)
	await t.wait(8.0)
	t.check("or the right", boat.global_position.x > boat.to_x - 90.0, boat.global_position.x)


func test_drowned_village_boat_is_a_sail() -> void:
	await _go(1967, 20)
	var b: VillageBoat = t.room.get_node("BoatB")
	var wind: VillageWind = t.room.get_node("Gusts")
	wind._t = 7.0  # A long calm.
	await t.wait(0.5)
	t.check("you stand in it", b.carries(t.duck), t.duck.global_position - b.global_position)
	t.duck.face(1)
	Input.action_press("umbrella")
	await t.wait(2.4)
	var calm := b.speed
	t.check("without wind an open umbrella only creeps", calm > 34.0 and calm < 90.0, calm)
	wind.call_from(-1.0)
	var most := 0.0
	for i in 480:
		await t.physics_frame
		most = maxf(most, b.speed)
	t.check("in a gust from behind it runs", most > 140.0, most)
	Input.action_release("umbrella")
	_dir(0)
	b.global_position.x = 2300.0
	t.place(2300, W - 12.0)
	b.speed = 0.0
	await t.wait(0.3)
	wind.call_from(1.0)
	await t.wait(2.0)
	Input.action_press("umbrella")
	await t.wait(1.6)
	t.check("against the wind it drives you back", b.speed < -10.0, b.speed)
	Input.action_release("umbrella")
	await t.wait(0.2)
	Input.action_press("move_right")
	await t.wait(1.2)
	t.check("walking never takes you overboard", b.carries(t.duck), t.duck.global_position - b.global_position)
	Input.action_release("move_right")
	await _hop(b.global_position.x + 90.0)
	t.check("jumping does", not b.carries(t.duck), t.duck.global_position - b.global_position)


func test_drowned_village_nobody_gets_stuck_at_a_boat() -> void:
	for n: String in ["BoatA", "BoatB", "Ready"]:
		for off: float in [-46.0, -20.0, 0.0, 30.0, 47.0]:
			await _go(700, 200)
			var b: VillageBoat = t.room.get_node(n)
			t.place(b.global_position.x + off, W + 8.0)
			if n != "Ready":
				b.speed = -120.0 if off > 0.0 else 120.0
			await t.wait(1.0)
			var from: float = t.duck.global_position.x
			var ok: bool = await _to(maxf(b.global_position.x + (70.0 if off >= 0.0 else -70.0), 822.0 if n == "Ready" else 0.0), 3.5) or t.duck.global_position.distance_to(b.global_position) < 60.0
			t.check("%s: from %d beside it you get away" % [n, off], ok and t.duck.global_position.y < W + 14.0, [from, t.duck.global_position])


# --------------------------------------------------------------------------- loose things

func test_drowned_village_rotten_floor() -> void:
	await _go(1090, 62)
	var f: VillageFloor = t.room.get_node("RottenFloor")
	await t.wait(1.4)
	t.check("it drops you if you stop", f.mood == VillageFloor.M.BROKEN and _high() < 20.0, t.duck.global_position)
	t.check("into water, so it costs nothing", t.duck.hp == 5)
	t.check("you get out through the window", await _to(1290, 6.0), t.duck.global_position)
	await _go(1090, 62)
	await t.wait(1.4)
	await _to(1074, 4.0)
	await _hop(1056, 21)
	await _to(1060, 1.0)
	await _hop(1064)
	await _hop(1030, 58)
	t.check("or over the stove, back up to the attic", _high() > 56.0, t.duck.global_position)
	t.place(400, W - 100.0)
	await t.wait(0.3)
	f = t.room.get_node("RottenFloor")
	t.check("and it is whole again when you come back", f.mood == VillageFloor.M.WHOLE and not f._shape.disabled)


func test_drowned_village_shingles_take_you_along() -> void:
	for n: String in ["Shingles", "Shingles2", "Shingles3", "Shingles4"]:
		await _go(60, 16)
		var s: VillageShingles = t.room.get_node(n)
		var home := s.global_position
		t.place(home.x, home.y - 6.0)
		var far := 0.0
		for i in 420:
			await t.physics_frame
			far = maxf(far, absf(t.duck.global_position.x - home.x))
		t.check("%s: down the roof and off it" % n, far > s.run - 12.0 and s.mood == VillageShingles.M.GONE, [far, s.mood])
		t.check("%s: and it costs nothing" % n, t.duck.hp == 5)
		t.place(home.x + (900.0 if home.x < 1500.0 else -900.0), W - 220.0)
		await t.wait(0.2)
		t.check("%s: it lies there again" % n, s.mood == VillageShingles.M.REST)


func test_drowned_village_well_sweep() -> void:
	await _go(1340, 130)
	var s: VillageBeam = t.room.get_node("Sweep")
	await t.wait(0.8)
	t.check("its long end is up", s.angle < -0.3, s.angle)
	await _to(1470, 6.0)
	await t.wait(1.0)
	t.check("and comes down with you", s.angle > 0.1 and t.duck.is_on_floor(), [s.angle, t.duck.global_position])
	t.place(1396, W - 10.0)  # Under it.
	for i in 5:
		s.turn = 4.0
		await t.wait(0.3)
	t.check("it never pushes you into the ground", t.duck.global_position.y <= W - 7.0, t.duck.global_position)
	t.check("and you can walk away", await _to(1312, 3.0), t.duck.global_position)


func test_drowned_village_bells_bring_the_wind() -> void:
	await _go(1900, 16)
	var wind: VillageWind = t.room.get_node("Gusts")
	for b: Array in [["BellLeft", 1.0], ["BellRight", -1.0]]:
		var bell: VillageBell = t.room.get_node(b[0])
		t.place(bell.global_position.x + bell._hook().x, bell.global_position.y - 2.0)
		wind._t = 8.0
		await t.wait(0.3)
		t.check("%s hangs in reach" % b[0], bell.in_reach(t.duck.global_position))
		t.press_event("aim_up")
		await t.wait(2.6)
		t.check("and the wind comes over your back", wind.way == b[1] and wind.strength > 0.8, [wind.way, wind.strength])
		await t.wait(6.6)
		t.check("and goes again", wind.strength < 0.1, wind.strength)


# --------------------------------------------------------------------------- people

func test_drowned_village_notes() -> void:
	await _go(60, 16)
	var her: Note = null
	var plates: Note = null
	for n in t.get_nodes_in_group("usable"):
		if n is Note and n.signed_by == "Number 4":
			her = n
		elif n is Note:
			plates = n
	t.check("what she wrote", her != null and her.text == "I am not getting on a bus.\nSomeone has to feed the chickens.", her.text if her else "")
	t.check("what they wrote", plates != null and plates.text == "Three days, they said.\nWe took the good plates down so they won't break." and plates.signed_by == "", plates.text if plates else "")
	for n: Array in [[her, 2880.0, 94.0], [plates, 880.0, 24.0]]:
		await _go(n[1], n[2])
		await t.wait(0.5)
		await _to(n[0].global_position.x if is_instance_valid(n[0]) else n[1], 2.0)
		var found := t.get_nodes_in_group("usable").filter(func(u): return u is Note and u.in_reach(t.duck.global_position))
		t.press_event("aim_up")
		await t.wait(0.2)
		t.check("and you can read it", found.size() == 1 and found[0].read, t.duck.global_position)
		t.paused = false


func test_drowned_village_her_chair_rocks() -> void:
	await _go(2760, 64)
	var chair: VillageHer = t.room.get_node("Number4")
	await t.wait(0.5)
	chair._a = 0.0
	chair._vel = 0.0
	var most := 0.0
	t.game.burst(chair.global_position + Vector2(40, -30), 60.0, 1.2, Vector2(-1, 0))
	for i in 240:
		await t.physics_frame
		most = maxf(most, absf(chair._a))
	t.check("a little, when air comes in", most > 0.01 and most < 0.09, most)
	t.check("and she stays in it", chair.global_position.x == 2804.0, chair.global_position)


func test_drowned_village_somebody_watches() -> void:
	await _go(3222, 150)
	var w: Node2D = t.room.get_node_or_null("Watcher")
	await t.wait(1.5)
	t.check("a grey line stands far away", w != null and w.visible and w.step == 0)
	await t.wait(3.0)
	t.check("and doesn't move while you look", w.step == 0, w.step)
	t.duck.face(-1)
	await t.wait(1.6)
	t.duck.face(1)
	await t.wait(0.3)
	t.check("but it has moved when you look again", w.step == 1, w.step)
	t.game.done["heron"] = true
	await _go(3222, 150)
	t.check("nobody is there once the heron is gone", t.room.get_node_or_null("Watcher") == null)


# --------------------------------------------------------------------------- the siren

## The worst places to be when it starts, and the way from there: x and height of every step. With real buttons.
func test_drowned_village_is_never_far_from_safety() -> void:
	t.game._seen["THE QUIET MUD"] = true
	var ways := [[26, 16, [[72, 14]]], [250, 16, [[74, 14]]], [320, -4, [[250, 14], [90, 14]]], [420, -4, [[536, 34], [556, 53]]], [500, -4, [[536, 34], [556, 53]]],
		[850, -4, [[868, 5], [892, 20], [936, 55]]], [1200, -4, [[1290, 34], [1266, 55]]], [1100, -4, [[1290, 34], [1266, 55]]], [1390, 8, [[1290, 34], [1266, 55]]],
		[1440, -2, [[1570, 60]]], [2080, -4, [[1896, 14]]], [2180, -4, [[2236, 36]]], [2380, -4, [[2256, 36]]], [2500, -4, [[2578, 14], [2626, 44], [2648, 58]]],
		[2970, 20, [[2944, 52]]], [3060, 20, [[3094, 53]]], [3480, 16, [[3350, 52]]]]
	for w: Array in ways:
		await _go(w[0], w[1] + 4.0)
		await t.wait(0.4)
		var left := 6.0
		var retry := 0.0
		var step := 0
		while left > 0.0 and not (t.duck.on_floor and not t.duck.afloat and (_safe(t.duck.center()) or t.duck.center().y < t.room.flood)):
			var dt: float = await _step()
			left -= dt
			retry -= dt
			var to: Array = w[2][mini(step, w[2].size() - 1)]
			var off: float = to[0] - t.duck.global_position.x
			_dir(off if absf(off) > 5.0 and not (step > 0 and retry > 0.6) and not (step > 0 and retry > 0.0 and retry <= 0.1) else 0.0)
			if absf(off) < 9.0 and t.duck.is_on_floor() and _high() > to[1] - 7.0:
				step += 1
				retry = 0.1
				Input.action_release("jump")
			elif absf(off) < 48.0 and t.duck.on_floor and _high() < to[1] - 7.0 and retry <= 0.0:
				Input.action_press("jump")
				retry = 0.75
			elif retry < 0.4:
				Input.action_release("jump")
		_free_all()
		t.check("from %d, %d above the water: safe after %.1f s" % [w[0], w[1], 6.0 - left], left > 0.0, t.duck.global_position)


func _safe(p: Vector2) -> bool:
	return t.get_nodes_in_group("shelter").any(func(s): return s.covers(p))


func test_drowned_village_attics_are_dry_and_the_rooms_below_are_not() -> void:
	await _go(60, 16)
	for h: VillageHouse in [t.room.get_node("HouseGreen"), t.room.get_node("HouseFour"), t.room.get_node("HouseLast")]:
		var middle := h.global_position + Vector2(h.width * 0.5, -h.eaves - 12.0)
		t.check("%s: dry in the attic" % h.look, _safe(middle))
		t.check("not on the roof", not _safe(Vector2(middle.x, W - h.eaves - h.rise - 10.0)))
		t.check("and not down in the water", not _safe(Vector2(middle.x, W - 6.0)))


# --------------------------------------------------------------------------- the whole room

func test_drowned_village_falls_cost_nothing() -> void:
	await _go(60, 16)
	var deepest := 0.0
	for i in 34:
		t.place(110.0 + i * 100.0, W - 390.0)
		if i % 3 == 0:  # As hard as it gets.
			Input.action_press("aim_down")
			await t.tap("dash")
			Input.action_release("aim_down")
		var left := 2.4
		while left > 0.0 and not (t.duck.on_floor and left < 2.2):
			left -= await _step()
		if i % 3 == 0:
			await t.wait(0.5)
			deepest = minf(deepest, _high())
	t.check("not one egg", t.duck.hp == 5, t.duck.hp)
	t.check("and the water always brings you up again", deepest > -30.0, deepest)


## Godot drops a property in silence when the script doesn't have it.
func test_drowned_village_and_watchtower_scenes_say_nothing_in_vain() -> void:
	for file: String in ["drowned_village", "watchtower"]:
		await t.enter(file, 60, 296)
		var state: SceneState = load("res://scenes/%s.tscn" % file).get_state()
		var lost := []
		for i in state.get_node_count():
			var n: Node = t.room.get_node_or_null(state.get_node_path(i))
			if n == null:
				continue
			for k in state.get_node_property_count(i):
				var name := state.get_node_property_name(i, k)
				if not name in n:
					lost.append("%s.%s" % [n.name, name])
		t.check("%s: every property is one that its script has" % file, lost.is_empty(), lost)


func test_drowned_village_random_buttons_never_break_it() -> void:
	var lost := 0
	var broken := 0
	var where := []
	for start: Vector2 in [Vector2(60, 16), Vector2(312, 20), Vector2(690, 160), Vector2(1100, 64), Vector2(1100, 0), Vector2(1380, 130), Vector2(1780, 152), Vector2(1967, 10),
			Vector2(2236, 40), Vector2(2760, 64), Vector2(3015, 90), Vector2(3180, 60)]:
		await _go(start.x, start.y, int(start.x) % 20 == 0, true)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(start.x)
		for i in 800:
			if rng.randf() < 0.09:
				var a: String = t.ACTIONS[rng.randi() % t.ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			await t.physics_frame
			t.paused = false
			if t.current_scene != t.room:  # It walked out of the room. That is allowed.
				break
			var p: Vector2 = t.duck.global_position
			if not p.is_finite() or not is_finite(t.duck.umbrella.angle) or not is_finite(t.duck.rig.rotation):
				broken += 1
			if p.x < -2.0 or p.x > 3522.0 or p.y > W + 70.0 or p.y < -900.0:
				lost += 1
				where.append(p)
		_free_all()
		if t.current_scene != t.room:
			t.room = t.current_scene
	t.check("the numbers stay sane in the village", broken == 0, broken)
	t.check("and nobody falls out of it", lost == 0, where.slice(0, 3))
