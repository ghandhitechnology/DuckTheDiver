class_name WarmHatch
extends Node2D
## The first minute of the game. You hatch yourself: every button rocks the egg.
##
## Its position is the nest's. It plays once in a new game, about half a minute at a calm pace and faster if
## you hurry. Holding Eat or Dash for a second skips it. The duckling here is a WarmChick. The real one waits
## out of sight, and takes over at the moment it shuts its umbrella.
##
## Everything runs along one row of moments (P). Each has a length in WAIT, or ends when something is done.
## The lengths fit the music (tools/music/world_hatch.py) for somebody who pushes at a calm pace: the lamp flares
## at its first note, the shell breaks at 9.0 s, the duckling falls over at 14.0 and gets up at 15.0, and at 18.0
## the picture opens. Whoever is faster or slower is right too: the picture never waits for the music for more
## than a second, and that only once, just before the shell breaks.

enum P { BLACK, DIM, GROAN, EGG, STILL, WET, STEP, TIPPED, SIT, SHAKE, FLUFF, SLIP, UNDER, WALK, THINK, PEEK, OVER }

const WAIT := {P.BLACK: 1.7, P.DIM: 2.9, P.GROAN: 1.5, P.STILL: 0.7, P.WET: 1.5, P.STEP: 3.5, P.TIPPED: 1.0, P.SIT: 0.45, P.SHAKE: 0.75,
	P.FLUFF: 0.75, P.UNDER: 0.5, P.WALK: 2.45, P.THINK: 0.4, P.PEEK: 1.1}
const BREAKS := 9.0  ## Seconds after the flare. The last crack waits for this note, but not for long.
const PATIENCE := 1.0
const OPENS_FOR := 4.2  ## How long the camera takes to step back.
const PUSHES := 9  ## How many it takes.
const PAUSE := 0.33  ## The shortest time between two of them.
const LAZY := 1.65  ## If nobody helps, it tries by itself this often.
const CLOSE := 3.0  ## How near the camera begins.
const HOLD := 1.0  ## Seconds to skip.
const WAY := 56.0  ## How far it walks under the umbrella.
const PROP := Vector2(15.0, -30.0)  ## Where the umbrella is tied to its stick.
const RAIN_EVERY := 0.85

var on := false
var zoom := CLOSE
var focus := Vector2.ZERO
var darkness := 1.0
var phase := P.BLACK
var t := 0.0  ## Seconds in this moment.
var pushes := 0
var crack := 0.0
var skipped := false

var _room: WarmRoom
var _nest: Nest
var _duck: Duckling
var _time := 0.0
var _since_flare := -1.0
var _rest := 0.0
var _idle := 0.0
var _pushed := 0  ## Presses that still have to be answered: 0, 1 or, if you hurry, 2.
var _push_way := 1.0
var _held := 0.0
var _hint := 0.0
var _veil := 1.0
var _light := 0.0  ## How far the lamp's light really reaches.
var _tilt := 0.0  ## The egg.
var _tilt_vel := 0.0
var _hop := 0.0
var _hop_vel := 0.0
var _bright := 0.0  ## How much light shines through the shell.
var _twitch := 0.0
var _beat := 1.0
var _peck := 0.0  ## How far the beak is out.
var _eye := 0.0  ## Somebody looks out of the hole.
var _drops: Array[Dictionary] = []
var _next_drop := 0.4
var _bits: Array[Dictionary] = []  ## Pieces of shell that fly.
var _soft: Array[Dictionary] = []  ## Straw, down and dust. The game's own effects would be too coarse from this close.
var _done := {}  ## What has happened already in this moment.
var _stick := 0.0  ## The stick's angle. It falls over.
var _stick_vel := 0.0
var _stick_free := false
var _apex := Vector2.ZERO  ## The top of the umbrella, seen from the nest.
var _apex_vel := Vector2.ZERO
var _dust := 1.0  ## Thirty years of it, on the cloth.
var _from := 0.0
var _jump := 0.0  ## Height of a hop on brand new legs.
var _jump_vel := 0.0
var _opening := 0.0  ## Seconds since the camera began to step back.
var _own := false  ## The real duckling has taken over.

var _rig := CanvasGroup.new()
var _egg := Node2D.new()
var _chick := WarmChick.new()
var _aura: FriendGlow  ## It begins to glow when the shell breaks, and all at once when it is dry.
var _front := Node2D.new()
var _cap := Node2D.new()  ## The red side of the umbrella, while it is a hat.
var _brolly := Umbrella.new()
var _air := Node2D.new()
var _halo := Node2D.new()
var _over := CanvasLayer.new()
var _screen := Control.new()
var _hum := AudioStreamPlayer.new()
var _rain := AudioStreamPlayer.new()

const GLOW := preload("res://art/glow.png")


## Only for somebody who has never been here. A game that was saved before there was a hatching goes on as
## it was, unless it was left in the middle of this one.
func should_play() -> bool:
	if Game.done.has("hatched"):
		return false
	if Game._carry.is_empty():
		return true
	return Game.done.is_empty() and Game._wake_at.distance_to(global_position) < 12.0


func _ready() -> void:
	for f: Callable in [set_process, set_physics_process, set_process_input]:
		f.call(false)


func begin(room: WarmRoom) -> void:
	for f: Callable in [set_process, set_physics_process, set_process_input]:
		f.call(true)
	_room = room
	_duck = room.duck
	_nest = room.get_node("Nest")
	on = true
	_duck.set_physics_process(false)
	_duck.visible = false
	_duck.global_position = global_position + Vector2(0, -1)
	_duck.respawn_at = _duck.global_position
	_duck.on_floor = false
	_room.hud.view.modulate.a = 0.0
	_nest.shells = false
	_nest.fine = true
	_nest.power = 0.0
	focus = global_position + Vector2(1, -41)
	_build()
	_enter(P.BLACK)


func _build() -> void:
	add_to_group("lights")
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/outline.gdshader")
	m.set_shader_parameter("rim_amount", 0.35)
	m.set_shader_parameter("rim", Color("#ffdf9c"))
	_rig.material = m
	_rig.z_as_relative = false
	_rig.z_index = 8
	add_child(_rig)
	for n: Node2D in [_egg, _brolly, _front, _chick, _cap]:
		_rig.add_child(n)
	_cap.draw.connect(_draw_cap)
	_egg.draw.connect(_draw_egg)
	_front.draw.connect(_draw_bits)
	_chick.visible = false
	_chick.position = Vector2(0, -1)
	_air.z_as_relative = false
	_air.z_index = 10
	_air.draw.connect(_draw_air)
	add_child(_air)
	_halo.z_as_relative = false
	_halo.z_index = 7
	_halo.draw.connect(_draw_halo)
	add_child(_halo)
	_aura = FriendGlow.new(func() -> Array: return [[_chick.to_global(Vector2(0, -10)), 40.0]])
	_aura.strength = 0.0
	_aura.z_as_relative = false
	_aura.z_index = 7
	add_child(_aura)
	_brolly.angle = deg_to_rad(-80.0)
	_brolly.aim = _brolly.angle
	_brolly.open = 0.97
	_brolly.wants_open = true
	_brolly.spin = 0.35
	_place_umbrella()
	_over.layer = 9
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.draw.connect(_draw_over)
	add_child(_over)
	_over.add_child(_screen)
	for p: AudioStreamPlayer in [_hum, _rain]:
		p.volume_db = -60.0
		add_child(p)
	if not Game.muted:
		_hum.stream = Game.loop("warm_lamp")
		_rain.stream = Game.loop("warm_rain")
		_hum.play()
		_rain.play()


# --------------------------------------------------------------------------- buttons

func _input(event: InputEvent) -> void:
	if not on or event.is_echo() or event.is_action("pause") or event.is_action("restart"):
		return
	if (event is InputEventKey or event is InputEventJoypadButton) and event.pressed:
		_press(event)


func _press(event: InputEvent = null) -> void:
	_pushed = mini(2, _pushed + 1)
	var side := Input.get_axis("move_left", "move_right")
	_push_way = signf(side) if absf(side) > 0.4 else -_push_way
	if event and event.is_action("move_left"):
		_push_way = -1.0
	elif event and event.is_action("move_right"):
		_push_way = 1.0


## Buttons that come from a script and not from a keyboard, and the stick of a gamepad.
func _poll() -> void:
	if _pushed > 0:
		return
	for a: String in ["jump", "attack", "umbrella", "dash", "eat", "move_left", "move_right", "aim_up", "aim_down"]:
		if Input.is_action_just_pressed(a):
			_press()
			return


# --------------------------------------------------------------------------- the row of moments

func _enter(next: P) -> void:
	phase = next
	t = 0.0
	_done = {}


## True once, as soon as this moment is `at` seconds old.
func _once(what: String, at: float) -> bool:
	if t < at or _done.has(what):
		return false
	_done[what] = true
	return true


func _physics_process(dt: float) -> void:
	if not on:
		return
	dt = minf(dt, 0.033)
	_time += dt
	t += dt
	_rest -= dt
	if _since_flare >= 0.0:
		_since_flare += dt
	_poll()
	if Input.is_action_pressed("eat") or Input.is_action_pressed("dash"):
		_held += dt
	else:
		_held = maxf(0.0, _held - dt * 4.0)
	if _held > HOLD and not skipped:
		skipped = true
	if skipped:
		_veil = move_toward(_veil, 1.0, dt * 4.5)
		if _veil >= 1.0:
			_finish()
		return
	if not _own:
		_run(dt)
	_shake_drops(dt)
	_sway(dt)
	_fly(dt)
	_drift(dt)
	_look_around(dt)
	_hum.volume_db = lerpf(-46.0, -13.0, clampf(_nest.power + 0.25 * float(phase > P.BLACK or t > 0.6), 0.0, 1.0)) - 10.0 * smoothstep(1.6, 1.0, zoom)
	_rain.volume_db = lerpf(-46.0, -17.0, minf(1.0, _time * 0.7)) - 26.0 * (1.0 - darkness)


func _run(dt: float) -> void:
	var over: bool = WAIT.has(phase) and t > WAIT[phase]
	match phase:
		P.BLACK:
			_veil = 1.0
			if _pushed > 0 and t > 0.7:  # Somebody can't wait.
				_pushed = 0
				over = true
			if over:
				_enter(P.DIM)
		P.DIM:  # An old lamp tries to come on, as it has done ten thousand times.
			_veil = move_toward(_veil, 0.0, dt * 1.4)
			_nest.power = _flicker(t)
			for k in 4:
				if _once("tick%d" % k, [0.05, 0.42, 0.62, 1.1][k]):
					Game.sfx_at("warm_flicker", global_position + Vector2(0, -70), -14.0 + k, 0.15)
			if _pushed > 0 and t > 1.3:
				_pushed = 0
				over = true
			if over:
				_enter(P.GROAN)
		P.GROAN:  # Far away the plant heaves. One last wave of power runs through the wires.
			_veil = 0.0
			if _once("groan", 0.0):
				Game.sfx("groan", -8.0, 0.0, 0.62)
				Game.sfx("warm_surge", -3.0, 0.0)
			Game.trauma = maxf(Game.trauma, 0.2 * smoothstep(0.0, 1.3, t))
			_nest.power = 0.42 * (1.0 - smoothstep(0.5, 1.0, t)) * (0.7 + 0.3 * sin(t * 60.0))
			if _once("dust", 0.35):  # Something trickles down.
				for i in 9:
					_soft.append({"k": "dust", "p": Vector2(-22 + randf_range(-5, 5), -64 + randf_range(-6, 4)), "v": Vector2(randf_range(-4, 4), randf_range(12, 30)), "t": 0.0, "life": randf_range(0.8, 1.5), "s": randf_range(0.5, 1.1), "w": 0.0})
			if over:
				_flare()
		P.EGG:
			_be_an_egg(dt)
		P.STILL:  # It holds its breath, and so do you.
			_bright = move_toward(_bright, 1.0, dt)
			_peck = move_toward(_peck, 0.0, dt * 6.0)
			_eye = move_toward(_eye, 0.0, dt * 8.0)
			_tilt += sin(_time * 70.0) * 0.012 * smoothstep(0.3, 0.9, t)
			if over and (_since_flare > BREAKS or t > WAIT[P.STILL] + PATIENCE):
				_burst()
		P.WET:
			_chick.pose = "weak"
			_chick.eyes = move_toward(_chick.eyes, 1.0, dt * 2.2)
			for k in 3:
				if _once("blink%d" % k, [0.45, 0.66, 1.2][k]):
					_chick.blink()
			if _once("hello", 0.85):
				_say("warm_peep", 1.0, 0.16)
				_chick.look = -0.3
			if over or _hurried(0.7):
				_enter(P.STEP)
		P.STEP:
			_first_steps(dt)
			if over or _hurried(1.4):
				_fall_over()
		P.TIPPED:  # And for a second it is quiet.
			_chick.sway = 0.0
			_chick.legs_up = smoothstep(0.05, 0.25, t) * (1.0 - smoothstep(0.8, 1.0, t))
			if _once("plop", 0.1):
				Game.sfx("warm_plop", -4.0)
				_nest._squash_vel += 5.0
				_straws(7)
				Game.shake(0.12)
				_drop_cap(Vector2(46, -52))
			_chick.eyes = 0.0 if t < 0.45 else 1.0
			if over or _hurried(0.75):
				_enter(P.SIT)
				_chick.pose = "low"
				_chick.legs_up = 0.0
				_chick.look = 0.0
				_hop_up(62.0)
				_say("warm_peep", 1.25, 0.14)
		P.SIT:
			_chick.eyes = 1.0
			if _once("blink", 0.16):
				_chick.blink()
			_chick.tremble = smoothstep(0.15, 0.45, t)
			if over:
				_enter(P.SHAKE)
				Game.sfx("warm_shake", -4.0)
		P.SHAKE:  # From the beak to the tail.
			_chick.tremble = 0.0
			_chick.eyes = 0.0
			_chick.shaking = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.6, 0.75, t))
			_chick.wet = 1.0 - smoothstep(0.3, 0.65, t)
			_chick.fluff = 0.55 * smoothstep(0.35, 0.7, t)
			if randf() < dt * 70.0 * _chick.shaking:
				var at := _chick.position + _chick.head().lerp(Vector2(-3, -7), randf())
				_wet_drop(at, Vector2(randf_range(-95, 95), randf_range(-90, -10)))
			if over:
				_enter(P.FLUFF)
				_poof()
		P.FLUFF:
			_chick.shaking = 0.0
			_chick.wet = 0.0
			_chick.pose = "stand"
			_chick.eyes = 1.0
			_chick.fluff = 1.0
			if _once("blink", 0.2):
				_chick.blink()
			if _once("creak", 0.38):  # What was that?
				Game.sfx("warm_stick", -5.0)
				_stick_vel = 0.5
				_stick_free = true
				_chick.look = -0.75
				_chick.pose = "up"
			if over:
				_enter(P.SLIP)
				Game.sfx("warm_stick", -9.0, 0.0, 1.4)
		P.SLIP:
			_chick.fluff = move_toward(_chick.fluff, 0.5, dt * 1.4)
			if _apex.y > -23.0 and _apex_vel.y > 0.0 and absf(_apex.x - _chick.position.x) < 9.0:
				_enter(P.UNDER)
				_fwump()
			elif t > 1.6:
				_enter(P.UNDER)
				_fwump()
		P.UNDER:  # Nothing moves. Then two feet do.
			_chick.pose = "hat"
			_chick.look = 0.0
			_chick.fluff = move_toward(_chick.fluff, 0.12, dt * 2.0)
			if _once("shuffle", 0.28):
				_chick.kick(Vector2(14, -10))
				_say("warm_peep", 0.92, 0.0, -9.0)
			if over:
				_enter(P.WALK)
				_from = _chick.position.x
		P.WALK:
			var f := t / float(WAIT[P.WALK])
			var going := 1.0 if f < 0.5 or f > 0.62 else 0.0
			_chick.speed = 27.0 * going
			_chick.position.x = move_toward(_chick.position.x, _from + WAY, _chick.speed * dt)
			_steps()
			if over:
				_chick.speed = 0.0
				_enter(P.THINK)
		P.THINK:
			if over:
				_enter(P.PEEK)
				Game.sfx("cloth", -9.0, 0.05, 1.3)
		P.PEEK:  # A white head comes out under the brim.
			_chick.hidden_head = false
			_chick.fluff = move_toward(_chick.fluff, 0.0, dt * 0.6)
			_chick.pose = "stand"
			if _once("left", 0.2):
				_chick.glance = -1.0
				_chick.look = 0.05
			if _once("right", 0.52):
				_chick.glance = 1.0
				_chick.look = -0.15
			if _once("blink", 0.82):
				_chick.blink()
				_chick.glance = 0.0
				_chick.look = 0.0
				_say("warm_peep", 1.2, 0.14)
			if over:
				_hand_over()
	_pushed = mini(_pushed, 1) if phase != P.EGG else _pushed


## A step, a hop, a look at the light, and three steps back.
func _first_steps(dt: float) -> void:
	_chick.look = 0.1
	_chick.sway = 1.2
	var way := 0.0
	if t < 0.75:
		way = 1.0
	elif t > 2.05 and t < 2.95:
		way = -1.0
	_chick.speed = 9.0 * absf(way)
	_chick.position.x += 9.0 * way * dt
	_steps()
	if _once("hop", 0.95):
		_hop_up(56.0)
		_say("warm_peep", 1.15, 0.14)
	if _once("turn", 1.5):  # The first thing you ever see is a lamp.
		_chick.facing = -1
		_chick.look = -0.65
	if t > 1.5 and t < 2.2:
		_chick.look = -0.65
	if _once("back", 3.05):
		_chick.facing = 1
		_chick.kick(Vector2(-14, 0))
	if t > 3.05:
		_chick.sway = 2.2


func _hop_up(speed: float) -> void:
	_jump_vel = -speed
	_chick.kick(Vector2(0, -26))


func _fall_over() -> void:
	_enter(P.TIPPED)
	_chick.facing = 1
	_chick.speed = 0.0
	_chick.pose = "fallen"
	_chick.kick(Vector2(26, 34))
	_chick.look = 0.35


## Pressing on through the quiet parts makes them shorter, but never cuts anything off.
func _hurried(after: float) -> bool:
	if _pushed > 0 and t > after:
		_pushed = 0
		return true
	return false


func _flicker(at: float) -> float:
	if at < 0.05 or (at > 0.16 and at < 0.42) or (at > 0.5 and at < 0.62):
		return 0.0
	if at < 1.1:
		return 0.16 + 0.1 * sin(at * 90.0)
	return lerpf(0.2, 0.42, smoothstep(1.1, 2.2, at)) * (0.92 + 0.08 * sin(at * 23.0) * sin(at * 7.0))


## For the first time in thirty years it is really warm.
func _flare() -> void:
	_enter(P.EGG)
	_since_flare = 0.0
	_idle = -0.55
	_pushed = 0
	Music.moment("hatch")
	Music.place = _room.track  # What follows when it is over.
	Game.sfx("warm_flare", -2.0, 0.0)
	Game.shake(0.3)
	_nest.turn += 0.5
	for m in _nest._moths:
		m.fear = 1.0


func _be_an_egg(dt: float) -> void:
	_nest.power = lerpf(1.35, 1.0, smoothstep(0.1, 1.4, t)) * smoothstep(0.0, 0.06, t)
	_bright = lerpf(_bright, 0.55 + 0.4 * crack, 1.0 - pow(0.05, dt))
	_idle += dt
	_hint = move_toward(_hint, 1.0 if t > 1.3 and pushes < 3 and _idle > 0.9 else 0.0, dt * 4.0)
	_beat -= dt
	if _beat < 0.0:  # Somebody lives in there.
		_beat = lerpf(1.05, 0.48, float(pushes) / PUSHES)
		_twitch = 1.0
		Game.sfx("warm_heart", -9.0, 0.03)
	if _rest <= 0.0:
		if _pushed > 0:
			_pushed -= 1
			_push(1.0)
		elif _idle > LAZY:
			_push_way = -_push_way
			_push(0.75)
	# It tries the hole with its beak, and later with an eye.
	var out := 0.0
	if pushes == 6:
		out = smoothstep(0.1, 0.25, _idle) * (1.0 - smoothstep(0.85, 1.0, _idle))
	_peck = lerpf(_peck, out, 1.0 - pow(0.0005, dt * 2.0))
	_eye = move_toward(_eye, 1.0 if pushes == 8 and _idle > 0.12 else 0.0, dt * 7.0)


func _push(power: float) -> void:
	pushes += 1
	_idle = 0.0
	_rest = PAUSE
	var far := float(pushes) / PUSHES
	_tilt_vel += _push_way * power * lerpf(3.4, 6.2, far)
	_hop_vel -= lerpf(14.0, 40.0, far) * power
	_twitch = 1.4
	_nest._squash_vel += 1.5 + 2.0 * far
	Game.sfx("warm_rock", -9.0 + 4.0 * far, 0.08, 0.9 + 0.3 * far)
	var was := crack
	crack = [0.0, 0.0, 0.14, 0.3, 0.46, 0.6, 0.72, 0.84, 0.95, 1.0][pushes]
	if crack > was:
		Game.sfx("warm_crack", -7.0 + 5.0 * far, 0.1, 1.25 - 0.35 * far)
		_crumbs(3 + int(5.0 * far), Vector2(0.8, -10.0))
		_straws(2)
	if pushes in [5, 6, 8]:  # A piece falls out, and warm light comes with it.
		var chip: int = {5: 0, 6: 1, 8: 2}[pushes]
		_bits.append(_bit(WarmShell.CHIPS[chip], Vector2(randf_range(24, 44), randf_range(-60, -40))))
		Game.shake(0.1)
	if pushes == 4:
		_say("warm_peep", 0.85, 0.0, -15.0)
	elif pushes == 6:
		_say("warm_peep", 1.0, 0.0, -9.0)
	elif pushes == 8:
		_say("warm_peep", 1.1, 0.0, -6.0)
	if pushes >= PUSHES:
		_enter(P.STILL)


func _burst() -> void:
	_enter(P.WET)
	_hint = 0.0
	Game.sfx("warm_burst", 0.0, 0.0)
	Game.shake(0.45)
	Game.hitstop(0.07)
	var at := global_position + Vector2(0, -9)
	Game.fx.rays(at, 14, 74.0, Color("#fff0c0"), 0.6)
	Game.fx.glow(at, 90.0, Color("#ffe6a8"), 0.7)
	Game.fx.ring(at, 34.0)
	Game.burst(at, 60.0, 0.8)
	_nest.turn += 0.35
	_nest._squash_vel += 11.0
	_straws(12)
	_crumbs(26, Vector2(0, -9))
	_bits.append({"half": false, "p": Vector2(-3, -7.4), "v": Vector2(-70, -46), "a": 0.0, "w": -5.0, "rest": Vector2(-37, -4), "to": -0.3})
	for k in 5:
		var side := -1.0 if k % 2 else 1.0
		_bits.append(_bit([Vector2(-1.5, -1.0), Vector2(0.3, -1.6), Vector2(1.6, 0.2), Vector2(-0.4, 1.4)], Vector2(side * randf_range(30, 95), randf_range(-120, -60)), Vector2(side * 3.0, -9.0)))
	_chick.visible = true
	_chick.settle("low")
	_chick.pose = "weak"
	_chick.kick(Vector2(0, -60))
	_chick.eyes = 0.0
	_chick.cap = true
	_chick.sway = 1.0
	_chick._blink = 9.0
	_wet_drop(Vector2(0, -9), Vector2(40, -60))


## The hat it was wearing.
func _drop_cap(v: Vector2) -> void:
	if _chick.cap:
		_chick.cap = false
		_bits.append({"half": true, "p": _chick.position + _chick.head() + Vector2(2, -2), "v": v, "a": 0.6, "w": 7.0, "rest": Vector2(33, -3), "to": 2.5})


func _poof() -> void:
	Game.sfx("warm_poof", -2.0)
	_chick.kick(Vector2(0, -34))
	var at := global_position + _chick.position + Vector2(0, -9)
	for i in 26:  # Down that takes its time to land.
		var way := Vector2.from_angle(randf() * TAU)
		_soft.append({"k": "down", "p": _chick.position + Vector2(0, -9) + way * 6.0, "v": way * randf_range(24, 74) + Vector2(0, -22), "t": 0.0, "life": randf_range(1.4, 3.2), "s": randf_range(0.8, 1.7), "w": randf() * TAU})
	Game.fx.ring(at, 20.0)
	Game.burst(at, 40.0, 0.5)


func _fwump() -> void:
	_chick.hidden_head = true
	_chick.pose = "hat"
	_chick.kick(Vector2(0, 46))
	_apex_vel.y *= 0.2
	Game.sfx("warm_fwump", -1.0)
	Game.shake(0.16)
	_brolly.jolt(11.0)
	_brolly.open_vel -= 5.0
	var at := global_position + Vector2(_chick.position.x, -14)
	for i in 24:  # Thirty years of dust.
		var side := randf_range(-1.0, 1.0)
		_soft.append({"k": "dust", "p": _apex + Vector2(side * 15.0, 4.0 + absf(side) * 6.0), "v": Vector2(side * randf_range(20, 62), randf_range(-30, -4)), "t": 0.0, "life": randf_range(0.7, 1.7), "s": randf_range(1.2, 3.4), "w": 0.0})
	Game.burst(at, 46.0, 0.7)


func _steps() -> void:
	var step := int(_chick.walk / PI)
	if step != int(_done.get("step", -1)):
		_done["step"] = step
		Game.sfx("step", -3.0, 0.2, 1.25)
		_apex_vel.y -= 9.0


func _say(sound: String, pitch: float, open: float, db := -5.0) -> void:
	Game.sfx(sound, db, 0.04, pitch)
	_chick.beak = open


## The real duckling stands where the small one stood, and the umbrella is its own. From here on you walk by
## yourself, even while the camera still steps back.
func _hand_over() -> void:
	_own = true
	_enter(P.OVER)
	Game.done["hatched"] = true
	_duck.global_position = global_position + Vector2(_chick.position.x if not skipped else WAY, 0.0)
	_duck.velocity = Vector2.ZERO
	_duck.respawn_at = global_position + Vector2(0, -1)
	_duck.visible = true
	_duck.face(1)
	_duck.set_physics_process(true)
	_duck.on_floor = true
	var pose := _duck.body._pose()
	for i in 4:
		_duck.body._p[i] = _duck.body._to_world(pose[i])
		_duck.body._v[i] = Vector2.ZERO
	if not skipped:  # It shuts the umbrella, which from now on nobody ever takes away.
		_duck._hand = Vector2(1.0, -14.5)
		_duck.umbrella.open = 1.0
		_duck.umbrella.open_vel = 0.0
		_duck.umbrella.angle = -PI / 2.0
		_duck.umbrella.angle_vel = 0.0
		_duck.umbrella.spin = _brolly.spin
		_duck.umbrella.wants_open = true
	_chick.visible = false
	_brolly.visible = false
	_aura.visible = false  # The real one has its own.
	Game.save_game()


## The camera is back where it always is.
func _finish() -> void:
	if not _own:
		_hand_over()
	on = false
	zoom = 1.0
	darkness = 0.0
	_nest.power = 1.0
	_nest.shells = true
	_nest.fine = false
	_room.let_go()
	_room._cam = _room.usual_view()
	_rig.queue_free()
	_air.queue_free()
	_halo.queue_free()
	_aura.queue_free()
	_hum.stop()
	remove_from_group("lights")
	if Music.playing != "hatch" or skipped:
		Music.enter(_room.track)
	_room.hud.place_card(_room.place)
	Music.chime("place")


# --------------------------------------------------------------------------- things that move by themselves

func _sway(dt: float) -> void:
	_tilt_vel += (-_tilt * 150.0 - _tilt_vel * 7.5) * dt
	_tilt += _tilt_vel * dt
	_hop_vel += 420.0 * dt
	_hop += _hop_vel * dt
	if _hop > 0.0:
		_hop = 0.0
		_hop_vel *= -0.25
	_twitch = maxf(0.0, _twitch - dt * 3.0)
	if _jump < 0.0 or _jump_vel < 0.0:
		_jump_vel += 420.0 * dt
		_jump += _jump_vel * dt
		if _jump >= 0.0:
			_jump = 0.0
			_jump_vel = 0.0
			_chick.kick(Vector2(0, 40))
			_nest._squash_vel += 3.0
			Game.sfx("warm_rock", -12.0, 0.1, 0.8)
	_chick.position.y = _jump - 1.0 + smoothstep(8.0, 24.0, _chick.position.x)
	_chick.fine = zoom
	if _chick.visible:
		_chick.tick(dt)
	if phase >= P.WET and phase < P.SHAKE and randf() < dt * 6.0:  # It drips.
		_wet_drop(_chick.position + Vector2(randf_range(-6, 3), -4), Vector2.ZERO, 0.6)
	_place_umbrella(dt)
	_brolly.step(dt)
	_dust = move_toward(_dust, 0.0 if phase >= P.UNDER else 1.0, dt * 2.0)
	_brolly.modulate = Color.WHITE.lerp(Color(0.74, 0.66, 0.66), _dust)


## Tied to its stick, then falling, and then on somebody's head.
func _place_umbrella(dt := 0.0) -> void:
	var up := Vector2.from_angle(_brolly.angle) * Umbrella.SHAFT
	if phase < P.SLIP:
		if _stick_free:
			_stick_vel += _stick * 5.0 * dt
			_stick = minf(0.3, _stick + _stick_vel * dt)
		_apex = Vector2(PROP.x, 0) + Vector2(0, PROP.y).rotated(_stick) + up * 0.55
	elif phase == P.SLIP:
		_stick_vel += 9.0 * dt
		_stick = minf(1.5, _stick + _stick_vel * dt)
		_apex_vel += Vector2((_chick.position.x + 0.5 - _apex.x) * 60.0 - _apex_vel.x * 9.0, 250.0) * dt
		_apex_vel.y = minf(_apex_vel.y, 74.0)
		_apex += _apex_vel * dt
		_brolly.aim = deg_to_rad(-90.0 + 9.0 * sin(t * 9.0))
	else:
		_stick = minf(1.52, _stick + dt * 4.0)
		var lifted := smoothstep(0.0, 0.3, t) if phase == P.PEEK else 0.0
		var goal := _chick.position + Vector2(lerpf(0.8, 1.0, lifted), lerpf(-19.4, -34.5, lifted))
		if phase != P.PEEK:
			goal.y += (_chick.head().y + 12.6) * 0.8
		_apex_vel += ((goal - _apex) * 300.0 - _apex_vel * 17.0) * dt
		_apex += _apex_vel * dt
		_brolly.aim = deg_to_rad(-90.0) + clampf(_apex_vel.x * 0.004, -0.2, 0.2) + (0.05 * sin(_chick.walk) if phase == P.WALK else 0.0)
		if phase == P.WALK:
			_brolly.spin += dt * 0.5
	_brolly.position = _apex - Vector2.from_angle(_brolly.angle) * Umbrella.SHAFT
	_brolly.visible = not _is_hat() and not _own
	_brolly.queue_redraw()
	_cap.queue_redraw()


## Rain comes through the hole in the roof and lands on the red cloth, as it has done for thirty years.
func _shake_drops(dt: float) -> void:
	_next_drop -= dt
	if _next_drop < 0.0 and phase < P.SLIP:
		_next_drop = RAIN_EVERY * randf_range(0.5, 1.6)
		_drops.append({"p": _apex + Vector2(randf_range(-12, 13), -110), "v": Vector2(0, 150), "land": true})
	for d in _drops:
		d.v.y += 500.0 * dt
		d.p += d.v * dt
		if d.land and d.p.y > _apex.y + 1.5 + absf(d.p.x - _apex.x) * 0.34:
			d.land = false
			d.gone = true
			_brolly.jolt(1.7)
			Game.sfx("warm_tick", -13.0, 0.16)
			for k in 3:
				_wet_drop(d.p, Vector2(randf_range(-26, 26), randf_range(-46, -20)), 0.5)
			_wet_drop(_apex + Vector2(18.0 * signf(d.p.x - _apex.x), 12), Vector2.ZERO)  # And it runs off at the edge.
	_drops = _drops.filter(func(d: Dictionary) -> bool: return not d.has("gone") and d.p.y < 1.0)


func _wet_drop(at: Vector2, v: Vector2, size := 0.8) -> void:
	_drops.append({"p": at, "v": v, "land": false, "s": size})


func _crumbs(count: int, at: Vector2) -> void:
	for i in count:
		_bits.append({"crumb": randf_range(0.3, 0.9), "p": at + Vector2(randf_range(-4, 4), randf_range(-2, 2)), "v": Vector2(randf_range(-46, 46), randf_range(-70, -12)), "a": 0.0, "w": 0.0, "life": randf_range(0.6, 1.4)})


func _straws(count: int) -> void:
	for i in count:
		var side := randf_range(-1.0, 1.0)
		_soft.append({"k": "straw", "p": Vector2(side * 20.0, -4), "v": Vector2(side * randf_range(20, 60), randf_range(-70, -24)), "t": 0.0, "life": randf_range(0.5, 0.95), "s": randf_range(1.8, 4.2), "w": randf() * TAU})


## Things too light to fall like stones.
func _drift(dt: float) -> void:
	for d in _soft:
		d.t += dt
		match d.k:
			"straw":
				d.v.y += 190.0 * dt
				d.w += dt * 7.0
			"down":
				d.v = d.v.lerp(Vector2(sin(d.t * 3.0 + d.w) * 9.0, 9.0), 1.0 - exp(-dt * 3.4))
			_:
				d.v *= exp(-dt * 2.6)
		d.p += d.v * dt
	_soft = _soft.filter(func(d: Dictionary) -> bool: return d.t < d.life and d.p.y < 2.0)


func _bit(shape: Array, v: Vector2, at := Vector2(0, -8.4)) -> Dictionary:
	var middle := Vector2.ZERO
	for p: Vector2 in shape:
		middle += p / shape.size()
	var pts := PackedVector2Array()
	for p: Vector2 in shape:
		pts.append(p - middle)
	return {"pts": pts, "p": at + middle, "v": v, "a": 0.0, "w": randf_range(-14, 14), "life": 9.0}


func _fly(dt: float) -> void:
	for b in _bits:
		if b.has("life"):
			b.life -= dt
		if b.get("still", false):
			if b.has("rest"):  # Rolls to where it will lie for the rest of the game.
				b.p = b.p.lerp(b.rest, 1.0 - pow(0.01, dt))
				b.a = lerp_angle(b.a, b.to, 1.0 - pow(0.01, dt))
			continue
		b.v.y += 330.0 * dt
		b.p += b.v * dt
		b.a += b.w * dt
		var low := -3.0 if b.has("half") else -0.6
		if absf(b.p.x) < 23.0:
			low -= 1.6
		if b.p.y > low and b.v.y > 0.0:
			b.p.y = low
			if b.v.y > 34.0:
				if b.has("half"):
					Game.sfx("warm_rock", -14.0, 0.1, 1.5)
				b.v = Vector2(b.v.x * 0.55, -b.v.y * 0.32)
				b.w *= 0.5
			else:
				b.still = true
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.get("life", 1.0) > 0.0)


## First as close as a mother would be. Then the camera steps back, and there is a whole world.
func _look_around(dt: float) -> void:
	var near := global_position + Vector2(1, -41)
	if phase >= P.WET:
		near.x += clampf(_chick.position.x, 0.0, 20.0) * 0.4
	if phase > P.UNDER and (phase > P.WALK or t > 0.35):
		_opening += dt
	var back := smoothstep(0.0, 1.0, _opening / OPENS_FOR)
	zoom = 1.0 / lerpf(1.0 / CLOSE, 1.0, back)
	if not _own:
		_duck.global_position = global_position + Vector2(_chick.position.x, 0)
	focus = near.lerp(_room.usual_view(), smoothstep(0.0, 1.0, back))
	darkness = 1.0 - smoothstep(0.1, 0.95, back)
	_light = move_toward(_light, 1.0 if _since_flare > 0.0 else 0.0, dt * 1.2)
	_room.hud.view.modulate.a = smoothstep(0.9, 1.0, back)
	if _opening >= OPENS_FOR and _own:
		_finish()


# --------------------------------------------------------------------------- looks

func _process(dt: float) -> void:
	if on:
		_aura.strength = 0.0 if phase < P.WET else 0.5 if phase < P.SHAKE else 1.4 if phase == P.FLUFF else 1.0
		_egg.queue_redraw()
		_front.queue_redraw()
		_air.queue_redraw()
		_halo.queue_redraw()
	elif _veil > 0.0:
		_veil = move_toward(_veil, 0.0, dt * 1.6)
		_room.hud.view.modulate.a = 1.0
	elif _rain.playing:
		_rain.volume_db -= dt * 14.0
		if _rain.volume_db < -50.0:
			_rain.stop()
	elif phase == P.OVER and _room.hud.view.modulate.a >= 1.0:
		_over.visible = false
		set_process(false)
	_screen.queue_redraw()


func shine(on_: Node2D, _seen: Rect2) -> void:
	var here := global_position
	Dark.glow(on_, here + Vector2(0, -20), 150.0 * _light, Color("#ffb871"), 0.42 * _light)
	if phase >= P.EGG and phase <= P.STILL:
		Dark.glow(on_, here + Vector2(0, -9), 16.0 + 18.0 * crack, Color("#ffcf80"), _bright * (0.16 + 0.34 * crack))
	if _chick.visible:
		Dark.glow(on_, here + _chick.position + Vector2(0, -9), 46.0, Color("#fffaf0"), 0.5)
	if phase < P.SLIP and _nest.power > 0.05:
		Dark.glow(on_, here + _apex + Vector2(-6, 6), 34.0, Color("#ff9a7a"), 0.55 * _nest.power)


func _draw_egg() -> void:
	# The stick, a piece of cane out of a plant pot.
	var foot := Vector2(PROP.x, 1)
	var end := foot + Vector2(0, PROP.y - 6.0).rotated(_stick)
	_egg.draw_line(foot, end, Color("#5a4630"), 1.7)
	_egg.draw_line(foot + Vector2(-0.3, 0), end + Vector2(-0.3, 0), Color("#b08d55"), 0.8)
	for k in 4:
		var p := foot.lerp(end, 0.2 + 0.22 * k)
		_egg.draw_line(p + Vector2(-0.9, 0), p + Vector2(0.9, 0), Color("#e0c07c"), 0.5)
	if phase < P.SLIP:  # The string.
		var knot := foot + Vector2(0, PROP.y).rotated(_stick)
		for k in 3:
			_egg.draw_line(knot + Vector2(-1.4, -1.0 + k * 0.8), knot + Vector2(1.4, -0.7 + k * 0.8), Color("#d8cfae"), 0.45)
	if phase >= P.WET:
		return
	_egg.draw_set_transform(Vector2(_tilt * 5.0, _hop - 0.4), _tilt, Vector2.ONE)
	var o := Vector2(0, -7.6)
	_egg.draw_set_transform(Vector2(_tilt * 5.0, _hop - 0.4) + o.rotated(_tilt), _tilt)
	var sun := Vector2(-0.55, -0.85)
	WarmShell.whole(_egg, sun, crack, _bright * 0.85)
	if _bright > 0.05:
		_draw_inside()
	WarmShell.cracks(_egg, crack, clampf((crack - 0.45) * 1.9, 0.0, 1.0), 0.75 + 0.35 * crack)
	_draw_hole()
	_egg.draw_set_transform(Vector2.ZERO)


## The light goes right through the shell, and for a moment you see who is in there.
func _draw_inside() -> void:
	var a := 0.8 * _bright * (1.0 - smoothstep(0.75, 1.0, crack))
	var dark := Color("#5a2018", a)
	var j := Vector2(sin(_time * 21.0), cos(_time * 17.0)) * 0.5 * _twitch
	_egg.draw_circle(Vector2(0.6, 2.2) + j * 0.5, 4.1, dark)
	_egg.draw_circle(Vector2(1.1, -2.6) + j, 3.0, dark)
	DuckBody.limb(_egg, Vector2(3.4, -2.2) + j, 1.0, Vector2(4.9, -0.6) + j, 0.3, dark)
	DuckBody.limb(_egg, Vector2(-1.0, 5.2), 0.7, Vector2(3.2, 5.0) - j, 0.6, dark)
	if _twitch < 0.5:
		_egg.draw_circle(Vector2(1.9, -3.1) + j, 0.55, Color("#2c0f0e", a))
	_egg.draw_circle(Vector2(-0.4, 1.0), 1.2 + 0.5 * _twitch, Color("#ff7a3c", 0.5 * a))


func _draw_hole() -> void:
	var open := 0
	for need: int in [5, 6, 8]:
		open += 1 if pushes >= need else 0
	for k in open:
		_egg.draw_colored_polygon(WarmShell.CHIPS[k], Color("#5b2b18"))
	if open == 0:
		return
	_egg.draw_circle(Vector2(1.9, -1.7), 1.3, Color("#ffc36a", 0.55 * _bright))
	if _peck > 0.03:  # A beak, for the first time in the open air.
		var root := Vector2(1.7, -1.5) + Vector2(0.4, 0.3) * sin(_time * 26.0) * 0.4
		var way := Vector2(1.0, -0.12)
		var s := way.orthogonal()
		var l := 4.6 * _peck
		_egg.draw_colored_polygon(PackedVector2Array([root - s * 1.5, root + way * l - s * 0.5, root + way * l + s * 0.5, root + s * 1.5]), WarmChick.WARM)
	if _eye > 0.02:  # Somebody is there: white down, a dot of an eye, and the tip of a beak.
		for k in open:
			var piece: Array = WarmShell.CHIPS[k]
			for n in piece.size():
				_egg.draw_line(piece[n], piece[(n + 1) % piece.size()], WarmShell.INSIDE, 1.0)
		for k in open:
			_egg.draw_colored_polygon(WarmShell.CHIPS[k], Color(WarmChick.WET, minf(1.0, _eye * 1.6)))
		if _peck <= 0.03:
			_egg.draw_colored_polygon(PackedVector2Array([Vector2(3.9, -1.6), Vector2(6.9, -0.7), Vector2(6.8, -0.1), Vector2(3.9, 0.6)]), Color(WarmChick.WARM, minf(1.0, _eye * 1.6)))
		var wide := 1.0 if fmod(_idle, 1.1) < 0.62 or fmod(_idle, 1.1) > 0.75 else 0.1
		_egg.draw_colored_polygon(_oval(Vector2(2.5, -2.3), Vector2(0.95, 1.4 * wide * _eye)), DuckBody.EYE)


static func _oval(at: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(at + Vector2.from_angle(TAU * i / 12.0) * Vector2(r.x, maxf(r.y, 0.25)))
	return pts


func _draw_bits() -> void:
	for b in _bits:
		if b.has("crumb"):
			_front.draw_rect(Rect2(b.p, Vector2.ONE * b.crumb), WarmShell.SKIN)
			continue
		_front.draw_set_transform(b.p, b.a)
		if b.has("half"):
			WarmShell.half(_front, b.half, Vector2(-0.4, -0.9).rotated(-b.a))
		else:
			_front.draw_colored_polygon(b.pts, WarmShell.SKIN)
	_front.draw_set_transform(Vector2.ZERO)


func _draw_air() -> void:
	for d in _soft:
		var a: float = 1.0 - smoothstep(0.55, 1.0, d.t / d.life)
		match d.k:
			"straw":
				var way: Vector2 = Vector2.from_angle(d.w) * d.s * 0.5
				_air.draw_line(d.p - way, d.p + way, Color(0.92, 0.75, 0.42, a), 0.5)
			"down":
				var turn: float = sin(d.t * 3.0 + d.w) * 0.8
				for k in 3:
					_air.draw_line(d.p, d.p + Vector2.from_angle(turn - 1.57 + (k - 1) * 0.7) * d.s, Color(1.0, 0.98, 0.93, a), 0.45)
			_:
				_air.draw_circle(d.p, d.s * (0.7 + 0.9 * d.t), Color(0.78, 0.7, 0.58, 0.14 * a))
	for d in _drops:
		var s: float = d.get("s", 0.8)
		var tail: float = clampf(absf(d.v.y) * 0.016, 0.8, 4.5)
		_air.draw_rect(Rect2(d.p - Vector2(s * 0.5, tail), Vector2(s, tail)), Color("#d9efe6", 0.85))


## Seen from outside, an umbrella on a duckling is a cap with something white under it.
func _draw_cap() -> void:
	if not _is_hat():
		return
	var n := Vector2.from_angle(_brolly.angle)
	for i in Umbrella.RIBS:
		if sin(_brolly.spin + (i + 0.5) * TAU / Umbrella.RIBS) >= 0.0:
			_brolly._panel(i, n, n.orthogonal(), _apex, false, _cap)
	_cap.draw_line(_apex - n, _apex + n * 4.0, Color("#f4f7ee"), 1.5)


func _is_hat() -> bool:
	return phase >= P.UNDER and (phase < P.PEEK or phase == P.PEEK and t < 0.14)


## Light that leaks out of the egg, behind it.
func _draw_halo() -> void:
	if phase >= P.EGG and phase <= P.WET:
		var f := _bright * (0.35 + 0.65 * crack) * (1.0 if phase < P.WET else maxf(0.0, 1.0 - t * 2.0))
		var r := 16.0 + 24.0 * crack
		_halo.draw_texture_rect(GLOW, Rect2(Vector2(-r, -9.0 - r), Vector2(r, r) * 2.0), false, Color(1.0, 0.74, 0.4, 0.6 * f))


func _draw_over() -> void:
	if _veil > 0.0:
		_screen.draw_rect(Rect2(0, 0, 640, 360), Color(0.01, 0.015, 0.02, _veil))
	if not on:
		return
	if _hint > 0.01:  # No words. Only a key that wants to be pressed.
		var down := 1.0 if fmod(_time, 0.8) < 0.22 else 0.0
		Hud.label(_screen, Vector2(320, 338 + down * 2.0), Hud.keys("{jump}"), Color(1.0, 0.95, 0.8, _hint * (0.95 - 0.3 * down)), Hud.small, 16)
	if _held > 0.22:
		var a := smoothstep(0.22, 0.4, _held)
		Hud.label(_screen, Vector2(596, 342), "SKIP", Color(1.0, 0.95, 0.8, a))
		_screen.draw_rect(Rect2(576, 347, roundf(40.0 * minf(1.0, _held / HOLD)), 1), Color(1.0, 0.9, 0.65, a))
