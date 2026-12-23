extends SceneTree
## Checks the umbrella's rules and the heron fight without opening a window.
##
##   godot --headless --path . --fixed-fps 120 -s tests/run_tests.gd
##   godot --headless --path . --fixed-fps 120 -s tests/run_tests.gd -- glide parry
##
## Names after -- run only the tests whose name contains one of them.

const ACTIONS := ["move_left", "move_right", "aim_up", "aim_down", "jump", "attack", "umbrella", "dash", "eat"]

var room: Node2D
var duck: Node2D
var heron: Node2D
var game: Node
var failed := 0
var ran := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.muted = true
	var only := Array(OS.get_cmdline_user_args())
	for m in get_method_list():
		var n: String = m.name
		if not n.begins_with("test_"):
			continue
		if not only.is_empty() and not only.any(func(o): return o in n):
			continue
		seed(7)
		await _fresh()
		ran += 1
		await call(n)
	for a in ACTIONS:
		Input.action_release(a)
	print("%d tests, %d failed checks" % [ran, failed])
	quit(1 if failed else 0)


func check(what: String, ok: bool, value: Variant = "") -> void:
	if not ok:
		failed += 1
	print("  %s  %s  %s" % ["ok  " if ok else "FAIL", what, value])


func _fresh() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	if room:
		room.queue_free()
		await process_frame
	game.reset()
	room = load("res://scenes/test_room.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	duck = room.duck
	heron = room.heron
	await wait(0.2)


func wait(seconds: float) -> void:
	for i in maxi(1, int(round(seconds * 120.0))):
		await physics_frame


func tap(action: String, seconds := 0.05) -> void:
	Input.action_press(action)
	await wait(seconds)
	Input.action_release(action)


func place(x: float, y: float) -> void:
	duck.global_position = Vector2(x, y)
	duck.velocity = Vector2.ZERO


## Moves the heron out of the way so it can't interfere.
func no_heron() -> void:
	heron.set_physics_process(false)
	heron.remove_from_group("hittable")


func attack_from(dir: Vector2) -> String:
	duck.invuln = 0.0
	return duck.receive({"dir": dir, "damage": 1, "force": 1.0, "strain": 0.36, "at": duck.center() - dir * 12.0})


# --------------------------------------------------------------------------- movement and air

func test_jump_height() -> void:
	no_heron()
	place(180, 280)
	await wait(0.2)
	var top := 280.0
	Input.action_press("jump")
	for i in 90:
		await physics_frame
		top = minf(top, duck.global_position.y)
	check("a full jump is about three ducks high", 280.0 - top > 46.0 and 280.0 - top < 72.0, 280.0 - top)
	Input.action_release("jump")
	await wait(0.4)
	top = 280.0
	Input.action_press("jump")
	await wait(0.04)
	Input.action_release("jump")
	for i in 60:
		await physics_frame
		top = minf(top, duck.global_position.y)
	check("a short press makes a short jump", 280.0 - top < 32.0, 280.0 - top)


func test_glide() -> void:
	no_heron()
	place(1200, -100)
	Input.action_press("umbrella")
	await wait(0.9)
	check("gliding falls slowly", duck.velocity.y > 35.0 and duck.velocity.y < 80.0, duck.velocity.y)
	Input.action_press("move_right")
	await wait(0.9)
	check("tilting glides forward", duck.velocity.x > 120.0 and duck.velocity.x < 260.0, duck.velocity.x)
	Input.action_release("move_right")
	Input.action_press("move_left")
	await wait(1.0)
	check("you can turn around in the air", duck.velocity.x < -60.0, duck.velocity.x)


func test_updraft_reaches_ledge() -> void:
	no_heron()
	place(515, 330)
	await wait(0.2)
	Input.action_press("jump")
	await wait(0.1)
	Input.action_release("jump")
	Input.action_press("umbrella")
	var top := 400.0
	for i in 360:
		await physics_frame
		top = minf(top, duck.global_position.y)
	check("warm air lifts an open umbrella above the note ledge", top < 70.0, top)
	Input.action_release("umbrella")
	await wait(0.4)
	check("steady wind does not flip it", not duck.umbrella.flipped)
	place(515, 330)
	top = 400.0
	for i in 240:
		await physics_frame
		top = minf(top, duck.global_position.y)
	check("it does not lift a closed one", top > 300.0, top)


func test_bloom_jump() -> void:
	no_heron()
	place(860, 298)
	await wait(0.2)
	Input.action_press("jump")
	await wait(0.3)
	Input.action_press("aim_down")
	var before: float = duck.global_position.y
	Input.action_press("umbrella")
	var top := before
	for i in 60:
		await physics_frame
		top = minf(top, duck.global_position.y)
	check("opening downwards kicks you up", before - top > 26.0, before - top)
	Input.action_release("umbrella")
	await wait(0.3)
	var v := 0.0
	Input.action_press("umbrella")
	for i in 20:
		await physics_frame
		v = minf(v, duck.velocity.y)
	check("only once per jump", v > -100.0, v)


# --------------------------------------------------------------------------- the umbrella spring

func test_expansion_overshoots() -> void:
	no_heron()
	place(180, 280)
	await wait(0.2)
	Input.action_press("umbrella")
	var most := 0.0
	var expanding := 0
	for i in 90:
		await physics_frame
		most = maxf(most, duck.umbrella.open)
		expanding += 1 if duck.umbrella.is_expanding() else 0
	check("the canopy overshoots, then settles", most > 1.08 and most < 1.4 and absf(duck.umbrella.open - 1.0) < 0.05, most)
	var ms := expanding * 1000.0 / 120.0
	check("the parry window is fair", ms > 110.0 and ms < 200.0, "%d ms" % ms)


func test_fast_fall_is_safe() -> void:
	no_heron()
	place(1200, -140)
	await wait(0.75)
	var v: float = duck.velocity.y
	Input.action_press("umbrella")
	await wait(0.5)
	check("opening at normal falling speed never flips it", not duck.umbrella.flipped, "at %d" % v)


func test_dive_bloom() -> void:
	no_heron()
	var strongest := [0.0]
	duck.umbrella.bloomed.connect(func(s): strongest[0] = maxf(strongest[0], s))
	# Early: strong, but it holds.
	place(1200, 100)
	Input.action_press("aim_down")
	await tap("dash")
	await wait(0.05)
	var v: float = duck.velocity.y
	Input.action_press("umbrella")
	await wait(0.3)
	check("an early dive bloom is stronger than normal", strongest[0] > 1.15, "%.2f at %d" % [strongest[0], v])
	check("and it holds", not duck.umbrella.flipped)
	check("and it stays overhead while Down is held", duck.aim_dir().y < -0.7, duck.aim_dir())
	# Late: stronger still, and it flips.
	await _fresh()
	no_heron()
	strongest[0] = 0.0
	duck.umbrella.bloomed.connect(func(s): strongest[0] = maxf(strongest[0], s))
	place(1200, -140)
	Input.action_press("aim_down")
	await tap("dash")
	await wait(0.27)
	v = duck.velocity.y
	Input.action_press("umbrella")
	await wait(0.35)
	check("a late one is much stronger", strongest[0] > 1.6, "%.2f at %d" % [strongest[0], v])
	check("but turns it inside out", duck.umbrella.flipped)
	Input.action_release("umbrella")
	Input.action_release("aim_down")
	await wait(0.8)
	await tap("attack")
	await wait(0.5)
	check("attacking whips it back into shape", not duck.umbrella.flipped)


# --------------------------------------------------------------------------- defence

func test_parry_and_block() -> void:
	no_heron()
	place(180, 280)
	await wait(0.2)
	check("a closed umbrella protects nothing", attack_from(Vector2.LEFT) == "hit")
	await _fresh()
	no_heron()
	place(180, 280)
	await wait(0.2)
	Input.action_press("umbrella")
	await wait(0.07)
	check("a hit while it opens is a parry", attack_from(Vector2.LEFT) == "parry")
	check("a parry fills the tension", duck.umbrella.tension == 3)
	await wait(0.8)
	check("a hit once it is open is a block", attack_from(Vector2.LEFT) == "block")
	check("a hit from behind gets through", attack_from(Vector2.RIGHT) == "hit")


func test_blocks_wear_it_down() -> void:
	no_heron()
	place(180, 280)
	Input.action_press("umbrella")
	await wait(0.6)
	var answers := []
	for i in 3:
		answers.append(attack_from(Vector2.LEFT))
		await wait(0.2)
	check("three quick blocks turn it inside out", duck.umbrella.flipped, answers)
	check("a flipped umbrella does not shield", attack_from(Vector2.LEFT) == "hit")


func test_overhead_shield() -> void:
	no_heron()
	place(180, 280)
	await wait(0.2)
	Input.action_press("aim_up")
	Input.action_press("umbrella")
	await wait(0.6)
	check("held overhead it stops a dive from above", attack_from(Vector2.DOWN) == "block")


func test_snapback() -> void:
	place(1290, 298)
	heron.wake()
	heron.set_physics_process(false)
	await wait(0.3)
	Input.action_press("umbrella")
	await wait(0.07)
	attack_from(Vector2.LEFT)
	var before: float = heron.hp
	Input.action_release("umbrella")
	await wait(0.4)
	check("letting go after a parry hits very hard", before - heron.hp > 15.0, before - heron.hp)


# --------------------------------------------------------------------------- the heron

func test_every_heron_attack_can_be_answered() -> void:
	for a in [[2, "peck"], [4, "sweep"], [6, "leap"]]:
		for answer in ["parry", "hit"]:
			await _fresh()
			place(1250, 298)
			duck.hp = 5
			heron.wake()
			heron.attack(a[0])
			var got := ""
			for i in 360:
				await physics_frame
				# Open the moment the strike starts, as a good player would.
				var striking: bool = (heron.state == a[0]) and heron.phase == (3 if a[0] == 6 else 1)
				if answer == "parry":
					if a[0] == 6:
						Input.action_press("aim_up")
					if striking or (a[0] != 6 and heron.phase == 0 and heron.t > (0.45 if a[0] == 2 else 0.53)):
						Input.action_press("umbrella")
				if duck.umbrella.tension == 3:
					got = "parry"
				elif duck.hp < 5:
					got = "hit"
				if got != "":
					break
			check("%s: %s" % [a[1], "can be parried" if answer == "parry" else "hits if ignored"], got == answer, got)
			for x in ACTIONS:
				Input.action_release(x)


func test_gust_carries_an_open_umbrella() -> void:
	place(1240, 298)
	heron.wake()
	heron.attack(5)
	await wait(0.65)
	Input.action_press("jump")
	Input.action_press("umbrella")
	var top := 300.0
	for i in 150:
		await physics_frame
		top = minf(top, duck.global_position.y)
	check("the heron's own wind lifts you", top < 215.0, top)
	check("without turning the umbrella inside out", not duck.umbrella.flipped)


func test_stagger_and_finish() -> void:
	place(1250, 298)
	heron.wake()
	await wait(0.2)
	heron.take_hit({"damage": 1.0, "poise": 200.0, "at": heron.chest(), "dir": Vector2.RIGHT, "power": 1.0, "kind": "stab"})
	check("losing its balance knocks it down", heron.state == 9)
	await wait(0.6)
	var before: float = heron.hp
	place(heron.global_position.x + heron.dir * 45.0, 298)
	await tap("attack")
	await wait(1.4)
	check("the finisher lands", before - heron.hp > 35.0, before - heron.hp)
	check("and lets go of you", duck.state != 13, duck.state)


func test_heron_leaves_when_beaten() -> void:
	place(1250, 298)
	heron.wake()
	await wait(0.2)
	heron.take_hit({"damage": 500.0, "poise": 0.0, "at": heron.chest(), "dir": Vector2.RIGHT, "power": 1.0, "kind": "stab"})
	await wait(9.0)
	check("a beaten heron flies away", heron.state == 12, heron.state)
	check("and you learn its long thrust", duck.knows_long_thrust)
	check("and the way is open again", room.wall_shape.disabled)


func test_death_returns_to_nest() -> void:
	place(1250, 298)
	heron.wake()
	heron.hp = 40.0
	duck.food = 7
	duck.hp = 1
	await wait(0.2)
	duck.invuln = 0.0
	duck.receive({"dir": Vector2.LEFT, "damage": 1, "force": 1.0, "strain": 0.3, "at": duck.center()})
	await wait(5.0)
	check("you wake up at the nest", duck.global_position.x < 200.0 and duck.hp == 5, duck.global_position)
	check("without your food", duck.food == 0)
	check("and the heron is rested", room.heron.hp == room.heron.MAX_HP and room.heron.state == 0)


# --------------------------------------------------------------------------- anything goes

func test_random_buttons_never_break_it() -> void:
	var outside := 0
	var broken := 0
	for round_no in 3:
		await _fresh()
		place([180, 700, 1200][round_no], [280, 230, 298][round_no])
		if round_no == 2:
			heron.wake()
		for i in 2400:
			if randf() < 0.09:
				var a: String = ACTIONS[randi() % ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			await physics_frame
			paused = false
			var p: Vector2 = duck.global_position
			if not p.is_finite() or not is_finite(duck.umbrella.open) or not is_finite(duck.umbrella.angle):
				broken += 1
			if p.x < 0.0 or p.x > 1600.0 or p.y > 345.0 or p.y < -500.0:
				outside += 1
	check("the numbers stay sane", broken == 0, broken)
	check("the duck stays in the room", outside == 0, outside)
