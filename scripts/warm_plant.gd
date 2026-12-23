class_name WarmPlant
extends Node2D
## What has grown in the greenhouse in thirty years. Stems are springs: they bend when something goes past,
## when air moves and when somebody lands beside them.
##
## The sunflowers all look at the lamp and not at the sun. The lamp was always there.
##
## Its position is where it comes out of the ground. A vine and a basket hang down from their position.

const FLOWER := preload("res://art/warm_sunflower.png")
const LEAVES := preload("res://art/warm_sunleaves.png")
const WEEDS := preload("res://art/warm_weeds.png")
const VINE := preload("res://art/warm_vine.png")
const BASKET := preload("res://art/warm_basket.png")
const STEM := [Color("#1c3a2c"), Color("#44683d"), Color("#8c9450")]

@export_enum("sunflower", "weed", "vine", "basket") var kind := "sunflower"
@export var tall := 70.0
@export var pick := 0  ## Which of its three pictures.
@export var lamp_x := 0.0  ## Where the lamp is, for those that look at it.
@export var before := false  ## In front of the duck.

var _bend := 0.0
var _vel := 0.0
var _nod := 0.0
var _rope: Rope
var _time := randf() * 20.0
var _rustle := 0.0


func _ready() -> void:
	add_to_group("airy")
	z_index = 10 if before else (-2 if kind == "sunflower" else 2)
	if kind == "vine":
		z_index = 10 if before else -4
		_rope = Rope.new(global_position, tall, maxi(4, int(tall / 7.0)))
	elif kind == "basket":
		z_index = -4


func _near(at: Vector2) -> float:
	return clampf(absf(at.y - global_position.y) / maxf(tall, 1.0), 0.0, 1.0)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if _rope:
		for i in range(1, _rope.points.size()):
			var d := _rope.points[i] - at
			if d.length() < radius * 1.2:
				_rope.push(i, (d.normalized() + dir) * power * 2.4 * (1.0 - d.length() / (radius * 1.2)))
		return
	var middle := global_position + Vector2(0, tall * (0.5 if kind == "basket" else -0.5))
	var to := middle - at
	if absf(to.x) < radius * 1.3 and absf(to.y) < radius + tall * 0.6:
		_vel += (signf(to.x) * 0.8 + dir.x) * power * 5.0 * (1.0 - absf(to.x) / (radius * 1.3))


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null or absf(duck.global_position.x - global_position.x) > 520.0:
		return
	dt = minf(dt, 0.033)
	_time += dt
	_rustle -= dt
	var d := duck.global_position - global_position
	if _rope:
		for i in range(1, _rope.points.size()):
			if _rope.points[i].distance_to(duck.center()) < 10.0:
				_rope.push(i, duck.velocity * dt * 0.6)
		_rope.push(_rope.points.size() - 1, Vector2(sin(_time * 0.9 + global_position.x) * 0.012 + Game.wind_at(_rope.tip()).x * 0.0002, 0))
		_rope.tick(dt, global_position, 320.0, 1.3)
		queue_redraw()
		return
	var goal := 0.035 * sin(_time * 1.1 + global_position.x * 0.04)
	var height := (d.y if kind == "basket" else -d.y)
	if duck.visible and absf(d.x) < 9.0 and height > -4.0 and height < tall:
		goal += duck.velocity.x * (0.0042 if kind == "weed" else 0.0016)
		if absf(duck.velocity.x) > 60.0 and _rustle < 0.0:
			_rustle = 0.4
			Game.sfx_at("reeds_rustle", global_position, -21.0, 0.15, 1.5)
	_vel += ((goal - _bend) * (90.0 if kind != "basket" else 22.0) - _vel * (3.6 if kind != "basket" else 0.8)) * dt
	_bend = clampf(_bend + _vel * dt, -0.9, 0.9)
	_nod = lerpf(_nod, _bend + _vel * 0.09, 1.0 - exp(-dt * 7.0))
	queue_redraw()


func _draw() -> void:
	match kind:
		"sunflower": _draw_sunflower()
		"weed":
			draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-_bend * 0.8, 1), Vector2.ZERO))
			draw_texture_rect_region(WEEDS, Rect2(-27, -39, 54, 40), Rect2(pick * 54, 0, 54, 40))
		"basket":
			var end := Vector2(sin(_bend), cos(_bend)) * tall
			for side: float in [-17.0, 0.0, 17.0]:
				draw_line(Vector2.ZERO, end + Vector2(side, -absf(side) * 0.1).rotated(-_bend), Color("#2a4348"), 1.0)
			draw_set_transform(end, -_nod)
			draw_texture(BASKET, Vector2(-24, -11))
		"vine":
			draw_set_transform(-global_position)
			var p := _rope.points
			for i in p.size() - 1:
				draw_line(p[i], p[i + 1], Color("#3a4f35"), 1.0)
			for i in range(1, p.size()):
				var k := (i + int(global_position.x)) % 4
				var o := Vector2(0, -1) if k < 2 else Vector2(-9, -1)
				draw_texture_rect_region(VINE, Rect2((p[i] + o).round(), Vector2(9, 8)), Rect2(k * 9, 0, 9, 8))


func _draw_sunflower() -> void:
	var way := signf(lamp_x - global_position.x)
	var last := Vector2.ZERO
	var up := 0.0
	for i in 7:  # It leans towards the light, and the head pulls it over at the end.
		var f := (i + 1) / 7.0
		up = _bend * f * 1.2 + way * (0.05 + 0.5 * f * f * f)
		var next := last + Vector2(sin(up), -cos(up)) * tall / 7.0
		draw_line(last, next, STEM[0], 3.0)
		draw_line(last + Vector2(0.5, 0), next + Vector2(0.5, 0), STEM[1], 2.0)
		draw_line(last + Vector2(1, 0), next + Vector2(1, 0), STEM[2], 1.0)
		if i in [1, 3, 4]:
			draw_texture_rect_region(LEAVES, Rect2((next + Vector2(-20, -14)).round(), Vector2(40, 26)), Rect2((i + pick) % 3 * 40, 0, 40, 26))
		last = next
	draw_set_transform((last + Vector2(way * 3.0, -2)).round(), (_nod * 0.9 + way * 0.12), Vector2(1.0 if way < 0.0 else -1.0, 1.0))
	draw_texture_rect_region(FLOWER, Rect2(-17, -17, 34, 34), Rect2(pick % 3 * 34, 0, 34, 34))
