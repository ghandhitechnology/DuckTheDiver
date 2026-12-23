extends RefCounted
## The music player, without a sound: in a muted game it only pretends to play and keeps its own time.
## Its clock is moved by hand here, so a whole fight takes no time at all.

const STEP := 1.0 / 60.0

var t: SceneTree
var music: Node


func _begin() -> void:
	music = t.root.get_node("Music")
	music.set_process(false)
	for d in music._decks:
		d.stop()
	music._calm()
	music.place = ""
	music.playing = ""
	music.volume = 0.0
	music.heat = 0.0
	music._scene = t.current_scene


func _end() -> void:
	music.enter("")
	for d in music._decks:
		d.stop()
	music.set_process(true)


func _run(seconds: float) -> void:
	for i in ceili(seconds / STEP):
		music._process(STEP * Engine.time_scale)


func _on() -> int:
	return music._decks.filter(func(d): return d.on()).size()


func _is(pieces: Array) -> bool:
	return Array(music.sounding()) == pieces


func test_music_files_fit_together() -> void:
	_begin()
	for id: String in music.BOSSES:
		for piece: String in music.BOSSES[id].values():
			t.check("%s is there and has its numbers" % piece, music.exists(piece) and music.PIECES.has(piece))
	for piece: String in music.PIECES:
		if not music.exists(piece):
			continue
		var p: Dictionary = music.PIECES[piece]
		var long: float = load(music.DIR + piece + ".ogg").get_length()
		if p.get("loop", true) and p.has("bpm"):
			var bars: float = long * p.bpm / 60.0 / p.beats
			t.check("%s goes round in whole bars" % piece, absf(bars - roundf(bars)) < 0.002, bars)
		if p.has("joint"):
			t.check("%s still rings after its joint" % piece, long > p.joint + music.SHARED.y, long - p.joint)
		if p.get("more", false):
			var more: float = load(music.DIR + piece + "_more.ogg").get_length()
			t.check("%s and its second file are equally long" % piece, absf(more - long) < 0.0005, more - long)
	_end()


func test_music_plays_a_whole_fight() -> void:
	_begin()
	for id: String in music.BOSSES:
		var b: Dictionary = music.BOSSES[id]
		music.enter("")
		_run(1.0)
		music.boss(id)
		t.check(id + ": the entrance begins at once", _is([b.start]))
		_run(music.PIECES[b.start].joint - 0.1)
		t.check("the first half waits for its cue", _is([b.start]))
		_run(0.8)
		t.check("and then takes over", music.playing == b.first, music.sounding())
		_run(6.0)
		t.check("alone", _is([b.first]) and _on() == 1, music.sounding())
		music.turn()
		_run(1.0)
		t.check("the turn comes within a second", music.playing == b.turn, music.sounding())
		music.turn()  # The room asks again in every frame.
		_run(music.PIECES[b.turn].joint + 5.0)
		t.check("the second half follows", _is([b.second]) and _on() == 1, music.sounding())
		_run(200.0)
		t.check("and goes round for as long as it takes", _is([b.second]) and _on() == 1, music.sounding())
		music.won()
		t.check("the ending begins at once", _is([b.won]))
		_run(1.0)
		t.check("over nothing else", _on() == 1, _on())
		_run(40.0)
		t.check("and then it is quiet", _on() == 0 and music.playing == "", music.sounding())
	_end()


func test_music_the_next_piece_starts_on_the_same_beat() -> void:
	_begin()
	music.boss("heron")
	var joint: float = music.PIECES["heron_start"].joint
	_run(joint - 0.5)
	var lead: Object
	var next: Object
	for d in music._decks:
		if d.on():
			if d.tied: next = d
			else: lead = d
	t.check("the next piece already runs, and nobody hears it", next != null and next.gain == 0.0)
	if next:
		var apart := wrapf(next.at() - (lead.at() - joint), -next.length * 0.5, next.length * 0.5)
		t.check("exactly in step", absf(apart) < 0.004, apart)
		next.clock += 0.05  # The machine hiccups.
		_run(0.1)
		apart = wrapf(next.at() - (lead.at() - joint), -next.length * 0.5, next.length * 0.5)
		t.check("and it catches up when something slips", absf(apart) < 0.004, apart)
	_run(8.0)
	var loop: Object = music._decks.filter(func(d): return d.on())[0]
	music.turn()
	var beat := 60.0 / 126.0
	var from: float = music._turn_at / beat
	t.check("the turn waits for a beat", absf(from - roundf(from)) < 0.001, from)
	while music._waiting:
		music._process(STEP)
	var first: Object = music._decks.filter(func(d): return d.piece == "heron_turn")[0]
	t.check("and falls on it", absf((first.at() - music.BREATH) - (loop.at() - music._turn_at)) < 0.004, (first.at() - music.BREATH) - (loop.at() - music._turn_at))
	_end()


func test_music_beaten_too_early() -> void:
	_begin()
	for when: float in [0.1, 2.0, 3.0, 3.9, 4.1, 4.3]:  # During the beginning, and all around the joint.
		music.enter("good_boy_1")  # As if it were this room's music.
		_run(1.0)
		music.boss("heron")
		_run(when)
		music.won()
		_run(0.8)
		t.check("beaten after %.1f s: only the ending" % when, _is(["heron_won"]) and _on() <= 2, music.sounding())
		_run(6.0)
		t.check("and nothing comes in late", _is(["heron_won"]) and _on() == 1, music.sounding())
		_run(20.0)
		t.check("then the room again", _is(["good_boy_1"]) and _on() == 1, music.sounding())
	for when: float in [0.05, 0.6, 3.0, 4.5, 5.2]:  # The same during the turn.
		music.boss("heron")
		_run(6.0)
		music.turn()
		_run(when)
		music.won()
		_run(6.0)
		t.check("beaten %.2f s into the turn" % when, _is(["heron_won"]) and _on() == 1, music.sounding())
	music.boss("heron")
	_run(1.0)
	music.turn()
	_run(1.0)
	t.check("half beaten before its music began: straight to the turn", _is(["heron_turn"]), music.sounding())
	_run(8.0)
	t.check("and on to the second half", _is(["heron_2"]) and _on() == 1, music.sounding())
	_end()


func test_music_dying_again_and_again() -> void:
	_begin()
	music.enter("good_boy_1")
	_run(4.0)
	for when: float in [0.3, 3.7, 4.0, 5.0, 9.0]:
		music.boss("heron")
		_run(when)
		if when > 8.0:
			music.turn()
			_run(1.5)
		music.lost()
		t.check("dead after %.1f s: only the room's music stays" % when, _is(["good_boy_1"]) and music.fight == "", music.sounding())
		_run(when * 0.3)
		music.boss("heron")
		_run(0.6)
		t.check("and the next try starts from the beginning", _is(["heron_start"]) and music.half == 1, music.sounding())
		music.lost()
	_run(5.0)
	t.check("in the end one piece is left", _is(["good_boy_1"]) and _on() == 1, music.sounding())
	_end()


func test_music_quick_doors() -> void:
	_begin()
	music.enter("heron_1")
	_run(5.0)
	var here: float = music._decks.filter(func(d): return d.on())[0].at()
	music.enter("heron_1")
	_run(1.0)
	t.check("the same music simply goes on", _on() == 1 and absf(music._decks.filter(func(d): return d.on())[0].at() - here - 1.0) < 0.05)
	music.enter("heron_2")
	_run(0.7)
	music.enter("heron_1")
	_run(0.1)
	t.check("back through the door: it comes back instead of starting again", _is(["heron_1"]) and music._decks.filter(func(d): return d.piece == "heron_1").size() == 1, music.sounding())
	for i in 40:
		music.enter(["heron_1", "heron_2", "good_boy_1", "good_boy_2", ""][i % 5])
		_run(0.05 + 0.03 * (i % 4))
		if music.sounding().size() > 1:
			t.check("never two rooms at once", false, music.sounding())
	music.enter("good_boy_2")
	_run(3.2)
	t.check("after forty doors one piece plays", _is(["good_boy_2"]) and _on() == 1, music.sounding())
	music.moment("grown")
	_run(3.0)
	t.check("growing up has its own moment", _is(["grown"]), music.sounding())
	_run(25.0)
	t.check("and then the room goes on", _is(["good_boy_2"]) and _on() == 1, music.sounding())
	_end()


## The room names itself first and asks for its music right after.
func test_music_a_new_place_has_its_sound() -> void:
	_begin()
	if music.exists("place"):
		music.enter("heron_1")
		_run(4.0)
		music.chime("place")
		music.enter("heron_2")
		_run(2.0)
		var chime: Array = music._decks.filter(func(d): return d.piece == "place")
		t.check("the new room's music doesn't push it away", chime.size() == 1 and chime[0].gain == 1.0)
		t.check("and it doesn't pretend to be the music", music.playing == "heron_2", music.playing)
		_run(8.0)
		t.check("it ends by itself", _is(["heron_2"]) and _on() == 1, music.sounding())
	_end()


func test_music_random_buttons() -> void:
	_begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var worst := 0
	for i in 1500:
		match rng.randi() % 7:
			0: music.enter(["", "heron_1", "good_boy_1", "no_such_piece"][rng.randi() % 4])
			1, 2: music.boss(["heron", "good_boy", "nobody"][rng.randi() % 3])
			3, 4: music.turn()
			5: music.won()
			6: music.lost() if rng.randf() < 0.7 else music.moment("grown")
		_run(rng.randf_range(0.0, 1.5) if rng.randf() < 0.7 else rng.randf_range(2.0, 7.0))
		worst = maxi(worst, music.sounding().size())
		for d in music._decks:
			if d.tied and not music._decks.any(func(o): return o.follower == d):
				worst = 99
	t.check("whatever happens, at most a piece and the one it leads to", worst <= 2, worst)
	music.enter("heron_1")
	_run(4.0)
	t.check("and it always finds its way back", _is(["heron_1"]) and _on() == 1, music.sounding())
	_end()


func test_music_follows_the_duck() -> void:
	await t.enter("test_room", 300, 280)
	_begin()
	music.enter("heron_1")
	_run(2.0)
	t.check("nothing in the way at first", music._cutoff > 18000.0, music._cutoff)
	t.duck.hp = 1
	_run(1.0)
	t.check("one egg left: everything sounds further away", music._cutoff < 6000.0, music._cutoff)
	music.boss("heron")
	_run(1.0)
	t.check("in a fight even more", music._cutoff < 3000.0, music._cutoff)
	t.duck.hp = 5
	_run(6.0)
	t.check("and it clears again", music._cutoff > 18000.0, music._cutoff)
	t.check("no drums without a reason", music.heat == 0.0, music.heat)
	t.duck.flow = 1.0
	_run(2.0)
	t.check("a good fight brings the drums in", music.heat > 0.95, music.heat)
	t.duck.flow = 0.0
	_run(6.0)
	t.check("and they go again", music.heat < 0.05, music.heat)
	t.heron.poise = 5.0
	_run(1.5)
	t.check("so does a heron that is about to fall", music.heat > 0.9, music.heat)
	var bus := AudioServer.get_bus_index("Music")
	t.paused = true
	_run(1.5)
	t.check("the pause menu makes it quieter", AudioServer.get_bus_volume_db(bus) < -6.0, AudioServer.get_bus_volume_db(bus))
	t.paused = false
	_run(1.5)
	t.check("and going on brings it back", AudioServer.get_bus_volume_db(bus) > -1.0, AudioServer.get_bus_volume_db(bus))
	_end()


func test_music_in_the_real_room() -> void:
	await t.enter("test_room", 1100, 280)
	music = t.root.get_node("Music")
	while "place" in music.sounding():  # The chime of the test before this one may still ring.
		await t.wait(0.2)
	t.heron.wake()
	for i in 20:
		await t.process_frame
	t.check("the heron brings its music", music.fight == "heron" and _is(["heron_start"]), music.sounding())
	t.duck.hp = 0
	t.duck.go(Duckling.S.DEAD)
	for i in 400:
		await t.process_frame
	t.check("dying takes it away", music.fight == "" and music.half == 0 and not music.sounding().has("heron_start"), music.sounding())
	music.enter("heron_1")
	t.game.restart_room()
	for i in 10:
		await t.process_frame
	t.check("starting the room again asks for the room's own music", music.place == t.current_scene.track, music.place)
	t.room = t.current_scene
	t.duck = t.room.duck
