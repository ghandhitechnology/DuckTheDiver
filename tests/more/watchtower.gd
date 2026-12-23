extends RefCounted
## The watchtower: you can climb it with real buttons and without fighting, falling costs only time, and at the
## top the world is there.

const G := 300.0
const ROOF := -1034.0

var t: SceneTree


func _go(x: float, y: float, grown := false, mobs := false) -> void:
	t.game._seen["THE QUIET MUD"] = true
	await t.enter("watchtower", x, y, mobs)
	t.duck.grown = grown
	if "siren" in t.room:
		t.room.siren = false
	t.place(x, y)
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


func _to(x: float, limit := 6.0) -> bool:
	var left := limit
	while absf(t.duck.global_position.x - x) > 4.0 and left > 0.0:
		_dir(x - t.duck.global_position.x)
		left -= await _step()
	_dir(0.0)
	return left > 0.0


func _hop(x: float, y: float, tries := 5) -> bool:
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
		if absf(t.duck.global_position.y - y) < 5.0:
			return true
	return false


func _down(limit := 9.0) -> void:
	while not t.duck.on_floor and limit > 0.0:
		limit -= await _step()


func _gust(i: int, blows: bool, limit := 9.0) -> void:
	var g: TowerGust = t.get_nodes_in_group("tower_gusts")[i]
	while g.strength > 0.1 and limit > 0.0:
		limit -= await _step()
	while blows and g.strength < 0.2 and limit > 0.0:
		limit -= await _step()


func _ride_up(x: float, y: float, limit := 6.0) -> bool:
	Input.action_press("umbrella")
	while t.duck.global_position.y > y and limit > 0.0:
		_dir(x - t.duck.global_position.x if absf(t.duck.global_position.x - x) > 9.0 else 0.0)
		limit -= await _step()
	return limit > 0.0


# --------------------------------------------------------------------------- the climb

func test_watchtower_climb_and_the_long_way_down() -> void:
	for grown: bool in [false, true]:
		var who := "half grown" if grown else "small"
		await _go(90, 298, grown)
		var began: float = t.game.time
		await _to(398)
		var ok: bool = await _hop(398, 262) and await _hop(398, 224) and await _hop(456, 188) and await _hop(410, 150)
		t.check("%s: up what is left of the ladder" % who, ok, t.duck.global_position)
		await _to(566)
		await _hop(588, 112)
		await _gust(0, false)
		ok = await _hop(642, 76) and await _hop(576, 38) and await _hop(520, 0)
		t.check("%s: over the crossbeams" % who, ok, t.duck.global_position)
		await _to(368)
		await _hop(338, 8)
		await t.wait(4.7)
		t.check("%s: up in the tub" % who, t.duck.global_position.y < -195.0, t.duck.global_position)
		await _hop(404, -210)
		await _to(616)
		_dir(1.0)
		await t.tap("jump", 0.25)
		Input.action_press("umbrella")
		var left := 5.0
		while t.duck.global_position.x < 806.0 and left > 0.0:
			left -= await _step()
		_dir(0.0)
		t.check("%s: over to the chimney and up in its warm air" % who, await _ride_up(816, -535.0), t.duck.global_position)
		_dir(-1.0)
		left = 6.0
		while left > 0.0 and not (t.duck.is_on_floor() and t.duck.global_position.y < -400.0):
			left -= await _step()
			if t.duck.global_position.x < 560.0:
				_dir(0.0)
		_free_all()
		await _down()
		if t.duck.global_position.y > -460.0:
			await _hop(588, -470)
		t.check("%s: back on the wind" % who, absf(t.duck.global_position.y + 470.0) < 2.0, t.duck.global_position)
		await _to(424)
		await _gust(2, false)
		ok = await _hop(424, -508) and await _hop(478, -546)
		await _to(508, 1.0)
		ok = ok and await _hop(550, -584) and await _hop(540, -620)
		t.check("%s: past the nest of the wasps" % who, ok, t.duck.global_position)
		await _to(430)
		await _gust(3, true)
		ok = await _ride_up(430, -797.0, 3.0)
		_dir(1.0)
		await t.wait(0.4)
		_free_all()
		await _down()
		t.check("%s: up on a gust" % who, ok and absf(t.duck.global_position.y + 780.0) < 2.0, t.duck.global_position)
		await _to(560)
		await _gust(4, false)
		ok = await _hop(560, -818) and await _hop(560, -858) and await _hop(556, -900)
		t.check("%s: into the hide" % who, ok, t.duck.global_position)
		await _to(538)
		ok = await _hop(538, -944) and await _hop(550, -982)
		await _hop(572, -992, 1)
		ok = ok and (t.duck.global_position.y < ROOF + 2.0 or await _hop(574, ROOF))
		t.check("%s: and out on the roof" % who, ok, t.duck.global_position)
		t.check("%s: in less than two minutes" % who, t.game.time - began < 100.0, t.game.time - began)
		await _to(622)
		_dir(1.0)
		await t.wait(0.5)
		Input.action_press("umbrella")
		began = t.game.time
		await _down(26.0)
		t.check("%s: a long glide takes you down" % who, absf(t.duck.global_position.y - G) < 1.0 and t.game.time - began > 5.0, [t.duck.global_position, t.game.time - began])
		_free_all()
		t.check("%s: and home to the gate, without a scratch" % who, await _to(84, 12.0) and t.duck.hp == 5 and t.room.get_node("Down").in_reach(t.duck.global_position), t.duck.hp)


func test_watchtower_falling_costs_nothing() -> void:
	await _go(60, 298)
	for x: float in [40, 200, 336, 420, 500, 590, 660, 818, 960]:
		t.place(x, -1100.0)
		Input.action_press("aim_down")
		await t.tap("dash")
		Input.action_release("aim_down")
		await _down(6.0)
		await t.wait(0.1)
	t.check("not one egg", t.duck.hp == 5, t.duck.hp)


## The tub goes up with you, comes back for you, and does no harm.
func test_watchtower_hoist() -> void:
	await _go(336, -10)
	var h: TowerHoist = t.room.get_node("Hoist")
	t.check("it is ready", h.mood == TowerHoist.M.READY and h.water == 1.0)
	await t.wait(4.6)
	t.check("it lifts you", h.part > 0.98 and h.carries(t.duck), [h.part, t.duck.global_position])
	await t.wait(8.6)
	t.check("if you stay, it takes you down again", h.part < 0.1, h.part)
	t.place(500, -2)
	await t.wait(5.0)
	t.check("and it is ready again", h.mood == TowerHoist.M.READY and h.part == 0.0, h.mood)
	t.place(336, -10)
	await t.wait(2.0)
	t.place(500, -2)
	await t.wait(9.0)
	t.check("also when you jump out half way", h.mood in [TowerHoist.M.READY, TowerHoist.M.FILL] and h.part < 0.01, [h.mood, h.part])
	for off: float in [-20.0, 0.0, 20.0]:  # In the way while it comes down.
		await _go(336, -10)
		h = t.room.get_node("Hoist")
		await t.wait(5.0)
		t.place(336.0 + off, 298.0)
		h.part = 0.3
		await t.wait(4.0)
		t.check("it never crushes anybody", t.duck.global_position.y <= G + 0.5 and t.duck.hp == 5 and await _to(200, 3.0), t.duck.global_position)


# --------------------------------------------------------------------------- what you find

func test_watchtower_counter_is_taken_once() -> void:
	await _go(318, 298)
	var c: Node2D = t.room.get_node_or_null("Counter")
	t.check("it lies there", c != null and c.in_reach(t.duck.global_position))
	t.press_event("aim_up")
	await t.wait(1.2)
	t.check("the duck has it", t.game.done.has("counter") and not is_instance_valid(t.room.get_node_or_null("Counter")))
	await _go(318, 298)
	t.check("and it is gone for good", t.room.get_node_or_null("Counter") == null)


func test_watchtower_notes() -> void:
	var words := {"Post 9": ["They said one hour.\nNobody came to relieve me.\nThe counter still works. Take it.", Vector2(268, 298)],
		"J.": ["Forty-two. Forty-two. Forty-two.\nThe pair by the greenhouse has a nest. One egg, very late this year.\nDon't tell the night shift, M. will give it a name.", Vector2(574, -926)]}
	for who: String in words:
		await _go(words[who][1].x, words[who][1].y)
		await t.wait(0.4)
		var n := t.get_nodes_in_group("usable").filter(func(u): return u is Note and u.signed_by == who)
		t.check("%s left a note" % who, n.size() == 1 and n[0].text == words[who][0])
		t.check("in reach", n.size() == 1 and n[0].in_reach(t.duck.global_position), t.duck.global_position)
		t.press_event("aim_up")
		await t.wait(0.2)
		t.check("and you can read it", n.size() == 1 and n[0].read)
		t.paused = false
	await _go(446, -902)
	await t.wait(0.3)
	t.check("a nest in the hide", t.room.get_node("Nest").in_reach(t.duck.global_position), t.duck.global_position)


## The background changes places inside the mist, where nobody can see it.
func test_watchtower_view_opens() -> void:
	await _go(500, 298)
	var v: TowerView = t.room.view
	t.check("not from below", v.shown == 0.0 and v.open == 0.0)
	await _go(500, -902)
	v = t.room.view
	await t.wait(1.0)
	t.check("in the hide you are above the mist", v.shown == 1.0 and v.open == 0.0, [v.shown, v.open])
	t.place(500, ROOF - 2.0)
	await t.wait(4.2)
	t.check("on the roof the world opens", v.open == 1.0, v.open)
	var up: float = t.duck.global_position.y - t.room.camera.position.y
	t.check("and the picture rises", up > 90.0 and up < 170.0, up)
	t.check("forty-one of them", v._birds.size() == 41, v._birds.size())
	await t.wait(6.0)
	t.check("they come if you sit still", v.flock > 0.0, v.flock)
	Input.action_press("move_left")
	await t.wait(3.0)
	_free_all()
	await _down()
	await t.wait(2.0)
	t.check("jump off and it closes behind you", v.open < 0.5, v.open)


func test_watchtower_sees_the_smog_crawl_and_go() -> void:
	t.game.done["heard_siren"] = true
	await _go(500, -902)
	t.room.siren = true
	t.room.start_siren()
	await t.wait(5.0)
	var early: float = t.room.view.smog
	await t.wait(11.0)
	t.check("it creeps over the land", early < 0.4 and t.room.view.smog > 0.7, [early, t.room.view.smog])
	t.check("and never into the hide", t.duck.hp == 5 and t.duck.food >= 6, [t.duck.hp, t.duck.food])
	SirenClock.event = SwampRoom.OVER
	SirenClock.t = 0.0
	t.room._begin()
	await t.wait(9.0)
	t.check("and it goes again", t.room.view.smog < 0.1, t.room.view.smog)
	SirenClock.rest()


func test_watchtower_is_dry_where_it_should_be() -> void:
	await _go(60, 298)
	var dry := func(p: Vector2) -> bool: return t.get_nodes_in_group("shelter").any(func(s): return s.covers(p))
	t.check("in the hide", dry.call(Vector2(500, -915)))
	t.check("in the sentry box", dry.call(Vector2(156, 288)))
	t.check("but not on the roof", not dry.call(Vector2(500, ROOF - 12.0)))
	t.check("the first floor is above the smog", t.room.flood > 150.0 and t.room.flood < 262.0, t.room.flood)


# --------------------------------------------------------------------------- the whole room

func test_watchtower_random_buttons_never_break_it() -> void:
	var lost := 0
	var broken := 0
	var where := []
	for start: Vector2 in [Vector2(120, 298), Vector2(400, 148), Vector2(336, -10), Vector2(500, -212), Vector2(818, -130), Vector2(500, -472), Vector2(430, -622), Vector2(500, -782),
			Vector2(500, -902), Vector2(500, ROOF - 2.0)]:
		await _go(start.x, start.y, int(start.x) % 40 == 0, true)
		for d in t.get_nodes_in_group("doors"):  # Leaving in the middle of this would bring a second room into the next test.
			d.free()
		var rng := RandomNumberGenerator.new()
		rng.seed = int(start.x + start.y * 3.0)
		for i in 900:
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
			if p.x < -2.0 or p.x > 1002.0 or p.y > G + 6.0 or p.y < -2400.0:
				lost += 1
				where.append(p)
		_free_all()
	t.check("the numbers stay sane on the tower", broken == 0, broken)
	t.check("and nobody falls out of the world", lost == 0, where.slice(0, 3))
