class_name Morsel
extends Node2D
## A bite of food. It pops out, then flies to the duck, so winning never breaks your stride.

var velocity := Vector2.ZERO
var floor_y := 0.0
var _t := 0.0


func _ready() -> void:
	z_index = 9
	add_to_group("lights")


func shine(on: Node2D, _seen: Rect2) -> void:
	Dark.glow(on, global_position, 30.0, Color("#ffc35c"), 0.8)


func _physics_process(dt: float) -> void:
	_t += dt
	var duck := Game.player
	if duck == null or duck.hp <= 0 or _t > 12.0:
		queue_free()
		return
	var to := duck.center() - global_position
	if _t < 0.4 or to.length() > 260.0:
		velocity.y += 620.0 * dt
		if global_position.y > floor_y - 3.0 and velocity.y > 0.0:
			velocity = Vector2(velocity.x * 0.6, -velocity.y * 0.4)
	else:
		velocity = velocity.lerp(to.normalized() * (150.0 + _t * 220.0), 1.0 - pow(0.001, dt * 1.6))
		if to.length() < 11.0:
			duck.feed(1)
			Game.fx.sparks(global_position, Vector2.UP, 4, Color("#ffe994"))
			queue_free()
			return
	position += velocity * dt
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-3, -3, 6, 6), Color("#0a1a22"))
	draw_rect(Rect2(-2, -2, 4, 4), Color("#ffb84a"))
	draw_rect(Rect2(-1, -2, 2, 2), Color("#fff2c0"))
