class_name PondFirstShot
extends Node2D
## The first spitfish you ever see isn't interested in you. It shoots a wasp out of the air, right in front of you,
## and eats it. Stands above that pond. Happens once, when the duck comes near.

@export var reach := 330.0

var fish: Spitfish
var wasp: Wasp
var _t := 0.0


func _ready() -> void:
	if Game.done.has("saw_spitfish"):
		queue_free()
		return
	_cast.call_deferred()


func _cast() -> void:
	var best := [240.0, 240.0]
	for m in get_tree().get_nodes_in_group("mobs"):
		var far: float = m.global_position.distance_to(global_position)
		if m is Spitfish and far < best[0]:
			fish = m
			best[0] = far
		elif m is Wasp and far < best[1]:
			wasp = m
			best[1] = far


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if fish == null or wasp == null or duck == null or not is_instance_valid(fish) or not is_instance_valid(wasp):
		return
	if wasp.dead or fish.dead or fish.alarm or wasp.cross > 0.0 or fish.cross > 0.0:
		_finish()
		return
	wasp._known = 0.0  # It has no idea.
	wasp._attention = 0.0
	if absf(duck.global_position.x - global_position.x) > reach:
		return
	_t += dt
	fish._starts_at = 0.0
	fish.sight = 60.0  # And it has no eyes for anything else.
	wasp.roam = 12.0
	wasp._wait = 1.0
	if _t > 0.9 and fish.wet and fish.mood == Spitfish.M.LURK and fish.whim != Mob.W.HUNT:
		fish._whim(Mob.W.HUNT)
		fish.quarry = wasp
		wasp.hunter = fish
	wasp.doomed = true
	fish.whim_t = minf(fish.whim_t, 5.0)
	fish._tries = 0
	if _t > 40.0:
		_finish()


func _finish() -> void:
	if wasp.dead:
		Game.done["saw_spitfish"] = true
	wasp.roam = 44.0
	fish.sight = 190.0
	queue_free()
