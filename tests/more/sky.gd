extends RefCounted
## The sky over Empty Windows: its moods, its storms, and the one lit window.

const MOODS := ["street", "high", "yard", "stop", "inside", "after"]

var t: SceneTree


## A boss that only makes weather.
class Weather extends Node2D:
	var id := "nobody"
	var much := 0.0
	func storm() -> float: return much
	func active() -> bool: return false
	func awake() -> bool: return true


func _backdrop(mood: String) -> CityBackdrop:
	var b := CityBackdrop.new()
	b.mood = mood
	t.root.add_child(b)
	return b


func test_sky_every_mood_at_every_height() -> void:
	for mood: String in MOODS:
		var b := _backdrop(mood)
		for y in [10.0, -300.0, -660.0, -1300.0]:
			for storm in [0.0, 1.0, 0.0]:
				b.storm = storm
				b.follow(Vector2(1200.0 + y, y), 0.05)
				await t.process_frame
		t.check("%s has a plant on its horizon" % mood, b._town.has("plant"), b._town.keys())
		b.free()
	var gold := _backdrop("after")
	t.check("after is the golden evening", gold.after == 1.0, gold.after)
	gold.free()


func test_sky_rooms_find_their_own_mood() -> void:
	for r: Array in [["long_street", "street"], ["washing_lines", "high"], ["playground", "yard"], ["last_stop", "stop"], ["school", "inside"]]:
		await t.enter(r[0], 300, 290)
		t.check("%s is a %s" % r, t.room.backdrop is CityBackdrop and t.room.backdrop.mood == r[1], t.room.backdrop.get("mood"))
	t.game.done["good_boy"] = true
	await t.enter("long_street", 300, 290)
	t.check("the evening is golden once the dog is home", t.room.backdrop.after == 1.0, t.room.backdrop.after)
	t.game.done.clear()


func test_sky_storm_follows_the_boss_and_tears_open() -> void:
	await t.enter("long_street", 2010, 290)
	var w := Weather.new()
	t.room.add_child(w)
	t.room.boss = w
	w.global_position = Vector2(2100, 290)
	w.much = 1.0
	await t.wait(2.0)
	var b: CityBackdrop = t.room.backdrop
	t.check("the boss closes the sky", b.storm > 0.95, b.storm)
	t.check("it rains near and far", t.room.air._swarms["rain"].visible and t.room.air._swarms["rain_mid"].visible and b._rain.visible)
	t.check("nothing has torn yet", b.tear == 0.0, b.tear)
	w.much = 0.0
	await t.wait(4.5)
	t.check("the rain stops", b.storm == 0.0 and not t.room.air._swarms["rain"].visible, b.storm)
	t.check("the clouds tear open", b.tear > 0.8, b.tear)
	t.check("the light falls where the boss is", absf(t.room.air.tear_at - 2100.0) < 1.0, t.room.air.tear_at)
	for i in 700:
		b.follow(b.global_position, 0.05)
	t.check("and close again some time later", b.tear == 0.0, b.tear)


func test_sky_lightning_never_strobes() -> void:
	var b := _backdrop("stop")
	b.storm = 1.0
	var at: Array[float] = []
	var now := [0.0]
	b.lightning.connect(func(): at.append(now[0]))
	var up := 0
	var was := 0.0
	for i in 6000:
		now[0] += 0.02
		b.follow(Vector2(300, 10), 0.02)
		if b.flash > 0.5 and was <= 0.5:
			up += 1
		was = b.flash
	var gap := 99.0
	for i in range(1, at.size()):
		gap = minf(gap, at[i] - at[i - 1])
	t.check("there is lightning in two minutes of storm", at.size() > 8, at.size())
	t.check("but never twice within five seconds", gap >= 4.9, gap)
	t.check("and every flash is bright once or twice, not more", up <= at.size() * 2, [up, at.size()])
	b.free()


func test_sky_only_one_window_is_lit() -> void:
	await t.enter("long_street", 3344, -150)
	await t.wait(0.6)
	t.check("the far window is dark when you stand in front of the real one", t.room.backdrop._real_one_near())
	t.duck.global_position = Vector2(1735, -272)
	await t.wait(2.5)
	t.check("and lit when you are far away", not t.room.backdrop._real_one_near())


func test_sky_costs_next_to_nothing() -> void:
	await t.enter("long_street", 2300, 140)
	var best := 1e9
	for k in 30:
		var from := Time.get_ticks_usec()
		for i in 10:
			t.room.backdrop.follow(t.room.camera.position - Vector2(320, 180), 0.016)
			t.room.air.follow(t.room.camera.position - Vector2(320, 180), 0.016)
		best = minf(best, (Time.get_ticks_usec() - from) / 10.0)
	t.check("less than half a millisecond of script a frame", best < 500.0, best)
	var size := 0
	for f in DirAccess.get_files_at("res://art"):
		if f.ends_with(".png") and (f.begins_with("sky_") or f.begins_with("city_")):
			size += FileAccess.get_file_as_bytes("res://art/" + f).size()
	t.check("less than 3 MB of pictures", size < 3000000, size)
