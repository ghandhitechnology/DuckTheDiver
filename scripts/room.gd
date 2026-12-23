class_name Room
extends Node2D
## Any room: camera, foreground, notes, sleeping and restarting. A room with a boss in it also
## gets arena rules and weather, and a BossStage if the boss has stage_look().

## The duck's own name for this place, shown the first time it gets here.
@export var place := ""
## The piece of music that belongs here, a file in music/. Empty is silence.
@export var track := ""
@export var look_up := 46.0  ## How far above the duck the middle of the picture sits.
@export var bounds := Rect2(0, -150, 1640, 510)
@export var arena := Rect2(930, -150, 640, 510)

var _shake_t := 0.0
var _cam := Vector2.ZERO
var _cam_was := Vector2.ZERO
var _duck_was := Vector2.ZERO
var _kick := Vector2.ZERO
var _kick_vel := Vector2.ZERO
var _look := 0.0
var _locked := false
var _dead_for := 0.0
var _hurt := 0.0
var _fore: Texture2D = preload("res://art/bg_fore.png")
var _motes: Array[Dictionary] = []
var _storm := 0.0  ## 0 is the calm evening. A boss at half health brings it to 1.
var _cut_was := true
var _golden := 0.0  ## Seconds left of golden feathers falling after a win.
## The boss in this room, or null. A boss is a scene in the group "boss" with:
##   id, title      its name in Game.done, and on screen
##   hp, max_hp, poise, max_poise, marks    for its health bar. marks are places on it, 0 to 1
##   active(), awake(), storm()             still fighting; has noticed you; weather from 0 to 1
##   woke, beaten   signals. woke comes at the start of its entrance: the arena closes and its music begins
##   reward(duck)   what it teaches you
##   stage_look(), stage    only if it wants a BossStage. See scripts/stage_boss.gd
var boss: Node2D
var stage: BossStage
var _boss_at := Vector2.ZERO
## The heron was the first, and its tests still call it that.
var heron: Node2D:
	get: return boss

@onready var duck: Duckling = $Duckling
@onready var camera: Camera2D = $Camera
@onready var backdrop: Node2D = $Backdrop
@onready var front: Node2D = $Foreground
@onready var hud: Hud = $Hud
@onready var post: ColorRect = $Post/Rect
@onready var wall_shape: CollisionShape2D = get_node_or_null("ArenaWall/Shape")
@onready var music: AudioStreamPlayer = $Wind


func _ready() -> void:
	Game.reset()
	hud.room = self
	front.z_index = 60
	front.draw.connect(_draw_front)
	Game.echo(0.0)
	Game.settle_in(place)
	Music.enter(_music())
	_cam = _wanted()
	camera.position = _cam
	if wall_shape:
		wall_shape.set_deferred("disabled", true)
	for b in get_tree().get_nodes_in_group("boss"):
		if not is_ancestor_of(b):
			continue
		if Game.done.has(b.id):
			b.free()
		else:
			_boss_at = b.position
			_meet(b)
	duck.learned.connect(func(what: String, how: String): hud.banner("YOU LEARNED: " + what, how))
	for i in 46:
		_motes.append({"p": Vector2(randf() * 640, randf() * 360), "d": randf_range(0.5, 1.5), "w": randf() * 9.0})
	if not Game.muted:
		music.play()
	music.finished.connect(music.play)


## Which piece belongs here now. Some places sound different later.
func _music() -> String:
	return track


func _meet(b: Node2D) -> void:
	boss = b
	boss.woke.connect(_on_woke)
	boss.beaten.connect(_on_beaten)
	if not boss.has_method("stage_look"):
		return
	if stage == null:
		stage = BossStage.new()
		add_child(stage)
		stage.setup(self, boss)
		Game.fx.stage = stage
	boss.stage = stage


func _on_woke() -> void:
	Music.boss(boss.id)
	_locked = true
	if wall_shape:
		wall_shape.set_deferred("disabled", false)


func _on_beaten() -> void:
	Game.done[boss.id] = true
	Music.won()
	_golden = 6.0
	if stage:
		stage.win(boss.global_position + Vector2(0, -60))
	await get_tree().create_timer(4.0).timeout
	if not is_inside_tree():
		return
	_locked = false
	if wall_shape:
		wall_shape.set_deferred("disabled", true)
	boss.reward(duck)
	Game.save_game()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		Game.restart_room()
	elif event.is_action_pressed("aim_up") and duck.state == Duckling.S.FREE and duck.on_floor and not duck.umbrella.wants_open:
		for thing in get_tree().get_nodes_in_group("usable"):
			if thing.in_reach(duck.global_position):
				thing.use()
				return


func _wanted() -> Vector2:
	var goal := duck.global_position + Vector2(_look, -look_up)
	if _locked:
		# Keep both of them in view.
		var middle := (duck.global_position.x + boss.global_position.x) * 0.5 if boss and boss.active() else duck.global_position.x
		goal.x = arena.get_center().x + clampf((middle - arena.get_center().x) * 0.5, -110, 90)
	if stage and stage.pull > 0.0:
		goal = goal.lerp(stage.focus, smoothstep(0.0, 1.0, stage.pull))
	return Vector2(clampf(goal.x, bounds.position.x + 320, bounds.end.x - 320),
			clampf(goal.y, bounds.position.y + 180, bounds.end.y - 180))


func _process(dt: float) -> void:
	_look = lerpf(_look, duck.facing * 34.0 + duck.velocity.x * 0.16, 1.0 - pow(0.05, dt))
	_cam = _cam.lerp(_wanted(), 1.0 - pow(0.004, dt))
	var real := minf(dt / maxf(Engine.time_scale, 0.001), 0.05)
	_shake_t += real
	if boss and boss.active() and boss.storm() > 0.5:
		Music.turn()
	var s := Game.trauma * Game.trauma * 9.0 * Game.shaking
	# Hits push the camera and it springs back.
	_kick_vel += Game.kick * 60.0 * Game.shaking
	Game.kick = Vector2.ZERO
	_kick_vel += (-_kick * 700.0 - _kick_vel * 34.0) * real
	_kick = (_kick + _kick_vel * real).limit_length(9.0)
	camera.position = _on_pixels() + (_kick + Vector2(sin(_shake_t * 71.0), sin(_shake_t * 57.0 + 1.0)) * s).round()
	camera.force_update_scroll()
	if backdrop.visible:
		backdrop.follow(camera.position - Vector2(320, 180), dt)
	if stage:
		stage.storm_goal = boss.storm() if boss else 0.0
		stage.step(camera.position - Vector2(320, 180), dt)
	front.queue_redraw()
	_hurt = move_toward(_hurt, 0.35 if duck.hp == 1 else 0.0, dt)
	_weather(dt)
	_screen()
	if duck.hp <= 0:
		_dead_for += dt
		if _dead_for > 1.5:
			_dead_for = 0.0
			_back_to_nest()


## Half beaten, a boss drags a storm in with it: dark sky, driving rain and a howling wind.
func _weather(dt: float) -> void:
	var goal: float = boss.storm() if boss else 0.0
	_storm = move_toward(_storm, goal, dt * (1.6 if goal > _storm else 0.45))
	music.volume_db = lerpf(-20.0, -10.0, _storm)
	music.pitch_scale = 1.0 + 0.35 * _storm
	if stage:  # It has its own weather, and knows when to hold its breath.
		music.volume_db -= 46.0 * stage.hush
		_golden = 0.0
		return
	if _storm > 0.3:
		for i in 2:
			if randf() < dt * 40.0:
				get_tree().call_group("water", "poke", camera.position.x + randf_range(-320, 320), randf_range(4, 14))
		if randf() < dt * 2.6:
			Game.fx.gale(camera.position + Vector2(randf_range(60, 320), randf_range(-150, 70)), -1.0, randf_range(120, 240), Color("#c9d6e6", 0.6))
	if _golden > 0.0:
		_golden -= dt
		if randf() < dt * 14.0:
			Game.fx.feathers(camera.position + Vector2(randf_range(-320, 320), -186), Vector2(-20, 30), 1, Color("#ffd97a"))


## Hands shockwaves, storm light and impact frames to the screen shader.
func _screen() -> void:
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("hurt", _hurt)
	m.set_shader_parameter("storm", smoothstep(0.0, 1.0, _storm) * (stage.look.grade if stage else 1.0))
	m.set_shader_parameter("impact", 1.0 if Game.impact_left > 0.0 else 0.0)
	m.set_shader_parameter("specks", smoothstep(0.08, 0.9, duck.box.heat))
	var corner := camera.position - Vector2(320, 180)
	_cuts(m, corner)
	for i in Fx.MAX_WAVES:
		var v := Vector4.ZERO
		if i < Game.fx.waves.size():
			var w: Dictionary = Game.fx.waves[i]
			var f: float = 1.0 - w.t / w.life
			var at: Vector2 = w.p - corner
			v = Vector4(at.x, at.y, w.r * (1.0 - (1.0 - f) * (1.0 - f)), w.w * (1.0 - f))
		m.set_shader_parameter(["wave_a", "wave_b", "wave_c", "wave_d"][i], v)


## Slices, bent air and the disc of negative colours.
func _cuts(m: ShaderMaterial, corner: Vector2) -> void:
	var fx := Game.fx
	var busy := not (fx.cuts.is_empty() and fx.bent.is_empty() and fx.negative.is_empty())
	if not busy and not _cut_was:
		return
	_cut_was = busy
	var lines := PackedVector4Array()
	var long := PackedFloat32Array()
	for c in fx.cuts:
		if c.wait <= 0.0:
			var left: float = c.t / c.life if c.life < 5.0 else 1.0
			# First only the lines. Then the slices jump apart, hang there, and rush back together.
			var back := smoothstep(0.0, 0.5, left) * (1.0 - smoothstep(0.76, 0.82, left)) if c.life < 5.0 else 1.0
			lines.append(Vector4(c.p.x - corner.x, c.p.y - corner.y, c.a, c.w * back))
			long.append(c.gone * (1.0 if left > 0.14 else 0.0))
	var many := lines.size()
	lines.resize(Fx.MAX_CUTS)
	long.resize(Fx.MAX_CUTS)
	m.set_shader_parameter("cut_count", many)
	m.set_shader_parameter("cuts", lines)
	m.set_shader_parameter("cut_long", long)
	var b := fx.bent
	m.set_shader_parameter("bend_line", Vector4(b.p.x - corner.x, b.p.y - corner.y, b.q.x - corner.x, b.q.y - corner.y) if not b.is_empty() else Vector4.ZERO)
	m.set_shader_parameter("bend_power", b.w * b.t / b.life if not b.is_empty() else 0.0)
	var n := fx.negative
	var grow := 1.0 - pow(n.t / n.life, 2.0) if not n.is_empty() else 0.0
	m.set_shader_parameter("negative", Vector3(n.p.x - corner.x, n.p.y - corner.y, n.r * grow) if not n.is_empty() else Vector3.ZERO)


## The camera sits on whole pixels. While it travels along with the duck it rounds together
## with it, otherwise the duck would flicker back and forth by one pixel.
func _on_pixels() -> Vector2:
	var at := _cam.round()
	var here := duck.global_position
	for axis in 2:
		var moved := _cam[axis] - _cam_was[axis]
		if absf(moved) > 0.2 and absf(here[axis] - _duck_was[axis] - moved) < absf(moved):
			at[axis] = roundf(here[axis]) + roundf(_cam[axis] - here[axis])
	_cam_was = _cam
	_duck_was = here
	return at


func _back_to_nest() -> void:
	duck.revive()
	Music.lost()
	hud.banner("YOU WAKE UP HUNGRY", "TODAY'S FOOD IS GONE")
	if boss and boss.active():
		_locked = false
		if wall_shape:
			wall_shape.set_deferred("disabled", true)
		var fresh: Node2D = load(boss.scene_file_path).instantiate()
		fresh.position = _boss_at
		boss.queue_free()
		add_child(fresh)
		_meet(fresh)
		if stage:
			stage.clear(fresh)
	_cam = _wanted()


func _draw_rain(corner: Vector2) -> void:
	for i in int(95 * _storm):
		var near := 0.6 + fposmod(i * 0.618, 1.0) * 0.8
		var x := fposmod(i * 97.3 - corner.x * near - _shake_t * 330.0 * near, 720.0) - 40.0
		var y := fposmod(i * 53.9 - corner.y * near + _shake_t * 620.0 * near, 400.0) - 20.0
		var p := (corner + Vector2(x, y)).round()
		front.draw_line(p, p + Vector2(-7, 13) * near, Color(0.78, 0.87, 0.96, 0.16 + 0.2 * (near - 0.6)), 1.0)
	for i in 16:  # Torn-off leaves and reeds.
		var s := 1.0 + fposmod(i * 0.37, 1.0)
		var x := 700.0 - fposmod(i * 131.0 + corner.x * s + _shake_t * 260.0 * s, 760.0)
		var y := fposmod(i * 71.0 + _shake_t * 34.0 * s, 330.0) + sin(_shake_t * 5.0 + i) * 12.0
		var d := Vector2.from_angle(_shake_t * 9.0 + i) * 2.5
		front.draw_line(corner + Vector2(x, y) - d, corner + Vector2(x, y) + d, Color(0.09, 0.13, 0.16, 0.8 * _storm), 1.0)


## How far the evening light is gone, from 0 to 1. A boss takes it, and so does the siren.
func _gloom() -> float:
	return stage.dark if stage else 0.0


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	var calm := 1.0 - _gloom()
	# Sunbeams.
	for i in 5:
		var x := 420.0 + i * 74.0 + sin(_shake_t * 0.13 + i) * 16.0 - fposmod(corner.x * 0.12, 120.0)
		var a := 0.032 + 0.018 * sin(_shake_t * 0.4 + i * 1.9)
		front.draw_colored_polygon(PackedVector2Array([corner + Vector2(x, 0), corner + Vector2(x + 34, 0),
				corner + Vector2(x - 190, 360), corner + Vector2(x - 262, 360)]), Color(1.0, 0.84, 0.55, a * (1.0 - _storm) * calm))
	# Drifting dust and seeds.
	for m in _motes:
		var p := Vector2(fposmod(m.p.x - corner.x * 0.75 * m.d - _shake_t * 9.0 * m.d, 640.0),
				fposmod(m.p.y - corner.y * 0.75 * m.d + sin(_shake_t * 0.7 + m.w) * 9.0 + _shake_t * 2.0, 360.0))
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.15 else 2.0)),
				Color(1.0, 0.92, 0.7, (0.2 + 0.25 * absf(sin(_shake_t * 0.9 + m.w))) * calm))
	if _storm > 0.02 and stage == null:
		_draw_rain(corner)
	# Dark reeds close to the camera. They thin out during the fight so they never hide it.
	var fade := 0.55 if _locked else 0.92
	var x := -fposmod(corner.x * 1.35, 1280.0)
	while x < 640.0:
		front.draw_texture(_fore, (corner + Vector2(x, 292.0 - (corner.y + 0.0) * 1.2)).round(), Color(1, 1, 1, fade))
		x += 1280.0
