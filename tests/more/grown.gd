extends RefCounted
## Half grown: what gets better, what goes along, and that every way through is still open.

var t: SceneTree


func top_of_jump() -> float:
	t.place(1000, 298)
	await t.wait(0.4)
	var from: float = t.duck.global_position.y
	var top := from
	Input.action_press("jump")
	for i in 90:
		await t.physics_frame
		top = minf(top, t.duck.global_position.y)
	Input.action_release("jump")
	await t.wait(0.3)
	return from - top


func test_grown_duck_jumps_higher() -> void:
	await t.enter("radio_flat", 1000, 298)
	var small := await top_of_jump()
	t.duck.grown = true
	var big := await top_of_jump()
	t.check("it jumps a little higher", big > small + 5.0 and big > 56.0 and big < 62.5, [small, big])


func glide_length() -> float:
	t.place(1790, -500)
	Input.action_press("umbrella")
	Input.action_press("move_right")
	await t.wait(0.7)
	var from: Vector2 = t.duck.global_position
	for i in 600:
		await t.physics_frame
		if t.duck.global_position.y > from.y + 130.0:
			break
	Input.action_release("umbrella")
	Input.action_release("move_right")
	return (t.duck.global_position.x - from.x) / (t.duck.global_position.y - from.y)


func test_grown_duck_glides_further() -> void:
	await t.enter("long_street", 1790, -500)
	for w in t.get_nodes_in_group("wind"):
		w.free()
	var small := await glide_length()
	t.duck.grown = true
	var big := await glide_length()
	t.check("it glides a little further for every step down", big > small * 1.04 and big < small * 1.35, [small, big])
	t.check("the canopy survives it", not t.duck.umbrella.flipped)


## How far in front of the feet the umbrella's point gets.
func reach_of(swings: int) -> float:
	t.place(1000, 298)
	t.duck.face(1)
	t.duck.combo = swings
	t.duck.combo_wait = 1.0
	await t.wait(0.05)
	var far := 0.0
	await t.tap("attack", 0.03)
	for i in 60:
		await t.physics_frame
		far = maxf(far, t.duck.tip().x - t.duck.global_position.x)
	await t.wait(0.6)
	return far


func test_grown_duck_reaches_further() -> void:
	await t.enter("radio_flat", 1000, 298)
	for swing: int in [0, 3]:
		t.duck.grown = false
		var small := await reach_of(swing)
		t.duck.grown = true
		var big := await reach_of(swing)
		t.check("swing %d reaches a few pixels further" % swing, big > small + 1.5 and big < small + 9.0, [small, big])


func test_grown_duck_has_one_more_egg() -> void:
	await t.enter("radio_flat", 1000, 298)
	t.check("a duckling has five", t.duck.max_hp() == 5)
	t.duck.grown = true
	t.duck.food = 9
	t.duck.hp = 4
	t.duck.rest()
	await t.wait(0.7)
	t.check("sleeping fills all six", t.duck.hp == 6, t.duck.hp)
	await t.tap("jump", 0.05)
	await t.wait(0.8)
	t.duck.hp = 5
	Input.action_press("eat")
	await t.wait(1.0)
	Input.action_release("eat")
	t.check("and so does eating", t.duck.hp == 6 and t.duck.food == 6, [t.duck.hp, t.duck.food])
	t.duck.hp = 1
	t.duck.receive({"dir": Vector2.RIGHT, "damage": 1, "force": 1.0, "strain": 0.3, "at": t.duck.center()})
	await t.wait(2.6)
	t.check("waking up in the nest gives all six back", t.duck.hp == 6 and t.duck.state == t.duck.S.FREE, t.duck.hp)


func test_grown_goes_through_doors_and_saved_games() -> void:
	await t.enter("radio_flat", 60, 298)
	t.duck.grown = true
	t.duck.hp = 6
	var there: bool = await t.through("Stairs", "stairwell")
	t.check("it is still grown behind the door", there and t.duck.grown and t.duck.hp == 6 and t.duck.body.stage == 1.0, [t.duck.grown, t.duck.hp])
	t.check("and stronger", t.duck.umbrella.lift > 2.0 and t.duck.jump_speed() > t.duck.JUMP, t.duck.umbrella.lift)
	t.game.saving = true
	t.duck.respawn_at = t.duck.global_position
	t.game.save_game()
	t.duck.grown = false
	t.game.continue_game()
	for i in 10:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	await t.wait(0.2)
	t.check("a saved game knows it too", t.duck.grown and t.duck.hp == 6 and t.duck.body.stage == 1.0, [t.duck.grown, t.duck.hp])
	# Start the room again after growing up or learning something inside it.
	t.duck.grown = false
	t.game._entered = t.game._pack()
	t.duck.grown = true
	t.duck.knows_tug = true
	t.game.restart_room()
	for i in 10:
		await t.process_frame
	t.room = t.current_scene
	t.duck = t.room.duck
	t.check("starting a room again never makes you small", t.duck.grown and t.duck.knows_tug and t.duck.hp == 6, [t.duck.grown, t.duck.hp])
	t.game.saving = false
	DirAccess.remove_absolute(t.game.SAVE)


func test_grown_duck_fits_through_long_street() -> void:
	await t.enter("long_street", 60, 298)
	t.duck.grown = true
	var stuck := []
	for house: Node2D in t.room.get_children().filter(func(n): return n is House and not n.only_front):
		var at := house.global_position
		for k in house.rooms.size():
			for side: Array in [[house.left, at.x - 4.0, 1.0], [house.right, at.x + house.width + 4.0, -1.0]]:
				if side[0][k] == 0:
					continue
				var y: float = at.y - k * 190.0 - (42.0 if side[0][k] == 1 else 2.0)  # On the sill, or in the doorway.
				for way: int in [1, -1]:  # In, and out again.
					var from: float = side[1] + (0.0 if way > 0 else side[2] * 16.0)
					var to: float = side[1] + side[2] * (34.0 if way > 0 else -18.0)
					t.place(from, y)
					var press := "move_right" if to > from else "move_left"
					Input.action_press(press)
					var ok := false
					for i in 90:
						await t.physics_frame
						if (t.duck.global_position.x - to) * signf(to - from) > -6.0:
							ok = true
							break
					Input.action_release(press)
					if not ok:
						stuck.append([house.name, k, press, t.duck.global_position])
		for h: Vector3 in house.holes:
			var y := at.y - h.x * 190.0
			for x: float in [at.x + h.y + 6.0, at.x + (h.y + h.z) * 0.5, at.x + h.z - 6.0]:
				t.place(x, y + 40.0)
				t.duck.velocity.y = -300.0
				var top := 999.0
				for i in 60:
					await t.physics_frame
					top = minf(top, t.duck.global_position.y)
				if top > y - 2.0:
					stuck.append([house.name, "hole", x, top - y])
	t.check("every window, door and hole", stuck.is_empty(), stuck)
	var limbs := 0
	var tree: Node2D = t.room.get_node("HouseTree")
	for l: Array in Furniture.LIMBS:
		var x: float = tree.global_position.x + l[1] * 58.0
		var y: float = tree.global_position.y - l[0]
		t.place(x, y + 30.0)
		t.duck.velocity.y = -280.0
		await t.wait(0.9)
		limbs += int(absf(t.duck.global_position.y - y) < 4.0)
	t.check("up through every limb of the tree", limbs == Furniture.LIMBS.size(), limbs)


func test_grown_moment_happens_once() -> void:
	await t.enter("radio_flat", 1000, 298)
	t.duck.hp = 2
	t.duck.grow()
	await t.wait(0.5)
	t.check("first it only itches", not t.duck.grown and t.duck.state == t.duck.S.GROW)
	t.check("nothing can hurt it now", t.duck.receive({"dir": Vector2.RIGHT, "damage": 1, "force": 1.0, "strain": 0.3, "at": t.duck.center()}) == "none")
	await t.wait(1.6)
	t.check("then it is half grown, for good", t.duck.grown and t.game.done.has("grown") and t.duck.hp == 6, t.duck.hp)
	t.check("and you are told", t.room.hud._banner == "YOU HAVE GROWN", t.room.hud._banner)
	await t.wait(3.4)
	t.check("a few steps later you are in charge again", t.duck.state == t.duck.S.FREE and t.duck.on_floor and t.duck.body.stage == 1.0 and t.duck.waking == 0.0, t.duck.S.keys()[t.duck.state])
	t.duck.grow()
	t.check("it never happens twice", t.duck.state == t.duck.S.FREE)
