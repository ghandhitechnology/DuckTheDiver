class_name YardSeesaw
extends Node2D
## A seesaw. Land hard on one end, and whatever is on the other end flies.
##
## Its position is on the ground under the middle.

const HIGH := 22.0  ## Height of the hinge.
const HALF := 95.0
const TILT := 0.2  ## The end touches the ground.
const HEAVY := 0.15  ## How quickly a weight on the end pulls it down.
const KNOCK := 0.0205  ## Turning speed for every bit of falling speed.
const MOST := 570.0  ## Nothing is thrown harder than this.
const BEAM := preload("res://art/y_beam.png")
const FOOT := preload("res://art/y_beam_foot.png")

var angle := TILT
var turn := 0.0
var _body: StaticBody2D
var _on := {}  ## Who is on it, and how fast they came down.
var _falling := {}


func _ready() -> void:
	add_to_group("airy")
	z_index = 4
	_body = StaticBody2D.new()
	_body.add_to_group("one_way")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(HALF * 2.0, 6.0)
	shape.shape = box
	shape.one_way_collision = true
	shape.position.y = 3.0
	_body.add_child(shape)
	_body.position.y = -HIGH - 4.0
	add_child(_body)
	_body.rotation = angle


## Height of the top at x, seen from the ground. x counts from the middle.
func top(x: float) -> float:
	return _body.position.y + x * tan(angle)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := at.x - global_position.x
	if absf(d) < HALF + 10.0 and absf(at.y - global_position.y - top(d)) < radius:
		var above := signf(global_position.y + top(d) - at.y)
		turn += clampf(d / HALF, -1.0, 1.0) * power * (above * 0.7 + dir.y) * 0.9


func _weight(b: Node2D) -> float:
	return 0.2 if b is YardLoose else (0.85 if b is Mob else 1.0)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 620.0:
		return
	var force := -turn * 1.3
	var bodies: Array[Node2D] = [duck]
	bodies.append_array(get_tree().get_nodes_in_group("mobs"))
	bodies.append_array(get_tree().get_nodes_in_group("yard_loose"))
	for b in bodies:
		var x := b.global_position.x - global_position.x
		if absf(x) > HALF + 4.0:
			_on.erase(b)
			continue
		var gap := b.global_position.y - global_position.y - top(x)
		var foot: float = b.radius if b is YardLoose else 0.0
		var speed: float = b.linear_velocity.y if b is YardLoose else b.velocity.y
		var on := absf(gap + foot) < 7.0 and speed > -40.0
		if on and not _on.has(b):
			_land(b, x, maxf(0.0, _falling.get(b, 0.0)))
		if on:
			_on[b] = x
			force += _weight(b) * x * HEAVY
		else:
			_on.erase(b)
			_falling[b] = speed
	if _on.is_empty():
		force += (0.9 if angle > 0.0 else -0.9)  # Empty, it rests on whichever end came down last.
	turn += force * dt
	var was := angle
	angle = clampf(angle + turn * dt, -TILT, TILT)
	_body.rotation = angle
	for b: Node2D in _on.keys():
		if is_instance_valid(b) and b is CharacterBody2D and angle != was:
			var to: float = global_position.y + top(_on[b]) - absf(tan(angle)) * 5.0
			if b is Duckling:
				YardThing.carry(b, Vector2(0, to - b.global_position.y))
			else:
				b.global_position.y = to
	if absf(angle) >= TILT and turn * angle > 0.0:
		_stop()


func _land(b: Node2D, x: float, speed: float) -> void:
	if speed < 60.0:
		return
	turn += signf(x) * minf(speed, 640.0) * minf(1.0, absf(x) / 80.0) * KNOCK * _weight(b)
	Game.sfx_at("yard_creak", global_position, -10.0, 0.1, 1.3)


## One end hits the ground. The other end stops, but what is on it doesn't.
func _stop() -> void:
	var hard := absf(turn)
	var side := -signf(angle)  # The end that went up.
	if hard > 0.8:
		Game.sfx_at("yard_thunk", global_position + Vector2(-side * HALF, 0), -16.0 + 3.0 * minf(5.0, hard), 0.06, 1.1)
		Game.fx.dust(global_position + Vector2(-side * (HALF - 6.0), 0), int(2 + hard))
	turn *= -0.16
	if hard < 1.6:
		return
	for b: Node2D in _on.keys():
		var x: float = _on[b]
		if not is_instance_valid(b) or x * side < 8.0:
			continue
		var up := -minf(MOST, hard * absf(x) * 0.98)
		_on.erase(b)
		_throw(b, up, side)


func _throw(b: Node2D, up: float, side: float) -> void:
	Game.sfx_at("boing", b.global_position, -8.0, 0.06, 0.9)
	Game.shake(0.12)
	if b is Duckling:
		b.velocity = Vector2(b.velocity.x * 0.5 - side * 20.0, up)
		b.coyote = 0.0
		b._jumping = false
		b._refresh_air()
		b.body.squash_vel += Vector2(-5.0, 9.0)
		b.body.flip(1.0, 0.7)
	elif b is YardLoose:
		b.linear_velocity = Vector2(-side * randf_range(10, 60), up * 0.92)
		b.angular_velocity = randf_range(-12, 12)
	elif b is Mob and not b.dead:
		if b.has_method("lose_cap"):
			b.lose_cap(Vector2(-side, 0), 1.1)
		b._reel = 0.7
		b.velocity = Vector2(-side * 34.0, up)


func _process(_dt: float) -> void:
	var duck := Game.player
	if duck and absf(duck.global_position.x - global_position.x) < 520.0:
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, _body.position.y), angle)
	draw_texture(BEAM, Vector2(-95, -3))
	draw_set_transform(Vector2.ZERO)
	draw_texture(FOOT, Vector2(-20, -26))
