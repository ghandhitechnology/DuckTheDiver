extends RefCounted
## The Good Boy and The Last Stop: every attack warns you and has an answer, only the buckle counts,
## he knows the umbrella, and the way he goes home.

const L := 1290.0  ## Where the arena starts.

var t: SceneTree
var dog: Node2D


func _fight(x: float, dog_x := 1660.0) -> void:
	t.game._seen["met good_boy"] = true  # Not the first time, so his entrance is short.
	await t.enter("last_stop", x, 298)
	dog = t.room.boss
	dog.wake()
	dog._go(dog.S.WALK)
	dog._rest = 99.0
	dog.dir = -1 if x < dog_x else 1
	dog.global_position.x = dog_x
	dog.body.dir = dog.dir
	dog.body.settle("stand")
	t.place(x, 298)
	t.duck.face(1 if x < dog_x else -1)
	await t.wait(0.1)


func _name(s: int) -> String:
	return dog.S.keys()[s].to_lower()


# --------------------------------------------------------------------------- attacks

func test_good_boy_warns_before_everything() -> void:
	var S: Dictionary = GoodBoy.S
	for a: int in [S.BOUND, S.FETCH, S.SHAKE, S.DIG, S.HOWL, S.RUN, S.TOTTER]:
		await _fight(1560.0 if a != S.RUN else 1760.0, 1660.0 if a != S.RUN else 1500.0)
		if a == S.RUN:
			dog.hope = true
		if a == S.TOTTER:
			t.place(1660, 298)
			dog._totter()
		else:
			dog.attack(a)
		var told := -1.0
		var hurt := -1.0
		var clock := 0.0
		while clock < 5.0 and hurt < 0.0:
			await t.physics_frame
			clock += 1.0 / Engine.physics_ticks_per_second
			if dog._told and told < 0.0:
				told = clock
			if t.duck.hp < 5:
				hurt = clock
		t.check("%s costs an egg if you ignore it" % _name(a), t.duck.hp == 4, t.duck.hp)
		t.check("%s warns you in good time" % _name(a), told > 0.0 and hurt - told >= 0.24, snappedf(hurt - told, 0.01))


func test_good_boy_bound_can_be_answered() -> void:
	for answer: String in ["parry", "block", "dash", "roof"]:
		await _fight(1560.0)
		if answer == "roof":
			t.place(1660, 180)
			dog.global_position.x = 1700.0
			await t.wait(0.3)
		dog.attack(dog.S.BOUND)
		var was: float = dog.poise
		var done := false
		for i in 400:
			await t.physics_frame
			var gap: float = (t.duck.global_position.x - (dog.global_position.x + dog.dir * 50.0)) * dog.dir
			if dog.phase == 0 and answer == "block" and dog.t > 0.4:
				Input.action_press("umbrella")
			if dog.phase == 1 and not done and gap < 50.0:
				done = true
				if answer == "parry":
					Input.action_press("umbrella")
				elif answer == "dash":
					t.duck.face(-dog.dir)
					Input.action_press("dash")
			if dog.state != dog.S.BOUND:
				break
		t.check("a bound: %s keeps you safe" % answer, t.duck.hp == 5, t.duck.hp)
		if answer == "parry":
			t.check("and a parry shakes him", dog.poise < was - 25.0, was - dog.poise)
		for a: String in t.ACTIONS:
			Input.action_release(a)


func test_good_boy_shake_and_howl_stop_at_the_umbrella() -> void:
	for a: int in [GoodBoy.S.SHAKE, GoodBoy.S.HOWL]:
		await _fight(1580.0)
		dog.attack(a)
		for i in 700:
			await t.physics_frame
			if dog._told:
				Input.action_press("umbrella")
			if dog.state != a:
				break
		t.check("an open umbrella stops the %s" % _name(a), t.duck.hp == 5 and not t.duck.umbrella.flipped, [t.duck.hp, t.duck.umbrella.stress])
		Input.action_release("umbrella")


func test_good_boy_howl_can_be_jumped() -> void:
	await _fight(1520.0)
	dog.attack(dog.S.HOWL)
	for i in 700:
		await t.physics_frame
		for r: Dictionary in dog._rings:
			var gap: float = (t.duck.global_position.x - r.x) * r.way
			if r.low and gap > 0.0 and gap < 42.0 and t.duck.on_floor:
				Input.action_press("jump")
		if not t.duck.on_floor and t.duck.velocity.y > 0.0:
			Input.action_release("jump")
		if dog.state != dog.S.HOWL and dog._rings.is_empty():
			break
	t.check("jump the low rings, stay under the high one", t.duck.hp == 5, t.duck.hp)


func test_good_boy_catches_what_you_send_back() -> void:
	for answer: String in ["parry", "swing"]:
		await _fight(1470.0)
		dog.attack(dog.S.FETCH)
		var joy := false
		for i in 900:
			await t.physics_frame
			var tyre: Node2D = dog._tyre
			if is_instance_valid(tyre) and tyre.mode == StopTyre.M.THROWN and tyre.global_position.distance_to(t.duck.center()) < 62.0:
				t.duck.face(1 if tyre.global_position.x > t.duck.global_position.x else -1)
				Input.action_press("umbrella" if answer == "parry" else "attack")
			if dog.state == dog.S.HAPPY:
				joy = true
				break
		for a: String in t.ACTIONS:
			Input.action_release(a)
		t.check("a tyre sent back with a %s makes him happy" % answer, joy and t.duck.hp == 5, [joy, t.duck.hp])
		var was: float = dog.t
		await t.wait(1.0)
		t.check("and he forgets the fight for a moment", dog.state == dog.S.HAPPY and dog.t > was, dog.t)


func test_good_boy_rubble_blows_away() -> void:
	await _fight(1580.0)
	dog.attack(dog.S.DIG)
	var blown := 0
	for i in 500:
		await t.physics_frame
		for s: Dictionary in dog._rubble:
			if s.p.distance_to(t.duck.center()) < 64.0 and not s.blown:
				Input.action_press("umbrella")
			if s.blown:
				blown += 1
		if dog.state != dog.S.DIG:
			break
	t.check("opening the umbrella blows rubble away", blown > 0 and t.duck.hp == 5, [blown, t.duck.hp])


func test_good_boy_run_follows_the_lights() -> void:
	await _fight(1330.0, 1500.0)
	dog.hope = true
	dog.attack(dog.S.RUN)
	var right := true
	var seen := 0
	var was := -1
	for i in 1800:
		await t.physics_frame
		t.duck.hp = 5
		if dog.state != dog.S.RUN:
			break
		if dog.phase == 1 and was != 1:
			seen += 1
			right = right and dog._bus.on and dog._bus.power > 0.9 and signf(dog._bus.door().x - dog.global_position.x) == dog.dir
		was = dog.phase
	t.check("he only ever runs to a lit bus", right and seen >= 2, [right, seen])
	t.check("and the lights are out when he is done", t.get_nodes_in_group("stop_bus").all(func(b): return not b.on))


func test_good_boy_roofs_can_be_climbed() -> void:
	await t.enter("last_stop", 1567, 298)
	dog = t.room.boss
	dog.set_physics_process(false)
	for high: float in [262.0, 222.0, 185.0]:
		Input.action_press("jump")
		await t.wait(0.3)
		Input.action_release("jump")
		await t.wait(0.5)
		t.check("the ladder: a step at %d" % high, absf(t.duck.global_position.y - high) < 3.0, t.duck.global_position.y)


# --------------------------------------------------------------------------- the collar

func test_good_boy_only_the_buckle_counts() -> void:
	await _fight(1610.0)
	var was: float = dog.poise
	for i in 12:
		await t.tap("attack", 0.03)
		await t.wait(0.12)
	t.check("hits on his body cost him balance", dog.poise < was - 8.0, was - dog.poise)
	t.check("but no health", dog.hp == dog.MAX_HP, dog.hp)
	dog._lose_balance(999.0)
	t.check("without balance his legs give way", dog.state == dog.S.TOTTER)
	t.place(1450, 298)
	await t.wait(1.4)
	t.check("he lies down", dog.state == dog.S.DOWN)
	t.place(dog.weak_point().x + dog.dir * 30.0, 298)
	t.duck.face(-dog.dir)
	for i in 40:
		await t.tap("attack", 0.03)
		await t.wait(0.1)
		if dog.body.stage > 0:
			break
	t.check("hits on the buckle break one stage of the collar", dog.body.stage == 1 and absf(dog.hp - 200.0) < 0.1, [dog.body.stage, dog.hp])
	t.check("lying next to him is safe", t.duck.hp == 5, t.duck.hp)
	await t.wait(4.0)
	t.check("then it starts to rain", dog.storm() == 1.0)


func test_good_boy_knows_the_umbrella() -> void:
	await _fight(1540.0)
	var long: Array[float] = []
	for i in 7:
		Input.action_press("umbrella")
		await t.wait(0.12)
		long.append(dog._stop_for if dog._stop_for > 0.0 else 0.0)
		await t.wait(1.2)
		Input.action_release("umbrella")
		await t.wait(1.7)
		dog._rest = 99.0
	t.check("he stops for about a second the first time", long[0] > 0.8, long)
	var less := true
	for i in 6:
		less = less and long[i + 1] <= long[i] + 0.02
	t.check("less every time, down to nothing", less and long[6] <= 0.0 and long[2] < long[0] - 0.3, long)
	await _fight(1540.0)
	dog.attack(dog.S.HOWL)
	while not dog._told:
		await t.physics_frame
	Input.action_press("umbrella")
	await t.wait(0.2)
	t.check("never once he has warned you", dog._stop_for <= 0.0, dog._stop_for)


func test_good_boy_touch_is_gentle() -> void:
	await _fight(1660.0)
	await t.wait(1.0)
	t.check("standing under him is safe", t.duck.hp == 5, t.duck.hp)
	dog._lose_balance(999.0)
	await t.wait(0.4)
	t.place(1450, 298)
	await t.wait(1.0)
	t.place(1660, 298)
	await t.wait(0.6)
	t.check("so is touching him when he is down", t.duck.hp == 5, t.duck.hp)


func test_good_boy_rests_when_you_die() -> void:
	t.game._seen["met good_boy"] = true
	await t.enter("last_stop", 1430, 298)
	t.duck.respawn_at = Vector2(768, 298)
	dog = t.room.boss
	await t.wait(0.4)
	t.check("he wakes when you come close", dog.awake())
	await t.wait(0.2)
	t.check("and the way back closes", not t.room.wall_shape.disabled and not t.room._far_wall.disabled)
	dog.hp = 120.0
	dog.hope = true
	t.duck.hp = 1
	t.duck.invuln = 0.0
	t.duck.receive({"dir": Vector2.LEFT, "damage": 1, "force": 1.0, "strain": 0.3, "at": t.duck.center()})
	await t.wait(5.0)
	var fresh: Node2D = t.room.boss
	t.check("a fresh dog sits where he was told to", fresh != dog and fresh.hp == fresh.MAX_HP and not fresh.awake() and fresh.body.stage == 0)
	t.check("and the way is open again", t.room.wall_shape.disabled and t.room._far_wall.disabled)
	t.check("and it is dry", t.room._storm < 0.05 or t.room.boss.storm() == 0.0, t.room._storm)


# --------------------------------------------------------------------------- going home

func test_good_boy_goes_home() -> void:
	await _fight(1700.0)
	var won := [0]
	dog.beaten.connect(func() -> void: won[0] += 1)
	dog.hope = true
	dog.body.stage = 2
	dog.hp = 100.0
	dog._lose_balance(999.0)
	t.place(1450, 298)
	await t.wait(1.5)
	dog._break()
	await t.wait(3.5)
	t.check("nobody has to hit him again", not dog.active() and dog.hp == 0.0 and won[0] == 0)
	t.place(dog.weak_point().x - 26.0, 298)
	await t.wait(0.2)
	t.press_event("aim_up")
	await t.wait(0.1)
	Input.action_press("move_left")
	for i in 900:
		await t.physics_frame
		if dog.body.stage == 4:
			break
	Input.action_release("move_left")
	t.check("the tug pulls the collar off", dog.body.stage == 4 and won[0] == 1, [dog.body.stage, won[0]])
	t.check("he waits in the rain", dog.storm() == 1.0 and t.game.done.has("good_boy"))
	await t.wait(5.0)
	t.check("and still waits. You can't leave him there", dog.state == dog.S.BARE and not t.room.wall_shape.disabled)
	t.check("the duck knows the tug", t.duck.knows_tug)
	t.place(dog.body.head().x, 298)
	Input.action_press("umbrella")
	await t.wait(7.5)
	Input.action_release("umbrella")
	t.check("under her umbrella the rain stops", dog.storm() == 0.0 and dog.hears(), [dog.state, dog._cover])
	await t.wait(8.0)
	t.check("he gets up and the way is open", dog.state >= dog.S.HOME and t.room.wall_shape.disabled, dog.state)
	for i in 6000:
		await t.physics_frame
		if dog.state == dog.S.GONE:
			break
	t.check("he walks out of the room", dog.state == dog.S.GONE and dog.global_position.x < 0.0, dog.global_position.x)
	t.check("and it happened once", won[0] == 1, won[0])
	var back: bool = await t.through("Yard", "playground")
	t.check("the door back works", back)
	await t.enter("last_stop", 1400, 298)
	t.check("he isn't there any more", t.room.boss == null)
	t.check("only the collar is", t.room.get_children().any(func(c): return c is StopCollar))


func test_good_boy_sleeps_at_home() -> void:
	await t.enter("last_stop", 300, 298)
	for flip: bool in [false, true]:
		var asleep := GoodBoyAsleep.new()
		asleep.flip = flip
		asleep.position = Vector2(300, 300)
		t.room.add_child(asleep)
		await t.wait(2.0)
		var head: Vector2 = asleep._body.head() - Vector2(300, 300)
		t.check("his head is on the %s" % ("left" if flip else "right"), signf(head.x) == (-1.0 if flip else 1.0) and head.y > -60.0, head)
		asleep.free()


func test_good_boy_random_buttons() -> void:
	var broken := 0
	var outside := 0
	for round_no in 3:
		await t.enter("last_stop", 1330, 298)
		dog = t.room.boss
		dog.wake()
		if round_no == 1:
			dog.hope = true
			dog.body.stage = 1
			dog.hp = 200.0
		elif round_no == 2:
			dog.body.stage = 2
			dog.hp = 100.0
			dog.hope = true
			dog._go(dog.S.DOWN)
			dog._break()
		for i in 2600:
			if randf() < 0.09:
				var a: String = t.ACTIONS[randi() % t.ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			if randf() < 0.01:
				t.press_event("aim_up")
			await t.physics_frame
			t.paused = false
			if t.current_scene != t.room:
				break
			if t.duck.hp < 2 and randf() < 0.8:
				t.duck.hp = 4
			var p: Vector2 = t.duck.global_position
			dog = t.room.boss
			if not p.is_finite() or not dog.global_position.is_finite() or not dog.body.head().is_finite() or dog.body.head().distance_to(dog.body.chest()) > 90.0:
				broken += 1
			if p.x < 0.0 or p.x > 2420.0 or p.y > 320.0 or p.y < -700.0:
				outside += 1
	t.check("the numbers stay sane", broken == 0, broken)
	t.check("the duck stays in the room", outside == 0, outside)
