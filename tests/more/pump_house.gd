extends RefCounted
## The pump house: the machine can be climbed, its valves stay open, nothing in it is a trap, and the siren stays outside.

var t: SceneTree


func _in(x: float, y: float) -> void:
	SirenClock.rest()
	SirenClock.wait = 9999.0
	await t.enter("pump_house", x, y)


func _none() -> void:
	for a: String in t.ACTIONS:
		Input.action_release(a)
	SirenClock.rest()


func _dir(x: float) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	if absf(x) > 4.0:
		Input.action_press("move_right" if x > 0.0 else "move_left")


## One jump onto something that may move. to() says where it is.
func _hop(to: Callable) -> bool:
	Input.action_press("jump")
	var n := 0.0
	while n < 1.1 and not (t.duck.is_on_floor() and n > 0.2):
		_dir(to.call().x - t.duck.global_position.x)
		await t.physics_frame
		n += 1.0 / 120.0
		if n > 0.3:
			Input.action_release("jump")
	Input.action_release("jump")
	_dir(0.0)
	await t.wait(0.05)
	return absf(t.duck.global_position.y - to.call().y) < 6.0


func test_pump_house_steps_can_be_climbed() -> void:
	await _in(545, 298)
	for p: Vector2 in [Vector2(580, 284), Vector2(592, 242), Vector2(600, 202)]:
		t.check("up the first pump, step %d" % p.y, await _hop(func() -> Vector2: return p), t.duck.global_position)
	await _in(280, 298)
	for p: Vector2 in [Vector2(306, 270), Vector2(350, 238), Vector2(370, 204), Vector2(380, 175)]:
		t.check("up to the window, step %d" % p.y, await _hop(func() -> Vector2: return p), t.duck.global_position)
	_none()


func test_pump_house_pistons_and_wheel_carry_you() -> void:
	await _in(757, 200)
	var e: Node2D = t.room.get_node("Engine")
	var tables: Array = [0, 1].map(func(i: int) -> Callable: return func() -> Vector2: return e.global_position + Vector2(e.PISTONS[i].x, e.table_y(i)))
	t.place(tables[0].call().x, tables[0].call().y - 1.0)
	await t.wait(0.1)
	var apart := 0.0
	var low := 0.0
	var high := 999.0
	for i in 720:
		await t.physics_frame
		apart = maxf(apart, absf(t.duck.global_position.y - tables[0].call().y))
		low = maxf(low, t.duck.global_position.y)
		high = minf(high, t.duck.global_position.y)
	t.check("a piston lifts the duck", low - high > 44.0, low - high)
	t.check("and never drops it", apart < 3.0, apart)
	var near := 999.0
	for i in 900:
		await t.physics_frame
		near = minf(near, tables[0].call().y - tables[1].call().y)
		if near > -44.0 and absf(tables[0].call().y - tables[1].call().y) < 30.0:
			break
	t.check("from one to the other", await _hop(tables[1]), [t.duck.global_position, tables[1].call()])
	# Round on the wheel.
	var tread := func() -> Vector2: return e.global_position + e.tread_at(0)
	while tread.call().x > 850.0 or tread.call().y > 150.0:
		await t.physics_frame
	t.place(tread.call().x, tread.call().y - 1.0)
	apart = 0.0
	for i in 1100:
		await t.physics_frame
		apart = maxf(apart, t.duck.global_position.distance_to(tread.call()))
		if tread.call().x > 900.0:
			break
	t.check("the wheel takes it over the top", t.duck.global_position.x > 890.0 and apart < 7.0, [t.duck.global_position, apart])
	_none()


func test_pump_house_steam_lifts_to_the_gallery() -> void:
	await _in(1006, 120)
	var steam: Node2D = t.room.get_node("Steam")
	t.check("no steam before the valve is open", steam.wind_at(Vector2(1120, 200)) == Vector2.ZERO)
	await t.press_event("aim_up")
	await t.wait(1.2)
	t.check("Up turns the valve", t.game.done.has("pump_steam") and steam.strength > 0.5, steam.strength)
	t.place(1120, 280)
	var top := 999.0
	Input.action_press("umbrella")
	for i in 900:
		await t.physics_frame
		top = minf(top, t.duck.global_position.y)
		if top < 62.0:
			break
	t.check("from the floor up past the gallery", top < 62.0, top)
	Input.action_press("move_right")
	for i in 360:
		await t.physics_frame
		if t.duck.on_floor:
			break
	Input.action_release("umbrella")
	Input.action_release("move_right")
	t.check("and onto it", absf(t.duck.global_position.y - 74.0) < 3.0, t.duck.global_position)
	_none()


func test_pump_house_valves_can_be_hit_and_stay_open() -> void:
	await _in(1220, 72)
	t.duck.face(1)
	for i in 14:
		if t.game.done.has("ponds_low"):
			break
		await t.tap("attack")
		await t.wait(0.5)
	t.check("hitting the wheel opens the sluice", t.game.done.has("ponds_low"), t.duck.global_position)
	await t.wait(1.2)
	t.check("the camera shows you the ponds", t.room._wanted().x < 420.0, t.room._wanted())
	await t.wait(5.5)
	t.check("and comes back", t.room._wanted().x > 900.0, t.room._wanted())
	t.game.done.clear()
	await _in(100, 298)
	t.check("a new game starts with it shut", t.room.get_node("Valve2").turned == 0.0)
	t.game.done["ponds_low"] = true
	await _in(100, 298)
	t.check("once open it stays open", t.room.get_node("Valve2").turned == 1.0 and not t.room.get_node("Valve2").in_reach(Vector2(1244, 74)))
	_none()


func test_pump_house_is_never_a_trap() -> void:
	await _in(1200, 298)
	Input.action_press("move_left")
	for i in 1800:
		await t.physics_frame
		if t.duck.global_position.x < 70.0:
			break
	t.check("along the floor from one end to the other", t.duck.global_position.x < 70.0, t.duck.global_position)
	_none()
	await _in(1290, 72)
	Input.action_press("move_left")
	for i in 1200:
		await t.physics_frame
		if t.duck.on_floor and t.duck.global_position.y > 298.0:
			break
	t.check("and down from the gallery", t.duck.global_position.y > 298.0 and t.duck.hp == 5, t.duck.global_position)
	_none()


func test_pump_house_keeps_the_siren_outside() -> void:
	await _in(380, 173)
	SirenClock.event = SwampRoom.RAIN
	SirenClock.t = 6.0
	t.room._begin()
	await t.wait(3.0)
	t.check("dry behind the window", t.duck.food == 6 and t.duck.hp == 5 and not t.duck.rained_on, t.duck.food)
	t.check("but there it rains", t.room.sky != null and t.room.sky.visible and t.room.sky._rain[0].visible)
	_none()


func test_pump_house_chain_calls_the_siren() -> void:
	await _in(244, 298)
	var chain: Node2D = t.room.get_node("Chain")
	t.check("nobody knows yet what it is for", not chain.in_reach(t.duck.global_position))
	t.game.done["heard_siren"] = true
	t.check("later you do", chain.in_reach(t.duck.global_position))
	await t.press_event("aim_up")
	await t.wait(0.3)
	t.check("one pull, and it sounds", t.room.event == SwampRoom.WARNING, t.room.event)
	SirenClock.rest(false)
	t.room._begin()
	chain.use()
	await t.wait(0.2)
	t.check("but not again right away", t.room.event == SwampRoom.CALM, t.room.event)
	_none()


func test_pump_house_random_buttons_never_break_it() -> void:
	var luck := RandomNumberGenerator.new()
	for round in 3:
		luck.seed = 70 + round
		await _in([600.0, 1000.0, 1240.0][round], [200.0, 120.0, 72.0][round])
		if round == 1:
			t.game.done["pump_steam"] = true
		for i in 170:
			var a: String = t.ACTIONS[luck.randi() % t.ACTIONS.size()]
			if luck.randf() < 0.55:
				Input.action_press(a)
			else:
				Input.action_release(a)
			t.duck.hp = 5
			await t.wait(0.06)
			if t.current_scene != t.room:
				break
		_none()
		if not is_instance_valid(t.room) or t.current_scene != t.room:  # It went out through the door, which is fine.
			t.room = t.current_scene
			t.duck = t.room.duck
			continue
		var p: Vector2 = t.duck.global_position
		t.check("still inside after round %d" % round, p.x > -2.0 and p.x < 1302.0 and p.y > -40.0 and p.y < 302.0, p)
