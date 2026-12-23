extends RefCounted
## The siren outdoors: what it costs, what keeps you safe, when it comes and when it never does. Also the counter.
## Most of it happens in tests/siren_yard.tscn, which has high ground (y 236), low ground (y 300), smog up to
## y 268, a hut, ponds and a nest.

const YARD := "res://tests/siren_yard.tscn"
const HIGH := Vector2(200, 234)
const LOW := Vector2(500, 298)

var t: SceneTree


## Something in the group "mobs" that remembers what it was told.
class Listener:
	extends Node2D

	var told: Array[bool] = []

	func siren(on: bool) -> void:
		told.append(on)


## Something that is always about to run into you.
class Charger:
	extends Node2D

	func touch_hit() -> Dictionary:
		return {"damage": 1, "force": 1.0, "strain": 0.2, "strike": true}

	func touch_at(_at: Vector2, _r: float) -> Vector2:
		return Vector2.INF


func _yard(at: Vector2, heard := true) -> void:
	SirenClock.rest()
	SirenClock.wait = 9999.0
	await t._fresh(YARD)
	if heard:
		t.game.done["heard_siren"] = true
	t.place(at.x, at.y)
	t.duck.food = 6
	t.duck.hp = 5
	await t.wait(0.8)


func _at(event: int, seconds := 0.0) -> void:
	SirenClock.event = event
	SirenClock.t = seconds
	t.room._begin()


func _none() -> void:
	for a: String in t.ACTIONS:
		Input.action_release(a)
	SirenClock.rest()


# --------------------------------------------------------------------------- what burns, and what doesn't

func test_siren_rain_eats_food_first_then_eggs() -> void:
	await _yard(HIGH)
	t.duck.food = 3
	_at(SwampRoom.RAIN, 2.0)
	await t.wait(0.75)
	t.check("a mistake costs nothing at first", t.duck.food == 3 and t.duck.hp == 5, t.duck.food)
	await t.wait(1.0)
	t.check("then about a seed every 0.8 seconds", t.duck.food == 1, t.duck.food)
	await t.wait(0.8)
	t.check("the food goes first", t.duck.food == 0 and t.duck.hp == 5, [t.duck.food, t.duck.hp])
	await t.wait(1.7)
	t.check("an egg takes longer", t.duck.hp == 5, t.duck.hp)
	await t.wait(0.5)
	t.check("about two seconds", t.duck.hp == 4, t.duck.hp)
	await t.wait(2.0)
	t.check("and then the next one", t.duck.hp == 3, t.duck.hp)
	_none()


func test_siren_warning_and_clearing_hurt_nobody() -> void:
	await _yard(HIGH)
	_at(SwampRoom.WARNING)
	await t.wait(7.9)
	t.check("eight seconds of warning without a scratch", t.room.event == SwampRoom.WARNING and t.duck.food == 6 and t.duck.hp == 5, [t.room.event, t.duck.food])
	_at(SwampRoom.OVER)
	t.duck.food = 0
	await t.wait(1.5)
	t.check("the last drops are harmless", t.duck.hp == 5, t.duck.hp)
	_none()


func test_siren_umbrella_keeps_it_off_standing_and_walking() -> void:
	await _yard(HIGH + Vector2(-120, 0))
	_at(SwampRoom.WARNING, 6.0)
	Input.action_press("umbrella")
	await t.wait(3.5)
	t.check("in the rain it goes up by itself", t.duck.aim_dir().y < -0.98, t.duck.aim_dir())
	t.check("and the duck stands dry", t.duck.burning == 0 and t.duck.food == 6)
	var x: float = t.duck.global_position.x
	Input.action_press("move_right")
	await t.wait(1.6)
	t.check("it walks under it", t.duck.global_position.x - x > 115.0, t.duck.global_position.x - x)
	t.check("still dry", t.duck.food == 6 and t.duck.hp == 5, t.duck.food)
	Input.action_release("move_right")
	Input.action_press("move_left")
	await t.wait(0.4)
	t.check("and turns around under it", t.duck.facing == -1 and t.duck.under_umbrella(), t.duck.facing)
	await t.wait(1.0)
	t.check("dry all the way back", t.duck.food == 6 and t.duck.hp == 5, t.duck.food)
	t.check("it has understood", t.game.done.has("dry_walk"))
	_none()


func test_siren_umbrella_overhead_while_gliding() -> void:
	await _yard(Vector2(2200, -200))
	_at(SwampRoom.RAIN, 4.0)
	Input.action_press("umbrella")
	Input.action_press("move_right")
	await t.wait(1.8)
	t.check("a glide through the rain is dry", t.duck.food == 6 and not t.duck.on_floor, [t.duck.food, t.duck.on_floor])
	_none()


func test_siren_shield_forwards_leaves_the_back_wet() -> void:
	await _yard(HIGH)
	var foe := Charger.new()
	foe.add_to_group("touchy")
	t.room.add_child(foe)
	foe.global_position = t.duck.global_position + Vector2(70, 0)
	_at(SwampRoom.RAIN, 3.0)
	Input.action_press("umbrella")
	await t.wait(0.6)
	t.check("something charges: it points at that", t.duck.aim_dir().x > 0.9, t.duck.aim_dir())
	t.check("and the rain finds the back", t.duck.burning == 1)
	foe.free()
	await t.wait(0.3)
	t.check("when it is gone the umbrella goes back up", t.duck.under_umbrella() and t.duck.burning == 0, t.duck.aim_dir())
	_none()


func test_siren_roof_keeps_it_off() -> void:
	await _yard(Vector2(1100, 238))
	_at(SwampRoom.RAIN, 2.0)
	await t.wait(4.0)
	t.check("in the hut nothing happens", t.duck.food == 6 and t.duck.hp == 5, t.duck.food)
	t.place(1010, 238)
	await t.wait(1.3)
	t.check("one step outside it does", t.duck.food < 6, t.duck.food)
	_none()


func test_siren_smog_is_below_its_surface_and_nowhere_else() -> void:
	await _yard(LOW)
	_at(SwampRoom.RAIN, 7.0)
	await t.wait(0.05)
	var flood: float = t.room.flood
	t.check("it has reached its height", absf(t.room.smog_y() - flood) < 0.5, t.room.smog_y())
	for y: float in [flood - 30.0, flood - 4.0]:
		t.check("above it you breathe", not t.room.in_smog(Vector2(500, y)), y)
	for y: float in [flood + 6.0, flood + 40.0]:
		t.check("below it you don't", t.room.in_smog(Vector2(500, y)), y)
	Input.action_press("umbrella")
	await t.wait(3.0)
	t.check("the umbrella is no help down there", t.duck.food < 6, t.duck.food)
	Input.action_release("umbrella")
	var hut := Shelter.new()
	hut.size = Vector2(120, 80)
	t.room.add_child(hut)
	hut.global_position = Vector2(440, 226)
	var food: int = t.duck.food
	await t.wait(2.0)
	t.check("but a shelter keeps it out, however low it is", t.duck.food == food, t.duck.food)
	_none()


func test_siren_bloom_blows_a_hole_into_smog() -> void:
	await _yard(LOW)
	_at(SwampRoom.RAIN, 8.0)
	await t.wait(0.3)
	t.check("in the smog", t.duck.burning == 2)
	Input.action_press("umbrella")
	await t.wait(0.35)
	t.check("a bloom, and for a moment there is air", t.duck.burning == 0, t.duck.burning)
	await t.wait(1.3)
	t.check("then it closes in again", t.duck.burning == 2, t.duck.burning)
	_none()


# --------------------------------------------------------------------------- when it comes

func test_siren_never_before_the_lesson() -> void:
	await _yard(HIGH, false)
	SirenClock.wait = -5.0
	await t.wait(12.6)
	t.check("nobody has heard it, so it does not come", t.room.event == SwampRoom.CALM, t.room.event)
	var lesson := SirenLesson.new()
	t.room.add_child(lesson)
	lesson.global_position = t.duck.global_position + Vector2(200, 0)
	await t.wait(0.2)
	t.check("nor from far away", t.room.event == SwampRoom.CALM)
	lesson.global_position = t.duck.global_position
	await t.wait(0.1)
	t.check("the lesson sounds the first one", t.room.event == SwampRoom.WARNING and t.game.siren, t.room.event)
	_none()
	t.room._begin()
	await t.wait(0.3)
	t.check("and only once", t.room.event == SwampRoom.CALM and t.game.done.has("heard_siren"))


func test_siren_never_right_after_you_arrive() -> void:
	await _yard(HIGH)
	SirenClock.wait = 0.0
	await t.wait(10.9)
	t.check("not in the first twelve seconds", t.room.event == SwampRoom.CALM, t.room._here)
	await t.wait(1.0)
	t.check("but right after", t.room.event == SwampRoom.WARNING, t.room._here)
	_none()


func test_siren_runs_its_course_and_waits_again() -> void:
	await _yard(Vector2(1100, 238))
	var seen: Array[int] = []
	t.room.event_changed.connect(func(now: int): seen.append(now))
	t.room.start_siren()
	t.check("Game.siren from the first sound", t.game.siren)
	await t.wait(8.1)
	t.check("then rain", t.room.event == SwampRoom.RAIN and t.game.siren, t.room.event)
	await t.wait(20.0)
	t.check("then it is over", t.room.event == SwampRoom.OVER and not t.game.siren, t.room.event)
	await t.wait(10.0)
	t.check("and calm", t.room.event == SwampRoom.CALM, t.room.event)
	t.check("one after the other", seen == [SwampRoom.WARNING, SwampRoom.RAIN, SwampRoom.OVER, SwampRoom.CALM], seen)
	t.check("for two and a half to four minutes", SirenClock.wait > 140.0 and SirenClock.wait <= 240.0, SirenClock.wait)
	t.check("nothing is left of the sky", t.room.dark_now() == 0.0 and t.room.rain_now() == 0.0 and t.room.smog_now() == 0.0)
	_none()


func test_siren_never_in_a_boss_fight() -> void:
	t.game.done["heard_siren"] = true
	await t.enter("heron_water", 1200, 298)
	SirenClock.wait = 0.0
	t.room._here = 100.0
	t.room.start_siren()
	await t.wait(0.5)
	t.check("the heron brings its own weather", t.room.event == SwampRoom.CALM and not t.game.siren, t.room.event)
	_at(SwampRoom.RAIN, 3.0)
	await t.wait(0.1)
	t.check("one that comes along from next door ends here", t.room.event == SwampRoom.CALM and not t.game.siren, t.room.event)
	_none()


func test_siren_goes_on_in_the_next_room() -> void:
	t.game.done["heard_siren"] = true
	await t.enter("fish_ponds", 300, 290)
	_at(SwampRoom.WARNING, 3.0)
	await t.wait(0.5)
	var there: bool = await t.through("Pumps", "pump_house")
	t.check("inside the pump house it still sounds", there and t.room.event == SwampRoom.WARNING and t.game.siren, [t.room.event, t.room.event_t])
	t.check("at the same second", t.room.event_t > 3.4 and t.room.event_t < 6.5, t.room.event_t)
	_at(SwampRoom.RAIN, 6.0)
	t.duck.food = 6
	await t.wait(3.0)
	t.check("indoors nothing burns", t.duck.food == 6 and t.duck.hp == 5, t.duck.food)
	var back: bool = await t.through("Out", "fish_ponds")
	t.check("and outside it rains", back and t.room.event == SwampRoom.RAIN and t.room.event_t > 9.0, [t.room.event, t.room.event_t])
	t.check("with the music of the rain", t.root.get_node("Music").place == "black_rain", t.root.get_node("Music").place)
	_none()
	t.room._begin()
	SirenClock.wait = 77.0
	there = await t.through("Pumps", "pump_house")
	t.check("the quiet goes on as well", SirenClock.wait < 77.0 and SirenClock.wait > 72.0, SirenClock.wait)
	_none()


func test_siren_starting_the_room_again_clears_the_sky() -> void:
	await _yard(HIGH)
	_at(SwampRoom.RAIN, 5.0)
	t.room.queue_free()
	await t.process_frame
	t.room = load(YARD).instantiate()
	t.root.add_child(t.room)
	t.current_scene = t.room
	t.duck = t.room.duck
	await t.wait(0.2)
	t.check("the same room again begins calm", t.room.event == SwampRoom.CALM and not t.game.siren, t.room.event)
	_none()


func test_siren_tells_the_animals() -> void:
	await _yard(Vector2(1100, 238))
	var one := Listener.new()
	one.add_to_group("mobs")
	t.room.add_child(one)
	t.room.start_siren()
	await t.wait(0.3)
	t.check("they need a moment to understand", one.told.is_empty(), one.told)
	await t.wait(0.8)
	t.check("then they hide", one.told == [true], one.told)
	_at(SwampRoom.RAIN, 19.5)
	await t.wait(1.0)
	t.check("and come out when it is over", one.told == [true, false], one.told)
	_none()


# --------------------------------------------------------------------------- sleeping, dying, and what comes after

func test_siren_passes_while_you_sleep() -> void:
	await _yard(Vector2(120, 234))
	_at(SwampRoom.WARNING, 2.0)
	t.duck.hp = 3
	t.room.get_node("Nest").use()
	await t.wait(0.2)
	Input.action_press("move_right")  # Tossing and turning.
	await t.wait(1.0)
	t.check("it sleeps through it", t.duck.state == t.duck.S.REST, t.duck.state)
	await t.wait(3.5)
	t.check("and wakes when it is over", t.room.event == SwampRoom.OVER or t.room.event == SwampRoom.CALM, t.room.event)
	t.check("with every egg", t.duck.hp == 5 and t.duck.food >= 2, [t.duck.hp, t.duck.food])
	t.check("and gets up", t.duck.state != t.duck.S.REST and not t.duck.dreaming, t.duck.state)
	_none()


func test_siren_death_starts_clean() -> void:
	await _yard(HIGH)
	t.duck.respawn_at = Vector2(120, 234)
	t.duck.hp = 1
	t.duck.food = 0
	_at(SwampRoom.RAIN, 3.0)
	for i in 1200:
		await t.physics_frame
		if t.duck.hp > 1:
			break
	t.check("it wakes up at its nest", t.duck.hp == 5 and absf(t.duck.global_position.x - 120.0) < 6.0, [t.duck.hp, t.duck.global_position])
	t.check("under a clear sky", t.room.event == SwampRoom.CALM and not t.game.siren and t.room.wet_now() == 0.0, t.room.event)
	t.check("with a whole wait ahead", SirenClock.wait > 140.0, SirenClock.wait)
	await t.wait(2.0)
	t.check("and nothing goes on burning", t.duck.hp == 5 and t.duck.burning == 0)
	_none()


func test_siren_leaves_food_everywhere() -> void:
	await _yard(HIGH)
	t.duck.food = 0
	_at(SwampRoom.OVER, 0.5)
	await t.wait(5.0)
	var all: Array = t.get_nodes_in_group("siren_food")
	t.check("worms and beetles come out", all.size() >= 12, all.size())
	t.check("on dry land, where you can walk", all.all(func(f): return absf(t.room.sky.map.roof(f.global_position.x) - f.global_position.y) < 3.0))
	var near: Array = all.filter(func(f): return f.visible and absf(f.global_position.x - t.duck.global_position.x) < 330.0)
	t.check("many of them close by", near.size() >= 6, near.size())
	t.place(near[0].global_position.x, near[0].global_position.y - 2.0)
	await t.wait(0.2)
	t.check("and you can eat them", t.duck.food >= 1, t.duck.food)
	_none()


func test_siren_is_fair_to_whoever_does_the_right_thing() -> void:
	await _yard(Vector2(420, 298))  # On low ground, when the first sound comes.
	t.room.start_siren()
	await t.wait(3.0)  # Time to wonder what that is.
	Input.action_press("move_left")
	for i in 900:
		await t.physics_frame
		if t.duck.is_on_wall() and t.duck.on_floor:
			t.tap("jump", 0.3)
		if t.duck.global_position.x < 240.0:
			break
	Input.action_release("move_left")
	Input.action_press("umbrella")
	t.check("up on high ground in time", t.duck.global_position.y < 240.0 and t.room.event == SwampRoom.WARNING, [t.duck.global_position, t.room.event_t])
	while t.room.event != SwampRoom.CALM:
		await t.wait(0.5)
	t.check("not one seed, not one egg", t.duck.food >= 6 and t.duck.hp == 5, [t.duck.food, t.duck.hp])
	_none()


func test_siren_random_buttons_never_break_it() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 40
	await _yard(HIGH)
	t.duck.grown = true
	var lowest := 0.0
	for round in 4:
		_at([SwampRoom.WARNING, SwampRoom.RAIN, SwampRoom.RAIN, SwampRoom.OVER][round], [5.0, 1.0, 15.0, 2.0][round])
		for i in 90:
			var a: String = t.ACTIONS[luck.randi() % t.ACTIONS.size()]
			if luck.randf() < 0.55:
				Input.action_press(a)
			else:
				Input.action_release(a)
			await t.wait(0.06)
			lowest = maxf(lowest, t.duck.global_position.y)
	t.check("the duck is still in the room", lowest < 440.0 and t.room.bounds.grow(60.0).has_point(t.duck.global_position), [lowest, t.duck.global_position])
	_none()
	t.room._begin()
	await t.wait(0.3)
	t.check("and the sky is calm again", t.room.event == SwampRoom.CALM and not t.duck.rained_on)


func test_siren_music_follows_the_weather() -> void:
	await _yard(Vector2(1100, 238))
	var music: Node = t.root.get_node("Music")
	while "place" in music.sounding():  # The chime of the test before this one may still ring.
		await t.wait(0.2)
	t.check("first the room's own piece", music.place == "quiet_mud", music.place)
	t.room.start_siren()
	await t.wait(0.1)
	t.check("silence for the siren", music.place == "", music.place)
	_at(SwampRoom.RAIN)
	await t.wait(0.7)
	t.check("the black rain comes in with the first drops", music.place == "black_rain" and music.sounding() == ["black_rain"], music.sounding())
	_at(SwampRoom.OVER)
	await t.wait(1.0)
	t.check("then only frogs", music.sounding().is_empty(), music.sounding())
	await t.wait(4.0)
	t.check("and the room's own piece again", music.place == "quiet_mud" and music.sounding() == ["quiet_mud"], music.sounding())
	_none()


# --------------------------------------------------------------------------- the counter

func test_counter_clicks_faster_the_closer_you_are() -> void:
	await _yard(HIGH)
	var hot := HotSpot.new()
	hot.radius = 200.0
	t.room.add_child(hot)
	hot.global_position = Vector2(2300, 232)
	t.place(2300, 238)
	await t.wait(1.0)
	t.check("nobody carries it yet, so nobody hears it", t.duck.box.clicks == 0, t.duck.box.clicks)
	t.game.done["counter"] = true
	var many: Array[int] = []
	for off: float in [400.0, 130.0, 60.0, 0.0]:
		t.place(2300.0 - off, 238)
		await t.wait(0.8)
		var was: int = t.duck.box.clicks
		await t.wait(4.0)
		many.append(t.duck.box.clicks - was)
	t.check("a click now and then far away", many[0] <= 7, many)
	t.check("more the closer it gets", many[0] < many[1] and many[1] < many[2] and many[2] < many[3], many)
	t.check("a crackle right beside it", many[3] > 100, many)
	t.check("and it never hurts", t.duck.hp == 5 and t.duck.food == 6)
	_none()


func test_counter_hears_smog_and_rain() -> void:
	await _yard(HIGH)
	t.game.done["counter"] = true
	var calm: float = CounterBox.heat_at(HIGH, t)
	_at(SwampRoom.RAIN, 8.0)
	var out: float = CounterBox.heat_at(HIGH, t)
	var under: float = CounterBox.heat_at(Vector2(1100, 230), t)
	var deep: float = CounterBox.heat_at(LOW, t)
	t.check("quiet, a roof, the rain, the smog", calm < under and under < out and out < deep, [calm, under, out, deep])
	_none()


func test_counter_is_picked_up_and_saved() -> void:
	await _yard(HIGH)
	var it := CounterPickup.new()
	t.room.add_child(it)
	it.global_position = t.duck.global_position + Vector2(10, 0)
	await t.wait(0.1)
	t.check("it lies in reach", it.in_reach(t.duck.global_position))
	t.game.saving = true
	it.use()
	await t.wait(1.0)
	t.check("the duck has it", t.game.done.has("counter") and not is_instance_valid(it))
	t.check("and so does the saved game", t.game.read_save().get("done", {}).has("counter"))
	t.game.saving = false
	DirAccess.remove_absolute(t.game.SAVE)
	var again := CounterPickup.new()
	t.room.add_child(again)
	await t.wait(0.1)
	t.check("there is only one", not is_instance_valid(again))
	_none()


func test_counter_swings_from_the_umbrella() -> void:
	await _yard(HIGH)
	t.game.done["counter"] = true
	await t.wait(0.5)
	var box: Node2D = t.duck.box
	var worst := 0.0
	var side := 0.0
	Input.action_press("move_right")
	for i in 240:
		if i == 120:
			Input.action_press("umbrella")
		await t.physics_frame
		var hold: Vector2 = t.duck.hand() + t.duck.to_world_dir(t.duck.umbrella.handle_end())
		worst = maxf(worst, box._at.distance_to(hold))
		side = maxf(side, absf(box._at.x - hold.x))
	t.check("it lags behind", side > 1.5, side)
	t.check("but the strap holds", worst < CounterBox.STRAP + 6.0, worst)
	_none()
