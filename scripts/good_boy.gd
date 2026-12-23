class_name GoodBoy
extends Node2D
## The boss of Empty Windows. A golden retriever who was told to stay, thirty years ago. He never
## stopped growing and his collar did, so every step hurts. He isn't angry and he guards nothing.
## He is afraid that if he moves, she won't find him.
##
## You never fight him. You fight the collar. Hits on his body only cost him his balance. When it
## runs out his legs give way, and for a few seconds the buckle is in reach. It breaks in three
## stages. He also knows your umbrella: it was hers. How he looks and moves is in stop_dog_body.gd.
##
## Nothing here should feel like a victory. Hits on him are dull, only the iron rings. When the collar
## breaks, the fight stands still and he remembers her. The light around him is a BossStage.

signal beaten
signal woke

enum S { SIT, WALK, BOUND, FETCH, SHAKE, DIG, HOWL, RUN, HOPE, HAPPY, REEL, TOTTER, DOWN, CAUGHT, RISE, GIVE, BARE, HEAR, HOME, GONE }

const MAX_HP := 300.0
const MAX_POISE := 270.0
const STAGE := MAX_HP / 3.0  ## One fall never breaks more than one stage of the collar.
const LIMP := 50.0  ## Walking.
const BOUND_SPEED := 345.0
const RUN_SPEED := 440.0
const BUCKLE_WORTH := 1.7  ## How much a hit on the buckle counts for.
const BODY_SHAKES := 1.1  ## How much a hit on his body upsets his balance.
const DOWN_TIME := 4.2
## How long he stops when he sees her umbrella open. Less every time.
const STOPS := [1.0, 0.7, 0.45, 0.25, 0.12, 0.0]
## The song's gaps, in seconds from its start: when he sings. The same bars as in make_city_audio.py.
const SONG_LONG := 29.76
const GAPS := [[5.58, 7.4], [13.02, 14.9], [20.46, 22.3], [26.04, 29.4]]
const CALM := Color("#bfe9ff")
const LAMP := Color("#ffd061")
const GOLD := Color("#ffdf8a")
const FUR := Color("#d9a24e")
## The girl as a shape. The frames are listed in tools/make_stage_art.py.
const GIRL := preload("res://art/stage_girl.png")
enum G { PAT, STAY, WALK, WALK_2, WALK_3, WALK_4, BUCKLE, WAVE, COVER, FRONT }
const SMALL := 0.27  ## How big he was then.
const ONCE := [Color("#7f90a6"), Color("#707c96"), Color("#a38d74")]  ## The colour of each memory.
const ATTACKS := [S.BOUND, S.FETCH, S.SHAKE, S.DIG, S.HOWL, S.RUN]
## What each attack costs him. He is very old.
const EFFORT := {S.BOUND: 6.0, S.FETCH: 2.0, S.SHAKE: 4.0, S.DIG: 4.0, S.HOWL: 3.0, S.RUN: 8.0}

const id := "good_boy"
const title := "THE GOOD BOY"
const marks := [1.0 / 3.0, 2.0 / 3.0]

@export var asleep := true  ## Off: he is awake from the start. For tests.

var state := S.SIT
var phase := 0
var t := 0.0
var max_hp := MAX_HP
var max_poise := MAX_POISE
var hp := MAX_HP
var poise := MAX_POISE
var dir := 1
var vx := 0.0
var arena_left := 0.0
var arena_right := 740.0
var charging := false  ## The dangerous part of a run. Can be parried, blocked and dashed through.
var hope := false  ## Second half: he thinks it's the bus.
var body := StopDogBody.new()

var _time := 0.0
var _rest := 1.0
var _last: Array[int] = []
var _told := false  ## Has the warning of this attack been given?
var _spent := false  ## This run has already touched you.
var _pried := 0  ## Hits on the buckle since he fell.
var _finish_used := false
var _broke := false
var _runs := 0  ## Buses he still wants to look at.
var _since_run := 0.0
var _bus: StopBus
var _tyre: StopTyre
var _stops := 0  ## How often he has stopped for the umbrella.
var _stop_for := 0.0
var _stop_wait := 0.0
var _was_open := false
var _seen_you := false
var _look_t := 0.0
var _pulled := 0.0
var _cover := 0.0  ## How long he has been out of the rain, from 0 to 1.
var _next_sound := 0.0
var _thumps := 0.0
var _took_ball := false
var _owed := false  ## The duck has learned something and hasn't been told.
var _rings: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _rubble: Array[Dictionary] = []
var stage: BossStage  ## The room fills this in.
var _meeting := -1.0  ## Seconds since you met for the first time.
var _grown := 1.0  ## Size of his shadow. It starts with the dog he was.
var _past := Node2D.new()  ## The dog he was, wherever he is remembered ...
var _then := StopDogBody.new()  ## ... sitting nicely, with a collar that fits.
var _tall := Node2D.new()  ## His shadow.
var _mirror := Node2D.new()  ## What the puddle shows.
var _dust: Fx.Swoosh
var _held := 0.0  ## How bright it is under her umbrella.
var _over := Node2D.new()  ## Everything he throws at you, and light.
var _glow: Texture2D = preload("res://art/glow.png")


func _ready() -> void:
	for g in ["boss", "hittable", "touchy", "airy", "usable", "lights"]:
		add_to_group(g)
	for n: Node2D in [_past, _tall]:
		n.use_parent_material = true
	_past.draw.connect(func(): _then.draw_on(_past))
	_tall.draw.connect(func(): body.draw_on(_tall))
	_then.visible = false
	add_child(_then)
	_then.set_process(false)
	_then.settle("sit")
	_mirror.z_as_relative = false
	_mirror.z_index = 20
	_mirror.draw.connect(_draw_mirror)
	add_child(_mirror)
	add_child(body)
	add_child(_over)
	_over.z_index = 8
	_over.draw.connect(_draw_over)
	var room := get_parent()
	if room is Room:
		arena_left = room.arena.position.x + 14.0
		arena_right = room.arena.end.x - 14.0
	body.dir = dir
	body.settle("sit" if asleep else "stand")
	if not asleep:
		state = S.WALK
	get_tree().call_group("stop_tyre", "come_home")
	get_tree().call_group("stop_bus", "go_dark")


func _exit_tree() -> void:
	_past.queue_free()  # They may be anywhere: on the side of a bus or in a memory.
	_tall.queue_free()


# --------------------------------------------------------------------------- what the room asks

func active() -> bool:
	return state < S.GIVE


func awake() -> bool:
	return state != S.SIT


## How much of a storm there is, from 0 to 1. Holding the umbrella over him ends it.
func storm() -> float:
	if state >= S.HEAR:
		return 0.0
	return (1.0 - smoothstep(0.3, 1.0, _cover)) if hope else 0.0


func stage_look() -> Dictionary:
	return {"sky": null, "gloom": 0.5, "gloom_storm": 0.94, "ambient": Color(0.55, 0.62, 0.86), "ambient_storm": Color(0.36, 0.4, 0.56),
		"halo": 0.2, "own_light": Color("#c9d8ee"), "clouds": ["#1b2145", "#2b3158"], "shadow_z": -3, "grade": 0.3,
		"loose": [], "loose_storm": [], "loose_won": ["gold", "seed", "seed", "seed"], "floor": global_position.y}


## Where rain hits him, or the roof of a bus behind him.
func rain_top(x: float) -> float:
	var y := INF
	for b: StopBus in get_tree().get_nodes_in_group("stop_bus"):
		if absf(x - b.global_position.x) < 100.0:
			y = b.global_position.y - StopBus.TOP
	var hip := body.hip()
	var chest := body.chest()
	if x > minf(hip.x, chest.x) - 16.0 and x < maxf(hip.x, chest.x) + 16.0 and Game.fx.luck.randf() < 0.7:
		y = lerpf(hip.y, chest.y, clampf((x - hip.x) / (chest.x - hip.x), 0.0, 1.0)) - 20.0
	return y


## Warm light gathers under her umbrella while you hold it over him.
func shine(on: Node2D, _seen: Rect2) -> void:
	if _held > 0.0 and Game.player:
		var at := Game.player.canopy_center() + Vector2(0, 16)
		Dark.glow(on, at, 70.0 + 130.0 * _held, Color("#ffb488"), 0.62 * _held)
		Dark.glow(on, at + Vector2(0, 10), 60.0, Color("#ffe0b0"), 0.3 * _held)
	if state == S.DOWN and not _finish_used:
		Dark.glow(on, weak_point(), 44.0, GOLD, 0.5)
	# Whatever can hurt you is never lost in the dark.
	for r in _rings:
		if not r.done:
			Dark.glow(on, Vector2(r.x, r.y - (20.0 if r.low else 64.0)), 46.0, Color("#f4ecd8"), 1.15)
	for w in _waves:
		if not w.done:
			for i in 7:
				Dark.glow(on, body.belly() + Vector2.from_angle(PI + PI * i / 6.0) * w.r, 34.0 + w.r * 0.16, CALM, 0.95)
	for s in _rubble:
		Dark.glow(on, s.p, 26.0, Color("#f4ecd8"), 0.9)
	if is_instance_valid(_tyre) and _tyre.mode == StopTyre.M.THROWN:
		Dark.glow(on, _tyre.global_position, 40.0, Color("#f4ecd8"), 1.0)


## The rain has stopped and he can hear the radio.
func hears() -> bool:
	return state >= S.HEAR


## The duck can do it from the moment the collar comes off. Nobody says so until he is on his way home.
func reward(duck: Duckling) -> void:
	duck.knows_tug = true
	_owed = true
	if state >= S.HOME:
		_teach()


func _teach() -> void:
	if _owed:
		_owed = false
		Game.player.learn_tug()
		Game.save_game()


## The arena stays shut until he gets up. Nobody should walk away from him in the rain.
func holds_you() -> bool:
	return awake() and state < S.HOME


func light() -> Color:
	return LAMP if hope else CALM


func mouth() -> Vector2:
	return body.muzzle() + Vector2(body.ahead() * 7.0, 5.0)


# --------------------------------------------------------------------------- being hit

func weak_point() -> Vector2:
	return body.buckle()


func _parts() -> Array:
	return [[body.chest() + Vector2(0, 8), 22.0], [body.belly(), 19.0], [body.hip() + Vector2(0, 6), 21.0], [body.head() + Vector2(body.ahead() * 8.0, 0), 14.0],
			[body.chest().lerp(body.head(), 0.55), 13.0], [body.muzzle(), 7.0]]


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if not active():
		return Vector2.INF
	if state in [S.DOWN, S.CAUGHT] and Game.seg_dist(weak_point(), a, b) < r + 14.0:
		return weak_point()  # Down there, the buckle comes first.
	for c: Array in _parts():
		if Game.seg_dist(c[0], a, b) < r + c[1]:
			return Geometry2D.get_closest_point_to_segment(c[0], a, b).lerp(c[0], 0.4)
	for i in 4:  # Legs count too, or the duck could never fight from the ground.
		var from := body.foot(i)
		var to := body.chest() if i < 2 else body.hip()
		if Geometry2D.segment_intersects_segment(a, b, from, to) != null or Game.seg_dist(from.lerp(to, 0.2), a, b) < r + 6.0 or Game.seg_dist(from.lerp(to, 0.4), a, b) < r + 6.0:
			return Geometry2D.get_closest_point_to_segment(from.lerp(to, 0.3), a, b)
	return Vector2.INF


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(from: Vector2) -> Vector2:
	if not active():
		return Vector2.INF
	if state in [S.DOWN, S.CAUGHT]:
		return weak_point()
	var best := body.head()
	for p: Vector2 in [body.belly(), body.chest(), body.foot(1) + Vector2(0, -20), body.foot(3) + Vector2(0, -20)]:
		if p.distance_to(from) < best.distance_to(from):
			best = p
	return best


## Where he touches a circle. Only his chest and front paws, and only while he moves. He never means it.
func touch_at(at: Vector2, r: float) -> Vector2:
	if state in [S.SIT, S.REEL, S.TOTTER, S.DOWN, S.CAUGHT, S.RISE, S.HAPPY, S.HOPE] or not active() or _spent:
		return Vector2.INF
	if charging:  # A wall of dog, from his chest to his paws.
		var x := global_position.x + dir * 50.0
		var p := Geometry2D.get_closest_point_to_segment(at, Vector2(x, global_position.y - 66.0), Vector2(x + dir * 6.0, global_position.y - 5.0))
		return p if at.distance_to(p) < r + 11.0 else Vector2.INF
	if state != S.WALK or vx * dir < 42.0:  # Backing away from you, or busy with something else.
		return Vector2.INF
	for i in 2:
		var p := body.foot(i) + Vector2(dir * 4.0, -6.0)
		if at.distance_to(p) < r + 4.0:
			return at.lerp(p, 0.5)
	return Vector2.INF


func touch_hit() -> Dictionary:
	if charging:
		return {"damage": 1, "force": 1.3, "strain": 0.4, "strike": true, "dir": Vector2(dir, -0.1)}
	return {"damage": 1, "force": 0.9, "strain": 0.0, "strike": false}


func touched(answer: String) -> void:
	if not charging:
		return
	_spent = true
	if answer == "parry":
		_thrown_back()
	elif answer == "block":
		_lose_balance(10.0)


func can_finish(from: Vector2) -> bool:
	return state == S.DOWN and not _finish_used and t > 0.12 and (_pried >= 3 or t > 1.5) and from.distance_to(weak_point()) < 62.0


func begin_finish() -> void:
	_finish_used = true
	_go(S.CAUGHT)


func end_finish() -> void:
	if hp <= _floor_hp():
		_break()
	else:
		_go(S.RISE)


## The collar as it was when he fell can lose one stage and no more.
func _floor_hp() -> float:
	return MAX_HP - STAGE * (body.stage + 1)


func take_hit(hit: Dictionary) -> void:
	if state == S.SIT:
		wake()
	if state in [S.DOWN, S.CAUGHT] and hit.at.distance_to(weak_point()) < 16.0:
		_hit_buckle(hit)
		return
	# Only fur. He looks at you as if he had done something wrong.
	var hard: float = hit.damage
	body.flash(0.4 if hard > 9.0 else 0.26)
	body.jolt(Vector2(hit.dir.x * 46.0, hit.dir.y * 30.0) * hit.power)
	Game.sfx("hit_big" if hard > 9.0 else "hit", -5.0 if hard > 9.0 else -7.0, 0.05, 0.8 + 0.2 * Game.player.flow)
	Game.fx.thud(hit.at, hit.dir, hard / 13.0, FUR)
	if state in [S.TOTTER, S.DOWN, S.CAUGHT, S.RISE, S.HOPE]:
		return
	_rest -= hard * 0.012  # The harder you press him, the sooner he does something.
	var open := 1.5 if state in [S.HAPPY, S.REEL] or (state == S.RUN and phase >= 3) else 1.0
	_lose_balance(hit.poise * BODY_SHAKES * open)


func _hit_buckle(hit: Dictionary) -> void:
	_pried += 1
	hp = maxf(_floor_hp(), hp - hit.damage * BUCKLE_WORTH)
	body.flash(0.2)
	body.jolt(hit.dir * 40.0 * hit.power)
	Game.sfx("stop_clink", 1.0, 0.05, 0.9 + 0.09 * minf(_pried, 6.0))
	Game.sfx("hit", -7.0)
	Game.fx.clink(weak_point(), hit.dir, hit.damage / 13.0)
	if state == S.DOWN and hp <= _floor_hp():
		_break()


## Everything that makes him lose his balance ends here. It never comes back by itself.
func _lose_balance(amount: float) -> void:
	if state in [S.TOTTER, S.DOWN, S.CAUGHT, S.RISE] or not active():
		return
	poise -= amount
	if poise <= 0.0:
		_totter()


func _totter() -> void:
	poise = 0.0
	_let_go()
	_forget()
	_go(S.TOTTER)
	Game.sfx("dog_whine", -1.0)
	Game.slow(0.25, 0.5)
	Game.fx.ring(body.chest(), 44.0)
	Game.fx.shock(body.chest(), 150.0, 4.0)
	if stage:
		stage.hold(5.0)


func _thrown_back() -> void:
	_let_go()
	_go(S.REEL)
	vx = -dir * 150.0
	body.jolt(Vector2(-dir * 260.0, -150.0))
	Game.sfx("dog_yelp", -4.0)
	Game.fx.shock(body.chest(), 130.0, 4.0, 0.35)
	Game.fx.rays(body.chest() + Vector2(dir * 20, 10), 8, 52.0, GOLD, 0.25)
	Game.fx.feathers(body.chest(), Vector2(-dir * 40, -50), 9, FUR)
	Game.fx.skid(global_position + Vector2(-dir * 40.0, 0), -dir, 0.8, _wet())
	_lose_balance(34.0)


func _wet() -> bool:
	return storm() > 0.5


## A stage of the collar gives way.
func _break() -> void:
	hp = _floor_hp()
	body.stage += 1
	_broke = true
	var at := weak_point()
	Game.sfx("stop_snap", 3.0, 0.02, 1.1 - 0.1 * body.stage)
	Game.sfx("dog_yelp", -3.0)
	Game.sfx("boom", -3.0)
	Game.hitstop(0.16)
	Game.shake(0.35)
	Game.fx.sparks(at, Vector2.UP, 18, GOLD)
	Game.fx.clink(at, Vector2(dir, 0.3), 1.6)
	Game.fx.feathers(body.chest(), Vector2(0, -60), 10, FUR)
	Music.hush(2.2, -15.0)
	Game.sfx("stage_memory_%d" % mini(body.stage, 3), -4.0, 0.0)
	if stage:  # Nobody has won anything. For a moment he is somewhere else.
		Game.slow(1.7, 0.22)
		stage.remember(_draw_memory.bind(body.stage), 1.25, ONCE[mini(body.stage, 3) - 1])
	else:
		Game.slow(0.7, 0.3)
	if hp <= 0.0:  # The last one. Every lamp in the street feels it, and then they are all out.
		for b: StopBus in get_tree().get_nodes_in_group("stop_bus"):
			b.flicker(1.0)
	for i in 2 + body.stage:
		Game.fx.scrap(at, Vector2(randf_range(-150, 150), randf_range(-280, -150)), global_position.y, Color("#8a6242"))
	Game.burst(at, 150.0, 1.8, Vector2.UP)
	_forget()
	if hp <= 0.0:
		_go(S.GIVE)
	else:
		_go(S.RISE)
		if Game.player.state != Duckling.S.FINISH:
			Game.player.velocity += Vector2(signf(Game.player.global_position.x - global_position.x) * 170.0, -110.0)


# --------------------------------------------------------------------------- the brain

func _go(next: S) -> void:
	state = next
	phase = 0
	t = 0.0
	charging = false
	_told = false
	_spent = false
	_pried = 0 if next == S.DOWN else _pried
	if next == S.DOWN:
		_finish_used = false


func _next() -> void:
	phase += 1
	t = 0.0


## Lets go of whatever he was holding or running to.
func _let_go() -> void:
	if is_instance_valid(_tyre) and _tyre.mode == StopTyre.M.HELD:
		_tyre.drop(Vector2(dir * 40.0, -60.0))
	_tyre = null
	if is_instance_valid(_bus):
		_bus.go_dark()
	_bus = null
	_runs = 0


## Nothing of his is in the air any more.
func _forget() -> void:
	_rings.clear()
	_waves.clear()
	_rubble.clear()


func _duck_at() -> Vector2:
	return Game.player.center() if Game.player else global_position + Vector2(-200, 0)


func _face(x: float) -> void:
	if absf(x - global_position.x) > 10.0:
		dir = 1 if x > global_position.x else -1


func _slow_down(dt: float, amount := 500.0) -> void:
	vx = move_toward(vx, 0.0, amount * dt)


## The warning before everything he does.
func _tell() -> void:
	if _told:
		return
	_told = true
	body.glint(Color("#fff6c8") if not hope else Color("#ffe28a"))
	Game.fx.warn(body.eye(), Color("#ffe27a"))
	Game.sfx("tell", -5.0, 0.02, 0.9)


func _physics_process(dt: float) -> void:
	if state == S.GONE or Game.player == null:
		return
	_time += dt
	_notice_umbrella(dt)
	body.pose("stand")
	body.gallop = false
	body.wag = 0.0
	body.ears = 0.0
	body.jaw = 0.12 if fmod(_time, 1.1) < 0.6 else 0.05
	body.turned = 1.0
	body.tilt = 0.0
	body.shut = 0.0
	body.sad = 0.5
	body.tremble = 0.0
	body.shaking = 0.0
	body.digging = 0.0
	body.stiff = 1.0
	body.head_add = Vector2.ZERO
	body.look_add = 0.0
	body.chest_add = Vector2.ZERO
	if _stop_for > 0.0:
		_stand_and_stare(dt)
	else:
		t += dt
		match state:
			S.SIT: _sit(dt)
			S.WALK: _walk(dt)
			S.BOUND: _bound(dt)
			S.FETCH: _fetch(dt)
			S.SHAKE: _shake_off(dt)
			S.DIG: _dig(dt)
			S.HOWL: _howl(dt)
			S.RUN: _run(dt)
			S.HOPE: _hope(dt)
			S.HAPPY: _happy(dt)
			S.REEL: _reel(dt)
			S.TOTTER: _tottering(dt)
			S.DOWN: _down(dt)
			S.CAUGHT: _caught(dt)
			S.RISE: _rise(dt)
			S.GIVE: _give(dt)
			S.BARE: _bare(dt)
			S.HEAR: _hear(dt)
			S.HOME: _home(dt)
	global_position.x += vx * dt
	if active() and state != S.SIT:
		global_position.x = clampf(global_position.x, arena_left + 92.0, arena_right - 92.0)
	_move_rings(dt)
	_move_waves(dt)
	_move_rubble(dt)
	_since_run += dt
	body.dir = dir
	body.vx = vx
	body.light = light()
	body.ink = stage.memory * 0.92 if stage else 0.0
	if _dust and not charging and not (state in [S.BOUND, S.RUN] and phase == 1):
		_dust.stop()
		_dust = null
	body.wet = move_toward(body.wet, storm(), dt * 0.25)
	_lamplight(dt)
	body.step(dt)


## Lit buses shine on him.
func _lamplight(dt: float) -> void:
	var glow := 0.0
	for b: StopBus in get_tree().get_nodes_in_group("stop_bus"):
		if b.power > 0.05:
			var d := b.lamp().x - global_position.x
			glow += signf(d) * b.power * clampf(1.4 - absf(d) / 420.0, 0.0, 1.0)
	body.lamp = move_toward(body.lamp, clampf(glow, -1.0, 1.0), dt * 6.0)


# --------------------------------------------------------------------------- her umbrella

## When it opens near him he stops, because he knows it. He never stops in the middle of something
## that already gave its warning, and every time he is a little quicker to see that it isn't her.
func _notice_umbrella(dt: float) -> void:
	_stop_wait -= dt
	var umbrella: Umbrella = Game.player.umbrella
	var open := umbrella.open > 0.45 and not umbrella.flipped
	var opened := open and not _was_open
	_was_open = open
	if not opened or _stop_wait > 0.0 or _stop_for > 0.0 or absf(_duck_at().x - global_position.x) > 210.0:
		return
	if state != S.WALK and not (state in [S.BOUND, S.SHAKE, S.DIG, S.HOWL] and phase == 0 and not _told):
		return
	_stop_for = STOPS[mini(_stops, STOPS.size() - 1)]
	_stops += 1
	_stop_wait = 1.6 + _stop_for
	if _stop_for > 0.2:
		Game.sfx("dog_whine", -9.0, 0.04, 1.25)


func _stand_and_stare(dt: float) -> void:
	_stop_for -= dt
	_slow_down(dt, 900.0)
	_face(_duck_at().x)
	body.turned = 0.0
	body.ears = 0.8
	body.tilt = 0.34 * (1.0 if _stops % 2 else -1.0)
	body.wag = 0.35
	body.sad = 0.9
	body.jaw = 0.0


# --------------------------------------------------------------------------- before the fight

## He sits exactly where he was told to and looks down the road. When the radio falls silent, he sings.
func _sit(_dt: float) -> void:
	body.pose("sit")
	body.head_add = Vector2(0, sin(_time * 0.7) * 1.0)
	var d := _duck_at() - global_position
	var near := absf(d.x) < 285.0 and absf(d.y) < 200.0
	if near and not _seen_you:
		_seen_you = true
		_look_t = 3.4
		Game.sfx_at("dog_sniff", global_position, -4.0)
	_look_t -= _dt
	var close := absf(d.x) < 200.0 and absf(d.y) < 200.0
	if _look_t > 0.0 or close:  # He looks round, just in case. His tail hopes, once.
		body.turned = 0.0 if absf(d.x) < 70.0 or _look_t > 2.9 else signf(d.x) * dir
		body.ears = 0.7
		if _look_t > 0.7 and _look_t < 2.3:
			body.wag = 0.5
			_thumps -= _dt
			if _thumps < 0.0:
				_thumps = 0.4
				Game.sfx_at("dog_thump", body.root(), -4.0)
	else:
		var now := fposmod(Music.city_time(), SONG_LONG)
		for g: Array in GAPS:
			if now > g[0] - 0.4 and now < g[1]:
				body.pose("howl")
				body.jaw = 0.6 if now > g[0] else 0.1
				body.shut = 1.0
	if _meeting >= 0.0:
		_meet(_dt)
	elif Game.player.hp > 0 and _duck_at().x > arena_left + 16.0 and _duck_at().x < arena_right and absf(d.x) < 150.0 and absf(d.y) < 190.0:
		if stage and stage.first_time():
			_meeting = 0.0
			stage.prepare(3.6)
			stage.look_at_point(global_position + Vector2(20.0, -128.0), 0.85)
			_thumps = 0.6
			Music.hush(5.0, -14.0)
		else:
			wake()


## The first time you come close, before he gets up. The evening goes out, and in front of the bus he looks
## at you see what he sees: the dog he was, and somebody beside him. She tells him to stay. Then she goes.
func _meet(dt: float) -> void:
	var was := _meeting
	_meeting += dt
	var now := func(at: float) -> bool: return was < at and _meeting >= at
	if now.call(0.5):
		stage.shadow(0.92, 0.8, Color("#a9b8dd"))
		Game.sfx("stage_memory_1", -9.0, 0.0)
	body.turned = 0.0 if _meeting < 1.3 else 1.0
	body.ears = 0.7 if _meeting < 3.0 else -0.3
	body.wag = 0.45 if _meeting > 0.4 and _meeting < 2.0 else 0.0
	body.sad = 0.4 if _meeting < 2.0 else 1.0
	if now.call(2.0):
		Game.sfx_at("dog_whine", global_position, -9.0, 0.0, 1.35)
	if now.call(4.1):
		stage.shadow(0.0, 0.5)
	if _meeting > 4.7:
		wake()


func wake() -> void:
	if state != S.SIT:
		return
	if stage:
		stage.darken(1.4)
		stage.look_at_point(Vector2.INF)
		stage.shadow(1.0, 0.3)
	_grown = SMALL
	_meeting = -1.0
	_go(S.RISE)
	phase = 5  # Standing up for the first time in a long while.
	Game.sfx("dog_whine", 1.0)
	Game.sfx("stop_clink", -6.0, 0.02, 0.7)
	Game.slow(0.4, 0.5)
	Game.shake(0.2)
	Game.fx.dust(global_position + Vector2(-30, 0), 14)
	Game.burst(global_position, 90.0, 0.7, Vector2.UP)
	get_tree().call_group("hud", "title_card", title, "HE WAS TOLD TO STAY.")
	woke.emit()


func _walk(dt: float) -> void:
	body.pose("walk" if absf(vx) > 12.0 else "stand")
	if Game.player.hp <= 0:  # He didn't mean to. He sits down next to you.
		_slow_down(dt)
		body.pose("sit")
		body.turned = 0.0
		body.sad = 1.0
		return
	var d := absf(_duck_at().x - global_position.x)
	_face(_duck_at().x)
	var want := 0.0
	if d > 175.0:
		want = dir * LIMP * (1.4 if hope else 1.0)
	elif d < 60.0:
		want = -dir * LIMP * 0.8
	vx = move_toward(vx, want, 260.0 * dt)
	body.head_add = Vector2(0, 5) if want != 0.0 else Vector2.ZERO
	_rest -= dt
	if _rest <= 0.0:
		_choose(d)


func _choose(d: float) -> void:
	var up := _duck_at().y < global_position.y - 70.0
	var w := {S.BOUND: 3.0, S.FETCH: 2.4, S.SHAKE: 0.4, S.DIG: 1.3, S.HOWL: 1.6, S.RUN: 0.0}
	if d < 130.0:
		w[S.SHAKE] = 3.2
		w[S.BOUND] = 2.0
		w[S.FETCH] = 1.2
	if up:  # On a roof you are out of reach of his paws, not of his voice.
		w = {S.BOUND: 0.0, S.FETCH: 3.0, S.SHAKE: 0.0, S.DIG: 0.6, S.HOWL: 3.0, S.RUN: 0.0}
	if hope and _since_run > 9.0:
		w[S.RUN] = 5.0
	for s: int in w:
		if _last.count(s) >= 2:
			w[s] = 0.0
		elif s in _last:
			w[s] *= 0.4 if s != S.RUN else 0.8
	var total := 0.0
	for s: int in w:
		total += w[s]
	if total <= 0.0:
		_last.clear()
		return
	var roll := randf() * total
	for s: int in w:
		roll -= w[s]
		if roll <= 0.0:
			attack(s)
			return


func attack(s: int) -> void:
	_last.append(s)
	if _last.size() > 3:
		_last.pop_front()
	_let_go()
	_face(_duck_at().x)
	_go(s as S)


func _finish_attack(rest := 0.9) -> void:
	var ended := state
	poise -= EFFORT.get(ended, 0.0)
	_let_go()
	if poise <= 0.0 and Game.player.hp > 0:
		_totter()
		return
	_go(S.WALK)
	_rest = rest * (0.62 if hope else 1.0) * randf_range(0.85, 1.2)


# --------------------------------------------------------------------------- attacks

## Hops back while he gets ready, so that something at his feet sees him coming.
func _make_room(dt: float) -> void:
	var gap := (_duck_at().x - global_position.x) * dir
	var back := arena_left + 94.0 if dir > 0 else arena_right - 94.0
	if gap > 0.0 and gap < 118.0 and absf(global_position.x - back) > 6.0 and t < 0.5:
		vx = move_toward(vx, -dir * 165.0, 1100.0 * dt)
	else:
		_slow_down(dt, 900.0)


## Front legs down, tail going: come on, play! Then he comes at you like a door.
func _bound(dt: float) -> void:
	var wind := 0.6 if hope else 0.74
	match phase:
		0:
			_make_room(dt)
			body.pose("bow")
			body.wag = 1.0
			body.ears = 0.4
			body.sad = 0.0
			body.jaw = 0.5
			if t < wind - 0.3:
				_face(_duck_at().x)
			else:
				_tell()
			if t > wind:
				Game.sfx("dog_bark", 0.0)
				Game.sfx("dash", -3.0, 0.05, 0.7)
				Game.fx.skid(global_position + Vector2(-dir * 44, 0), -dir, 1.2, _wet())
				Game.fx.foam(global_position, 70.0, 0.5, Color("#b9b2a8"))
				_dust = Game.fx.swoosh(17.0, CALM if not hope else Color("#f0c070"), 0.24)
				_next()
		1:
			charging = t > 0.05
			body.pose("run")
			body.gallop = true
			body.sad = 0.0
			body.jaw = 0.5
			body.leave_ghost(dt, 0.07)
			if _dust:
				_dust.add(body.chest() + Vector2(dir * 8.0, 6.0))
			vx = dir * minf(BOUND_SPEED, 150.0 + t * 1700.0)
			if fmod(t, 0.16) < dt:
				Game.burst(global_position + Vector2(dir * 40, -10), 70.0, 0.8, Vector2(dir, -0.4))
			var past := (_duck_at().x - global_position.x) * dir < -130.0
			var wall := global_position.x < arena_left + 100.0 if dir < 0 else global_position.x > arena_right - 100.0
			if (past and t > 0.35) or wall or t > 1.7:
				charging = false
				Game.sfx("slip", -9.0, 0.1, 0.6)
				Game.fx.skid(global_position + Vector2(dir * 56, 0), dir, 1.4, _wet())
				Game.fx.bend(body.chest() - Vector2(dir * 150.0, 0), body.chest() + Vector2(dir * 40.0, 0), 5.0, 0.25)
				if stage:
					stage.gust(global_position.x + dir * 60.0, dir, 0.9)
				Game.shake(0.16)
				if wall:
					vx *= 0.35
				_next()
		2:
			body.pose("plant")
			_slow_down(dt, 900.0)
			if t > 0.3:
				_face(_duck_at().x)
			if t > 0.62:
				_finish_attack(0.75)


## An old tyre is as good as a stick.
func _fetch(dt: float) -> void:
	match phase:
		0:
			if not is_instance_valid(_tyre) or not _tyre.free_to_take():
				_tyre = _nearest_tyre()
				if _tyre == null:
					attack(S.HOWL)
					return
			var way := signf(_tyre.global_position.x - global_position.x)
			_face(_tyre.global_position.x)
			body.pose("walk")
			body.ears = 0.3
			var gap := absf(_tyre.global_position.x - global_position.x) - 78.0
			vx = move_toward(vx, way * clampf(gap * 5.0, -130.0, 130.0), 700.0 * dt)
			var stuck := global_position.x <= arena_left + 93.0 or global_position.x >= arena_right - 93.0
			if absf(gap) < 14.0 or (stuck and absf(gap) < 80.0):
				_next()
			elif t > 2.2:
				attack(S.HOWL)
		1:
			_slow_down(dt, 1200.0)
			body.pose("dig")
			body.ears = 0.3
			if t > 0.16:
				if not _tyre.free_to_take() and _tyre.mode != StopTyre.M.HELD:
					_finish_attack(0.3)
					return
				if _tyre.mode != StopTyre.M.HELD:
					_tyre.hold(self)
					Game.sfx("stop_tyre", -6.0, 0.05, 1.2)
			if t > 0.34:
				_next()
		2:
			_slow_down(dt)
			if t < 0.4:
				_face(_duck_at().x)
			var back := smoothstep(0.1, 0.55, t)
			body.head_add = Vector2(-20.0 * back, -9.0 * back)
			body.look_add = -0.55 * back
			body.wag = 0.7
			body.ears = 0.4
			body.sad = 0.0
			if t > 0.44:
				_tell()
			if t > 0.76:
				_tyre.throw_at(_duck_at() + Game.player.velocity * 0.22, 360.0 if hope else 320.0)
				Game.sfx("swing", 0.0, 0.05, 0.7)
				Game.sfx("dog_bark", -5.0, 0.05, 1.1)
				_next()
		3:  # Now throw it back. Please.
			_slow_down(dt)
			_face(_duck_at().x)
			body.head_add = Vector2(14, 4) if t < 0.18 else Vector2.ZERO
			if t > 0.2:
				body.pose("bow")
				body.wag = 1.0
				body.ears = 0.6
				body.sad = 0.0
			if t > 1.0:
				_finish_attack(0.5)
		4:  # It is coming back!
			body.pose("stand")
			body.ears = 1.0
			body.wag = 1.0
			body.sad = 0.0
			body.jaw = 0.8
			if is_instance_valid(_tyre):
				_face(_tyre.global_position.x)
				body.look_add = clampf((_tyre.global_position.y - body.head().y) * 0.006, -0.7, 0.3)
			if t > 1.2 or not is_instance_valid(_tyre):
				_finish_attack(0.4)


func _nearest_tyre() -> StopTyre:
	var best: StopTyre
	for y: StopTyre in get_tree().get_nodes_in_group("stop_tyre"):
		if y.free_to_take() and (best == null or absf(y.global_position.x - global_position.x) < absf(best.global_position.x - global_position.x)):
			best = y
	return best


func wants_tyre() -> bool:
	return state == S.FETCH or (state == S.WALK and Game.player.hp > 0)


func look_out(tyre: StopTyre) -> void:
	_go(S.FETCH)
	phase = 4
	_tyre = tyre


func catch_tyre(tyre: StopTyre, joy: float) -> void:
	if not wants_tyre():
		tyre.drop(Vector2(0, -120))
		return
	tyre.hold(self)
	_tyre = tyre
	body.jolt(Vector2(-dir * 120.0, -90.0))
	Game.sfx("dog_bark", -2.0, 0.04, 1.25)
	Game.fx.ring(mouth(), 34.0)
	_go(S.HAPPY)
	_lose_balance(26.0 * joy)


## For a moment nobody has ever left.
func _happy(dt: float) -> void:
	_slow_down(dt, 700.0)
	body.pose("lie")
	body.wag = 1.0
	body.ears = 0.3
	body.sad = 0.0
	body.shut = 0.5
	body.turned = 0.0 if fmod(t, 1.4) > 0.9 else 1.0
	_thumps -= dt
	if _thumps < 0.0:
		_thumps = 0.21
		Game.sfx_at("dog_thump", body.root(), -5.0)
		Game.fx.dust(body.root() + Vector2(-dir * 40, 18), 2)
	if t > 2.4:
		_finish_attack(0.5)


## Four feet down, and thirty years of dirty water in all directions.
func _shake_off(dt: float) -> void:
	_slow_down(dt, 900.0)
	body.pose("plant")
	match phase:
		0:
			var f := clampf(t / 0.7, 0.0, 1.0)
			body.tremble = 0.12 * f
			body.look_add = 0.25 * f
			body.shut = f
			if t > 0.42:
				_tell()
			if t > 0.74:
				Game.sfx("dog_shake", 2.0)
				_next()
		1:
			body.shaking = 1.0
			body.shut = 1.0
			body.ears = 0.8 * sin(_time * 40.0)
			if randf() < dt * (70.0 if hope else 30.0):  # And it keeps coming out of him.
				Game.fx.drops(body.hip().lerp(body.head(), randf()) + Vector2(0, -14), 2, randf_range(0.6, 1.5))
			var nth := _waves.size()
			if (nth == 0 and t < 0.05) or (hope and nth == 1 and t > 0.5 and t < 0.55):
				_waves.append({"r": 26.0, "done": false})
				Game.fx.shock(body.belly(), 190.0, 3.0, 0.5)
				Game.fx.foam(global_position, 150.0, 0.6, Color("#c4d8e2"))
				for side: float in [-1.0, 1.0]:
					Game.fx.spray(body.belly() + Vector2(side * 24.0, -10.0), Vector2(side * 230.0, -150.0), 14, 20.0)
				Game.burst(body.belly(), 150.0, 0.9)
			if t > 1.0:
				_waves.clear()
				_next()
		2:
			if t > 0.42:
				_finish_attack(0.85)


## He turns his back on you, because something smells of her. Whatever he digs up flies past you.
func _dig(dt: float) -> void:
	_slow_down(dt, 900.0)
	body.pose("dig")
	match phase:
		0:
			if t < 0.2:
				dir = -1 if _duck_at().x > global_position.x else 1
			body.head_add = Vector2(sin(t * 22.0) * 2.0, sin(t * 30.0) * 1.5)
			if t < 0.1 and _next_sound <= _time:
				_next_sound = _time + 0.5
				Game.sfx("dog_sniff", 0.0)
			if t > 0.52:
				_tell()
			if t > 0.84:
				_next()
				_next_sound = 0.0
		1:
			body.digging = 1.0
			body.sad = 0.0
			body.wag = 0.4
			if t > _next_sound:
				_next_sound = t + (0.13 if hope else 0.16)
				_throw_rubble()
			if t > 1.3:
				_next()
		2:  # Nothing. There never is.
			body.pose("stand")
			body.head_add = Vector2(0, 14)
			body.look_add = 0.5
			body.sad = 1.0
			if t > 0.5:
				_next_sound = 0.0
				_finish_attack(0.8)


func _throw_rubble() -> void:
	var from := global_position + Vector2(-dir * 14.0, -14.0)
	var time := randf_range(0.62, 0.86)
	var to := _duck_at() + Vector2(randf_range(-46.0, 46.0), 4.0)
	to.x = global_position.x - dir * maxf(56.0, absf(to.x - global_position.x))
	var v := (to - from) / time - Vector2(0, 0.5 * 560.0 * time)
	_rubble.append({"p": from, "v": v.limit_length(520.0), "a": randf() * TAU, "r": randf_range(4.0, 7.0), "t": 1.6, "blown": false})
	Game.sfx("stop_dig", -4.0, 0.12)
	Game.fx.dust(from + Vector2(-dir * 10, 8), 5, Vector2(-dir * 120, -70))
	Game.fx.chips(from + Vector2(0, 10), 4, Vector2(-dir * 130.0, -210.0), Color("#6d6a70"))
	Game.fx.smoke(from + Vector2(-dir * 14, 10), 1, 22.0, Color("#93898a"), 20.0)


## He sits down and answers the radio. Three rings of sound roll out: low, high, low.
func _howl(dt: float) -> void:
	_slow_down(dt, 900.0)
	body.pose("howl")
	body.shut = 1.0
	match phase:
		0:
			body.jaw = 0.1
			if t > 0.5:
				_tell()
			if t > 0.82:
				Game.sfx("dog_howl", 1.0, 0.02, 1.0 if not hope else 1.08)
				_next()
				_next_sound = 0.0
		1:
			body.jaw = 0.62
			body.head_add = Vector2(0, sin(_time * 26.0) * 0.8)
			var beats: Array = [[0.04, true], [0.62, false], [1.2, true]] if not hope else [[0.04, true], [0.5, false], [0.96, true], [1.34, true]]
			var nth := int(_next_sound)
			if nth < beats.size() and t > beats[nth][0]:
				_next_sound += 1.0
				_ring_out(beats[nth][1])
			if t > 1.8:
				_next()
		2:
			body.jaw = 0.0
			body.pose("sit")
			if t > 0.42:
				_next_sound = 0.0
				_finish_attack(0.8)


## Low rings roll over the ground you stand on, high ones pass above your head.
func _ring_out(low: bool) -> void:
	var ground := global_position.y
	if Game.player.global_position.y < global_position.y - 70.0:
		ground = global_position.y - 115.0
	for way: float in [-1.0, 1.0]:
		_rings.append({"x": body.muzzle().x + way * 16.0, "y": ground, "way": way, "low": low, "t": 0.0, "done": false, "from": body.muzzle().y})
	Game.fx.shock(body.muzzle(), 210.0, 4.0, 0.7)
	Game.fx.ring(body.muzzle(), 60.0)
	if stage:
		stage.gust(body.muzzle().x, 1.0, 0.45)
		stage.gust(body.muzzle().x, -1.0, 0.45)
	get_tree().call_group("stop_bus", "hum", 9.0)


# --------------------------------------------------------------------------- what he throws at you

func _move_rings(dt: float) -> void:
	for r in _rings:
		r.t += dt
		r.x += r.way * (250.0 if hope else 225.0) * dt
		if r.low and Game.fx.luck.randf() < dt * 26.0:  # It drags the dust of the road along.
			if _wet():
				Game.fx.spray(Vector2(r.x, r.y - 2.0), Vector2(r.way * 60.0, -90.0), 2, 4.0)
			else:
				Game.fx.dust(Vector2(r.x, r.y), 1, Vector2(r.way * 60.0, -14.0))
		if r.done or r.t < 0.12:
			continue
		var top: float = r.y - (34.0 if r.low else 84.0)
		var foot: float = r.y - (3.0 if r.low else 44.0)
		if Game.player.touched_by(Vector2(r.x, top + 6.0), Vector2(r.x, foot - 6.0), 5.0) == "":
			continue
		var answer := Game.player.receive({"dir": Vector2(r.way, 0), "damage": 1, "force": 0.8, "strain": 0.22, "at": Game.player.center() - Vector2(r.way * 9.0, 0)})
		if answer in ["none", "dodge"]:
			continue
		r.done = true
		if answer == "parry":  # His own voice comes back to him. He stops to listen.
			_lose_balance(18.0)
			if state == S.HOWL:
				_next_sound = 9.0
				phase = 2
				t = 0.0
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.t < 1.75 and not (r.done and r.t > 0.2))


func _move_waves(dt: float) -> void:
	for w in _waves:
		var was: float = w.r
		w.r += 330.0 * dt * (1.0 - w.r / 330.0)
		if randf() < dt * 60.0:
			var a := randf_range(PI * 0.98, TAU + 0.06)
			Game.fx.drops(body.belly() + Vector2.from_angle(a) * w.r * 0.9, 2, 0.8)
		if w.done or w.r > 172.0:
			continue
		var to: Vector2 = Game.player.center() - body.belly()
		if to.length() > was - 9.0 and to.length() < w.r + 6.0:
			var answer := Game.player.receive({"dir": to.normalized(), "damage": 1, "force": 0.9, "strain": 0.3, "at": Game.player.center() - to.normalized() * 9.0})
			if answer in ["none", "dodge"]:
				continue
			w.done = true
			if answer == "parry":  # It all goes back in his face.
				Game.fx.drops(body.head(), 16, 1.1)
				_lose_balance(20.0)


func _move_rubble(dt: float) -> void:
	for s in _rubble:
		var was: Vector2 = s.p
		s.t -= dt
		s.v.y += 560.0 * dt
		s.p += s.v * dt
		s.a += s.v.x * dt * 0.05
		if s.p.y > global_position.y - 3.0:
			Game.fx.dust(Vector2(s.p.x, global_position.y), 2)
			s.t = 0.0
			continue
		if s.blown:
			if hit_circle(s.p, 3.0) != Vector2.INF and signf(s.v.x) == signf(global_position.x - s.p.x):
				s.t = 0.0
				Game.fx.dust(s.p, 5)
				_lose_balance(2.0)
			continue
		if s.t > 1.5 or Game.player.touched_by(was, s.p, s.r) == "":
			continue
		var answer := Game.player.receive({"dir": s.v.normalized(), "damage": 1, "force": 0.5, "strain": 0.12, "at": s.p})
		if answer in ["none", "dodge"]:
			continue
		if answer == "parry":
			_blow_away(s, Vector2(-signf(s.v.x) * 260.0, -160.0))
		else:
			s.t = 0.0
			Game.fx.dust(s.p, 4)
	_rubble = _rubble.filter(func(s: Dictionary) -> bool: return s.t > 0.0)


func _blow_away(s: Dictionary, push: Vector2) -> void:
	s.v = push + Vector2(randf_range(-40, 40), randf_range(-60, 20))
	s.blown = true
	s.t = 1.2


## An opening umbrella clears the air.
func on_burst(at: Vector2, radius: float, power: float, dir_of: Vector2) -> void:
	if power < 0.45 or Game.player == null or at.distance_to(Game.player.center()) > 70.0:
		return
	for s in _rubble:
		var d: Vector2 = s.p - at
		if not s.blown and d.length() < radius + 34.0:
			_blow_away(s, (d.normalized() + dir_of * 0.6) * 240.0)


# --------------------------------------------------------------------------- second half

## The last power in the city finds an old bus.
func _hope(dt: float) -> void:
	_slow_down(dt)
	if phase == 0:
		body.sad = 1.0
		body.head_add = Vector2(0, 8)
		var buses := get_tree().get_nodes_in_group("stop_bus")
		var nth := int(_next_sound)
		if nth < buses.size() and t > 0.14 + nth * 0.17:  # It runs along the row, and he looks up.
			_next_sound += 1.0
			buses[nth].flicker(0.75)
		body.ears = 0.5 * minf(1.0, nth)
		if t > 0.7:
			hope = true
			body.limp = 0.4
			_next()
			_next_sound = 0.0
			_runs = 2
			_light_a_bus()
			Game.sfx("boom", -6.0, 0.02, 0.6)
			Game.shake(0.25)
			Game.fx.shock(_bus.lamp(), 380.0, 6.0, 0.8)
			Game.fx.rays(_bus.lamp(), 7, 90.0, LAMP, 0.4)
			Game.fx.glow(_bus.door() + Vector2(0, -20), 120.0, LAMP, 0.7)
			if stage:  # The only warm light in the city.
				stage.look_at_point(_bus.door().lerp(body.head(), 0.4) + Vector2(0, -80.0), 0.75)
			Game.slow(0.8, 0.5)
	else:
		_face(_bus.door().x)
		body.ears = 1.0
		body.sad = 0.0
		body.wag = clampf(t * 1.4 - 0.5, 0.0, 1.0)
		body.look_add = -0.1
		if t > 0.5 and _next_sound < 1.0:
			_next_sound = 1.0
			Game.sfx("dog_whine", 0.0, 0.02, 1.3)
		if t > 1.0 and stage:
			stage.look_at_point(Vector2.INF)
		if t > 1.25:
			var bus := _bus
			_next_sound = 0.0
			_go(S.RUN)
			_bus = bus
			t = 0.45


func _light_a_bus() -> void:
	var far: Array[StopBus] = []
	var best: StopBus
	for b: StopBus in get_tree().get_nodes_in_group("stop_bus"):
		var d := absf(b.door().x - global_position.x)
		if b != _bus and d > 150.0:
			far.append(b)
		if best == null or d > absf(best.door().x - global_position.x):
			best = b
	if not far.is_empty():
		best = far.pick_random()
	if is_instance_valid(_bus):
		_bus.go_dark()
	_bus = best
	if _bus:
		_bus.light_up()


## She came back! He runs as if he were two years old. The lit bus shows where he will be.
func _run(dt: float) -> void:
	match phase:
		0:
			if _bus == null:
				if _runs <= 0:
					_runs = 3 if hp <= STAGE else 2
				_light_a_bus()
				if _bus == null:
					_finish_attack()
					return
			_face(_bus.door().x)
			_make_room(dt)
			body.ears = 1.0
			body.wag = 1.0
			body.sad = 0.0
			body.pose("bow" if t > 0.5 else "stand")
			if t > 0.55:
				if not _told:
					Game.fx.warn(_bus.lamp(), Color("#ffe28a"), 0.34)
				_tell()
			if t > 0.92:
				Game.sfx("dog_bark", 2.0, 0.03, 1.15)
				Game.sfx("dash", -1.0, 0.05, 0.6)
				Game.fx.skid(global_position + Vector2(-dir * 44, 0), -dir, 1.4, _wet())
				_dust = Game.fx.swoosh(19.0, Color("#ffc873"), 0.3)
				_next()
		1:
			charging = t > 0.05
			body.pose("run")
			body.gallop = true
			body.ears = 0.4
			body.sad = 0.0
			body.wag = 0.5
			body.jaw = 0.7
			body.leave_ghost(dt, 0.05)
			if _dust:
				_dust.add(body.chest() + Vector2(dir * 8.0, 6.0))
			if randf() < dt * 30.0:
				Game.fx.drops(global_position + Vector2(randf_range(-50, 50), -4), 3, 1.0)
			vx = dir * minf(RUN_SPEED, 170.0 + t * 1500.0)
			var left := (_bus.door().x - dir * 58.0 - global_position.x) * dir
			var wall := global_position.x < arena_left + 93.0 if dir < 0 else global_position.x > arena_right - 93.0
			if left < 24.0 or wall or t > 2.0:
				charging = false
				_spent = false
				_next()
		2:  # Up with his paws on the roof, all of him against the door.
			body.pose("rear")
			body.wag = 1.0
			body.sad = 0.0
			body.ears = 0.8
			_slow_down(dt, 2600.0)
			if t > 0.12 and not _spent:
				_spent = true
				_bus.rock(dir * 60.0)
				Game.sfx("dog_fall", 0.0, 0.05, 1.2)
				Game.sfx("boom", -4.0)
				Game.shake(0.45)
				Game.kick += Vector2(dir * 5.0, 0)
				Game.fx.shock(body.chest(), 230.0, 7.0, 0.5)
				Game.fx.rays(body.chest(), 9, 80.0, LAMP, 0.3)
				Game.fx.skid(global_position + Vector2(dir * 30, 0), dir, 1.3, _wet())
				if stage:
					stage.gust(global_position.x + dir * 40.0, dir, 1.0)
				_hit_bus()
			if t > 0.62:
				_next()
				_runs -= 1
		3:  # She isn't in it.
			_slow_down(dt)
			body.pose("walk")
			body.head_add = Vector2(6, -6 + sin(t * 3.0) * 3.0)
			body.sad = 1.0
			body.ears = 0.5 if t < 0.5 else -0.4
			if t > 0.4 and _bus:
				if _bus.on:
					Game.sfx("dog_whine", -2.0, 0.04, 0.9)
				_bus.go_dark()
			if _runs > 0 and t > 0.75 and Game.player.hp > 0:  # But that one...!
				_light_a_bus()
				phase = 0
				t = 0.2
				_told = false
				_spent = false
			elif t > 1.9:
				_since_run = 0.0
				_finish_attack(0.6)


## Everything on or in front of that bus feels it.
func _hit_bus() -> void:
	var duck := Game.player
	if not _bus.covers(duck.global_position) or absf(duck.global_position.x - global_position.x) > 130.0:
		return
	var away := signf(duck.global_position.x - global_position.x)
	var answer := duck.receive({"dir": Vector2(away * 0.8, -0.5), "damage": 1, "force": 1.2, "strain": 0.4, "at": duck.center() - Vector2(away * 8.0, -4.0)})
	if answer == "parry":
		_lose_balance(24.0)
	elif answer == "block":
		duck.velocity.y = minf(duck.velocity.y, -160.0)


# --------------------------------------------------------------------------- losing his balance

func _reel(dt: float) -> void:
	_slow_down(dt, 220.0)
	body.pose("sit")
	body.shaking = 0.5 if t > 0.35 and t < 0.75 else 0.0
	body.ears = -0.6
	body.jaw = 0.3
	if t > 1.0:
		_finish_attack(0.5)


## His legs shake. Get out from under him.
func _tottering(dt: float) -> void:
	_slow_down(dt, 400.0)
	var f := clampf(t / 1.05, 0.0, 1.0)
	body.pose("plant")
	body.tremble = 0.3 + 0.7 * f
	body.sad = 1.0
	body.ears = -0.7
	body.chest_add = Vector2(0, 10.0 * f)
	if randf() < dt * 24.0:
		Game.fx.dust(global_position + Vector2(randf_range(-60, 60), 0), 1)
	if t > 0.55:
		_tell()
	if t > 1.05:
		_go(S.DOWN)
		body.jolt(Vector2(0, 330))
		Game.sfx("dog_fall", 3.0)
		Game.sfx("dog_sigh", -2.0)
		Game.shake(0.55)
		Game.kick += Vector2(0, 7)
		Game.fx.shock(global_position, 230.0, 7.0, 0.5)
		for side: float in [-1.0, 1.0]:
			Game.fx.skid(global_position + Vector2(side * 56, 0), side, 1.3, _wet())
			if stage:
				stage.gust(global_position.x + side * 60.0, side, 0.8)
		if not _wet():
			Game.fx.crack(global_position, 110.0, 5.0)
		Game.burst(global_position, 130.0, 1.3, Vector2.UP)
		var duck := Game.player
		var d := duck.global_position - global_position
		if absf(d.x) < 74.0 and d.y > -52.0:
			duck.receive({"dir": Vector2(signf(d.x) * 0.45, 1.0), "damage": 1, "force": 1.2, "strain": 0.5, "at": duck.center() + Vector2(0, -8)})


## The buckle is in reach.
func _down(dt: float) -> void:
	_slow_down(dt, 900.0)
	body.pose("down")
	body.sad = 1.0
	body.ears = -0.3
	body.shut = 0.45
	if t > DOWN_TIME - 0.6:
		body.tremble = 0.25
		body.shut = 0.0
	if t > DOWN_TIME:
		_go(S.RISE)


func _caught(dt: float) -> void:
	_slow_down(dt, 900.0)
	body.pose("down")
	body.sad = 1.0
	body.shut = 1.0
	body.ears = -0.8
	body.tremble = 0.12
	if t > 2.0:  # Never, unless something odd happens to the duck.
		end_finish()


func _rise(dt: float) -> void:
	_slow_down(dt)
	if phase == 5:  # The entrance.
		body.stiff = 0.55
		body.pose("sit" if t < 0.25 else "stand")
		body.tremble = 0.35 if t > 0.3 and t < 1.3 else 0.0
		body.sad = 1.0
		_face(_duck_at().x)
		if t > 1.15 and _next_sound < 1.0:
			_next_sound = 1.0
			Game.sfx("dog_bark", 1.0, 0.02, 0.92)
			Game.fx.shock(body.head(), 260.0, 5.0, 0.6)
			Game.fx.ring(body.head(), 90.0)
			Game.fx.skid(global_position + Vector2(-dir * 50.0, 0), -dir, 1.0)
			Game.fx.skid(global_position + Vector2(dir * 60.0, 0), dir, 1.0)
			if stage:
				stage.reveal(body.chest())
			Game.burst(body.chest(), 260.0, 1.6)
			Game.shake(0.3)
			Game.fx.dust(global_position + Vector2(dir * 40, 0), 12)
			get_tree().call_group("stop_bus", "rattle", 34.0)
			body.jolt(Vector2(dir * 60, -40))
		body.jaw = 0.8 if t > 1.15 and t < 1.4 else 0.1
		_grown = lerpf(SMALL, 2.3, smoothstep(0.0, 1.1, t) * smoothstep(0.0, 1.1, t))  # He never stopped growing.
		if t > 1.7:
			_next_sound = 0.0
			_go(S.WALK)
			_rest = 0.7
		return
	poise = lerpf(poise, MAX_POISE, 1.0 - pow(0.01, dt * 2.0))
	body.stiff = 0.7
	body.pose("lie" if t < 0.2 else "stand")
	body.tremble = 0.4 if t < 0.8 else 0.0
	body.sad = 1.0
	if t > 1.05:
		poise = MAX_POISE
		_face(_duck_at().x)
		if _broke and not hope:
			_broke = false
			_next_sound = 0.0
			_go(S.HOPE)
			return
		_broke = false
		_go(S.WALK)
		_rest = 0.55


# --------------------------------------------------------------------------- the end

## The collar hangs open, but it has grown into his coat. He lies down and holds still for you.
func _give(dt: float) -> void:
	_slow_down(dt, 900.0)
	vx = 0.0
	body.stiff = 0.6
	body.pose("down" if t < 1.6 else "lie")
	body.sad = 1.0
	body.turned = 0.0 if t > 2.2 and _pulled <= 0.0 and fmod(t, 5.0) < 3.2 else 1.0
	body.shut = 0.35
	body.ears = -0.2
	if Game.player._tugged != self:
		_pulled = move_toward(_pulled, 0.0, dt * 0.5)
	var way := signf(Game.player.global_position.x - body.buckle().x)
	if _pulled > 0.0:  # He leans the other way, to help.
		body.shut = 1.0
		body.head_add = Vector2(-way * dir * 5.0, -3.0)
		body.tremble = 0.16
	body.tug = Vector2(way * (3.0 + 17.0 * _pulled) + sin(_time * 50.0) * _pulled, 2.0 * _pulled) if _pulled > 0.0 else Vector2.ZERO


func offers_collar() -> bool:
	return state == S.GIVE and t > 1.5


func use_text() -> String:
	return "{up}  HOOK THE COLLAR" if state == S.GIVE else "{open}  HOLD IT OVER HIM"


func in_reach(p: Vector2) -> bool:
	if state == S.GIVE:
		return offers_collar() and Game.player._tugged == null and absf(p.x - body.buckle().x) < 46.0 and absf(p.y - global_position.y) < 40.0
	return state == S.BARE and t > 1.4 and _cover < 0.05 and absf(p.x - body.head().x) < 90.0 and Game.player.umbrella.open < 0.3


func use() -> void:
	if state == S.GIVE and offers_collar():
		Game.sfx("stop_clink", -8.0, 0.05, 0.8)
		Game.player.start_tug(self)


func tug_point() -> Vector2:
	return body.buckle() + body.tug


func tug_step(dt: float, pull: float) -> bool:
	_pulled = clampf(_pulled + (pull / 1.7 if pull > 0.0 else -0.35) * dt, 0.0, 1.0)
	if pull > 0.0 and _time > _next_sound:
		_next_sound = _time + 0.75
		Game.sfx("stop_strain", -3.0, 0.05, 0.85 + 0.4 * _pulled)
		Game.fx.dust(body.buckle(), 3)
		Game.fx.sparks(tug_point(), Vector2.UP, 3, GOLD)
	# It holds you as much as you hold it.
	var d := Game.player.global_position.x - tug_point().x
	if absf(d) > 58.0:
		Game.player.global_position.x = tug_point().x + signf(d) * 58.0
	return _pulled >= 1.0


func tug_end(gave_way: bool) -> void:
	if not gave_way or state != S.GIVE:
		return
	var way := signf(Game.player.global_position.x - body.buckle().x)
	var c := StopCollar.new()
	c.position = tug_point()
	c.velocity = Vector2(way * 90.0, -170.0)
	c.floor_y = global_position.y
	get_parent().add_child(c)
	body.stage = 4
	body.tug = Vector2.ZERO
	body.limp = 0.0
	body.jolt(Vector2(-way * 90.0, -60.0))
	# No fanfare. It comes off, it falls into the wet, and he breathes in.
	Game.sfx("stop_snap", -4.0, 0.02, 0.8)
	Game.hitstop(0.1)
	Game.slow(0.9, 0.35)
	Game.shake(0.12)
	Game.fx.glow(body.buckle(), 120.0, Color("#ffcf94"), 1.6)
	Game.fx.ring(body.buckle(), 60.0)
	Game.fx.feathers(body.buckle(), Vector2(way * 20, -34), 14, FUR)
	Game.fx.spray(c.position, Vector2(way * 40.0, -60.0), 8)
	Game.player.velocity += Vector2(way * 90.0, -120.0)
	_next_sound = 0.0
	_go(S.BARE)
	beaten.emit()


## Nothing hurts. It takes him a moment to notice. Then only the rain is left, and she always had an umbrella.
func _bare(dt: float) -> void:
	vx = 0.0
	body.pose("lie")
	body.stiff = 0.5
	var duck := Game.player
	var over: bool = duck.umbrella.is_shield() and absf(duck.global_position.x - body.head().x) < 66.0 and absf(duck.global_position.y - global_position.y) < 60.0
	if t > 0.5 and _next_sound < 1.0:
		_next_sound = 1.0
		Game.sfx("dog_sigh", 3.0)
	if stage:  # The world draws back, until there is only this.
		stage.dim = 0.94 if _cover <= 0.0 else lerpf(0.94, 1.0, minf(1.0, _cover * 3.0))
		if _cover > 0.03:
			stage.look_at_point(body.head().lerp(duck.center(), 0.5) + Vector2(0, -78.0), 0.9)
	_held = move_toward(_held, maxf(0.25, _cover) if over and _cover > 0.0 else _cover * 0.5, dt * 0.8)
	if over and t > 1.0:
		if _cover <= 0.0:
			Game.sfx("dog_sniff", -2.0)
		_cover = minf(1.0, _cover + dt / 6.0)
	var side := signf(duck.global_position.x - body.head().x)
	body.turned = 0.0
	body.shut = 0.3
	body.sad = 1.0
	body.ears = -0.3
	if _cover <= 0.0:  # Cold.
		body.tremble = 0.1 if fmod(t, 2.4) < 0.9 else 0.0
		return
	# He smells it before he looks at it. Then he remembers.
	body.sad = 1.0 - _cover * 0.6
	body.ears = lerpf(-0.2, 0.6, smoothstep(0.1, 0.5, _cover))
	body.shut = 0.0
	if _cover < 0.45:
		body.turned = side * dir
		body.look_add = -0.62
		body.head_add = Vector2(4.0, -7.0 + sin(_time * 17.0) * 1.2)
	else:
		body.tilt = 0.2 * side
		body.head_add = Vector2(0, -4)
		body.shut = smoothstep(0.7, 0.95, _cover)
	if _cover > 0.5:
		body.wag = 0.3
		_thumps -= dt
		if _thumps < 0.0:
			_thumps = 0.62
			Game.sfx_at("dog_thump", body.root(), -5.0)
	if _cover >= 1.0:
		_next_sound = 0.0
		_go(S.HEAR)


## No rain and no wind. Far away, somebody is playing their song.
func _hear(_dt: float) -> void:
	vx = 0.0
	_held = move_toward(_held, 0.0 if t > 3.0 else 1.0, _dt * 0.3)
	if stage and stage.dawn < 0.0 and t > 1.4:  # And then the evening comes back, for both of them.
		stage.dim = -1.0
		stage.lift(9.0)
	body.stiff = 0.5
	body.pose("lie")
	body.sad = 0.3
	if t < 1.6:
		body.turned = 0.0
		body.shut = 1.0
		return
	body.ears = 1.0
	body.turned = -dir  # The radio is far away to the left.
	body.look_add = -0.22
	body.head_add = Vector2(0, -6)
	if t > 4.0:
		if _next_sound < 1.0:
			_next_sound = 1.0
			Game.sfx("dog_whine", -4.0, 0.02, 1.15)
		body.pose("sit" if t < 5.1 else "stand")
	if t > 6.6:
		body.turned = 0.0
		body.wag = 0.6
		body.look_add = 0.0
	if Game.fx.luck.randf() < _dt * 9.0:  # Everything is wet, and all of it catches the light.
		var x := global_position.x + Game.fx.luck.randf_range(-330.0, 330.0)
		var y := rain_top(x)
		Game.fx.glint(Vector2(x, (y if y != INF else global_position.y) - Game.fx.luck.randf_range(0.0, 5.0)))
	if t > 7.4:
		_next_sound = 0.0
		_go(S.HOME)


## He goes home, for the first time in thirty years. First he says thank you.
func _home(dt: float) -> void:
	body.sad = 0.0
	body.stiff = 0.8
	var duck := Game.player
	match phase:
		0:
			var x := duck.global_position.x
			_face(x)
			body.pose("walk")
			body.wag = 0.7
			var gap := (x - global_position.x) * dir - 84.0
			vx = move_toward(vx, clampf(gap * 2.0, -40.0, 85.0) * dir, 200.0 * dt)
			if absf(duck.global_position.y - global_position.y) > 60.0 or t > 3.0:
				phase = 2
				t = 0.0
			elif absf(gap) < 9.0:
				_next()
		1:  # A nose as big as you are.
			_slow_down(dt, 600.0)
			body.pose("stand")
			var low := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(1.3, 1.7, t))
			body.chest_add = Vector2(0, 16.0 * low)
			body.head_add = Vector2(4.0 * low, 48.0 * low)
			body.look_add = 0.35 * low
			body.shut = low
			body.wag = 0.8
			if t > 0.75 and _next_sound < 1.0:
				_next_sound = 1.0
				duck.body.squash_vel += Vector2(6.0, -9.0)
				duck.velocity.x += dir * 34.0
				Game.sfx("dog_sniff", -3.0, 0.02, 1.2)
				Game.fx.sparks(duck.center(), Vector2.UP, 7, GOLD)
			if t > 1.8:
				_next()
		2:
			dir = -1
			var away := t
			if t > 3.0:
				_teach()
			var ball: StopTyre = get_tree().get_first_node_in_group("stop_ball")
			body.pose("walk" if away < 3.0 else "stand")
			body.wag = clampf(0.4 + away * 0.1, 0.0, 1.0)
			body.ears = 0.4
			body.jaw = 0.4
			var speed := minf(150.0, 62.0 + away * 13.0)
			if ball and not _took_ball and absf(ball.global_position.x - mouth().x) < 26.0:
				_took_ball = true
				ball.hold(self)
				_look_t = 0.5
			if ball and not _took_ball and absf(ball.global_position.x - mouth().x) < 60.0:
				body.pose("dig")
				body.stiff = 1.3
				speed = 46.0
			vx = move_toward(vx, -speed, 160.0 * dt)
			var room := get_parent()
			if global_position.x < (room.bounds.position.x if room is Room else 0.0) - 160.0:
				_teach()
				state = S.GONE
				visible = false
				if ball and _took_ball:
					ball.queue_free()


# --------------------------------------------------------------------------- looks

func _process(_dt: float) -> void:
	if state != S.GONE:
		queue_redraw()
		_over.queue_redraw()
	_mirror.visible = state in [S.BARE, S.HEAR] and _cover > 0.3
	if _mirror.visible:
		_mirror.queue_redraw()


# --- What he sees. Shapes on the side of a bus, on nothing, and in a puddle.

func _girl(on: Node2D, frame: G, at: Vector2, size := 1.0, flip := false, a := 1.0) -> void:
	on.draw_set_transform(at, 0.0, Vector2(-size if flip else size, size))
	on.draw_texture_rect_region(GIRL, Rect2(-24, -82, 48, 84), Rect2(int(frame) * 48, 0, 48, 84), Color(1, 1, 1, a))
	on.draw_set_transform(Vector2.ZERO)


func _hang(n: Node2D, on: Node2D, at: Vector2, size: float) -> void:
	if n.get_parent() != on:
		if n.get_parent():
			n.get_parent().remove_child(n)
		on.add_child(n)
	n.visible = true
	n.position = at
	n.scale = Vector2.ONE * size
	n.queue_redraw()


## Before he gets up: the two of them. While he gets up: his shadow, which grows and grows.
func draw_shadow(on: Node2D) -> void:
	if state != S.SIT:
		_past.visible = false
		_hang(_tall, on, Vector2.ZERO, _grown)
		return
	_tall.visible = false
	_then.look_add = -0.12
	_hang(_past, on, Vector2(68, 0), SMALL)
	var x := 104.0
	if _meeting < 1.8:
		_girl(on, G.PAT, Vector2(x, 0), 1.0, true)
	elif _meeting < 2.9:
		_girl(on, G.STAY, Vector2(x, 0), 1.0, true)
	else:  # She goes to the bus, and she doesn't look back, because then she couldn't.
		var far := (_meeting - 2.9) * 48.0
		_girl(on, (G.WALK + int(far / 7.0) % 4) as G, Vector2(x + far, 0), 1.0, false, 1.0 - smoothstep(34.0, 52.0, far))


## Each time a piece of the collar breaks. Three times as big as life.
func _draw_memory(on: Node2D, nth: int) -> void:
	_tall.visible = false
	var x := -96.0 if body.head().x - stage.corner.x > 320.0 else 96.0
	match nth:
		1:  # The day he got it. It was too big for him.
			_girl(on, G.BUCKLE, Vector2(x - 72.0, 0), 3.0)
			_hang(_past, on, Vector2(x + 34.0, 0), 0.62)
		2:  # Rain, and she held it over him.
			_girl(on, G.COVER, Vector2(x - 78.0, 0), 3.0)
			_hang(_past, on, Vector2(x + 24.0, 0), 0.82)
		_:  # Three days, she said.
			_girl(on, G.STAY, Vector2(x - 92.0, 0), 3.0)
			_hang(_past, on, Vector2(x + 56.0, 0), 0.82)


## In the water at your feet somebody else is holding the umbrella.
func _draw_mirror() -> void:
	var duck := Game.player
	var a := smoothstep(0.3, 0.7, _cover) * (1.0 if state == S.BARE else 1.0 - smoothstep(0.8, 2.6, t))
	if a <= 0.0 or duck == null:
		return
	_mirror.draw_set_transform(-global_position)
	var away := duck.global_position.x < body.head().x
	var top := global_position.y + 2.0
	for y in range(0, 56):
		var wave := sin(y * 0.4 + _time * 2.6) * (0.5 + y * 0.035)
		var x := roundf(duck.global_position.x + wave)
		var wide := roundf(50.0 * sqrt(maxf(0.0, 1.0 - pow((y - 24.0) / 33.0, 2.0))) + sin(y * 1.3) * 3.0)
		_mirror.draw_rect(Rect2(x - wide, top + y, wide * 2.0, 1), Color(0.09, 0.11, 0.22, a * 0.5))
		var v := 82.0 - y * 1.46
		var c := Color("#a8323c")  # From her umbrella down to her boots. The world is upside down in there.
		if v > 27.0:  # Pale, as he remembers her everywhere.
			c = Color("#8d9ac6") if v < 68.0 else Color("#717dab")
		var to := Rect2(x - 24.0, top + y, 48, 1) if away else Rect2(x + 24.0, top + y, -48, 1)
		_mirror.draw_texture_rect_region(GIRL, to, Rect2(int(G.COVER) * 48, v, 48, 1), Color(c, a * (1.0 - y * 0.004)))


func _draw() -> void:
	# His shadow. Under him while he totters, it grows to show where he will fall.
	var w := 78.0
	var a := 0.34
	if state == S.TOTTER:
		var f := clampf(t / 1.05, 0.0, 1.0)
		a = 0.34 + 0.34 * f
		draw_rect(Rect2(-74, -1, 148, 1), Color("#ffd34d", 0.25 + 0.6 * f * float(fmod(t, 0.16) < 0.1)))
	if absf(body.lamp) > 0.08 and state != S.GONE:  # A lit bus throws his shadow the whole way down the road.
		var side := -signf(body.lamp)
		for i in 6:
			var far := (70.0 + i * 34.0) * absf(body.lamp)
			draw_rect(Rect2(minf(0.0, side * far), 1 + i, far, 2), Color(0.02, 0.03, 0.08, 0.13))
	draw_rect(Rect2(-w, 0, w * 2.0, 2), Color(0.02, 0.04, 0.08, a))
	draw_rect(Rect2(-w * 0.8, -1, w * 1.6, 4), Color(0.02, 0.04, 0.08, a * 0.7))


func _draw_over() -> void:
	_over.draw_set_transform(-global_position)
	for r in _rings:
		_draw_ring(r)
	for w in _waves:
		_draw_wave(w)
	for s in _rubble:
		_draw_stone(s)
	if state == S.DOWN and not _finish_used:  # Here. Now.
		var c := weak_point()
		var beat := 0.5 + 0.5 * sin(_time * (9.0 if _pried < 3 else 15.0))
		var ready := _pried >= 3 or t > 1.5
		_over.draw_texture_rect(_glow, Rect2(c - Vector2(28, 28), Vector2(56, 56)), false, Color(1.0, 0.85, 0.45, (0.3 if not ready else 0.5) + 0.35 * beat))
		for i in 4:
			var d := Vector2.from_angle(PI / 4.0 + i * PI / 2.0 + _time * 1.6)
			var side := d.orthogonal() * 3.0
			var p := c + d * ((19.0 if not ready else 15.0) + 4.0 * beat)
			_over.draw_line(p + side, p - d * 4.0, Color("#fff3c4"), 1.0)
			_over.draw_line(p - side, p - d * 4.0, Color("#fff3c4"), 1.0)
	if state == S.GIVE and offers_collar() and _pulled <= 0.0:
		var c := weak_point()
		_over.draw_texture_rect(_glow, Rect2(c - Vector2(22, 22), Vector2(44, 44)), false, Color(1.0, 0.85, 0.45, 0.3 + 0.2 * sin(_time * 3.0)))
	if state == S.HOWL and phase == 1:
		for i in 3:
			var f := fposmod(_time * 1.3 + i / 3.0, 1.0)
			_over.draw_arc(body.muzzle(), 8.0 + f * 60.0, 0, TAU, 28, Color(light(), 0.4 * (1.0 - f)), 1.0)


## A crescent of sound that rolls along at the height where it hurts.
func _draw_ring(r: Dictionary) -> void:
	var a := minf(1.0, r.t * 6.0) * smoothstep(1.75, 1.4, r.t) * (0.4 if r.done else 1.0)
	var top: float = r.y - (36.0 if r.low else 86.0)
	var foot: float = r.y - (2.0 if r.low else 42.0)
	var c := light()
	for layer in 3:
		var pts := PackedVector2Array()
		var back: float = layer * 7.0
		for i in 13:
			var f := i / 12.0
			pts.append(Vector2(r.x - r.way * (back + 13.0 * pow(absf(f * 2.0 - 1.0), 2.0)), lerpf(top + layer * 3.0, foot - layer * 3.0, f)).round())
		_over.draw_polyline(pts, Color(Color.WHITE if layer == 0 else c, a * [0.95, 0.6, 0.3][layer]), [3.0, 2.0, 1.0][layer])
	if not r.low:  # A thread down to the ground, so you can see that there is room below.
		for i in 4:
			_over.draw_rect(Rect2(roundf(r.x), foot + 6.0 + i * 9.0, 1, 3), Color(c, 0.3 * a))


## The ring of dirty water: a torn edge that catches the light, and drops flying ahead of it and behind.
func _draw_wave(w: Dictionary) -> void:
	var a := (1.0 - smoothstep(135.0, 185.0, w.r)) * (0.45 if w.done else 1.0)
	var c := body.belly()
	var floor_y := global_position.y - 1.0
	var tint := CALM  # Rain is rain, whatever lamp shines on it.
	var last := Vector2.INF
	for i in 72:
		var ang := PI * 0.95 + (PI * 1.1) * i / 71.0
		var way := Vector2.from_angle(ang)
		var wild := sin(i * 12.9898) * 43758.5453
		wild -= floorf(wild)
		var p: Vector2 = (c + way * (w.r + 3.5 * sin(i * 0.9 + w.r * 0.08) + 2.0 * sin(i * 2.3 - w.r * 0.13))).round()
		if p.y > floor_y:
			last = Vector2.INF
			continue
		if last != Vector2.INF and fmod(i + w.r * 0.06, 9.0) > 1.6:
			_over.draw_line(last - way * 4.0, p - way * 4.0, Color(tint.darkened(0.55), a * 0.6), 6.0)
			_over.draw_line(last, p, Color(tint.darkened(0.2), a * 0.9), 3.0)
			_over.draw_line(last + way, p + way, Color(1, 1, 1, a), 1.0)
		last = p
		var drop: Vector2 = p + way * (4.0 + 26.0 * wild * wild) + Vector2(0, 7.0 * wild)
		var size := 1.0 + float(wild > 0.4) + float(wild > 0.86)
		if drop.y < floor_y:
			_over.draw_rect(Rect2(drop.round(), Vector2(size, size + 1.0)), Color(tint.lightened(0.35), a))
		var late: Vector2 = p - way * (8.0 + 30.0 * wild)
		if wild > 0.5 and late.y < floor_y:
			_over.draw_rect(Rect2(late.round(), Vector2(size, size)), Color(tint.darkened(0.25), a * 0.7))


func _draw_stone(s: Dictionary) -> void:
	var r: float = s.r
	var pts := PackedVector2Array()
	for i in 6:
		pts.append(s.p + Vector2.from_angle(s.a + i * TAU / 6.0) * r * (0.75 + 0.35 * absf(sin(i * 2.4 + r))))
	var dark := PackedVector2Array()
	for p in pts:
		dark.append(p + (p - s.p).normalized())
	_over.draw_colored_polygon(dark, Color("#0d1018"))
	_over.draw_colored_polygon(pts, Color("#7d6c62") if not s.blown else Color("#a89880"))
	_over.draw_line(pts[0].lerp(s.p, 0.4), pts[1].lerp(s.p, 0.4), Color("#d0c0a8"), 1.0)
