class_name Room
extends Node2D
## The test room: camera, foreground, arena rules, notes, sleeping and restarting.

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

@onready var duck: Duckling = $Duckling
@onready var heron: Heron = $Heron
@onready var camera: Camera2D = $Camera
@onready var backdrop: Backdrop = $Backdrop
@onready var front: Node2D = $Foreground
@onready var hud: Hud = $Hud
@onready var post: ColorRect = $Post/Rect
@onready var wall_shape: CollisionShape2D = $ArenaWall/Shape
@onready var music: AudioStreamPlayer = $Wind


func _ready() -> void:
	Game.reset()
	hud.room = self
	front.z_index = 60
	front.draw.connect(_draw_front)
	_cam = _wanted()
	camera.position = _cam
	heron.woke.connect(_on_woke)
	heron.beaten.connect(_on_beaten)
	duck.learned.connect(func(what: String): hud.banner("YOU LEARNED: " + what, "THE THRUST THAT ENDS YOUR COMBO REACHES FURTHER"))
	wall_shape.set_deferred("disabled", true)
	for i in 46:
		_motes.append({"p": Vector2(randf() * 640, randf() * 360), "d": randf_range(0.5, 1.5), "w": randf() * 9.0})
	if not Game.muted:
		music.play()
	music.finished.connect(music.play)


func _on_woke() -> void:
	_locked = true
	wall_shape.set_deferred("disabled", false)


func _on_beaten() -> void:
	await get_tree().create_timer(4.0).timeout
	if not is_inside_tree():
		return
	_locked = false
	wall_shape.set_deferred("disabled", true)
	duck.learn_long_thrust()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		Game.reset()
		get_tree().paused = false
		get_tree().reload_current_scene()
	elif event.is_action_pressed("aim_up") and duck.state == Duckling.S.FREE and duck.on_floor and not duck.umbrella.wants_open:
		for thing in get_tree().get_nodes_in_group("usable"):
			if thing.in_reach(duck.global_position):
				thing.use()
				return


func _wanted() -> Vector2:
	var goal := duck.global_position + Vector2(_look, -46)
	if _locked:
		# Keep both of them in view.
		var middle := (duck.global_position.x + heron.global_position.x) * 0.5 if heron.active() else duck.global_position.x
		goal.x = arena.get_center().x + clampf((middle - arena.get_center().x) * 0.5, -110, 90)
	return Vector2(clampf(goal.x, bounds.position.x + 320, bounds.end.x - 320),
			clampf(goal.y, bounds.position.y + 180, bounds.end.y - 180))


func _process(dt: float) -> void:
	_look = lerpf(_look, duck.facing * 34.0 + duck.velocity.x * 0.16, 1.0 - pow(0.05, dt))
	_cam = _cam.lerp(_wanted(), 1.0 - pow(0.004, dt))
	var real := minf(dt / maxf(Engine.time_scale, 0.001), 0.05)
	_shake_t += real
	var s := Game.trauma * Game.trauma * 9.0
	# Hits push the camera and it springs back.
	_kick_vel += Game.kick * 60.0
	Game.kick = Vector2.ZERO
	_kick_vel += (-_kick * 700.0 - _kick_vel * 34.0) * real
	_kick = (_kick + _kick_vel * real).limit_length(9.0)
	camera.position = _on_pixels() + (_kick + Vector2(sin(_shake_t * 71.0), sin(_shake_t * 57.0 + 1.0)) * s).round()
	camera.force_update_scroll()
	backdrop.follow(camera.position - Vector2(320, 180), dt)
	front.queue_redraw()
	_hurt = move_toward(_hurt, 0.35 if duck.hp == 1 else 0.0, dt)
	(post.material as ShaderMaterial).set_shader_parameter("hurt", _hurt)
	if duck.hp <= 0:
		_dead_for += dt
		if _dead_for > 1.5:
			_dead_for = 0.0
			_back_to_nest()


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
	hud.banner("YOU WAKE UP HUNGRY", "TODAY'S FOOD IS GONE")
	if heron.active():
		_locked = false
		wall_shape.set_deferred("disabled", true)
		heron.queue_free()
		var fresh: Heron = load("res://scenes/heron.tscn").instantiate()
		fresh.position = Vector2(1330, 300)
		add_child(fresh)
		heron = fresh
		heron.woke.connect(_on_woke)
		heron.beaten.connect(_on_beaten)
	_cam = _wanted()


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	# Sunbeams.
	for i in 5:
		var x := 420.0 + i * 74.0 + sin(_shake_t * 0.13 + i) * 16.0 - fposmod(corner.x * 0.12, 120.0)
		var a := 0.032 + 0.018 * sin(_shake_t * 0.4 + i * 1.9)
		front.draw_colored_polygon(PackedVector2Array([corner + Vector2(x, 0), corner + Vector2(x + 34, 0),
				corner + Vector2(x - 190, 360), corner + Vector2(x - 262, 360)]), Color(1.0, 0.84, 0.55, a))
	# Drifting dust and seeds.
	for m in _motes:
		var p := Vector2(fposmod(m.p.x - corner.x * 0.75 * m.d - _shake_t * 9.0 * m.d, 640.0),
				fposmod(m.p.y - corner.y * 0.75 * m.d + sin(_shake_t * 0.7 + m.w) * 9.0 + _shake_t * 2.0, 360.0))
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.15 else 2.0)),
				Color(1.0, 0.92, 0.7, 0.2 + 0.25 * absf(sin(_shake_t * 0.9 + m.w))))
	# Dark reeds close to the camera. They thin out during the fight so they never hide it.
	var fade := 0.55 if _locked else 0.92
	var x := -fposmod(corner.x * 1.35, 1280.0)
	while x < 640.0:
		front.draw_texture(_fore, (corner + Vector2(x, 292.0 - (corner.y + 0.0) * 1.2)).round(), Color(1, 1, 1, fade))
		x += 1280.0
