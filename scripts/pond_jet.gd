class_name PondJet
extends Node2D
## A jet of water from a spitfish: thin, hard and very precise. It flies in a flat arc and hits the first thing in
## its way, whoever that is. An umbrella stops it. An umbrella that is just opening sends it straight back.

const SPEED := 330.0
const DROP := 210.0  ## How much it falls on the way.
const BACK := 540.0  ## Faster on its way home.
const LONG := 15  ## Points of the trail, one for every step.

var from: Mob
var velocity := Vector2.ZERO
var returned := false
var _t := 0.0
var _tail: PackedVector2Array = []
var _over := false
var _patter := 0.0  ## Seconds that it still drums on the umbrella.


## How to spit at something that keeps moving the way it does now, if it is still `wait` seconds until you spit.
static func aim(mouth: Vector2, at: Vector2, moving := Vector2.ZERO, wait := 0.0) -> Vector2:
	var goal := at
	var time := 0.0
	for i in 3:
		time = maxf(0.05, mouth.distance_to(goal) / SPEED)
		goal = at + moving * (time + wait)
	return (goal - mouth) / time - Vector2(0, DROP * time * 0.5)


## Is there nothing solid between these two? Planks and other thin things don't count.
static func clear(space: PhysicsDirectSpaceState2D, a: Vector2, b: Vector2) -> bool:
	return wall(space, a, b) == Vector2.INF


static func wall(space: PhysicsDirectSpaceState2D, a: Vector2, b: Vector2) -> Vector2:
	var ray := PhysicsRayQueryParameters2D.create(a, b, 1)
	var skip: Array[RID] = []
	for i in 6:
		ray.exclude = skip
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			return Vector2.INF
		var c: Object = hit.collider
		if (c is Solid and c.one_way) or (c is Node and c.is_in_group("one_way")):
			skip.append(hit.rid)
			continue
		return hit.position
	return Vector2.INF


func _ready() -> void:
	z_index = 9
	add_to_group("jets")
	_tail.append(global_position)


func _physics_process(dt: float) -> void:
	_t += dt
	if _patter > 0.0:
		_drum(dt)
	if _over:
		if not _tail.is_empty():
			_tail.remove_at(0)
		elif _patter <= 0.0:
			queue_free()
		queue_redraw()
		return
	var a := global_position
	if returned:
		if not is_instance_valid(from) or from.dead:
			_splash(a, velocity.normalized())
			return
		velocity = (from.center() - a).normalized() * BACK
	else:
		velocity.y += DROP * dt
	var b := a + velocity * dt
	global_position = b
	_tail.append(b)
	if _tail.size() > LONG:
		_tail.remove_at(0)
	queue_redraw()
	if returned:
		if b.distance_to(from.center()) < 13.0 or _t > 1.4:
			_splash(b, velocity.normalized())
			if from.has_method("jet_back"):
				from.jet_back()
		return
	if _hits_duck(a, b) or _hits_animal(a, b):
		return
	var stop := wall(get_world_2d().direct_space_state, a, b)
	if stop != Vector2.INF:
		_splash(stop, velocity.normalized())
		return
	for w: MarshWater in get_tree().get_nodes_in_group("water"):
		var x := b.x - w.global_position.x
		if _t > 0.12 and x > 0.0 and x < w.width and b.y > w.global_position.y and b.y < w.global_position.y + w.depth:
			w.splash(b.x, 0.45)
			_splash(b, Vector2.UP, false)
			return
	if _t > 1.7:
		_over = true


func _hits_duck(a: Vector2, b: Vector2) -> bool:
	var duck := Game.player
	if duck == null or duck.touched_by(a, b, 2.5) == "":
		return false
	var way := velocity.normalized()
	var answer := duck.receive({"dir": way, "damage": 1, "force": 0.9, "strain": 0.24, "at": b})
	match answer:
		"parry":
			returned = true
			_t = 0.0
			_tail.clear()
			_tail.append(b)
			Game.sfx("spit_jet", -3.0, 0.04, 1.35)
			Game.fx.spray(b, -way * 220.0, 14, 5.0)
		"block":
			_splash(b, way)
			_patter = 0.42
		"hit":
			_splash(b, way)
			duck.velocity += Vector2(signf(way.x) * 60.0, 0)
		_:
			return false
	return true


## Whoever flies or crawls through it gets it too, whatever it was meant for.
func _hits_animal(a: Vector2, b: Vector2) -> bool:
	for m in get_tree().get_nodes_in_group("mobs"):
		if not m is Mob or m == from or m.kin == "" or m.hit_segment(a, b, 3.0) == Vector2.INF:
			continue
		if is_instance_valid(from):
			from.bite(m, 3.0, velocity.normalized(), "jet")
		_splash(b, velocity.normalized())
		return true
	for c: Critter in get_tree().get_nodes_in_group("small"):
		if c.there() and is_instance_valid(from) and from.quarry == c and Game.seg_dist(c.global_position, a, b) < 7.0:
			_splash(b, velocity.normalized())
			from.shot_down(c)
			return true
	return false


func _splash(at: Vector2, way: Vector2, loud := true) -> void:
	_over = true
	global_position = at
	Game.fx.drops(at, 9, 0.7)
	Game.fx.spray(at, -way * 90.0 + Vector2(0, -60), 8, 4.0)
	Game.fx.ring(at, 13.0)
	Game.burst(at, 20.0, 0.35, way)
	if loud:
		Game.sfx_at("splash", at, -7.0, 0.1, 1.4)


## The rest of the water runs over the umbrella.
func _drum(dt: float) -> void:
	if _patter >= 0.42:
		Game.sfx("spit_drum", -3.0, 0.05)
	_patter -= dt
	var duck := Game.player
	if duck and duck.umbrella.is_shield() and randf() < dt * 60.0:
		var out := duck.aim_dir()
		var side := out.orthogonal() * randf_range(-0.9, 0.9)
		var at := duck.canopy_center() + (out + side) * duck.umbrella.canopy_radius() * 0.8
		Game.fx.spray(at, (out + side * 1.6) * 70.0 + Vector2(0, -30), 1, 1.0)


func _draw() -> void:
	draw_set_transform(-global_position)
	var n := _tail.size()
	if n < 2:
		return
	for tone: Array in [[Color("#2c5f66"), 2.0], [Color("#8fd0cc"), 0.0]]:
		for i in n - 1:
			var f := (i + 1.0) / n
			draw_line(_tail[i], _tail[i + 1], tone[0], maxf(1.0, 3.4 * f + tone[1]))
	for i in range(int(n * 0.45), n - 1):
		draw_line(_tail[i] - Vector2(0, 0.5), _tail[i + 1] - Vector2(0, 0.5), Color("#f4fff6"), 1.0)
	if not _over:
		draw_circle(_tail[-1], 2.6, Color("#d9f4ea"))
		draw_rect(Rect2(_tail[-1].round() - Vector2(1, 2), Vector2(2, 2)), Color.WHITE)
	for i in range(1, n - 1, 3):  # Loose drops along the way.
		var off := Vector2(sin(i * 5.3 + _t * 30.0), cos(i * 3.1 + _t * 24.0)) * (3.5 - 2.0 * i / n)
		draw_rect(Rect2((_tail[i] + off).round(), Vector2.ONE), Color("#bfe8e0"))
