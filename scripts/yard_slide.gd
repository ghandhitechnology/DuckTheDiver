@tool
class_name YardSlide
extends Node2D
## Something steep and smooth. Whoever steps on it goes down on their belly, whether they want to or
## not. You can always jump off.
##
## `path` runs from the top to the bottom, seen from this node.

const PULL := 0.72  ## How much of gravity is left over after the rubbing.
const SLOWEST := 90.0  ## Even where it is nearly flat you tip over the edge in the end.
const DRAG := 0.42
const FASTEST := 335.0
const RUN_OUT := 430.0  ## How quickly the belly stops on the ground behind it.
const HALF := 5.0  ## Half the width of a duck. Feet are flat, so on a slope one side hangs in the air.

@export var path: PackedVector2Array = [Vector2.ZERO, Vector2(100, 70)]
@export var sound_pitch := 1.0

var speed := 0.0
var sliding := false
var _way := 1.0
var _out := false  ## On the ground behind the end, still on the belly.
var _drop := 0.0  ## Seconds in the air on the way there.
var _lying := 0.0
var _turn := 0.0
var _hiss := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_way = signf(path[-1].x - path[0].x)
	var body := StaticBody2D.new()
	body.add_to_group("one_way")
	add_child(body)
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		if b.y - a.y > 8.0:  # Moved over a little, so that the middle of the duck touches it and not a corner.
			a.x -= _way * HALF
			b.x -= _way * HALF
		body.add_child(slope(a, b))


## A piece of ground between two points that you can come up through.
static func slope(a: Vector2, b: Vector2) -> CollisionShape2D:
	if a.x > b.x:
		var c := a
		a = b
		b = c
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(a.distance_to(b), 6.0)
	shape.shape = box
	shape.one_way_collision = true
	shape.rotation = (b - a).angle()
	shape.position = (a + b) * 0.5 + (b - a).normalized().orthogonal() * -3.0
	if (b - a).normalized().orthogonal().y > 0.0:
		shape.position = (a + b) * 0.5 + (b - a).normalized().orthogonal() * 3.0
	return shape


## Which piece of the path is under the duck's feet, or -1.
func under(p: Vector2) -> int:
	var q := to_local(p)
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var f := (q.x - a.x) / (b.x - a.x)
		if f >= 0.0 and f <= 1.0 and absf(q.y - lerpf(a.y, b.y, f)) < 7.0:
			return i
	return -1


func _physics_process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	var duck := Game.player
	if duck == null or (_lying == 0.0 and absf(duck.global_position.x - global_position.x) > 700.0):
		return
	var free := duck.is_on_floor() and duck.velocity.y > -60.0 and not duck.state in [Duckling.S.DASH, Duckling.S.DIVE, Duckling.S.REST, Duckling.S.DEAD, Duckling.S.LUNGE]
	var at := under(duck.global_position) if free else -1
	var was := sliding
	sliding = at >= 0 and not (duck.ix * _way < 0.0 and path[at + 1].y - path[at].y < 8.0)  # On the flat part you can still turn back.
	if sliding:
		var along := (path[at + 1] - path[at]).normalized()
		if not was and not _out:  # Keeps what it came with.
			speed = clampf(duck.velocity.dot(along), 0.0, FASTEST)
			if speed < 40.0 and along.y > 0.3:
				Game.sfx("yard_slide", -10.0, 0.05, sound_pitch * 0.8)
		var gain := maxf(SLOWEST, Duckling.GRAVITY_DOWN * along.y * PULL)
		if duck.ix * _way < 0.0:  # Feet against the slide. It helps less than you hope.
			gain *= 0.4
			speed = minf(speed, 130.0)
		speed = minf(FASTEST, speed + (gain - speed * DRAG) * dt)
		duck.velocity = along * speed
		_out = along.y > 0.0 and speed > Duckling.RUN
		_turn = along.angle() if _way > 0.0 else wrapf(along.angle() - PI, -PI, PI)
		if along.y > 0.3:
			duck.face(int(_way))
		_drop = 0.0
	elif _out:
		if not duck.is_on_floor() and duck.velocity.y >= 0.0 and duck.state == Duckling.S.FREE and _drop < 0.22:
			_drop += dt
			duck.velocity.x = _way * speed
		elif not free or duck.ix * _way < 0.0 or speed < Duckling.RUN * 0.8 or absf(duck.velocity.x) < 30.0:
			_out = false
		else:
			speed -= RUN_OUT * dt
			duck.velocity.x = _way * speed
			_turn = lerp_angle(_turn, 0.0, 1.0 - pow(0.001, dt * 3.0))
			if randf() < dt * 30.0:
				Game.fx.dust(duck.global_position + Vector2(_way * 6.0, 0), 1, Vector2(-_way * 40.0, -20.0))
	_hiss -= dt
	if (sliding or _out) and speed > 110.0:
		duck.body.walk = 0.01  # Its feet have nothing to do.
		if _hiss <= 0.0:
			_hiss = 0.42
			Game.sfx("yard_slide", -15.0 + speed * 0.02, 0.05, sound_pitch * (0.7 + speed * 0.0016))
	_belly(dt, duck)


func _belly(dt: float, duck: Duckling) -> void:
	var goal := 1.0 if (sliding or _out) and speed > 60.0 else 0.0
	if goal == 0.0 and _lying == 0.0:
		return
	_lying = move_toward(_lying, goal, dt * (7.0 if goal > 0.0 else 6.0))
	var flat := smoothstep(0.0, 1.0, _lying)
	duck.rig.rotation = _turn * flat + _way * 0.62 * flat
	duck.rig.position = Vector2(-_way * 4.0, -1.0) * flat
	if goal > 0.0 and randf() < dt * 14.0:
		Game.fx.dust(duck.global_position, 1, Vector2(-_way * 30.0, -20.0))


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_polyline(path, Color(1, 0.8, 0.4, 0.5), 2.0)
