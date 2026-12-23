extends RefCounted
## The curtain bat: how you can tell, what warns you, and every way to answer it.

const X := 3440.0  ## An empty stretch of Long Street.
const RAIL := 166.0

var t: SceneTree
var bat: Node2D


func _setup(duck_x := X - 150.0) -> void:
	await t.enter("long_street", duck_x, 298)
	bat = _hang("curtain_bat", X)
	await t.wait(1.1)


func _hang(what: String, x: float) -> Node2D:
	var n: Node2D = load("res://scripts/%s.gd" % what).new()
	n.position = Vector2(x, RAIL)
	n.length = 104.0
	if what == "curtain":
		n.width = bat.WIDTH
	t.room.add_child(n)
	return n


## Puts the duck under it and waits until the bat is in this mood.
func _until(mood: int, seconds := 3.0) -> bool:
	for i in int(seconds * 120.0):
		if bat.mood == mood:
			return true
		await t.physics_frame
	return false


## On the ground beside the duck, awake, and as strong as ever.
func _on_the_ground(gap := 46.0) -> void:
	await _setup(X - 36.0)
	bat._unhook()
	bat.go(bat.M.CRAWL)
	bat._wait = 0.0
	bat.global_position = Vector2(t.duck.global_position.x + gap, 299)
	t.duck.face(1)
	await t.wait(0.05)


func _sway(cloth: Array) -> float:
	var far := 0.0
	for s: RefCounted in cloth:
		for i in s.points.size():
			far = maxf(far, absf(s.points[i].x - s.points[0].x))
	return far


func test_bat_is_the_curtain_that_does_not_blow() -> void:
	await _setup()
	var curtain := _hang("curtain", X + 60.0)
	var wind: Node2D = load("res://scripts/wind_zone.gd").new()
	wind.position = Vector2(X - 20, RAIL - 10)
	wind.size = Vector2(160, 120)
	wind.wind = Vector2(20, -160)
	t.room.add_child(wind)
	var real := 0.0
	var fake := 0.0
	for i in 300:
		await t.physics_frame
		real = maxf(real, _sway(curtain._strips))
		fake = maxf(fake, _sway(bat._drape._strips))
	t.check("a real curtain blows in the wind", real > 8.0, real)
	t.check("the bat only breathes", fake > 0.2 and fake < 3.0 and bat.mood == bat.M.HANG, fake)
	t.check("it looks exactly like a curtain", bat._drape.get_script() == curtain.get_script() and bat._drape._strips.size() == curtain._strips.size() and bat._drape.visible and not bat.rig.visible)


func test_bat_warns_before_it_drops() -> void:
	for run in 8:
		await _setup(X - 150.0 if run % 2 else X + 190.0)
		var way := 1.0 if run % 2 else -1.0
		var action := "move_right" if way > 0.0 else "move_left"
		if run == 7:
			t.place(X + 18.0, 298)  # Dropped right under it.
		else:
			Input.action_press(action)
		var shook := 0.0
		var glinted := false
		var early := false
		for i in 420:
			await t.physics_frame
			if bat.mood == bat.M.SHIVER:
				shook += 1.0 / 120.0
				glinted = glinted or bat._tell > 0.0
			if bat.mood in [bat.M.DROP, bat.M.WRAP]:
				early = shook < 0.5
				break
			if run >= 4 and run < 7 and absf(t.duck.global_position.x - X - 18.0) < 24.0 - run * 3.0:
				Input.action_release(action)
		Input.action_release(action)
		t.check("run %d: half a second of shivering, and a glint, before it drops" % run, bat.mood == bat.M.DROP and not early and glinted, [shook, bat.mood])


func test_bat_hug_ends_with_a_dash() -> void:
	await _setup(X + 18.0)
	t.check("standing under it gets you wrapped up", await _until(bat.M.WRAP), bat.mood)
	t.check("the umbrella is held shut", t.duck.umbrella.seized)
	await t.wait(0.3)
	await t.tap("dash")
	await t.wait(0.1)
	t.check("a dash tears you free, unhurt", not t.duck.umbrella.seized and t.duck.hp == 5 and bat.mood == bat.M.BACK, [t.duck.hp, bat.mood])
	t.check("and the cloth is gone from the screen", bat._cover == null)


func test_bat_hug_ends_with_blows() -> void:
	await _setup(X + 18.0)
	await _until(bat.M.WRAP)
	for i in 5:
		if bat.mood != bat.M.WRAP:
			break
		await t.tap("attack", 0.04)
		await t.wait(0.16)
	t.check("so do three blows from the inside", not t.duck.umbrella.seized and t.duck.hp == 5, [t.duck.hp, bat.mood])


func test_bat_hug_costs_one_egg_and_ends() -> void:
	await _setup(X + 18.0)
	await _until(bat.M.WRAP)
	await t.wait(1.2)
	t.check("you have more than a second", t.duck.hp == 5 and bat.mood == bat.M.WRAP)
	await t.wait(0.6)
	t.check("then it costs one egg, and it lets go by itself", t.duck.hp == 4 and not t.duck.umbrella.seized and bat._cover == null, [t.duck.hp, bat.mood])
	var from: float = t.duck.global_position.x
	Input.action_press("move_right")
	await t.wait(0.8)
	Input.action_release("move_right")
	t.check("and you can walk away", absf(t.duck.global_position.x - from) > 50.0, t.duck.global_position.x - from)
	t.check("without losing another", t.duck.hp == 4, t.duck.hp)


func test_bat_slides_off_an_open_umbrella() -> void:
	await _setup(X + 190.0)
	Input.action_press("umbrella")
	await t.wait(0.7)
	Input.action_press("move_left")
	await _until(bat.M.DROP, 6.0)
	await t.wait(0.9)
	Input.action_release("move_left")
	Input.action_release("umbrella")
	t.check("it lands on its back beside you", bat.mood == bat.M.BACK and bat.helpless and t.duck.hp == 5, [bat.mood, t.duck.hp])


func test_bat_can_be_parried_and_dodged() -> void:
	await _setup(X + 18.0)
	await _until(bat.M.DROP)
	await t.wait(0.12)
	Input.action_press("umbrella")
	await t.wait(0.35)
	Input.action_release("umbrella")
	t.check("opening the umbrella as it falls throws it off", bat.mood == bat.M.BACK and t.duck.hp == 5, [bat.mood, t.duck.hp])
	await _setup(X + 18.0)
	await _until(bat.M.DROP)
	await t.wait(0.1)
	await t.tap("dash")
	await t.wait(0.6)
	t.check("a dash gets you out of the way", bat.mood in [bat.M.DAZED, bat.M.CRAWL] and t.duck.hp == 5 and not t.duck.umbrella.seized, [bat.mood, t.duck.hp])


func test_bat_is_scared_of_a_bloom() -> void:
	await _setup(X + 18.0 - 86.0)
	t.check("it leaves you alone while you stand there", bat.mood == bat.M.HANG)
	await t.tap("umbrella", 0.15)
	await t.wait(0.3)
	t.check("a bloom nearby scares it off its rail", bat.mood == bat.M.BACK and bat.helpless and bat.rig.visible, bat.mood)
	await _setup(X - 150.0)
	await t.tap("umbrella", 0.15)
	await t.wait(0.3)
	t.check("one far away does not", bat.mood == bat.M.HANG, bat.mood)


func test_bat_sweep_has_answers() -> void:
	await _on_the_ground()
	await _until(bat.M.TELL)
	var before: float = 0.0
	var glinted := false
	while bat.mood == bat.M.TELL:
		before += 1.0 / 120.0
		glinted = glinted or bat._tell > 0.0
		await t.physics_frame
	t.check("a wing goes up for half a second, with a glint", before > 0.5 and glinted, before)
	await t.wait(0.5)
	t.check("standing there costs an egg", t.duck.hp == 4, t.duck.hp)
	for answer: String in ["jump", "umbrella", "dash"]:
		await _on_the_ground()
		await _until(bat.M.TELL)
		await t.wait(0.52 if answer != "umbrella" else 0.3)
		Input.action_press(answer)
		await t.wait(0.62)
		Input.action_release(answer)
		t.check("%s is an answer" % answer, t.duck.hp == 5, [t.duck.hp, bat.mood])
	await _on_the_ground(37.0)
	await _until(bat.M.SWAT)
	Input.action_press("umbrella")
	await t.wait(0.3)
	Input.action_release("umbrella")
	t.check("so is a parry, and it falls over", bat.mood == bat.M.BACK and t.duck.hp == 5, [bat.mood, t.duck.hp])


func test_bat_cannot_trap_you_against_a_wall() -> void:
	for wrapped: bool in [true, false]:
		await _setup(X + 18.0)
		var wall := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(20, 400)
		wall.add_child(shape)
		wall.position = Vector2(X + 38.0, 200)  # The duck stands with its beak against it.
		t.room.add_child(wall)
		if wrapped:
			await _until(bat.M.WRAP)
			Input.action_press("move_right")
			await t.tap("dash")
			await t.wait(0.2)
			Input.action_release("move_right")
			t.check("a dash into the wall frees you too", not t.duck.umbrella.seized and t.duck.hp == 5, [bat.mood, t.duck.hp])
		else:
			await _until(bat.M.WRAP)
			await t.wait(2.2)
			t.check("doing nothing costs one egg, not more", t.duck.hp == 4, t.duck.hp)
			for i in 6:  # And the corner is easy to leave.
				Input.action_press("move_left")
				await t.tap("jump", 0.2)
				await t.wait(0.45)
			Input.action_release("move_left")
			t.check("you get out of the corner", t.duck.global_position.x < X - 60.0 and t.duck.hp >= 3, [t.duck.global_position.x, t.duck.hp])


func test_bat_dies_to_one_combo() -> void:
	await _on_the_ground(34.0)
	for i in 4:
		await t.tap("attack", 0.04)
		await t.wait(0.2)
	await t.wait(0.3)
	t.check("four blows are enough", bat.dead and t.duck.hp == 5, [bat.hp, t.duck.hp])
	t.check("it leaves two or three meals", bat.meals in [2, 3], bat.meals)
	await t.wait(1.5)
	t.check("and they fly to you", t.duck.food >= 8, t.duck.food)
	t.get_nodes_in_group("mobs").map(func(m): m.come_back())
	await t.wait(0.1)
	t.check("sleeping brings it back to its rail", not bat.dead and bat.mood == bat.M.HANG and bat.global_position == Vector2(X, RAIL) and bat._drape.visible, bat.mood)


func test_bat_drags_itself_home() -> void:
	await _setup(X - 150.0)
	bat._fright(Vector2(1, 0))
	await t.wait(0.4)
	t.check("it lies there, harmless", bat.helpless)
	t.check("then it climbs back up to its rail", await _until(bat.M.HANG, 14.0), [bat.mood, bat.global_position])


func test_bat_lets_go_when_it_is_gone() -> void:
	await _setup(X + 18.0)
	await _until(bat.M.WRAP)
	bat.free()
	await t.wait(0.1)
	t.check("the umbrella opens again", not t.duck.umbrella.seized)
	await _setup(X + 18.0)
	await _until(bat.M.WRAP)
	t.duck.hp = 1
	await t.wait(1.7)
	t.check("losing your last egg in there ends it too", t.duck.hp <= 0 and not t.duck.umbrella.seized and bat.mood != bat.M.WRAP, [t.duck.hp, bat.mood])


func test_bat_drops_in_front_of_a_sofa() -> void:
	await _setup(X - 120.0)
	var sofa: Node2D = load("res://scripts/furniture.gd").new()
	sofa.kind = "sofa"
	sofa.position = Vector2(X, 300)
	t.room.add_child(sofa)
	await t.wait(0.1)
	t.place(X + 12.0, 299)
	var dropped := await _until(bat.M.DROP)
	Input.action_press("dash")
	await t.wait(0.7)
	Input.action_release("dash")
	t.check("furniture doesn't stop it", dropped and bat.global_position.y > 285.0, bat.global_position)
	await t.wait(0.5)
	t.check("and is solid for it again afterwards", bat._past.is_empty() and bat.get_collision_exceptions().is_empty())
