@tool
class_name StairsFlight
extends Node2D
## A flight of stairs. Every step is a small ledge you can pass from below, as if you walked past in
## front of it. Keep walking at a step and the duck bounds up, two at a time. The painting of the house
## shows the steps, this makes them real. tools/make_stairs_art.py has the plan.
##
## Its position is the foot of the flight, on the floor it starts from.

const STEP := Vector2(13, 9.5)
## A hop over two steps, and over one: how fast it goes up, and how long it takes to come down there.
const TWO := Vector2(200, 0.23)
const ONE := Vector2(152, 0.2)
const HALF_DUCK := 5.0

@export var way := 1  ## 1 climbs to the right, -1 to the left.
@export var count := 10
@export var gone: PackedInt32Array = []  ## Steps that have fallen out, counted from 1.
@export var from_floor := true  ## False if the floor goes on past its foot, so walking by never climbs it.

var _aim := 0  ## The step the duck is hopping to, or 0.
var _aim_for := 0.0
var _pace := 0.0  ## Forwards, so that it lands in the middle of that step.


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for i in range(1, count + 1):
		if i in gone:
			continue
		var body := StaticBody2D.new()
		body.add_to_group("one_way")
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(STEP.x, 4)
		shape.shape = box
		shape.one_way_collision = true
		shape.position = Vector2(way * STEP.x * (i - 0.5), -i * STEP.y + 2.0)
		body.add_child(shape)
		add_child(body)


func there(i: int) -> bool:
	return i >= 1 and i <= count and not i in gone


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if Engine.is_editor_hint() or duck == null or duck.state != Duckling.S.FREE or duck.ix != way:
		_aim = 0
		return
	var at := (duck.global_position - global_position) * Vector2(way, -1)  # Along the flight, and up.
	if at.x < -20.0 or at.x > STEP.x * count + 20.0 or at.y < -8.0 or at.y > STEP.y * count + 40.0:
		_aim = 0
		return
	if _aim > 0:
		_aim_for -= dt
		if _aim_for > 0.17:
			duck.velocity.x = way * _pace
		var high := _aim * STEP.y
		# Never let it slip under the step it was going for.
		if duck.velocity.y > 0.0 and at.y < high and at.y > high - 5.0 and at.x + HALF_DUCK > STEP.x * (_aim - 1):
			duck.global_position.y = global_position.y - high - 0.1
		if _aim_for < 0.0 or duck.is_on_floor():
			_aim = 0
	if _aim > 0 or not duck.is_on_floor() or duck.velocity.y < -1.0:
		return
	var i := roundi(at.y / STEP.y)
	if absf(at.y - i * STEP.y) > 2.5 or (i == 0 and not from_floor and duck.iy >= 0.0):
		return
	var riser := STEP.x * i
	if at.x + HALF_DUCK < riser - 1.0 or at.x - HALF_DUCK > riser or not there(i + 1):
		return
	var two := there(i + 2)
	_aim = i + 2 if two else i + 1
	_aim_for = 0.4
	var leap := TWO if two else ONE
	_pace = clampf((STEP.x * (_aim - 0.5) - at.x) / leap.y, 40.0, 130.0)
	duck.velocity = Vector2(way * _pace, -leap.x)
	duck.body.squash_vel += Vector2(-3.0, 5.0)
	Game.sfx("stairs_hop", -13.0, 0.05, 0.9 + 0.05 * i)


func _draw() -> void:
	if Engine.is_editor_hint():
		for i in range(1, count + 1):
			if not i in gone:
				draw_rect(Rect2(way * STEP.x * (i - 0.5) - STEP.x * 0.5, -i * STEP.y, STEP.x, 4), Color(0.7, 1, 1, 0.6))
