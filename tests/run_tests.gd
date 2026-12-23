extends SceneTree
## Checks the umbrella's rules and the heron fight without opening a window.
##
##   godot --headless --path . --fixed-fps 120 -s tests/run_tests.gd
##   godot --headless --path . --fixed-fps 120 -s tests/run_tests.gd -- glide parry
##
## More tests are in tests/more, one file for every room or animal. Start a new one like this:
##   extends RefCounted
##   var t: SceneTree  # this script: t.duck, t.room, t.check, t.wait, t.tap, t.place ...
##   func test_something() -> void:
##       await t.enter("stairwell", 100, 298)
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
		if not only.is_empty() and not only.any(func(o): return _fits(o, n)):
			continue
		seed(7)
		await _fresh()
		ran += 1
		await call(n)
	for file in DirAccess.get_files_at("res://tests/more"):  # One file for every room or animal.
		if not file.ends_with(".gd"):
			continue
		var part: RefCounted = load("res://tests/more/" + file).new()
		part.t = self
		for m in part.get_method_list():
			var n: String = m.name
			if not n.begins_with("test_") or (not only.is_empty() and not only.any(func(o): return _fits(o, n))):
				continue
			seed(7)
			for a in ACTIONS:
				Input.action_release(a)
			game.done.clear()
			ran += 1
			await part.call(n)
	for a in ACTIONS:
		Input.action_release(a)
	print("%d tests, %d failed checks" % [ran, failed])
	quit(1 if failed else 0)


## A name that ends in $ has to match to the end: test_glide$ leaves test_glide_far out.
func _fits(wanted: String, name: String) -> bool:
	return name.ends_with(wanted.trim_suffix("$")) if wanted.ends_with("$") else wanted in name


func check(what: String, ok: bool, value: Variant = "") -> void:
	if not ok:
		failed += 1
	print("  %s  %s  %s" % ["ok  " if ok else "FAIL", what, value])


func _fresh(scene := "res://scenes/test_room.tscn") -> void:
	game.done.clear()
	for a in ACTIONS:
		Input.action_release(a)
	if room:
		room.queue_free()
		await process_frame
	game.reset()
	room = load(scene).instantiate()
	root.add_child(room)
	current_scene = room
	duck = room.duck
	heron = room.heron
	for m in get_nodes_in_group("mobs") if scene.ends_with("test_room.tscn") else []:  # Only the tests about mobs want them around.
		m.free()
	await wait(0.2)


## A room with the duck standing in it, fed, and with the mobs gone unless you want them.
func enter(file: String, x: float, y: float, keep_mobs := false) -> void:
	var done: Dictionary = game.done.duplicate()
	await _fresh("res://scenes/%s.tscn" % file)
	if not done.is_empty():  # Whatever the test marked as done has to be so before the room starts.
		game.done.merge(done)
		room.queue_free()
		await process_frame
		room = load("res://scenes/%s.tscn" % file).instantiate()
		root.add_child(room)
		current_scene = room
		duck = room.duck
		await wait(0.1)
	if not keep_mobs:
		for m in get_nodes_in_group("mobs"):
			m.free()
	place(x, y)
	duck.food = 6
	await wait(0.1)


## Goes through a door by pressing Up at it, and waits until the other room is there.
func through(door: String, to: String) -> bool:
	var d: Node2D = room.get_node(door)
	place(d.global_position.x, d.global_position.y - 2.0)
	await wait(0.15)
	press_event("aim_up")
	for i in 900:
		await process_frame
		if current_scene and current_scene.scene_file_path.get_file() == to + ".tscn":
			room = current_scene
			duck = room.duck
			await wait(0.3)
			return true
	return false


func wait(seconds: float) -> void:
	var left := seconds - 0.001
	while true:  # Slow motion runs finer steps, so count time and not steps.
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second
		if left <= 0.0:
			return


func tap(action: String, seconds := 0.05) -> void:
	Input.action_press(action)
	await wait(seconds)
	Input.action_release(action)


## A real button press, for things that listen for one: doors, notes and nests.
func press_event(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event.call_deferred(e)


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


# --------------------------------------------------------------------------- flowing attacks

## Stands the heron still in front of the duck to be hit.
func dummy(gap := 44.0) -> void:
	place(1200, 298)
	heron.global_position.x = 1200 + gap
	heron.dir = -1
	heron.wake()
	await wait(0.4)
	heron.set_physics_process(false)
	place(1200, 298)
	await wait(0.1)


func test_swings_link_smoothly() -> void:
	no_heron()
	place(180, 280)
	await wait(0.2)
	var worst := 0.0
	var turned := 0.0
	var states := {}
	var last: float = duck.umbrella.angle
	for i in 150:
		if i % 14 == 0:
			Input.action_press("attack")
		elif i % 14 == 4:
			Input.action_release("attack")
		await physics_frame
		var step: float = absf(wrapf(duck.umbrella.angle - last, -PI, PI))
		last = duck.umbrella.angle
		worst = maxf(worst, step)
		turned += step
		states[duck.state] = true
	check("mashing attack reaches the thrust at the end", states.has(duck.S.THRUST))
	check("the umbrella never jumps between swings", worst < 0.55, "%.2f rad in one step" % worst)
	check("and keeps swinging", turned > 18.0, "%.1f rad" % turned)


func test_hits_do_not_push_you_back() -> void:
	await dummy()
	var before: float = heron.hp
	var back := 0.0
	for i in 4:
		await tap("attack", 0.03)
		for k in 14:
			await physics_frame
			back = minf(back, duck.velocity.x)
	check("a chain lands several hits", before - heron.hp >= 12.0, before - heron.hp)
	check("and never throws you backwards", back > -5.0, back)
	check("landing hits builds flow", duck.flow > 0.15, duck.flow)


func test_dash_links_into_a_cut() -> void:
	await dummy(80.0)
	var before: float = heron.hp
	await tap("dash", 0.03)
	await wait(0.03)
	await tap("attack", 0.03)
	var fast := absf(duck.velocity.x)
	await wait(0.3)
	check("attacking out of a dash keeps its speed", fast > 270.0, fast)
	check("and hits on the way through", heron.hp < before, before - heron.hp)


func test_air_swings_hold_you_up() -> void:
	no_heron()
	place(1200, 100)
	await wait(0.25)
	var y: float = duck.global_position.y
	for i in 3:
		await tap("attack", 0.03)
		await wait(0.12)
	var with_swings: float = duck.global_position.y - y
	await _fresh()
	no_heron()
	place(1200, 100)
	await wait(0.25)
	y = duck.global_position.y
	await wait(0.45)
	check("swinging in the air slows the fall", with_swings < (duck.global_position.y - y) * 0.6,
			"%d px against %d" % [with_swings, duck.global_position.y - y])


func test_perfect_dodge() -> void:
	no_heron()
	place(180, 280)
	await wait(0.2)
	await tap("dash", 0.03)
	check("a dash slips through a strike", attack_from(Vector2.LEFT) == "dodge")
	check("and sharpens the next hit", duck.sharp > 0.5, duck.sharp)
	check("without losing health", duck.hp == 5)


func test_you_can_always_defend() -> void:
	no_heron()
	place(180, 280)
	await wait(0.2)
	await tap("attack", 0.03)
	Input.action_press("umbrella")
	await wait(0.09)
	check("opening the umbrella cuts a swing short and still parries", attack_from(Vector2.LEFT) == "parry")


func test_parry_right_after_a_swing() -> void:
	for angle: float in [-150.0, -60.0, 60.0, 170.0]:
		await _fresh()
		no_heron()
		place(180, 280)
		await wait(0.2)
		Input.action_press("umbrella")
		await wait(0.03)
		duck.umbrella.angle = deg_to_rad(angle)
		await wait(0.02)
		var steep := Vector2(-0.4, 0.9).normalized()
		check("a steep stab is parried wherever the umbrella was (%d)" % angle, attack_from(steep) == "parry")


func test_steps_fit_any_screen() -> void:
	for hz: float in [30.0, 59.94, 60.0, 75.0, 100.0, 120.0, 144.0, 165.0, 240.0, 360.0]:
		var steps: int = game.steps_for(hz)
		check("%s Hz" % hz, steps >= 119 and steps % roundi(hz) == 0, steps)
	for odd: float in [-1.0, 0.0, INF, NAN, 100000.0]:
		check("odd screen %s" % odd, game.steps_for(odd) == 120)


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


# --------------------------------------------------------------------------- Empty Windows

func enter_street(x: float, y: float, keep_mobs := false) -> void:
	await _fresh("res://scenes/long_street.tscn")
	if not keep_mobs:
		for m in get_nodes_in_group("mobs"):
			m.free()
	place(x, y)
	duck.food = 6
	await wait(0.1)


func test_street_road_opens_after_the_heron() -> void:
	no_heron()
	place(1562, 298)
	await wait(0.2)
	press_event("aim_up")
	await wait(1.2)
	check("the road stays shut while the heron is there", current_scene.name == "TestRoom", current_scene.name)
	game.done["heron"] = true
	press_event("aim_up")
	for i in 900:
		await process_frame
		if current_scene and current_scene.name == "LongStreet":
			break
	check("then it leads to the city", current_scene.name == "LongStreet", current_scene.name)
	room = current_scene
	duck = room.duck
	await wait(0.5)
	check("you arrive at the road block", duck.global_position.x < 90.0 and duck.on_floor, duck.global_position)
	press_event("aim_up")
	for i in 900:
		await process_frame
		if current_scene and current_scene.name == "HeronWater":
			break
	room = current_scene
	duck = room.duck
	await wait(0.4)
	check("and the way back works, with the heron gone", absf(duck.global_position.x - 1604.0) < 12.0 and room.heron == null, duck.global_position)


func test_glide_carries_you_far() -> void:
	await enter_street(1790, -500)
	for w in get_nodes_in_group("wind"):
		w.free()
	Input.action_press("umbrella")
	Input.action_press("move_right")
	await wait(0.7)
	var from: Vector2 = duck.global_position
	await wait(1.5)
	var gone: Vector2 = duck.global_position - from
	check("a glide goes at least twice as far as it falls", gone.x > gone.y * 1.9 and gone.y > 60.0, gone)
	Input.action_release("move_right")
	await wait(1.0)
	check("letting go still hovers gently", duck.velocity.y > 40.0 and duck.velocity.y < 80.0, duck.velocity)


func test_street_warm_air_reaches_every_window() -> void:
	# From the pavement, straight up: where, and how high you have to get.
	for c: Vector2 in [Vector2(560, 50), Vector2(1206, 40), Vector2(1880, -170), Vector2(3344, -170)]:
		await enter_street(c.x, 298)
		Input.action_press("umbrella")
		var top := 400.0
		for i in 840:
			await physics_frame
			top = minf(top, duck.global_position.y)
			if top < c.y:
				break
		check("warm air at %d lifts you to %d" % [c.x, c.y], top < c.y, top)


func test_street_warm_air_never_breaks_the_umbrella() -> void:
	var flips := 0
	for x: float in [560.0, 1206.0, 1880.0, 2520.0, 2700.0, 3344.0]:
		for speed: Vector2 in [Vector2(0, 0), Vector2(0, 260), Vector2(150, 90)]:
			await enter_street(x - speed.x * 0.3, 40)
			duck.velocity = speed
			Input.action_press("umbrella")
			if speed.x > 0.0:
				Input.action_press("move_right")
			for i in 200:
				await physics_frame
				if duck.umbrella.flipped:
					flips += 1
					break
	check("however you fall into warm air, the umbrella holds", flips == 0, flips)


func test_street_air_that_breathes() -> void:
	await enter_street(2520, 298)
	var air: Node2D = null
	for w in get_nodes_in_group("wind"):
		if w.breath != Vector2.ZERO and absf(w.global_position.x + 50.0 - 2520.0) < 5.0:
			air = w
	var low := 1.0
	var high := 0.0
	for i in 720:
		await physics_frame
		low = minf(low, air.strength)
		high = maxf(high, air.strength)
	check("some warm air comes and goes", low < 0.05 and high > 0.95, [low, high])


func test_street_house_opens_when_you_enter() -> void:
	await enter_street(560, 298)
	var house: Node2D = room.get_node("HouseA")
	await wait(0.6)
	check("from the street you see the front", house.shown == 1.0, house.shown)
	place(760, 108)
	await wait(0.8)
	check("inside, the front is gone", house.shown == 0.0 and duck.on_floor, [house.shown, duck.global_position])
	place(560, 298)
	await wait(0.9)
	check("and it comes back when you leave", house.shown == 1.0, house.shown)


func test_street_walls_and_furniture() -> void:
	await enter_street(1000, 298)
	place(600, 298)
	Input.action_press("move_right")
	await wait(1.0)
	Input.action_release("move_right")
	check("you can't walk through a wall", duck.global_position.x < 640.0, duck.global_position.x)
	place(780, 20)
	await wait(0.8)
	check("you can stand on the table", absf(duck.global_position.y - 54.0) < 2.0, duck.global_position.y)
	Input.action_press("aim_down")
	await tap("jump")
	await wait(0.5)
	check("and drop through it", absf(duck.global_position.y - 110.0) < 2.0, duck.global_position.y)


func test_street_tree_is_a_staircase() -> void:
	# Every limb must be a normal jump from the one before it, all the way to the roof.
	var last := 0.0
	var side := 0
	var ok := true
	for l: Array in Furniture.LIMBS:
		if int(l[0]) / 190 != int(last) / 190:
			last = int(l[0]) / 190 * 190.0
		ok = ok and l[0] - last <= 42.0
		last = l[0]
		side = l[1]
	check("no limb is higher than a jump", ok)
	await enter_street(1500, 298)
	for l: Array in Furniture.LIMBS:
		var y: float = 300.0 - l[0]
		place(1530 + l[1] * 50.0, y - 12.0)
		await wait(0.3)
		if absf(duck.global_position.y - y) > 2.0:
			ok = false
	check("you can stand on every one", ok, duck.global_position)


func rat_and_duck(gap: float, face_it := true) -> Node2D:
	await enter_street(300, 298, true)
	for m in get_nodes_in_group("mobs"):
		if m.name != "CapRat":
			m.free()
	var rat: Node2D = room.get_node("CapRat")
	rat.global_position = Vector2(300 + gap, 299)
	rat.facing = -1 if face_it else 1
	rat._time = 1.5
	duck.face(1)
	return rat


func test_rat_cap_stops_a_hit_from_the_front() -> void:
	var rat := await rat_and_duck(28.0)
	rat.go(rat.M.GUARD)
	rat._wait = 9.0
	await tap("attack", 0.03)
	await wait(0.25)
	check("the cap takes the blow", rat.hp == rat.max_hp and rat.cap_on, rat.hp)
	rat = await rat_and_duck(28.0, false)
	rat._wait = 9.0
	await tap("attack", 0.03)
	await wait(0.06)
	check("from behind it hurts", rat.hp < rat.max_hp, rat.hp)


func test_rat_loses_its_cap_to_a_bloom() -> void:
	var rat := await rat_and_duck(30.0)
	rat.go(rat.M.GUARD)
	rat._wait = 9.0
	await tap("umbrella", 0.2)
	check("a bloom blows the cap off", not rat.cap_on and rat.mood == rat.M.BARE)
	check("a naked rat can't hurt you", rat.touch_at(rat.center(), 5.0) == Vector2.INF)
	place(120, 298)
	for i in 900:
		await physics_frame
		if rat.cap_on:
			break
	check("and it runs back to get it", rat.cap_on, [rat.global_position, rat.cap_at])


func test_rat_bash_can_be_parried() -> void:
	var rat := await rat_and_duck(70.0)
	rat.go(rat.M.TAP)
	for i in 400:
		await physics_frame
		if rat.mood == rat.M.BASH and rat.global_position.x - duck.global_position.x < 34.0:
			break
	Input.action_press("umbrella")
	await wait(0.25)
	check("a parry costs the rat its cap and you nothing", not rat.cap_on and duck.hp == 5, [rat.cap_on, duck.hp])


func test_rat_cap_throws_you_high() -> void:
	var rat := await rat_and_duck(0.0)
	rat._wait = 9.0
	place(rat.global_position.x, 250)
	Input.action_press("aim_down")
	await tap("attack", 0.03)
	var top := 0.0
	for i in 60:
		await physics_frame
		top = minf(top, duck.velocity.y)
	check("coming down on the cap throws you up", top < -360.0, top)
	check("and never costs an egg", duck.hp == 5, duck.hp)


func loudness(file: String, from: float, to: float) -> float:
	var wav := AudioStreamWAV.load_from_file("res://audio/%s.wav" % file)
	var step := 4 if wav.stereo else 2
	var sum := 0.0
	var n := 0
	for i in range(int(from * wav.mix_rate), int(to * wav.mix_rate), 8):
		sum += pow(wav.data.decode_s16(i * step) / 32768.0, 2.0)
		n += 1
	return sqrt(sum / n)


func test_street_song_has_two_halves() -> void:
	var radio := AudioStreamWAV.load_from_file("res://audio/radio_waltz.wav")
	var howl := AudioStreamWAV.load_from_file("res://audio/howl.wav")
	check("both halves are equally long, so they never drift apart", radio.get_length() == howl.get_length(), [radio.get_length(), howl.get_length()])
	var bar := radio.get_length() / 16.0
	var answers := true
	for b: int in [4, 8, 12, 15]:
		answers = answers and loudness("howl", (b - 0.8) * bar, (b - 0.2) * bar) > 2.0 * loudness("radio_waltz", (b - 0.8) * bar, (b - 0.2) * bar)
	check("the howl answers where the radio is silent", answers)
	check("and stays quiet while it plays", loudness("howl", bar, bar * 2.0) < 0.4 * loudness("radio_waltz", bar, bar * 2.0))


func test_street_random_buttons_never_break_it() -> void:
	var lost := 0
	var broken := 0
	for start: Vector2 in [Vector2(300, 298), Vector2(900, 108), Vector2(1500, 298), Vector2(2200, 140), Vector2(3000, 108), Vector2(3400, 298)]:
		await enter_street(start.x, start.y, true)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(start.x)
		for i in 1100:
			if rng.randf() < 0.09:
				var a: String = ACTIONS[rng.randi() % ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			await physics_frame
			paused = false
			var p: Vector2 = duck.global_position
			if not p.is_finite() or not is_finite(duck.umbrella.angle):
				broken += 1
			if p.x < -422.0 or p.x > 3702.0 or p.y > 306.0 or p.y < -900.0:
				lost += 1
	check("the numbers stay sane in the street", broken == 0, broken)
	check("the duck never falls out of the street", lost == 0, lost)


# --------------------------------------------------------------------------- The Long Throat

func enter_pipe(x: float, y: float, keep_mobs := false) -> void:
	await _fresh("res://scenes/long_throat.tscn")
	if not keep_mobs:
		for m in get_nodes_in_group("mobs"):
			m.free()
	place(x, y)
	duck.food = 6
	await wait(0.1)


func test_pipe_drain_leads_there_and_back() -> void:
	no_heron()
	place(460, 336)
	duck.hp = 3
	duck.food = 7
	duck.knows_long_thrust = true
	await wait(0.2)
	press_event("aim_up")
	for i in 900:
		await process_frame
		if current_scene and current_scene.name == "LongThroat":
			break
	check("the drain leads into the pipe", current_scene.name == "LongThroat", current_scene.name)
	room = current_scene
	duck = room.duck
	await wait(0.3)
	check("your health, food and moves come along", duck.hp == 3 and duck.food == 7 and duck.knows_long_thrust, [duck.hp, duck.food])
	check("you fall in from above", duck.global_position.y < 100.0, duck.global_position)
	await wait(3.0)
	check("and land under the grate", duck.on_floor and absf(duck.global_position.y - 300.0) < 2.0, duck.global_position)
	press_event("aim_up")
	for i in 900:
		await process_frame
		if current_scene and current_scene.name == "Reeds":
			break
	check("and you can climb back out", current_scene.name == "Reeds", current_scene.name)
	room = current_scene
	duck = room.duck
	await wait(0.4)
	check("coming out at the drain", absf(duck.global_position.x - room.get_node("Drain").global_position.x) < 30.0, duck.global_position)


func test_pipe_poison_eats_food_then_eggs() -> void:
	await enter_pipe(1040, 318)
	await wait(1.6)
	check("it eats your food first", duck.food < 6 and duck.hp == 5, [duck.food, duck.hp])
	duck.food = 0
	await wait(1.6)
	check("then it costs eggs", duck.hp < 5, duck.hp)
	check("the duck floats in it", duck.afloat and duck.global_position.y < 330.0, duck.global_position.y)


func test_pipe_pools_can_be_escaped() -> void:
	for x: float in [1100.0, 2290.0]:
		for way: String in ["move_left", "move_right"]:
			await enter_pipe(x, 318)
			Input.action_press(way)
			for i in 9:
				await tap("jump", 0.25)
				await wait(0.3)
			Input.action_release(way)
			check("you can climb out of the pool at %d by %s" % [x, way], not duck.afloat and duck.global_position.y < 302.0 and duck.hp > 0, duck.global_position)


func test_pipe_umbrella_is_a_boat() -> void:
	await enter_pipe(2930, 280)
	get_first_node_in_group("flush").free()
	Input.action_press("aim_down")
	Input.action_press("umbrella")
	await wait(0.8)
	Input.action_release("aim_down")
	check("the open umbrella floats upside down", duck.boating, duck.umbrella.angle)
	var was: float = duck.global_position.x
	var food: int = duck.food
	await wait(3.0)
	check("the current carries it along", duck.global_position.x > was + 150.0, duck.global_position.x - was)
	check("and the poison can't touch you", duck.food == food and duck.hp == 5, [duck.food, duck.hp])
	Input.action_press("jump")
	await wait(0.2)
	check("you can jump out of it", not duck.boating and duck.global_position.y < 285.0, duck.global_position.y)


func test_pipe_bloom_clears_gas() -> void:
	await enter_pipe(1628, 299)
	var gas: Node2D = room.get_node("Gas")
	var before: float = gas.thickness(duck.center())
	await tap("umbrella", 0.35)
	var after: float = gas.thickness(duck.center())
	check("a bloom blows poison gas away", before > 0.4 and after < before * 0.4, [before, after])


func test_pipe_crab_drops() -> void:
	await enter_pipe(1300, 299, true)
	var crab: Node2D = room.get_node("GrownCrab")
	crab._wait = 0.0
	for i in 500:
		await physics_frame
		place(crab.global_position.x, 299)
		if crab.mood == crab.M.LANDED:
			break
	check("a crab lands on whoever walks under it", duck.hp == 4, duck.hp)
	await enter_pipe(1300, 299, true)
	crab = room.get_node("GrownCrab")
	crab._wait = 0.0
	Input.action_press("aim_up")
	Input.action_press("umbrella")
	for i in 500:
		await physics_frame
		if crab.mood < crab.M.DROP:
			place(crab.global_position.x, 299)
		if crab.mood in [crab.M.LANDED, crab.M.ON_BACK]:
			break
	check("an umbrella overhead throws it on its back", crab.mood == crab.M.ON_BACK and duck.hp == 5, [crab.mood, duck.hp])


func test_pipe_crab_stays_out_of_the_light() -> void:
	await enter_pipe(240, 299, true)
	var crab: Node2D = room.get_node("GrownCrab")
	crab.global_position = Vector2(420, 299)
	crab.middle = Vector2(0, -8)
	crab.go(crab.M.CRAWL)
	var nearest := 999.0
	for i in 900:
		await physics_frame
		nearest = minf(nearest, crab.global_position.x - duck.global_position.x)
	check("the light under a grate is safe", duck.hp == 5 and nearest > 50.0, nearest)


func test_pipe_wasps_hunt_by_ear() -> void:
	await enter_pipe(2395, 299, true)
	var wasps := get_nodes_in_group("ears").filter(func(w): return w.global_position.y > 200.0)
	await wait(0.5)
	Input.action_press("umbrella")
	await wait(0.4)
	for w in wasps:
		w._heard = 0.0
	Input.action_press("move_right")
	await wait(0.35)
	check("nothing hears you behind an open umbrella", wasps.all(func(w): return w._heard <= 0.0), wasps.map(func(w): return snappedf(w._heard, 0.1)))
	Input.action_release("umbrella")
	await wait(0.4)
	check("running wakes them", wasps.any(func(w): return w._heard > 0.0), wasps.map(func(w): return snappedf(w._heard, 0.1)))


func test_pipe_leech_grabs_and_lets_go() -> void:
	await enter_pipe(2630, 299, true)
	for w in get_nodes_in_group("ears"):
		w.free()
	var leech: Node2D = room.get_node("BlackLeech")
	for i in 400:
		await physics_frame
		if leech.mood == leech.M.DRINK:
			break
	check("it grabs the umbrella", leech.mood == leech.M.DRINK, leech.mood)
	await tap("umbrella", 0.3)
	check("and holds it shut", duck.umbrella.open < 0.2, duck.umbrella.open)
	await wait(1.4)
	check("and drinks your food", duck.food < 6, duck.food)
	check("and hoists you off the ground", not duck.is_on_floor(), duck.global_position.y)
	await tap("dash")
	await wait(0.2)
	check("a dash tears you free", not duck.umbrella.seized and leech.mood == leech.M.LIMP, leech.mood)
	await tap("umbrella", 0.3)
	check("and the umbrella works again", duck.umbrella.open > 0.4, duck.umbrella.open)
	await enter_pipe(2600, 299, true)
	leech = room.get_node("BlackLeech")
	Input.action_press("umbrella")
	await wait(0.3)
	place(2630, 299)
	await wait(1.6)
	check("it can't grip an open umbrella", not duck.umbrella.seized and duck.food == 6, [leech.mood, duck.food])


func test_pipe_flush_carries_you_out() -> void:
	for boat: bool in [true, false]:
		await enter_pipe(3080, 300)
		duck.food = 10
		if boat:
			Input.action_press("umbrella")
			Input.action_press("aim_down")
		var flush: Node2D = room.get_node("Flush")
		var ran_once := false
		for i in 200:
			await wait(0.1)
			if not boat:
				duck.food = 10  # Only the wave itself matters here.
			ran_once = ran_once or flush.running()
			if ran_once and not flush.running():
				break
		await wait(0.5)
		check("the wave carries %s to the far side" % ["a boat" if boat else "a swimmer"], ran_once and duck.global_position.x > 4480.0, duck.global_position)
		check("and costs %s" % ["nothing" if boat else "one egg"], duck.hp == (5 if boat else 4), duck.hp)
		check("and then it is quiet again", not game.siren and room.get_node("Channel").surge == 0.0, room.get_node("Channel").surge)


func test_pipe_grates_are_checkpoints() -> void:
	await enter_pipe(2060, 299)
	await wait(0.3)
	place(1100, 318)
	duck.food = 0
	duck.hp = 1
	await wait(1.4)
	check("poison can kill", duck.hp <= 0 or duck.global_position.x > 1900.0, duck.hp)
	await wait(2.6)
	check("you wake up under the last grate", duck.hp == 5 and absf(duck.global_position.x - 2060.0) < 12.0, duck.global_position)


func test_pipe_random_buttons_never_break_it() -> void:
	var lost := 0
	var broken := 0
	for start: Vector2 in [Vector2(700, 299), Vector2(2200, 299), Vector2(3300, 280), Vector2(4700, 299)]:
		await enter_pipe(start.x, start.y, true)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(start.x)
		for i in 1500:
			if rng.randf() < 0.09:
				var a: String = ACTIONS[rng.randi() % ACTIONS.size()]
				if Input.is_action_pressed(a):
					Input.action_release(a)
				else:
					Input.action_press(a)
			await physics_frame
			paused = false
			var p: Vector2 = duck.global_position
			if not p.is_finite() or not is_finite(duck.umbrella.angle):
				broken += 1
			if p.x < 100.0 or p.x > 5345.0 or p.y > 470.0 or p.y < -230.0:
				lost += 1
	check("the numbers stay sane in the pipe", broken == 0, broken)
	check("the duck never leaves the pipe", lost == 0, lost)


# --------------------------------------------------------------------------- touching animals

## Holds the heron still in its calm stance, so that only its body can do harm.
func calm_heron(x: float) -> void:
	heron.global_position.x = x
	heron.wake()
	game.reset()
	heron._rest = 999.0
	await wait(0.5)
	heron.set_physics_process(false)


func add_mob(script: String, x: float, y: float) -> Node2D:
	var m: Node2D = load("res://scripts/%s.gd" % script).new()
	m.position = Vector2(x, y)
	room.add_child(m)
	return m


func test_touch_heron_hurts() -> void:
	place(1100, 298)
	await calm_heron(1300)
	place(heron.global_position.x - 5.0, 298)
	await wait(0.2)
	check("standing in its legs costs one egg", duck.hp == 4, duck.hp)
	check("and throws you clear", absf(duck.velocity.x) > 60.0, duck.velocity.x)
	await wait(0.4)
	check("only once", duck.hp == 4, duck.hp)


func test_touch_dash_goes_through() -> void:
	place(1100, 298)
	await calm_heron(1300)
	place(heron.global_position.x - 30.0, 298)
	duck.face(1)
	await tap("dash")
	await wait(0.35)
	check("a dash carries you through its legs unhurt", duck.hp == 5 and duck.global_position.x > heron.global_position.x + 16.0, [duck.hp, duck.global_position.x])


func test_touch_umbrella_pushes_off() -> void:
	place(1100, 298)
	await calm_heron(1300)
	place(heron.global_position.x - 44.0, 298)
	duck.face(1)
	Input.action_press("umbrella")
	await wait(0.4)
	Input.action_press("move_right")
	await wait(0.8)
	Input.action_release("move_right")
	Input.action_release("umbrella")
	check("an open umbrella keeps its body off you", duck.hp == 5, [duck.hp, duck.global_position.x])


func test_touch_is_safe_when_off_balance() -> void:
	place(1100, 298)
	await calm_heron(1300)
	heron._lose_balance(999.0)
	place(heron.global_position.x, 298)
	await wait(0.4)
	check("a heron that lost its balance is safe to touch", duck.hp == 5, duck.hp)


func test_combo_never_costs_an_egg() -> void:
	place(1100, 298)
	await calm_heron(1300)
	heron.hp = 99999.0
	place(heron.global_position.x - 44.0, 298)
	duck.face(1)
	for i in 14:
		await tap("attack", 0.03)
		await wait(0.12)
	check("standing and swinging never bumps you into it", duck.hp == 5, [duck.hp, duck.global_position.x])


func test_mob_touch_hurts() -> void:
	no_heron()
	place(1100, 298)
	var crab := add_mob("tin_crab", 1130, 298)
	await wait(0.2)
	crab.set_physics_process(false)
	place(crab.global_position.x, 298)
	await wait(0.2)
	check("touching a crab costs one egg", duck.hp == 4, duck.hp)
	var wasp := add_mob("wasp", 1300, 285)
	wasp.set_physics_process(false)
	duck.invuln = 0.0
	place(1300, 298)
	await wait(0.2)
	check("so does touching a wasp", duck.hp == 3, duck.hp)


func test_mob_falls_to_one_combo() -> void:
	no_heron()
	place(1100, 298)
	var crab := add_mob("tin_crab", 1130, 298)
	duck.face(1)
	duck.food = 0
	await wait(0.1)
	for i in 14:
		await tap("attack", 0.03)
		await wait(0.1)
	check("one combo beats a crab without being hurt", crab.dead and duck.hp == 5, [crab.hp, duck.hp])
	await wait(2.0)
	check("and it leaves food that flies to you", duck.food == crab.meals, duck.food)
	duck.revive()
	check("sleeping brings it back", not crab.dead and crab.hp == crab.max_hp, crab.hp)


func test_mob_parry_flips_the_crab() -> void:
	no_heron()
	place(1100, 298)
	duck.face(1)
	var crab := add_mob("tin_crab", 1160, 298)
	crab._wait = 0.0
	for i in 400:
		await physics_frame
		if crab.charging and crab.global_position.x - duck.global_position.x < 42.0:
			break
	Input.action_press("umbrella")
	await wait(0.25)
	check("a parried charge lands the crab on its back", crab.helpless and duck.hp == 5, [crab.mood, duck.hp])
	place(crab.global_position.x, 298)
	await wait(0.2)
	check("where it can't hurt you", duck.hp == 5, duck.hp)


func test_mob_leaves_the_nest_alone() -> void:
	no_heron()
	place(126, 280)  # As far from the lamp as the nest reaches.
	var crab := add_mob("tin_crab", 236, 280)
	crab.roam = 22.0
	crab.sight = 66.0
	await wait(8.0)
	check("no mob comes for you in the nest", duck.hp == 5 and crab.global_position.x > 146.0, [duck.hp, crab.global_position.x])


func test_mob_crowd_never_breaks() -> void:
	no_heron()
	for i in 6:
		add_mob("tin_crab" if i % 2 else "wasp", 1080.0 + i * 50.0, 298.0 if i % 2 else 250.0)
	place(1200, 298)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ok := true
	for i in 260:
		for a in ACTIONS:
			if rng.randf() < 0.3:
				Input.action_press(a)
			else:
				Input.action_release(a)
		if i % 40 == 0:
			duck.hp = 5
			get_nodes_in_group("mobs").map(func(m): m.come_back())
		await wait(0.08)
		for m in get_nodes_in_group("mobs"):
			ok = ok and is_finite(m.global_position.x) and m.global_position.y < 400.0 and absf(m.global_position.x - 1200.0) < 900.0
	check("a crowd of mobs survives random buttons", ok and is_finite(duck.global_position.x), duck.global_position)


func test_impact_frames_cannot_strobe() -> void:
	no_heron()
	var count := 0
	var was := false
	for i in 240:
		game.impact(0.06)
		await process_frame
		var on: bool = game.impact_left > 0.0
		if on and not was:
			count += 1
		was = on
	check("impact frames stay about a second apart", count >= 1 and count <= 3, count)


func test_mob_wind_moves_the_wasp() -> void:
	no_heron()
	place(1100, 298)
	duck.face(1)
	var wasp := add_mob("wasp", 1136, 284)
	await wait(0.05)
	var was: float = wasp.global_position.x
	await tap("umbrella", 0.45)
	check("a bloom blows a wasp away", wasp.dead or (wasp.helpless and wasp.global_position.x > was + 8.0), wasp.global_position.x - was)


func test_heron_leaves_the_corner() -> void:
	place(1440, 298)
	heron.global_position.x = heron.arena_right - 5.0
	heron.wake()
	var most_left := 9999.0
	for i in 600:
		duck.hp = 5
		if duck.global_position.x < 1420.0:
			place(1440, 298)
		await physics_frame
		most_left = minf(most_left, heron.global_position.x)
	check("a cornered heron jumps back to open water", most_left < heron.arena_right - 140.0, most_left)


func test_stagger_and_finish() -> void:
	place(1250, 298)
	heron.wake()
	await wait(0.2)
	heron.take_hit({"damage": 1.0, "poise": 200.0, "at": heron.chest(), "dir": Vector2.RIGHT, "power": 1.0, "kind": "stab"})
	check("losing its balance knocks it down", heron.state == heron.S.STAGGER)
	await wait(0.6)
	var before: float = heron.hp
	place(heron.global_position.x + heron.dir * 45.0, 298)
	await tap("attack")
	await wait(1.4)
	check("the finisher lands", before - heron.hp > 35.0, before - heron.hp)
	check("and lets go of you", duck.state != duck.S.FINISH, duck.state)


func test_heron_leaves_when_beaten() -> void:
	place(1250, 298)
	heron.wake()
	await wait(0.2)
	heron.take_hit({"damage": heron.MAX_HP + 1.0, "poise": 0.0, "at": heron.chest(), "dir": Vector2.RIGHT, "power": 1.0, "kind": "stab"})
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
