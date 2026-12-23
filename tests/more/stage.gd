extends RefCounted
## The stage of a boss fight: the entrance, the flashes, and that none of it changes the fight.

var t: SceneTree


func _near_the_heron() -> void:
	await t._fresh()
	t.duck.hp = 5
	t.place(1150, 298)


func test_stage_entrance_never_hurts() -> void:
	t.game._seen.erase("met heron")
	await _near_the_heron()
	Input.action_press("move_right")  # Straight at it, all the way through.
	var least := 5
	var rising := 0
	for i in 1200:
		await t.physics_frame
		if t.heron.state == t.heron.S.RISE:
			rising += 1
			least = mini(least, t.duck.hp)
		elif t.heron.state != t.heron.S.SLEEP:
			break
	Input.action_release("move_right")
	t.check("walking up to it starts the entrance", rising > 240, rising)
	t.check("nothing can hurt you while it rises", least == 5, least)
	t.check("and then the fight begins", t.heron.awake(), t.heron.state)
	t.check("in the dark", t.room.stage.dark > 0.7, t.room.stage.dark)
	t.check("with the way back closed", not t.room.wall_shape.disabled)


func test_stage_entrance_is_short_the_second_time() -> void:
	t.game._seen["met heron"] = true
	await _near_the_heron()
	t.place(1250, 298)
	var steps := 0
	while not t.heron.awake() and steps < 1200:
		await t.physics_frame
		steps += 1
	t.check("the second time it wakes within two seconds", steps < 260, steps)
	await _near_the_heron()
	t.place(1250, 298)
	await t.wait(0.3)
	t.check("it is still rising", t.heron.state == t.heron.S.RISE, t.heron.state)
	await t.tap("attack")
	await t.wait(0.15)
	t.check("and any button ends it", t.heron.phase >= 3 or t.heron.awake(), [t.heron.state, t.heron.phase])
	t.game._seen.erase("met heron")


func test_stage_storm_cannot_strobe() -> void:
	await _near_the_heron()
	t.heron.wake()
	t.heron._rest = 9999.0
	t.heron.hp = 300.0
	t.heron._angry = true
	var stage: Node2D = t.room.stage
	var flashes := 0
	var last := -9.0
	var closest := 99.0
	var was := 0.0
	var now := 0.0
	stage.storm = 1.0
	for i in 1500:
		t.duck.hp = 5
		if i % 50 == 0:  # Somebody asks for flashes all the time.
			stage._next_flash = 0.0
			t.game.impact(0.06)
		await t.process_frame
		now += t.root.get_process_delta_time() / Engine.time_scale  # In real time, as an eye sees it.
		var bright: float = maxf(stage.flash, 1.0 if t.game.impact_left > 0.0 or t.game.fx.flat_left > 0.0 else 0.0)
		if bright > 0.3 and was <= 0.3:
			flashes += 1
			closest = minf(closest, now - last)
			last = now
		was = bright
	t.check("the storm does flash", flashes > 3, flashes)
	t.check("but never twice within three quarters of a second", closest > 0.75, closest)


func test_stage_wind_never_moves_the_duck() -> void:
	await _near_the_heron()
	t.heron.wake()
	t.heron._rest = 9999.0
	await t.wait(0.5)
	t.heron.set_physics_process(false)
	t.place(1000, 298)
	Input.action_press("umbrella")
	await t.wait(0.5)
	var from: float = t.duck.global_position.x
	t.room.stage.storm = 1.0
	t.room.stage.gust(1600.0, -1.0, 1.5)
	await t.wait(1.2)
	Input.action_release("umbrella")
	t.check("the storm blows past an open umbrella", absf(t.duck.global_position.x - from) < 1.0, t.duck.global_position.x - from)


func test_stage_goes_away_when_you_die_or_win() -> void:
	await _near_the_heron()
	t.heron.wake()
	await t.wait(2.5)
	t.check("the evening is gone in the fight", not t.room.backdrop.visible, t.room.stage.dark)
	t.duck.hp = 1
	t.duck.invuln = 0.0
	t.duck.receive({"dir": Vector2.LEFT, "damage": 1, "force": 1.0, "strain": 0.3, "at": t.duck.center()})
	await t.wait(4.0)
	t.check("dying brings it back", t.room.backdrop.visible and t.room.stage.dark == 0.0, t.room.stage.dark)
	t.check("the new heron has the same stage", t.room.heron.stage == t.room.stage)
	await _near_the_heron()
	t.heron.wake()
	await t.wait(1.0)
	t.heron.take_hit({"damage": 9999.0, "poise": 0.0, "at": t.heron.chest(), "dir": Vector2.RIGHT, "power": 1.0, "kind": "stab"})
	await t.wait(13.0)
	t.check("and so does winning", t.room.backdrop.visible and t.room.stage.dark == 0.0, t.room.stage.dark)
	t.check("the ground has its own colours again", (t.room.get_node("Ground") as Node2D).modulate.is_equal_approx(Color.WHITE), t.room.get_node("Ground").modulate)


func test_stage_effects_stay_within_their_limits() -> void:
	await _near_the_heron()
	var fx: Node2D = t.game.fx
	for i in 60:
		var at := Vector2(1200 + randf_range(-200, 200), 280)
		fx.blow(at, Vector2.from_angle(randf() * TAU), randf() * 2.0)
		fx.landing(at, 1.0, i % 2 == 0)
		fx.parry(at)
		fx.finish_stab(at, Vector2.RIGHT)
		fx.finish_burst(at, Vector2.RIGHT)
		fx.gale(at, -1.0, 100.0)
		fx.scrap(at, Vector2(40, -100), 300.0, Color.GRAY)
		await t.process_frame
	t.check("no more bits than allowed", fx._n <= fx.LIMIT, fx._n)
	t.check("no more than five cuts", fx.cuts.size() <= fx.MAX_CUTS, fx.cuts.size())
	t.check("no more than four waves", fx.waves.size() <= fx.MAX_WAVES, fx.waves.size())
	await t.wait(4.0)
	t.check("and all of it goes away", fx._n == 0 and fx._shapes.is_empty() and fx.cuts.is_empty(), [fx._n, fx._shapes.size(), fx.cuts.size()])


func test_stage_finishing_move_cuts_the_screen() -> void:
	await _near_the_heron()
	t.place(1250, 298)
	t.heron.wake()
	await t.wait(0.3)
	t.game._impact_wait = 0.0
	t.heron._lose_balance(999.0)
	await t.wait(0.6)
	t.place(t.heron.global_position.x + t.heron.dir * 45.0, 298)
	await t.tap("attack")
	var most := 0
	var flat := 0
	for i in 200:
		await t.process_frame
		most = maxi(most, t.game.fx.cuts.size())
		flat += int(t.game.fx.flat_left > 0.0)
	t.check("the finishing move cuts the picture five times", most == 5, most)
	t.check("and there is a blink of nothing but shapes", flat > 2 and flat < 40, flat)
	t.check("then the picture is whole again", t.game.fx.cuts.is_empty(), t.game.fx.cuts.size())


# --------------------------------------------------------------------------- the last stop

func _at_the_stop(x: float) -> Node2D:
	await t.enter("last_stop", x, 298)
	t.duck.hp = 5
	return t.room.boss


func test_stage_good_boy_meets_you_first() -> void:
	t.game._seen.erase("met good_boy")
	var dog := await _at_the_stop(1440.0)
	var steps := 0
	while not dog.awake() and steps < 1500:
		await t.physics_frame
		steps += 1
	t.check("he remembers somebody before he gets up", steps > 450 and steps < 700, steps)
	t.check("nobody is hurt by it", t.duck.hp == 5, t.duck.hp)
	await t.wait(2.0)
	t.check("then the fight begins", dog.state != dog.S.RISE and not t.room.wall_shape.disabled, dog.state)
	dog = await _at_the_stop(1440.0)
	steps = 0
	while not dog.awake() and steps < 1500:
		await t.physics_frame
		steps += 1
	t.check("the second time he gets up at once", steps < 60, steps)


func test_stage_good_boy_runs_to_somebody() -> void:
	var dog := await _at_the_stop(1900.0)
	dog.wake()
	dog.hope = true
	dog.global_position.x = 1500.0
	dog.attack(dog.S.RUN)
	var stood := false
	var gone := false
	var bright := 0.0
	for i in 700:
		await t.physics_frame
		t.duck.hp = 5
		if is_instance_valid(dog._bus):
			stood = stood or dog._bus._she > 0.9
			bright = maxf(bright, t.room.stage.gloom)
			gone = gone or (dog.state == dog.S.RUN and dog.phase == 2 and dog._bus._she <= 0.0)
		if dog.state == dog.S.WALK:
			break
	t.check("somebody stands in the door of the lit bus", stood)
	t.check("nobody does when he gets there", gone)
	t.check("around it the street is dark", bright > 0.5, bright)


func test_stage_good_boy_remembers_three_times() -> void:
	for n in 3:
		var dog := await _at_the_stop(1500.0)
		dog.wake()
		dog.body.stage = n
		dog.hp = dog.MAX_HP - dog.STAGE * n
		dog.hope = n > 0
		dog._go(dog.S.DOWN)
		t.game._impact_wait = 0.0
		dog._break()
		var most := 0.0
		for i in 60:
			await t.process_frame
			most = maxf(most, t.room.stage.memory)
		t.check("memory %d fills the picture" % (n + 1), most > 0.95, most)
		t.check("and nothing may flash into it", not t.game.fx.may_flash())
		await t.wait(4.0)
		t.check("then it is gone", t.room.stage.memory == 0.0, t.room.stage.memory)


func test_stage_good_boy_dark_goes_away() -> void:
	var dog := await _at_the_stop(1500.0)
	dog.wake()
	dog.hope = true
	await t.wait(4.0)
	var m: ShaderMaterial = t.room.post.material
	t.check("the storm is dark", m.get_shader_parameter("darkness") > 0.5, m.get_shader_parameter("darkness"))
	t.duck.hp = 1
	t.duck.invuln = 0.0
	t.duck.receive({"dir": Vector2.LEFT, "damage": 1, "force": 1.0, "strain": 0.3, "at": t.duck.center()})
	await t.wait(4.0)
	t.check("dying brings the evening back", m.get_shader_parameter("darkness") == 0.0, m.get_shader_parameter("darkness"))
