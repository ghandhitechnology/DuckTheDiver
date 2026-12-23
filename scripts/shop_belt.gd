class_name ShopBelt
extends StaticBody2D
## The belt of a till. It feels that something lies on it, finds a little power somewhere, and
## carries you to the cash register, as it did with everything else.

const SPEED := 44.0

@export var width := 110.0
@export var way := 1.0

var _run := 0.0
var _on_for := 0.0
var _moved := 0.0
var _rest := 0.0


func _ready() -> void:
	add_to_group("one_way")
	z_index = -3
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 4)
	shape.shape = box
	shape.one_way_collision = true
	shape.position = Vector2(width * 0.5, 2)
	add_child(shape)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	var d := duck.global_position - global_position
	var on_it := d.x > 0.0 and d.x < width and absf(d.y) < 4.0 and duck.on_floor
	_on_for = _on_for + dt if on_it else 0.0
	_rest -= dt
	if _on_for > 0.35 and _rest <= 0.0:
		_rest = 2.6
		Game.sfx_at("shop_belt", global_position + Vector2(width * 0.5, 0), -8.0, 0.04)
	var goal := SPEED if _rest > 1.4 else 0.0
	_run = move_toward(_run, goal, dt * 260.0)
	constant_linear_velocity = Vector2(_run * way, 0)
	if _run > 0.0:
		_moved = fposmod(_moved + _run * way * dt, 8.0)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, -1, width, 4), Color("#192431"))
	var x := _moved
	while x < width:
		draw_rect(Rect2(x, -1, 1, 4), Color("#485a69"))
		x += 8.0
	draw_rect(Rect2(0, -1, width, 1), Color("#66798a", 0.7))
