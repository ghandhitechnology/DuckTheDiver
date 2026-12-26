extends RefCounted
## The fish ponds: across in both directions, with high and with low water, by pressing buttons only. The sluice, the
## cart, the bridges, the culvert, and a dry place in reach from everywhere.

const RIM := 300.0

var t: SceneTree


# --------------------------------------------------------------------------- pressing buttons

func on(a: String) -> void: Input.action_press(a)
func off(a: String) -> void: Input.action_release(a)


func steer(way: float) -> void:
	if way > 0.0:
		off("move_left")
		on("move_right")
	elif way < 0.0:
		off("move_right")
		on("move_left")
	else:
		off("move_left")
		off("move_right")


func x() -> float: return t.duck.global_position.x
func y() -> float: return t.duck.global_position.y


func walk(to: float, limit := 6.0) -> void:
	for i in int(limit * 120):
		if absf(x() - to) < 4.0:
			break
		steer(to - x())
		await t.physics_frame
	steer(0)


func ground(limit := 2.0) -> void:
	for i in int(limit * 120):
		if t.duck.is_on_floor() or t.duck.afloat:
			return
		await t.physics_frame


## One jump onto something. Tries a few times, like anybody would.
func hop(to: float, high: float, hold := 0.35) -> bool:
	for tries in 4:
		on("jump")
		for i in 140:
			steer(to - x() if absf(to - x()) > 5.0 else 0.0)
			await t.physics_frame
			if i > hold * 120:
				off("jump")
			if i > 26 and t.duck.is_on_floor():
				break
		off("jump")
		steer(0)
		await t.wait(0.08)
		if absf(y() - high) < 8.0 and t.duck.is_on_floor():
			return true
	return false


func glide(to: float, limit := 7.0) -> void:
	on("umbrella")
	for i in int(limit * 120):
		if absf(x() - to) < 5.0 or (i > 50 and (t.duck.is_on_floor() or t.duck.afloat)):
			break
		steer(to - x())
		await t.physics_frame
	steer(0)
	off("umbrella")


func rise(at: float, high: float, limit := 6.0) -> void:
	on("umbrella")
	for i in int(limit * 120):
		if y() < high:
			break
		steer(at - x() if absf(at - x()) > 9.0 else 0.0)
		await t.physics_frame


func leap(way: float, seconds := 0.3) -> void:
	steer(way)
	on("jump")
	await t.wait(seconds)
	off("jump")


## Out of a basin and onto the rim, over the step on its wall if the water stands low.
func climb_out(step_x: float, rim_x: float, high := RIM) -> void:
	for tries in 3:
		if not t.duck.afloat and absf(y() - high) < 8.0 and t.duck.is_on_floor() and absf(x() - rim_x) < 20.0:
			return
		if t.duck.afloat:
			await walk(step_x)
		if y() > 345.0:
			await hop(step_x, 338)
		await hop(rim_x, high)


func onto_pillar() -> void:
	for high: float in [340.0, 313.0, 284.0]:
		if y() > high + 9.0:
			await hop(1331, high)


func across_right() -> bool:
	await walk(250)
	await hop(282, 281)
	await hop(306, 266)
	await walk(552)
	await walk(584)
	await ground()
	var cart: Node2D = t.room.get_node("Cart")
	await walk(cart.global_position.x if cart.global_position.x < 700.0 else 680.0)
	if cart.global_position.x < 720.0 and await hop(cart.global_position.x, 260):
		for i in 22:
			if cart.global_position.x > 985.0:
				break
			t.duck.face(-1)
			await t.tap("umbrella", 0.12)
			await t.wait(0.4)
		await walk(cart.global_position.x + 40.0, 2.0)
	await ground()
	t.check("the feeding cart carries you over the second basin", x() > 975.0 and y() < 305.0, t.duck.global_position)
	await walk(1172)
	await leap(1.0)
	await glide(1331, 3.0)
	await ground()
	if t.duck.afloat:
		await walk(1331)
	await onto_pillar()
	await leap(1.0)
	await glide(1494, 3.0)
	await ground()
	await climb_out(1468, 1494)
	await hop(1524, 278)
	await hop(1556, 256)
	await walk(1732)
	await walk(1767, 1.5)
	await ground()
	await leap(1.0, 0.2)
	await t.wait(0.3)
	await ground()
	await climb_out(1786, 1816)
	steer(0)
	await walk(2048)
	await leap(1.0, 0.25)
	await glide(2176, 2.0)
	await rise(2176, 175)
	await glide(2330)
	await ground()
	await walk(2646)
	await hop(2690, 266)
	await walk(2788, 3.0)
	await leap(1.0)
	await t.wait(0.4)
	await ground()
	if y() > 305.0:
		await walk(2918)
		await climb_out(2918, 2954, 281)
	await walk(3080, 5.0)
	steer(0)
	return x() > 3060.0 and y() < 306.0


func across_left() -> bool:
	await walk(2978)
	await hop(2954, 281)
	await hop(2922, 266)
	await walk(2822, 3.0)
	await leap(-1.0)
	await t.wait(0.4)
	await ground()
	if y() > 305.0:
		await climb_out(2692, 2660)
	await walk(2640)
	await walk(2312)
	await leap(-1.0, 0.25)
	await glide(2180, 2.0)
	await rise(2176, 175)
	await glide(2030)
	await ground()
	await walk(1812)
	await hop(1767, 278)
	await hop(1730, 256)
	await walk(1546)
	await leap(-1.0, 0.15)
	await t.wait(0.3)
	await ground()
	await walk(1494, 1.0)
	await climb_out(1520, 1494)
	await leap(-1.0)
	await glide(1331, 3.0)
	await ground()
	if t.duck.afloat:
		await walk(1331)
	await onto_pillar()
	await leap(-1.0)
	await glide(1168, 3.0)
	await ground()
	await climb_out(1192, 1166)
	await walk(988)
	await leap(-1.0)
	await glide(690)
	await ground()
	if t.duck.afloat:
		await walk(712, 9.0)
	await climb_out(711, 684)
	await walk(606)
	await hop(578, 281)
	await hop(546, 266)
	await walk(300)
	await walk(246)
	await ground()
	await walk(50)
	steer(0)
	return x() < 70.0 and y() < 306.0


func test_ponds_across_to_the_village_and_back() -> void:
	for low: bool in [false, true]:
		if low:
			t.game.done["ponds_low"] = true
		await t.enter("fish_ponds", 60, 298)
		t.check("to the village with %s water" % ("low" if low else "high"), await across_right(), t.duck.global_position)
		t.place(3070, 298)
		t.check("and back to the reeds", await across_left(), t.duck.global_position)
		t.check("nobody had to be killed, and it cost nothing", t.duck.hp == 5, t.duck.hp)


# --------------------------------------------------------------------------- things to play with

func test_ponds_bridge_sags() -> void:
	await t.enter("fish_ponds", 430, 240)
	var bridge: Node2D = t.room.get_node("Bridge")
	var before: float = bridge.top(136.0)
	await t.wait(1.2)
	var under: float = bridge.top(136.0)
	t.check("the bridge gives under you", under > before + 4.0, [before, under])
	t.check("but it stays above the smog", y() < t.room.flood - 1.0 and t.duck.is_on_floor(), y())
	on("move_right")
	var fell := false
	for i in 90:
		await t.physics_frame
		fell = fell or y() > 278.0
	off("move_right")
	t.check("and holds you all the way", not fell and x() > 500.0, t.duck.global_position)
	on("aim_down")
	await t.tap("jump")
	off("aim_down")
	await t.wait(0.8)
	t.check("Down and Jump lets you drop through", t.duck.afloat, t.duck.global_position)


func test_ponds_sluice_lets_the_water_run() -> void:
	await t.enter("fish_ponds", 1440, 300)
	var gate: Node2D = t.room.get_node("Sluice")
	var a: Node2D = t.room.get_node("Basin3")
	var b: Node2D = t.room.get_node("Basin4")
	await t.wait(0.5)
	t.check("the duck floats above the closed gate", t.duck.afloat and gate.state == gate.S.SHUT, t.duck.global_position)
	var high: float = a.global_position.y
	var low: float = b.global_position.y
	t.place(1476, 284)
	t.duck.face(1)
	await t.tap("attack", 0.04)
	await t.wait(0.2)
	t.check("one hit opens it", gate.state == gate.S.OPEN, gate.state)
	t.place(1440, 312)
	var far := 0.0
	for i in 480:
		await t.physics_frame
		far = maxf(far, x())
	t.check("the water carries you through into the other basin", far > 1530.0 and t.duck.hp == 5, far)
	t.check("the two levels meet", absf(a.global_position.y - b.global_position.y) < 2.0 and a.global_position.y > high + 5.0 and b.global_position.y < low - 5.0, [a.global_position.y, b.global_position.y])
	t.place(1494, 330)  # Right in the way.
	for i in 1100:
		t.place(1494, 330)
		await t.physics_frame
	t.check("it never closes on you", gate.down > 60.0, gate.down)
	t.place(1200, 290)
	await t.wait(9.0)
	t.check("then it closes again, and the water goes back where it was", gate.state == gate.S.SHUT and absf(a.global_position.y - high) < 1.5 and absf(b.global_position.y - low) < 1.5, [gate.state, a.global_position.y, b.global_position.y])
	# Things that float come along too.
	var crate: Node2D = null
	for f in t.get_nodes_in_group("pond_floats"):
		if f.kind == "crate":
			crate = f
	crate.global_position.x = 1440.0
	gate.open()
	await t.wait(5.0)
	t.check("a crate goes through as well", crate.global_position.x > 1500.0, crate.global_position)
	t.check("and floats", absf(crate.global_position.y - b.global_position.y) < 14.0, crate.global_position.y)


func test_ponds_sluice_never_traps_you() -> void:
	await t.enter("fish_ponds", 1494, 298)
	var gate: Node2D = t.room.get_node("Sluice")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var stuck := 0
	for n in 26:  # Anywhere around the gate, at any moment of its way.
		t.place(1494.0 + rng.randf_range(-34, 34), rng.randf_range(270, 334))
		if gate.state == gate.S.SHUT:
			gate.open()
		await t.wait(rng.randf_range(0.4, 1.6))
		if n % 4 == 3:
			gate.t = 99.0
		var was: Vector2 = t.duck.global_position
		var free := false
		for way: String in ["move_left", "move_right"]:
			on(way)
			on("jump")
			for i in 70:
				await t.physics_frame
				free = free or was.distance_to(t.duck.global_position) > 14.0
			off(way)
			off("jump")
		stuck += int(not free)
	t.check("wherever it catches you, you can always move on", stuck == 0 and t.duck.hp == 5, stuck)


func test_ponds_culvert_comes_out_when_the_water_is_low() -> void:
	await t.enter("fish_ponds", 960, 322)
	on("move_right")
	await t.wait(1.0)
	off("move_right")
	t.check("with high water there is only a wall", x() < 981.0, x())
	t.game.done["ponds_low"] = true
	await t.enter("fish_ponds", 950, 366)
	await t.wait(0.3)
	t.check("the water stands lower", t.room.get_node("Basin2").global_position.y > 360.0, t.room.get_node("Basin2").global_position.y)
	on("move_right")
	await t.wait(2.2)
	off("move_right")
	t.check("and you can go in", x() > 1050.0 and y() > 350.0, t.duck.global_position)
	var photo: Node2D = null
	for n in t.get_nodes_in_group("usable"):
		if n is Note and n.picture != null:
			photo = n
	await walk(photo.global_position.x)
	t.check("to an old photograph", photo.in_reach(t.duck.global_position), photo.global_position)
	on("move_right")
	await t.wait(2.5)
	off("move_right")
	t.check("and out again on the other side", x() > 1184.0, x())
	await climb_out(1192, 1166)
	t.check("and up", absf(y() - RIM) < 3.0, t.duck.global_position)


func test_ponds_first_shot_is_not_at_you() -> void:
	await t.enter("fish_ponds", 60, 298, true)
	var wasp: Mob = null
	for m: Mob in t.get_nodes_in_group("mobs"):
		if m is Wasp and m.global_position.x < 560.0:
			wasp = m
	await walk(236)
	for i in 120 * 22:
		await t.physics_frame
		if wasp.dead:
			break
	t.check("a spitfish shoots a wasp and swallows it while you stand there", wasp.dead and t.duck.hp == 5, [wasp.dead, t.duck.hp])
	t.check("in the middle of the picture", absf(wasp.global_position.x - t.room.camera.position.x) < 300.0, wasp.global_position.x - t.room.camera.position.x)
	await t.wait(0.3)
	t.check("once", t.game.done.has("saw_spitfish"))


## From everywhere to a roof, or up onto something above the smog, in about six seconds. By real buttons.
func test_ponds_dry_places_are_near() -> void:
	await t.enter("fish_ponds", 60, 298)
	var worst := 0.0
	var where := 0.0
	var ways := {200: 100, 380: -546, 480: -546, 640: -546, 730: -684, 840: -960, 940: -1080, 1140: 1080, 1230: -1080, 1330: -1080, 1430: -1556, 1494: -1556,
		1640: -1786, 1790: -1786, 1990: 1936, 2100: -1936, 2200: -2400, 2290: -2400, 2560: 2420, 2660: 2420, 2740: -2690, 2860: -2922, 3090: -2922}
	for from: int in ways:
		var to: int = absi(ways[from])
		var swims: bool = ways[from] < 0
		t.place(from, 298 if not swims else 304)
		await t.wait(0.4)
		var start: int = Engine.get_physics_frames()
		if not swims:
			await walk(to, 9.0)
		else:
			await _up_to(to)
		var took := (Engine.get_physics_frames() - start) / 120.0
		var dry: bool = y() < t.room.flood or t.get_nodes_in_group("shelter").any(func(s): return s.covers(t.duck.center()))
		if not dry:
			t.check("a dry place from %d" % from, false, t.duck.global_position)
		if took > worst:
			worst = took
			where = from
	t.check("a dry or high place within about six seconds from everywhere", worst < 6.6, [worst, where])


func _up_to(to: int) -> void:
	match to:
		546:
			if t.duck.afloat:
				await climb_out(548, 578, 281)
			elif x() > 600.0:
				await walk(604)
			await hop(578, 281)
			await hop(546, 266)
		684:
			if t.duck.afloat:
				await climb_out(711, 688)
			await hop(t.room.get_node("Cart").global_position.x, 260)
		960:
			await climb_out(968, 1000)
			await walk(1040)
		1080:
			if t.duck.afloat or y() > RIM + 2.0 or absf(x() - 1330.0) < 20.0:
				if x() < 1000.0:
					await climb_out(968, 1000)
				else:
					await climb_out(1192, 1166)
			await walk(1120)
		1556:
			if t.duck.afloat:
				await climb_out(1468, 1494)
			await hop(1524, 278)
			await hop(1556, 256)
		1786:
			if y() > 305.0:
				await climb_out(1786, 1816)
			await walk(1908)
		1936:
			if t.duck.afloat:
				await climb_out(2070, 2046)
			await walk(1964)
		2400:
			if t.duck.afloat:
				await climb_out(2290, 2316)
			await walk(2330)
		2690:
			if t.duck.afloat:
				await climb_out(2692, 2660)
			await hop(2690, 266)
		2922:
			if t.duck.afloat:
				await climb_out(2918, 2954, 281)
			elif x() > 2990.0:
				await walk(2978)
				await hop(2954, 281)
			await hop(2922, 266)


func test_ponds_hot_basin_is_empty() -> void:
	await t.enter("fish_ponds", 2040, 298, true)
	var hot: Node2D = null
	for h in t.get_nodes_in_group("hot"):
		hot = h
	t.check("something is still hot down there", hot != null and hot.heat_at(Vector2(2230, 325)) > 0.5, hot.heat_at(Vector2(2230, 325)))
	var near: Array = t.get_nodes_in_group("mobs").filter(func(m): return m.global_position.x > 2060.0 and m.global_position.x < 2300.0)
	near.append_array(t.get_nodes_in_group("small").filter(func(c): return c._home.x > 2060.0 and c._home.x < 2300.0))
	t.check("and nothing lives there", near.is_empty(), near.size())


func test_ponds_random_buttons_never_break_it() -> void:
	t.game.done["ponds_low"] = true
	for low in 2:
		if low == 0:
			t.game.done.clear()
		else:
			t.game.done["ponds_low"] = true
		await t.enter("fish_ponds", 640, 298, true)
		var rng := RandomNumberGenerator.new()
		rng.seed = 9 + low
		var ok := true
		for i in 420:
			for a: String in t.ACTIONS:
				if rng.randf() < 0.3:
					Input.action_press(a)
				else:
					Input.action_release(a)
			if i % 30 == 0:
				t.duck.hp = 5
				t.place(rng.randf_range(320, 2780), rng.randf_range(180, 290))
			if i % 90 == 45:
				t.room.get_node("Sluice").open()
			t.duck.hp = maxi(t.duck.hp, 2)
			await t.wait(0.07)
			var p: Vector2 = t.duck.global_position
			ok = ok and p.is_finite() and p.y < 420.0 and p.x > -10.0 and p.x < 3130.0
			for m: Mob in t.get_nodes_in_group("mobs"):
				ok = ok and m.global_position.is_finite() and m.global_position.y < 430.0 and m.global_position.y > -500.0
			for f in t.get_nodes_in_group("pond_floats"):
				ok = ok and f.global_position.is_finite() and f.global_position.y < 400.0
		t.check("random buttons never break the ponds, %s water" % ["high", "low"][low], ok, t.duck.global_position)
