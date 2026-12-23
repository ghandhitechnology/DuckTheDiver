class_name ShopSack
extends Node2D
## A sack of corn in the storeroom. Every blow lets some of it out. It is full again when you wake.

const FULL := preload("res://art/shop_sack.png")
const EMPTY := preload("res://art/shop_sack_empty.png")

@export var hits := 3
@export var each := 2  ## Bites of food for every hit.
@export var flip := false

var left := 3
var _wobble := 0.0
var _swell := 0.0


func _ready() -> void:
	left = hits
	z_index = 3
	add_to_group("hittable")
	add_to_group("mobs")  # So that sleeping fills it again.
	if hits > 0:
		ShopThing.ledge(self, Rect2(-15, -45, 30, 4))


func come_back() -> void:
	left = hits
	queue_redraw()


func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	var at := global_position + Vector2(0, -22)
	if left <= 0 or Game.seg_dist(at, a, b) > r + 18.0:
		return Vector2.INF
	return Geometry2D.get_closest_point_to_segment(at, a, b).lerp(at, 0.4)


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return global_position + Vector2(0, -16) if left > 0 else Vector2.INF


func take_hit(hit: Dictionary) -> void:
	if left <= 0:
		return
	left -= 1
	_swell += 9.0 * signf(hit.dir.x if hit.dir.x != 0.0 else 1.0)
	Game.sfx_at("shop_pour", global_position, -2.0, 0.08)
	Game.sfx_at("bat_flop", global_position, -10.0, 0.1, 1.5)
	Game.fx.sparks(hit.at, Vector2(hit.dir.x * 0.4, -1), 14, Color("#ead7a2"))
	for i in each:
		var m := Morsel.new()
		m.velocity = Vector2(randf_range(-70, 70), randf_range(-190, -120))
		m.floor_y = global_position.y
		m.position = hit.at
		get_parent().add_child.call_deferred(m)
	queue_redraw()


func _process(dt: float) -> void:
	if _wobble == 0.0 and _swell == 0.0:
		return
	_swell += (-_wobble * 260.0 - _swell * 9.0) * dt
	_wobble += _swell * dt
	if absf(_wobble) < 0.002 and absf(_swell) < 0.02:
		_wobble = 0.0
		_swell = 0.0
	queue_redraw()


func _draw() -> void:
	var full := 1.0 - 0.13 * (hits - left) if left > 0 else 1.0
	draw_set_transform_matrix(Transform2D(Vector2(-1.0 if flip else 1.0, 0), Vector2(_wobble, full), Vector2.ZERO))
	draw_texture(FULL if left > 0 else EMPTY, Vector2(-23, -48))
