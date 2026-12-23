extends RefCounted
## The washing lines: every bounce is as high as the last one, nothing traps the duck, and the way up
## never depends on an old rope.

const ACTIONS := ["move_left", "move_right", "aim_up", "aim_down", "jump", "attack", "umbrella", "dash", "eat"]

var t: SceneTree


func _line(n: String) -> Node2D:
	return t.room.get_node(n)


## How far the duck is above a line. Below it is negative.
func _over(l: Node2D) -> float:
	return l.global_position.y + l.rest_at(t.duck.global_position.x - l.global_position.x) - t.duck.global_position.y


func _drop(l: Node2D, x: float, from: float) -> void:
	for a: String in ACTIONS:
		Input.action_release(a)
	t.place(l.global_position.x + x, l.global_position.y + l.rest_at(x) - from)
	t.duck.go(t.duck.S.FREE)
	await t.physics_frame
	t.duck.coyote = 0.0  # It stood somewhere else a moment ago.


## Falls onto a line and returns how high it is thrown. press is seconds after it lands, or below zero to hold Jump all the way.
func _bounce(l: Node2D, x: float, from: float, press := -1.0) -> float:
	await _drop(l, x, from)
	if press < 0.0:
		Input.action_press("jump")
	var landed := -1.0
	var top := -999.0
	for i in 600:
		await t.physics_frame
		if l._mode != 0 and landed < 0.0:
			landed = 0.0
		elif landed >= 0.0:
			landed += 1.0 / Engine.physics_ticks_per_second
			if press >= 0.0 and landed >= press:
				Input.action_press("jump")
			top = maxf(top, _over(l))
			if top > 20.0 and _over(l) < top - 4.0:
				break
	Input.action_release("jump")
	return top


func _stab(l: Node2D, x: float, from: float, dive := false) -> float:
	await _drop(l, x, from)
	var top := -999.0
	for i in 600:
		await t.physics_frame
		if t.duck.velocity.y > 0.0 and _over(l) < (90.0 if dive else 42.0) and top < 0.0:
			Input.action_press("aim_down")
			Input.action_press("dash" if dive else "attack")
		if t.duck.velocity.y < -300.0:
			Input.action_release("aim_down")
			Input.action_release("dash" if dive else "attack")
			top = maxf(top, _over(l))
		if top > 0.0:
			top = maxf(top, _over(l))
			if _over(l) < top - 4.0:
				break
	return top


func _same(heights: Array, within: float) -> bool:
	return heights.max() - heights.min() <= within


func test_lines_same_input_same_height() -> void:
	await t.enter("washing_lines", 306, 108)
	var l := _line("Sheets")
	var held := []
	for from: float in [14.0, 40.0, 90.0, 170.0, 40.0]:
		held.append(snappedf(await _bounce(l, 316.0, from), 0.1))
	t.check("holding Jump always throws you equally high", _same(held, 1.5) and held[0] > 118.0 and held[0] < 128.0, held)
	var sharp := []
	for press: float in [0.07, 0.1, 0.13, 0.17]:
		sharp.append(snappedf(await _bounce(l, 316.0, 80.0, press), 0.1))
	t.check("pressing it at the lowest point throws you higher, and always equally high", _same(sharp, 1.5) and sharp[0] > held[0] + 25.0, sharp)
	var early: float = await _bounce(l, 316.0, 80.0, 0.0)
	var late: float = await _bounce(l, 316.0, 80.0, 0.24)
	t.check("too early or too late still counts as holding it", absf(early - held[0]) < 1.5 and absf(late - held[0]) < 1.5, [early, late])
	var stabs := []
	for from: float in [50.0, 90.0, 160.0]:
		stabs.append(snappedf(await _stab(l, 316.0, from), 0.1))
	stabs.append(snappedf(await _stab(l, 316.0, 200.0, true), 0.1))
	t.check("a down stab or a dive throws you highest of all, and always equally high", _same(stabs, 3.0) and stabs[0] > sharp[0] + 25.0, stabs)


## Every screen has its own number of steps a second. The bounce must not care.
func test_lines_same_height_on_every_screen() -> void:
	await t.enter("washing_lines", 306, 108)
	var held := []
	var sharp := []
	var was: int = t.game._steps
	for steps: int in [120, 144, 165, 240]:
		t.game._steps = steps
		await t.wait(0.1)
		held.append(snappedf(await _bounce(_line("Sheets"), 316.0, 60.0), 0.1))
		sharp.append(snappedf(await _bounce(_line("Sheets"), 316.0, 60.0, 0.12), 0.1))
	t.game._steps = was
	t.check("60, 144, 165 and 240 pictures a second bounce alike", _same(held, 2.0) and _same(sharp, 2.0), [held, sharp])


## Simply walking off a platform on the mast puts you on the next line.
func test_lines_walking_off_the_mast() -> void:
	await t.enter("washing_lines", 306, 108)
	for c: Array in [[58.0, "Work"], [-500.0, "Last"], [110.0, "Sheets"]]:
		Input.action_release("move_right")
		t.place(930.0 if c[0] != 110.0 else 380.0, c[0] - 1.0)
		await t.wait(0.3)
		Input.action_press("move_right")
		var landed := false
		for i in 90:
			await t.physics_frame
			landed = landed or _line(c[1])._mode != 0
		t.check("onto %s" % c[1], landed, t.duck.global_position)
	Input.action_release("move_right")


func test_lines_same_height_on_every_line() -> void:
	await t.enter("washing_lines", 306, 108)
	var all := []
	for n: String in ["Sheets", "Work", "Dog", "Children", "Shirts", "Top"]:
		var l := _line(n)
		for f: float in [0.14, 0.86]:
			all.append(snappedf(await _bounce(l, l.to.x * f, 24.0), 0.1))
	t.check("near a hook or far from it, on every line", _same(all, 3.5), all)


func test_lines_doing_nothing_dies_out() -> void:
	await t.enter("washing_lines", 306, 108)
	var l := _line("Sheets")
	await _drop(l, 316.0, 120.0)
	var peak := 0.0
	var landed := false
	for i in 300:
		await t.physics_frame
		landed = landed or l._mode != 0
		if landed:
			peak = maxf(peak, _over(l))
	t.check("without Jump it is only a small bounce", peak > 5.0 and peak < 24.0, peak)
	await t.wait(1.0)
	t.check("and then you stand on it", t.duck.is_on_floor() and l._mode == 3 and absf(_over(l) + 5.5) < 5.0, _over(l))
	var x: float = t.duck.global_position.x
	Input.action_press("move_left")
	await t.wait(0.6)
	Input.action_release("move_left")
	t.check("you can walk along it", x - t.duck.global_position.x > 40.0 and l._mode == 3, x - t.duck.global_position.x)
	t.duck.hp = 3
	Input.action_press("eat")
	await t.wait(1.0)
	Input.action_release("eat")
	t.check("and eat on it", t.duck.hp == 4, t.duck.hp)
	var from: float = _over(l)
	peak = -99.0
	Input.action_press("jump")
	for i in 60:
		await t.physics_frame
		peak = maxf(peak, _over(l))
	Input.action_release("jump")
	t.check("jumping off it is a normal jump", peak - from > 44.0 and peak - from < 62.0, peak - from)


func test_lines_down_slips_through() -> void:
	await t.enter("washing_lines", 306, 108)
	var l := _line("Children")
	await _drop(l, 80.0, 60.0)
	Input.action_press("aim_down")
	await t.wait(0.7)
	t.check("holding Down goes through while you fall", _over(l) < -30.0, _over(l))
	await _drop(l, 80.0, 6.0)
	await t.wait(1.2)
	t.check("standing on it", l._mode == 3)
	Input.action_press("aim_down")
	await t.wait(0.5)
	Input.action_release("aim_down")
	t.check("holding Down goes through from standing", _over(l) < -30.0, _over(l))
	var dog := _line("Dog")
	await t.wait(1.0)
	t.check("and the line below catches you once you let go", dog._mode != 0 or absf(_over(dog)) < 30.0, _over(dog))


## Two lines above each other: from the lower one through the upper one and back, without getting stuck.
func test_lines_never_trap_between_two() -> void:
	await t.enter("washing_lines", 306, 108)
	var low := _line("Children")
	var high := _line("Shirts")
	await _drop(low, 90.0, 20.0)
	Input.action_press("jump")
	var up := false
	for i in 360:
		await t.physics_frame
		up = up or high._mode != 0
	Input.action_release("jump")
	t.check("holding Jump takes you through the upper one and onto it", up)
	await _drop(high, 90.0, 4.0)
	await t.wait(1.0)
	Input.action_press("aim_down")
	await t.wait(0.35)
	Input.action_release("aim_down")
	var down := false
	for i in 120:
		await t.physics_frame
		down = down or low._mode != 0
	t.check("Down brings you back to the lower one", down, _over(low))
	# Squeeze the duck in between and see that both let it go.
	t.place(low.global_position.x + 60.0, low.global_position.y + low.rest_at(60.0) - 40.0)
	await t.wait(0.8)
	Input.action_press("jump")
	await t.wait(0.5)
	Input.action_release("jump")
	t.check("nothing holds it from above", low._mode == 0 or high._mode == 0)


func test_lines_dash_jump_and_umbrella_on_a_line() -> void:
	await t.enter("washing_lines", 306, 108)
	var l := _line("Sheets")
	await _drop(l, 200.0, 80.0)
	while l._mode == 0:
		await t.physics_frame
	await t.tap("dash", 0.05)
	Input.action_press("jump")
	var peak := 0.0
	for i in 90:
		await t.physics_frame
		peak = maxf(peak, _over(l))
	Input.action_release("jump")
	t.check("a dash along the line still ends in a throw", peak > 100.0, peak)
	await _drop(l, 300.0, 6.0)
	await t.wait(1.0)
	Input.action_press("umbrella")
	await t.wait(0.4)
	t.check("you can shield while you stand on it", t.duck.umbrella.is_shield() and l._mode == 3)
	Input.action_release("umbrella")
	await t.wait(0.3)
	t.duck.invuln = 0.0
	t.attack_from(Vector2.RIGHT)
	await t.wait(0.1)
	t.check("being hit throws you off it", l._mode == 0 or t.duck.state != t.duck.S.HURT)
	await t.wait(1.5)
	t.check("and it holds nobody that isn't there", (l._mode == 0) == (_over(l) < -12.0 or _over(l) > 1.0) or l._mode == 3, [l._mode, _over(l)])


func test_lines_old_rope_snaps_and_is_mended() -> void:
	await t.enter("washing_lines", 306, 108)
	var l := _line("Socks")
	var heights := []
	for i in 3:
		t.check("it still holds before bounce %d" % (i + 1), not l.snapped)
		heights.append(snappedf(await _bounce(l, 240.0, 30.0), 0.1))
	t.check("all of them as high as on a good line", _same(heights, 1.5) and heights[0] > 118.0, heights)
	t.check("then it snaps", l.snapped)
	await _drop(l, 240.0, 30.0)
	await t.wait(0.6)
	t.check("and holds nobody", _over(l) < -40.0, _over(l))
	var tip: Vector2 = l._halves[0].points[-1]
	t.check("a rope is left hanging", tip.y > l.global_position.y + 60.0, tip)
	t.place(316, -272)
	await t.wait(0.4)
	t.duck.food = 6
	t.press_event("aim_up")
	await t.wait(1.0)
	t.check("sleeping mends it", t.duck.state == t.duck.S.REST and not l.snapped)


## The way from the balcony to the window as a graph: every step has to work without an old rope.
func test_lines_way_through_without_old_ropes() -> void:
	await t.enter("washing_lines", 306, 108)
	for n: String in ["Socks", "Rotten"]:
		_line(n)._snap()
	t.check("no old rope on the way", not _line("Sheets").frayed and not _line("Work").frayed and not _line("Children").frayed and not _line("Shirts").frayed and not _line("Last").frayed)
	var steps := [["Sheets", 390.0, Vector2(896, 58)], ["Work", 396.0, Vector2(1424, -80)], ["Children", 66.0, Vector2(474, -412)], ["Shirts", 396.0, Vector2(880, -500)]]
	for s: Array in steps:
		await _drop(_line(s[0]), s[1], 30.0)
		Input.action_press("jump")
		var there := false
		var landed := false
		for i in 480:
			await t.physics_frame
			landed = landed or _line(s[0])._mode != 0
			var dx: float = s[2].x - t.duck.global_position.x
			Input.action_release("move_left" if dx > 0.0 else "move_right")
			if absf(dx) > 5.0 and landed and _line(s[0])._mode == 0:
				Input.action_press("move_right" if dx > 0.0 else "move_left")
			else:
				Input.action_release("move_right")
				Input.action_release("move_left")
			if absf(dx) < 34.0 and absf(s[2].y - t.duck.global_position.y) < 14.0 and (t.duck.is_on_floor() or _line("Shirts")._mode != 0):
				there = true
				break
		t.check("from %s to %s with Jump held" % [s[0], s[2]], there, t.duck.global_position)


## The top line is a secret. The old rope is the easy way up, and there is one without it.
func test_lines_top_line_can_be_reached() -> void:
	await t.enter("washing_lines", 306, 108)
	var top := _line("Top")
	await _drop(_line("Rotten"), 380.0, 30.0)
	Input.action_press("jump")
	var there := false
	for i in 300:
		await t.physics_frame
		there = there or top._mode != 0
	t.check("from the old rope with Jump held", there)
	_line("Rotten")._snap()
	there = false
	var highest: float = await _stab(_line("Last"), 30.0, 80.0)
	Input.action_press("aim_down")
	Input.action_press("umbrella")
	for i in 200:
		await t.physics_frame
		highest = maxf(highest, _over(_line("Last")))
		there = there or top._mode != 0
		if i == 24:
			Input.action_release("umbrella")
			Input.action_release("aim_down")
	t.check("without it: a down stab, and a bloom jump at the top", there, highest)


func _glide(from: Vector2, gust: String, way: String, until: float) -> Vector2:
	for a: String in ACTIONS:
		Input.action_release(a)
	t.place(from.x, from.y)
	var g: Node2D = t.room.get_node(gust)
	g._clock = g.breath.x + g.breath.y - 0.3
	Input.action_press("jump")
	Input.action_press(way)
	await t.wait(0.34)
	Input.action_release("jump")
	Input.action_press("umbrella")
	for i in 900:
		await t.physics_frame
		if (t.duck.global_position.x - until) * (1.0 if way == "move_right" else -1.0) > 0.0 or t.duck.is_on_floor() or t.duck.global_position.y > 200.0:
			break
	return t.duck.global_position


func test_lines_gust_carries_you_across() -> void:
	await t.enter("washing_lines", 306, 108)
	var at: Vector2 = await _glide(Vector2(1410, -272), "Gust", "move_left", 396.0)
	t.check("from the right block to the nest", at.x < 400.0 and at.y < -272.0, at)
	Input.action_release("umbrella")
	Input.action_release("move_left")
	at = await _glide(Vector2(1010, -583), "Gust2", "move_right", 1420.0)
	t.check("from the last line to the window", at.x > 1395.0 and at.y < -510.0, at)
	var g: Node2D = t.room.get_node("Gust")
	g._clock = g.breath.x + g.breath.y - 0.5
	await t.wait(0.02)
	t.check("the washing moves before you feel it", g.seen_at(Vector2(1300, -300)).length() > 60.0 and g.wind_at(Vector2(900, -300)).length() < 1.0, g.seen_at(Vector2(1300, -300)))


func test_lines_warm_air_brings_you_back() -> void:
	await t.enter("washing_lines", 306, 108)
	for c: Array in [[620.0, 150.0], [900.0, 62.0]]:
		t.place(c[0], 298)
		await t.wait(0.2)
		Input.action_press("jump")
		await t.wait(0.1)
		Input.action_press("umbrella")
		Input.action_release("jump")
		var top := 400.0
		for i in 700:
			await t.physics_frame
			top = minf(top, t.duck.global_position.y)
			if top < c[1] - 8.0:
				break
		Input.action_release("umbrella")
		await t.wait(1.6)
		t.check("the air at %d takes you back up" % c[0], t.duck.global_position.y < c[1] + 6.0, [top, t.duck.global_position])


## The half-grown duck is taller. It has to fit everywhere.
func test_lines_the_grown_duck_too() -> void:
	await t.enter("washing_lines", 306, 108)
	t.duck.grown = true
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 21)
	t.duck.get_node("Shape").shape = box
	t.duck.get_node("Shape").position.y = -10.5
	var l := _line("Sheets")
	var a: float = await _bounce(l, 316.0, 60.0)
	var b: float = await _bounce(l, 316.0, 60.0, 0.12)
	var c: float = await _stab(l, 316.0, 90.0)
	t.check("it is thrown just as high", a > 118.0 and a < 128.0 and b > 148.0 and c > 180.0, [a, b, c])
	await _drop(l, 316.0, 20.0)
	await t.wait(1.2)
	t.check("and stands on the line", l._mode == 3 and t.duck.is_on_floor())


## Random buttons for a while, from many places. The duck must stay in the room and never hang on a line that isn't there.
func test_lines_random_buttons() -> void:
	await t.enter("washing_lines", 306, 108, true)
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var b: Rect2 = t.room.bounds
	var bad := 0
	var stuck := 0
	for round_no in 14:
		t.duck.hp = 5
		t.duck.food = 5
		t.place(r.randf_range(60, 1740), r.randf_range(-800, 200))
		if t.duck.state == t.duck.S.DEAD:
			t.duck.go(t.duck.S.FREE)
		for i in 26:
			var a: String = ACTIONS[r.randi() % ACTIONS.size()]
			if r.randf() < 0.62:
				Input.action_press(a)
			else:
				Input.action_release(a)
			t.duck.hp = maxi(t.duck.hp, 3)
			await t.wait(0.09)
			var at: Vector2 = t.duck.global_position
			if not b.grow(60.0).has_point(at) or is_nan(at.x) or at.y > 310.0:
				bad += 1
		for a: String in ACTIONS:
			Input.action_release(a)
		await t.wait(0.5)
		var holding := 0
		for l in t.get_nodes_in_group("washing_lines"):
			holding += int(l._mode != 0)
			for u: float in l._u:
				if is_nan(u) or absf(u) > 160.0:
					bad += 1
		if holding > 1:
			stuck += 1
	t.check("random buttons never break the room", bad == 0, bad)
	t.check("only one line ever holds the duck", stuck == 0, stuck)


## Wherever you end up in the courtyard, you can walk to warm air.
func test_lines_no_place_to_get_stuck() -> void:
	await t.enter("washing_lines", 306, 108)
	for x: float in [30.0, 400.0, 1100.0, 1380.0, 1760.0]:
		for a: String in ACTIONS:
			Input.action_release(a)
		t.place(x, 297)
		var goal := 620.0 if x < 760.0 else 900.0
		Input.action_press("move_right" if goal > x else "move_left")
		var ok := false
		for i in 1400:
			await t.physics_frame
			if absf(t.duck.global_position.x - goal) < 6.0:
				ok = true
				break
		t.check("from %d you can walk to the warm air" % x, ok, t.duck.global_position)
