extends RefCounted
## The heron's neck is a chain that never tears, stretches or folds over, whatever its head does.

var t: SceneTree


## How evenly the bones are laid, the sharpest bend, how far the ends are off, and how long it all is.
func _measure(state: PackedFloat32Array, from: Vector2, to: Vector2) -> Dictionary:
	var p := HeronNeck.line(state, from, to)
	var shortest := INF
	var longest := 0.0
	var bend := 0.0
	var all := 0.0
	var sound := true
	for i in p.size():
		sound = sound and p[i].is_finite()
		if i == 0:
			continue
		var l := p[i].distance_to(p[i - 1])
		shortest = minf(shortest, l)
		longest = maxf(longest, l)
		all += l
		if i > 1 and l > 0.01:
			bend = maxf(bend, absf((p[i - 1] - p[i - 2]).angle_to(p[i] - p[i - 1])))
	return {"even": longest - shortest, "bend": bend, "off": maxf(p[0].distance_to(from), p[p.size() - 1].distance_to(to)), "length": all, "sound": sound, "side": absf(state[9]) >= 1.0}


func test_heron_neck_holds_together() -> void:
	for dt: float in [1.0 / 30.0, 1.0 / 60.0, 1.0 / 120.0, 1.0 / 240.0]:
		seed(int(1.0 / dt))
		var from := Vector2(0, 0)
		var to := Vector2(9, -37)
		var speed := Vector2.ZERO
		var goal := to
		var side := 1.0
		var lean := 0.0
		var look := 0.2
		var coil := 0.0
		var s := HeronNeck.settle(from, to, side, lean, look)
		var worst := {"even": 0.0, "bend": 0.0, "off": 0.0, "length": 0.0}
		var sound := true
		var jumps := 0
		var steps := 0
		var was := HeronNeck.line(s, from, to)
		for i in int(20.0 / dt):
			if randf() < dt * 3.0:  # Anywhere the head can be: in front, on its back, under its breast, all the way out.
				lean = randf_range(-0.45, 0.5)
				look = randf_range(-PI, PI)
				coil = [0.0, 0.0, 1.0, -1.0].pick_random()
				if randf() < 0.3:
					side = -side
				goal = Vector2.from_angle(randf_range(-2.4, 1.9)) * randf_range(0.0, 68.0)
				goal.x = maxf(goal.x, -20.0) * side
			for k in 8:  # The same spring as its head.
				speed += ((goal - to) * 190.0 - speed * 17.0) * dt / 8.0
				to += speed * dt / 8.0
			to = to.limit_length(69.0)
			s = HeronNeck.step(s, dt, from, to, side, lean, look, coil)
			var m := _measure(s, from, to)
			sound = sound and m.sound
			for key: String in worst:
				if m.side or key in ["off", "length"]:
					worst[key] = maxf(worst[key], m[key])
			var now := HeronNeck.line(s, from, to)
			var jump := 0.0
			for k in now.size():
				jump = maxf(jump, now[k].distance_to(was[k]) - speed.length() * dt * 1.6)
			was = now
			steps += 1
			jumps += int(jump > 5.0)
		var at := "at %d steps a second" % roundi(1.0 / dt)
		t.check("every point is a real one " + at, sound)
		t.check("both ends are held " + at, worst.off < 0.3, worst.off)
		t.check("all bones are the same length " + at, worst.even < 0.8, worst.even)
		t.check("it is never longer than it is " + at, worst.length < HeronNeck.LENGTH + 0.5, worst.length)
		t.check("no joint bends too far " + at, worst.bend < HeronNeck.BEND * 1.25, worst.bend)
		t.check("and it moves instead of jumping " + at, jumps < steps * 0.012, [jumps, steps])


## The real one, through everything it can do.
func test_heron_neck_in_every_state() -> void:
	for side: float in [-1.0, 1.0]:
		await t._fresh()
		var h: Heron = t.heron
		h.wake()
		h.stage = null
		t.duck.invuln = 9999.0
		var worst := {"even": 0.0, "bend": 0.0, "off": 0.0}
		var steps := 0
		var odd := 0  ## Steps in which it is stretched or bent a little more than it should be.
		var seen := {}
		var sound := true
		for s: int in [h.S.WALK, h.S.PECK, h.S.TRIPLE, h.S.SWEEP, h.S.GUST, h.S.LEAP, h.S.HOP, h.S.REEL, h.S.STAGGER, h.S.CAUGHT, h.S.RAGE, h.S.LEAVE]:
			h.hp = Heron.MAX_HP
			t.duck.hp = 5
			t.place(h.global_position.x + side * randf_range(35.0, 150.0), 298)
			h._go(s as Heron.S)
			h._rest = 1.0
			for i in 90:
				await t.physics_frame
				if h.state == h.S.GONE or (h.state == h.S.LEAP and h.phase == 2):  # High above the picture it can't be seen.
					continue
				var m := _measure(h._bend, h._neck_from(), h._skull())
				seen[h.state] = true
				sound = sound and m.sound and h._head.is_finite()
				worst.off = maxf(worst.off, m.off)
				steps += 1
				if m.side:
					worst.even = maxf(worst.even, m.even)
					worst.bend = maxf(worst.bend, m.bend)
					odd += int(m.even > 0.5 or m.bend > HeronNeck.BEND * 1.05)
		var way := " facing left" if side < 0.0 else " facing right"
		t.check("it went through all of them" + way, seen.size() >= 12, seen.size())
		t.check("the neck meets its breast and its skull" + way, sound and worst.off < 0.3, worst.off)
		t.check("the bones stay as they are, but for a blink inside a strike" + way, odd < steps * 0.01, [odd, steps])
		t.check("and even then nothing tears" + way, worst.even < 2.5 and worst.bend < 1.6, [worst.even, worst.bend])


func test_heron_strikes_where_it_aims() -> void:
	await t._fresh()
	var h: Heron = t.heron
	h.wake()
	h.stage = null
	t.duck.invuln = 9999.0
	for gap: float in [40.0, 70.0, 95.0]:
		t.place(h.global_position.x - gap, 298)
		h.attack(h.S.PECK)
		var steps := 0
		while h.phase < 2 and steps < 200:
			await t.physics_frame
			steps += 1
		t.check("the beak lands where it aimed, %d away" % gap, h.beak_tip().distance_to(h._strike_to) < 0.1, h.beak_tip().distance_to(h._strike_to))
		var p := HeronNeck.line(h._bend, h._neck_from(), h._skull())
		var out := 0.0
		for q in p:
			out = maxf(out, Geometry2D.get_closest_point_to_segment(q, p[0], p[p.size() - 1]).distance_to(q))
		t.check("and the neck is as straight as a spear", out < 7.0, out)
		h._go(h.S.WALK)
		h._rest = 99.0
		await t.wait(1.0)


func test_heron_head_waits_while_it_walks() -> void:
	await t._fresh()
	var h: Heron = t.heron
	h.wake()
	h.stage = null
	h._rest = 999.0
	h.global_position.x = 1420.0
	t.place(1020, 298)
	await t.wait(0.8)
	var slow := INF
	var fast := 0.0
	var high := -INF
	var low := INF
	var was: float = h._head.x
	for i in 90:
		await t.physics_frame
		var v: float = absf(h._head.x - was) / h.get_physics_process_delta_time()
		was = h._head.x
		slow = minf(slow, v)
		fast = maxf(fast, v)
		high = maxf(high, h._head.y)
		low = minf(low, h._head.y)
	t.check("its head stands still for a moment", slow < 12.0, slow)
	t.check("and then goes ahead of its body", fast > absf(h.vx) * 2.0, [fast, h.vx])
	t.check("always at the same height", high - low < 5.0, high - low)


func test_heron_turns_head_first() -> void:
	await t._fresh()
	var h: Heron = t.heron
	h.wake()
	h.stage = null
	h._rest = 999.0
	t.place(h.global_position.x - 85.0, 298)
	await t.wait(0.8)
	t.place(h.global_position.x + 85.0, 298)
	var head := -1.0
	var body := -1.0
	var time := 0.0
	while time < 1.0 and (head < 0.0 or body < 0.0):
		await t.physics_frame
		time += h.get_physics_process_delta_time()
		if head < 0.0 and h._head.x > h.hip().x:
			head = time
		if body < 0.0 and h._turn >= 1.0:
			body = time
	t.check("the head goes round first", head > 0.0 and head < body, [head, body])
	t.check("and the body is there before it can strike", body < 0.45, body)
