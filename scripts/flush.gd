class_name Flush
extends Node2D
## The factory empties itself. The siren sounds, everything goes quiet, and then a wall of waste
## comes down the pipe. Sit in the upside-down umbrella and you ride it.
##
## It starts when the duck floats past this point, and again whenever it comes back later.

@export var water: NodePath
@export var from_x := 0.0  ## Where the wave comes out, in the world.
@export var to_x := 1000.0  ## Where it runs out.
@export var height := 44.0
@export var speed := 268.0

var _t := -1.0  ## Below 0 it is waiting.
var _rest := 0.0
var _shaken := 0.0
var _caught := false

@onready var _water: Sewer = get_node(water)


func _ready() -> void:
	add_to_group("flush")
	z_index = 14


func running() -> bool:
	return _t >= 0.0


func _physics_process(dt: float) -> void:
	_rest -= dt
	var duck := Game.player
	if _t < 0.0:
		if duck and duck.hp > 0 and _rest <= 0.0 and duck.afloat and _water.contains(duck.global_position.x) \
				and duck.global_position.x > global_position.x and duck.global_position.x < to_x - 500.0:
			_begin()
		return
	_t += dt
	_shaken -= dt
	if _t < 4.2:  # The warning.
		get_tree().set_group("watchers", "bold", _t > 0.5 and _t < 2.9)
		if _shaken < 0.0:
			_shaken = 0.12
			Game.trauma = maxf(Game.trauma, 0.08 + 0.09 * _t)
			for i in 2:
				var x := Game.player.global_position.x + randf_range(-300, 300)
				Game.fx.dust(Vector2(x, global_position.y), 2, Vector2(0, 60))
		if _t > 3.0 and _t - dt <= 3.0:
			Game.sfx("groan", 0.0, 0.0, 0.7)
		_water.front = from_x
		return
	# The wave.
	if _water.surge <= 0.0:
		Game.sfx("wave", 3.0, 0.0)
		Game.shake(0.5)
	_water.surge_speed = speed
	_water.surge = minf(height, _water.surge + dt * 70.0)
	_water.front += speed * dt
	Game.trauma = maxf(Game.trauma, 0.24)
	var here := duck.global_position.x if duck else 0.0
	_foam(dt)
	if not _caught and _water.front > here - 6.0 and _water.contains(here):
		_caught = true
		Game.siren = false
		if duck.boating:
			Game.sfx("splash", 2.0)
			duck.velocity.y = minf(duck.velocity.y, -120.0)
			duck.gain_flow(0.6)
		elif duck.afloat and duck.invuln <= 0.0:
			duck._take_damage(1, Vector2.RIGHT)
	if _caught and duck.afloat:  # Lines of speed while it carries you.
		if randf() < dt * 16.0:
			Game.fx.gale(duck.global_position + Vector2(randf_range(120, 330), randf_range(-90, 0)), -1.0, randf_range(90, 180), Color("#d6efe0", 0.55))
	if _water.front > to_x:
		_water.front = to_x
		_water.surge = maxf(0.0, _water.surge - dt * 104.0)
		_water.surge_speed = 60.0
		if _water.surge <= 0.0:
			_end()


func _begin() -> void:
	_t = 0.0
	_caught = false
	Game.siren = true
	Game.sfx("siren", -4.0, 0.0)


func _end() -> void:
	_t = -1.0
	_rest = 25.0
	_water.surge = 0.0
	_water.front = -99999.0
	Game.siren = false


func _foam(_dt: float) -> void:
	var x := _water.front
	if absf(x - Game.player.global_position.x) > 460.0:
		return
	for i in 3:
		Game.fx.drops(Vector2(x + randf_range(-26, 14), _water.surface_at(x - 16.0) + 2.0), 1, randf_range(0.7, 1.5))
	if randf() < 0.3:
		Game.fx.plume(Vector2(x - 6.0, _water.surface_at(x - 14.0) + 6.0), randf_range(14, 30), 4.0, 0.0, 0.3)
