class_name PondLeftover
extends Node2D
## What is left when one animal has caught another. It lies there, or floats. Whoever caught it eats from it, and
## the duck can take the rest.

const LASTS := 38.0

var velocity := Vector2.ZERO
var bites := 5  ## The last one is always left for the duck.
var _t := 0.0
var _down := false
var _water: MarshWater


func _ready() -> void:
	z_index = 6
	add_to_group("leftovers")


func _physics_process(dt: float) -> void:
	_t += dt
	var duck := Game.player
	if _t > LASTS:
		queue_free()
		return
	if duck and duck.hp > 0 and duck.food < Duckling.MAX_FOOD and _t > 0.5 and duck.center().distance_to(global_position) < 14.0:
		duck.feed(1)
		Game.fx.sparks(global_position, Vector2.UP, 4, Color("#ffe994"))
		queue_free()
		return
	if _water and is_instance_valid(_water):
		global_position.y = surface(_water, global_position.x) + 1.0
		return
	if _down:
		return
	velocity.y += 700.0 * dt
	var goal := global_position + velocity * dt
	for w: MarshWater in get_tree().get_nodes_in_group("water"):
		var x := goal.x - w.global_position.x
		if x > 0.0 and x < w.width and goal.y > w.global_position.y and goal.y < w.global_position.y + w.depth:
			_water = w
			w.splash(goal.x, 0.35)
			return
	var ray := PhysicsRayQueryParameters2D.create(global_position, goal + Vector2(0, 2), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		global_position = goal
	else:
		global_position = hit.position - Vector2(0, 1)
		_down = true


## Height of any water at x in the world.
static func surface(w: MarshWater, x: float) -> float:
	if w is Sewer:
		return w.surface_at(x)
	return w.global_position.y + w._y[clampi(int((x - w.global_position.x) / MarshWater.STEP), 0, w._y.size() - 1)]


## Somebody eats from it. False once there is nothing left for them.
func nibble() -> bool:
	bites -= 1
	queue_redraw()
	return bites > 1


func _draw() -> void:
	var w := 2.0 + minf(bites, 4)
	draw_rect(Rect2(-w - 1, -4, w * 2 + 2, 4), Color("#0a1a22"))
	draw_rect(Rect2(-w, -4, w * 2, 3), Color("#c96f45"))
	draw_rect(Rect2(-w, -5, w * 2 - 1, 2), Color("#f0a867"))
	draw_rect(Rect2(-1, -5, 2, 1), Color("#fff2c0"))
	draw_line(Vector2(w - 1, -4), Vector2(w + 2, -7), Color("#fff0d8"), 1.0)  # A little bone.
