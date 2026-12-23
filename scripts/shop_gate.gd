class_name ShopGate
extends StaticBody2D
## A wire fence with a flap at the bottom, for trolleys on their way back. It only swings one way:
## towards the street. Push through it once from the inside and it stays open for good.
##
## Its position is the hinge at the top of the flap.

@export var tall := 44.0  ## The flap.
@export var fence := 140.0  ## The fence above it.
@export var flag := "shop_gate"

var _turn := 0.0
var _speed := 0.0
var _rattle := 0.0
var _flap := CollisionShape2D.new()


func _ready() -> void:
	z_index = 3
	for part: Array in [[_flap, Rect2(-3, 0, 6, tall)], [CollisionShape2D.new(), Rect2(-3, -fence, 6, fence)]]:
		var box := RectangleShape2D.new()
		box.size = part[1].size
		part[0].shape = box
		part[0].position = part[1].get_center()
		add_child(part[0])
	if Game.done.has(flag):
		_flap.disabled = true
		_turn = 1.25


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 400.0:
		return
	_rattle -= dt
	var d := duck.global_position - global_position
	var open: bool = Game.done.has(flag)
	var pushing := d.y > 0.0 and d.y < tall + 6.0 and absf(d.x) < 12.0 and duck.ix * d.x < 0.0
	if pushing and not open:
		if d.x > 0.0:
			Game.done[flag] = true
			_flap.set_deferred("disabled", true)
			_speed = 9.0
			Game.sfx_at("shop_gate", global_position, 0.0, 0.04)
			Game.shake(0.12)
			Game.fx.dust(global_position + Vector2(0, tall), 6)
		elif _rattle <= 0.0:  # From this side it only shakes.
			_rattle = 0.8
			_speed = 1.6
			Game.sfx_at("shop_gate", global_position, -11.0, 0.05, 1.3)
	if open and pushing and _rattle <= 0.0:
		_rattle = 0.5
		_speed += 3.0
		Game.sfx_at("shop_gate", global_position, -16.0, 0.08, 1.4)
	var hangs := 1.05 if open else 0.0  # Its hinge is bent now.
	_speed += ((hangs - _turn) * 70.0 - _speed * 3.4) * dt
	_turn += _speed * dt
	if not open and _turn < 0.0:
		_turn = 0.0
		_speed *= -0.35
	_turn = minf(_turn, 1.5)
	queue_redraw()


func _wire(from: Vector2, way: Vector2, long: float) -> void:
	var side := way.orthogonal() * 4.0
	draw_line(from, from + way * long, Color("#1d2733", 0.7), 9.0)
	var y := 3.0
	while y < long - 3.0:
		draw_line(from + way * y - side, from + way * (y + 6.0) + side, Color("#91a1aa"), 1.0)
		draw_line(from + way * y + side, from + way * (y + 6.0) - side, Color("#687a88"), 1.0)
		y += 6.0
	draw_line(from - side, from - side + way * long, Color("#495968"), 1.0)
	draw_line(from + side, from + side + way * long, Color("#c4ced0"), 1.0)


func _draw() -> void:
	_wire(Vector2(0, -fence), Vector2.DOWN, fence)
	draw_rect(Rect2(-6, -4, 12, 6), Color("#2f3c4a"))
	draw_rect(Rect2(-6, -4, 12, 1), Color("#91a1aa"))
	var way := Vector2.DOWN.rotated(_turn)
	_wire(Vector2(0, 2), way, tall - 3.0)
	draw_line(Vector2(0, 2) + way * (tall - 4.0) - way.orthogonal() * 4.0, Vector2(0, 2) + way * (tall - 4.0) + way.orthogonal() * 4.0, Color("#b8944f"), 2.0)
