class_name ShopTrolley
extends AnimatableBody2D
## A shopping trolley that still rolls. Land on it, push it or blow at it and it squeaks along.

const PICTURE := preload("res://art/shop_trolley.png")
const SIZE := Vector2(96, 76)
const DRAG := 46.0

@export var roll := Vector2(-90, 90)  ## How far it can roll to each side.

var speed := 0.0
var _home := 0.0
var _turn := 0.0
var _squeak := 0.0
var _carried := false


func _ready() -> void:
	add_to_group("airy")
	add_to_group("one_way")
	sync_to_physics = false
	z_index = -2
	_home = global_position.x
	for r: Rect2 in [Rect2(-38, -68, 77, 4), Rect2(-32, -31, 68, 4)]:  # The rim, and the bottom of the basket.
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = r.size
		shape.shape = box
		shape.one_way_collision = true
		shape.position = r.get_center()
		add_child(shape)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := global_position + Vector2(0, -40) - at
	if d.length() < radius * 1.5:
		speed += (signf(d.x) + dir.x) * power * 34.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or (speed == 0.0 and absf(duck.global_position.x - global_position.x) > 200.0):
		return
	var on_it := false
	for i in duck.get_slide_collision_count():
		if duck.get_slide_collision(i).get_collider() == self:
			on_it = true
	if on_it and not _carried:  # It rolls the way you were going.
		speed += clampf(duck.velocity.x * 0.45, -80.0, 80.0)
		Game.sfx_at("clank", global_position, -15.0, 0.1, 1.5)
	_carried = on_it
	var d := duck.global_position - global_position
	if not on_it and absf(d.y) < 12.0 and absf(d.x) > 24.0 and absf(d.x) < 40.0 and duck.velocity.x * d.x < -900.0:
		speed = move_toward(speed, duck.velocity.x * 0.5, 260.0 * dt)
	if speed == 0.0:
		return
	speed = move_toward(speed, 0.0, DRAG * dt)
	var x := global_position.x + speed * dt
	if (x < _home + roll.x and speed < 0.0) or (x > _home + roll.y and speed > 0.0):
		Game.sfx_at("clank", global_position, -14.0, 0.1, 1.2)
		speed *= -0.3
		x = clampf(x, _home + roll.x, _home + roll.y)
	global_position.x = x
	_turn += speed * dt / 4.0
	_squeak -= dt
	if absf(speed) > 14.0 and _squeak <= 0.0:
		_squeak = 0.7
		Game.sfx_at("trolley_roll", global_position, -13.0, 0.08)
	queue_redraw()


func _draw() -> void:
	draw_texture(PICTURE, Vector2(-48, -76))
	for x: float in [-26.0, 32.0]:
		draw_circle(Vector2(x, -4), 4.4, Color("#10161f"))
		draw_circle(Vector2(x, -4), 2.6, Color("#495968"))
		draw_line(Vector2(x, -4), Vector2(x, -4) + Vector2.from_angle(_turn) * 3.0, Color("#c4ced0"), 1.0)
