extends RefCounted
## The animals of the swamp have lives of their own: wasps hunt crabs, crabs hunt spitfish, spitfish hunt wasps.
## In the second basin of the fish ponds (700 to 980, the surface at 318) and on the wall beside it (560 to 700).

var t: SceneTree


## Only the animals of this test, and a duck that nobody minds.
func pond(duck_x := 0.0) -> void:
	t.game.done["saw_spitfish"] = true
	await t.enter("fish_ponds", duck_x if duck_x > 0.0 else 740.0, 298 if duck_x > 0.0 else 146)
	t.duck.set_physics_process(duck_x > 0.0)
	t.room._cam = t.room._wanted()
	for g: String in ["pond_floats", "small"]:
		for n in t.get_nodes_in_group(g):
			n.free()
	t.duck.food = 0
	Mob._last_death = -99.0


func add(kind: String, x: float, y: float) -> Mob:
	var m: Mob = t.add_mob(kind, x, y)
	m._starts_at = 0.0
	m._known = 9.0
	m.hunger = 0.2
	return m


func hunt(who: Mob, what: Node2D) -> void:
	await t.wait(0.05)
	who._whim(Mob.W.HUNT)
	who.quarry = what
	if what is Mob:
		what.hunter = who


func until(what: Callable, limit := 14.0) -> bool:
	for i in int(limit * 120):
		if what.call():
			return true
		await t.physics_frame
	return false


func test_living_wasp_stings_the_crab() -> void:
	await pond()
	var crab := add("tin_crab", 640, 298)
	var wasp := add("wasp", 640, 236)
	crab.hunger = 0.0
	var stung := false
	for n in 6:  # Sometimes the crab is quicker.
		wasp.hp = wasp.max_hp
		await hunt(wasp, crab)
		stung = await until(func(): return crab.hp < crab.max_hp or wasp.mood == Wasp.M.DIZZY)
		if crab.hp < crab.max_hp:
			break
		await until(func(): return wasp.mood == Wasp.M.HOVER, 4.0)
	t.check("a wasp finds the soft side of a crab", crab.hp < crab.max_hp, [crab.hp, wasp.mood])
	t.check("small damage", crab.hp > crab.max_hp * 0.7, crab.hp)
	t.check("the crab runs", crab.whim == Mob.W.FLEE, crab.whim)
	t.check("and the wasp has something to eat", wasp.whim == Mob.W.EAT and wasp.food != null, wasp.whim)
	await until(func(): return crab._tuck > 0.8, 4.0)
	t.check("the crab shuts itself in its can", crab._tuck > 0.8 and crab.touch_at(crab.center(), 5.0) == Vector2.INF, crab._tuck)


func test_living_crab_swats_the_wasp() -> void:
	await pond()
	var crab := add("tin_crab", 640, 298)
	var wasp := add("wasp", 690, 262)
	await hunt(wasp, crab)
	crab.rival = wasp
	crab._whim(Mob.W.GUARD)
	for i in 1400:
		if wasp.mood == Wasp.M.DIZZY:
			break
		crab.whim_t = 0.5
		if wasp._part == 3:  # Ready for it.
			crab.facing = 1 if wasp.global_position.x > crab.global_position.x else -1
		await t.physics_frame
	t.check("a sting from the front meets the claws", wasp.mood == Wasp.M.DIZZY and wasp.hp < wasp.max_hp and crab.hp == crab.max_hp, [wasp.mood, crab.hp])
	t.check("and the wasp lives to tell", not wasp.dead)


func test_living_crab_catches_a_spitfish() -> void:
	await pond()
	var crab := add("tin_crab", 680, 298)
	var fish := add("spitfish", 760, 318)
	await hunt(crab, fish)
	var raised := await until(func(): return crab._part == 1, 6.0)
	await t.wait(0.4)
	t.check("it waits at the edge with one claw up and one in the water", raised and crab._claws[0].y < -14.0 and crab._claws[1].y > 8.0, crab._claws)
	fish._whim(Mob.W.GUARD)
	fish.rival = crab
	fish._tempted = true
	var out := await until(func(): return not fish.wet)
	t.check("the spitfish comes to look, and is pulled out", out and fish.hp < fish.max_hp, [fish.mood, fish.hp])
	await until(func(): return fish.dead or (fish.wet and fish.mood == Spitfish.M.LURK), 14.0)
	t.check("this one gets away", not fish.dead, fish.hp)
	await until(func(): return crab.whim in [Mob.W.EAT, Mob.W.REST], 4.0)
	t.check("and the crab is content for now", crab.hunger < 0.2 or crab.full > 0.0, [crab.hunger, crab.full])


func test_living_spitfish_spits_at_the_crab() -> void:
	await pond()
	var crab := add("tin_crab", 680, 298)
	var fish := add("spitfish", 780, 318)
	await hunt(crab, fish)
	await until(func(): return crab._part == 1, 6.0)
	fish._whim(Mob.W.GUARD)
	fish.rival = crab
	fish._tempted = false
	var over := await until(func(): return crab.mood == TinCrab.M.ON_BACK)
	t.check("a spitfish that knows better knocks the crab over", over and crab.hp < crab.max_hp and fish.wet, [crab.mood, fish.whim])


func test_living_spitfish_shoots_down_a_wasp() -> void:
	for doomed: bool in [true, false]:
		await pond()
		var fish := add("spitfish", 840, 318)
		var wasp := add("wasp", 850, 240)
		wasp.roam = 10.0
		wasp.sight = 10.0
		var fell := false
		for n in 4:
			wasp._starts_at = 999.0  # It has no idea.
			fish._sulk = 0.0
			await hunt(fish, wasp)
			wasp.doomed = doomed
			fell = await until(func(): return wasp.mood == Wasp.M.DIZZY)
			if fell:
				break
		t.check("a spitfish shoots a wasp out of the air", fell and wasp.hp < wasp.max_hp, wasp.mood)
		t.check("nobody dies of the jet alone", not wasp.dead, wasp.hp)
		await until(func(): return wasp.dead or wasp.mood == Wasp.M.HOVER, 6.0)
		if doomed:
			t.check("it falls into the water and is swallowed", wasp.dead, wasp.global_position)
			await t.wait(0.7)
			var left: Array = t.get_nodes_in_group("leftovers")
			t.check("some of it is left over", left.size() == 1 and fish.whim == Mob.W.EAT, left.size())
			if left.size() == 1:
				t.duck.set_physics_process(true)
				t.place(left[0].global_position.x, left[0].global_position.y - 4.0)
				await t.wait(0.5)
				t.check("for whoever is quick enough", t.duck.food == 1, t.duck.food)
			t.duck.revive()
			t.check("sleeping brings the wasp back", not wasp.dead)
		else:
			t.check("mostly it gets away at the last moment", not wasp.dead and wasp.whim == Mob.W.FLEE, [wasp.dead, wasp.whim])


func test_living_wasp_stings_a_spitfish() -> void:
	await pond()
	var fish := add("spitfish", 840, 318)
	var wasp := add("wasp", 850, 250)
	fish.hunger = 0.0
	var hit := false
	for n in 6:
		wasp._sulk = 0.0
		fish._whim(Mob.W.REST)
		fish._spell = 99.0
		await hunt(wasp, fish)
		hit = await until(func(): return fish.hp < fish.max_hp or wasp.whim != Mob.W.HUNT)
		if fish.hp < fish.max_hp:
			break
	t.check("an angry wasp goes for its eyes", fish.hp < fish.max_hp, fish.hp)
	await t.wait(0.6)
	t.check("and it dives", fish.is_under(), fish._depth)


func test_living_all_of_them_eat_small_things() -> void:
	await pond()
	for k: Array in [["tin_crab", 600, 298, "beetle", 650, 300], ["wasp", 640, 240, "moth", 690, 250], ["spitfish", 800, 318, "moth", 860, 256]]:
		var who := add(k[0], k[1], k[2])
		var c: Critter = load("res://scripts/critter.gd").new()
		c.kind = k[3]
		c.roam = 12.0
		c.position = Vector2(k[4], k[5])
		t.room.add_child(c)
		who.hunger = 0.9
		who.sight = 10.0
		var ate := await until(func(): return not c.there(), 20.0)
		t.check("%s: finds and eats a %s" % [who.kin, k[3]], ate and who.hunger < 0.8, who.hunger)
		who.free()
		c.free()


func test_living_minds_the_duck_first() -> void:
	await pond(600)
	var crab := add("tin_crab", 640, 298)
	var fish := add("spitfish", 760, 318)
	t.place(600, 298)
	t.duck.face(1)
	crab._wait = 9.0
	await hunt(crab, fish)
	await t.wait(0.1)
	crab.take_hit({"damage": 2.0, "poise": 1.0, "at": crab.center(), "dir": Vector2.RIGHT, "power": 0.6, "kind": "swing"})
	t.check("whoever the duck hits forgets about hunting", crab.whim == Mob.W.NONE and crab.quarry == null and crab.cross > 0.0, crab.whim)
	crab._wait = 0.0
	var turned := false
	for i in 300:
		await t.physics_frame
		turned = turned or crab.mood == TinCrab.M.RAISE
	t.check("and turns on it", turned, crab.mood)
	# Busy with each other, they hardly notice you.
	await pond()
	crab = add("tin_crab", 660, 298)
	fish = add("spitfish", 760, 318)
	crab.sight = 120.0
	await hunt(crab, fish)
	await until(func(): return crab._part == 1, 6.0)
	t.duck.set_physics_process(true)
	t.place(594, 279)
	fish.process_mode = Node.PROCESS_MODE_DISABLED
	var minded := false
	for i in 360:
		await t.physics_frame
		minded = minded or crab.mood != TinCrab.M.WANDER
	t.check("while it waits for a fish you can walk about behind it", not minded, crab.mood)


func test_living_never_gangs_up() -> void:
	await pond(640)
	for x: float in [580.0, 610.0, 680.0]:
		add("tin_crab", x, 298)
	for x: float in [600.0, 700.0]:
		add("wasp", x, 240)
	add("spitfish", 740, 318)
	var most := 0
	var worst := 0
	for i in 2400:
		t.duck.hp = 5
		t.duck.invuln = 0.5
		t.place(640, 298)
		await t.physics_frame
		var busy := 0
		for m: Mob in t.get_nodes_in_group("mobs"):
			if (m is TinCrab and m.mood in [TinCrab.M.RAISE, TinCrab.M.CHARGE]) or (m is Wasp and m.mood in [Wasp.M.AIM, Wasp.M.DIVE]) or (m is Spitfish and m.mood == Spitfish.M.AIM):
				busy += 1
		most = maxi(most, busy)
		worst += int(busy > 0)
	t.check("they take turns with the duck", most == 1 and worst > 300, [most, worst])


func test_living_nobody_dies_before_you_come() -> void:
	t.game.done["saw_spitfish"] = true
	await t.enter("fish_ponds", 40, 298, true)
	var far: Array = t.get_nodes_in_group("mobs").filter(func(m): return m.global_position.x > 900.0)
	var ok := far.size() >= 6
	for i in 60 * 70:
		await t.physics_frame
		t.duck.hp = 5
		if i % 60 == 0:
			for m: Mob in far:
				ok = ok and not m.dead and m.hp == m.max_hp and m.whim != Mob.W.HUNT
	t.check("far away nobody hunts, and nobody is hurt", ok, far.size())


func test_living_never_empties_a_room() -> void:
	t.game.done["saw_spitfish"] = true
	await t.enter("fish_ponds", 640, 298, true)
	Mob._last_death = -99.0
	var hunts := 0
	var was := {}
	for i in 120 * 80:
		t.duck.hp = 5
		t.duck.invuln = 1.0
		t.place([640.0, 1330.0, 2640.0][int(i / 3200.0)], 180)  # Watching from above.
		await t.physics_frame
		for m: Mob in t.get_nodes_in_group("mobs"):
			if m.whim == Mob.W.HUNT and was.get(m, 0) != Mob.W.HUNT:
				hunts += 1
			was[m] = m.whim
	var dead := 0
	var all := 0
	for m: Mob in t.get_nodes_in_group("mobs"):
		all += 1
		dead += int(m.dead)
	t.check("there is always something going on", hunts >= 9, hunts)
	t.check("but at least three in four are always alive", dead * 4 <= all, [dead, all])


func test_living_siren_sends_them_into_hiding() -> void:
	t.game.done["saw_spitfish"] = true
	await t.enter("fish_ponds", 2400, 180, true)
	await t.wait(1.0)
	t.room.start_siren()
	for i in 1000:  # The first drops fall after eight seconds.
		await t.physics_frame
		t.duck.hp = 5
		t.duck.invuln = 1.0
	t.check("it is raining", t.room.event == SwampRoom.RAIN, t.room.event)
	var out := []
	for m: Mob in t.get_nodes_in_group("mobs"):
		if m is TinCrab and m._tuck < 0.9 or m is Spitfish and not m.is_under() or m is Wasp and (not m._sitting or not m.is_dry()):
			out.append([m.name, m.global_position, m.whim, m.mood])
	t.check("crabs sit in their cans, wasps hang under roofs, spitfish go deep", out.is_empty(), out)
	var all_dry: bool = t.get_nodes_in_group("mobs").all(func(m): return m.is_dry())
	t.check("all of them where the rain doesn't reach", all_dry)
	var hidden: bool = t.get_nodes_in_group("small").filter(func(c): return absf(c.global_position.x - 2400.0) < 300.0).all(func(c): return not c.there() or c._hidden > 0.9)
	t.check("beetles and moths too", hidden)
	for i in 3600:
		await t.physics_frame
		t.duck.hp = 5
		t.duck.invuln = 1.0
		if t.room.event == SwampRoom.OVER:
			break
	await t.wait(0.1)
	t.check("nobody got weak", t.get_nodes_in_group("mobs").all(func(m): return m.weak < 0.1), t.get_nodes_in_group("mobs").map(func(m): return snappedf(m.weak, 0.1)))
	t.check("afterwards they are hungry", t.get_nodes_in_group("mobs").all(func(m): return m.hunger > 0.9))
	await t.wait(6.0)
	t.check("and come out again", t.get_nodes_in_group("mobs").all(func(m): return not m.alarm and (not m is Wasp or not m._hangs)))
	SirenClock.rest()


func test_living_black_rain_weakens_whoever_is_out() -> void:
	t.game.done["saw_spitfish"] = true
	await t.enter("fish_ponds", 2400, 298)
	var crab := add("tin_crab", 2636, 298)
	var wasp := add("wasp", 2440, 200)
	var fish := add("spitfish", 2800, 314)
	t.room.start_siren()
	for i in 1900:
		t.duck.hp = 5
		t.duck.invuln = 1.0
		crab.go(TinCrab.M.ON_BACK)  # It can't get up.
		await t.physics_frame
	t.check("caught in the open it gets weak", crab.weak > 0.9 and crab.hp < crab.max_hp * 0.6, [crab.weak, crab.hp])
	t.check("but it doesn't die", not crab.dead and crab.hp > 0.0, crab.hp)
	t.check("under a roof and under water nothing happens", wasp.weak == 0.0 and fish.weak == 0.0 and wasp.hp == wasp.max_hp, [wasp.weak, fish.weak, wasp.global_position])
	SirenClock.rest()


func test_living_one_can_be_lured_to_another() -> void:
	await pond(600)
	var crab := add("tin_crab", 640, 298)
	var wasp := add("wasp", 580, 240)
	wasp.hunger = 0.9
	crab.hunger = 0.0
	crab.set_physics_process(false)
	var went := false
	for i in 900:
		t.duck.hp = 5
		t.duck.invuln = 1.0
		t.place(690, 298)
		await t.physics_frame
		went = went or wasp.quarry == crab
	t.check("a wasp that is after you takes the crab instead, if one is closer", went, wasp.whim)


func test_living_reeds_hide_the_duck() -> void:
	t.game.done["saw_spitfish"] = true
	await t.enter("fish_ponds", 210, 298)
	await t.wait(0.4)
	var crab := add("tin_crab", 116, 298)
	crab.sight = 120.0
	crab._wait = 9.0
	t.check("standing still behind reeds you are hard to see", crab.duck_in_reeds())
	crab._attention = crab._pays_attention()
	t.check("nobody notices you from there", not crab.sees(26.0))
	Input.action_press("move_right")
	await t.wait(0.5)
	t.check("but not while you run", not crab.duck_in_reeds())
	Input.action_release("move_right")
