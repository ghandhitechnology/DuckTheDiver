class_name VillageFloor
extends Node2D
## A part of the attic floor that thirty wet springs have eaten. It holds a running duck. If you stop, or
## come back over it, it cracks and drops you into the room below. That room is full of water, so nothing
## breaks but the floor. It is whole again when you come back another day.
##
## Its position is the left end of it, at the height of the floor.

enum M { WHOLE, CRACKS, BROKEN }

const HOLDS := 0.42
const GIVES := 0.5  ## Seconds between the first crack and the fall.
const FAR := 460.0
const PICTURE := preload("res://art/vl_floor.png")
const CUTS: Array[float] = [0.0, 22.0, 47.0, 66.0, 90.0]

@export var width := 86.0

var mood := M.WHOLE
var _t := 0.0
var _on_for := 0.0
var _sag := 0.0
var _body := StaticBody2D.new()
var _shape := CollisionShape2D.new()
var _bits: Array[Dictionary] = []


func _ready() -> void:
	z_index = -6
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 11)
	_shape.shape = box
	_shape.position = Vector2(width * 0.5, 5.5)
	_body.add_child(_shape)
	add_child(_body)


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	_t += dt
	var d := duck.global_position - global_position
	var on: bool = d.x > -3.0 and d.x < width + 3.0 and absf(d.y) < 5.0 and duck.is_on_floor()
	match mood:
		M.WHOLE:
			_on_for = _on_for + dt if on else maxf(0.0, _on_for - dt)
			if on and duck._fall_speed > 240.0:
				_on_for = HOLDS
			if _on_for >= HOLDS:
				mood = M.CRACKS
				_t = 0.0
				Game.sfx_at("village_crack", global_position + Vector2(width * 0.5, 0), -4.0)
				Game.shake(0.1)
		M.CRACKS:
			_sag = 2.0 * smoothstep(0.0, GIVES, _t)  # Only for the eye. A step at its end would stop you.
			if randf() < dt * 24.0:
				Game.fx.dust(global_position + Vector2(randf() * width, 13), 1, Vector2(0, 40))
			if _t > GIVES:
				_break(duck)
		M.BROKEN:
			for b in _bits:
				b.v.y += (700.0 if b.p.y < b.low else -40.0 - b.v.y * 6.0) * dt
				if b.p.y >= b.low and not b.wet:
					b.wet = true
					b.v = Vector2(b.v.x * 0.3, b.v.y * 0.2)
					get_tree().call_group("water", "splash", global_position.x + b.p.x, 0.8)
				if b.wet:
					b.v.x *= exp(-dt)
					b.a = lerp_angle(b.a, 0.0, dt * 1.5)
					b.p.y = lerpf(b.p.y, b.low + sin(Game.time * 1.4 + b.p.x) * 1.0, dt * 3.0)
				else:
					b.a += b.spin * dt
				b.p += b.v * dt * (0.0 if b.wet and b.v.length() < 1.0 else 1.0)
				b.p.x = clampf(b.p.x, -40.0, width + 30.0)
			if absf(d.x) > FAR:
				mood = M.WHOLE
				_on_for = 0.0
				_sag = 0.0
				_bits.clear()
				_shape.disabled = false
	if mood != M.WHOLE or _t < 0.2:
		queue_redraw()


func _break(duck: Duckling) -> void:
	mood = M.BROKEN
	_t = 0.0
	_shape.disabled = true
	Game.sfx_at("village_break", global_position + Vector2(width * 0.5, 0), 0.0)
	Game.shake(0.3)
	var water: Node2D = get_tree().get_first_node_in_group("village_water")
	var low: float = water.global_position.y - global_position.y if water else 60.0
	for i in CUTS.size() - 1:
		var x := (CUTS[i] + CUTS[i + 1]) * 0.5
		_bits.append({"from": CUTS[i], "wide": CUTS[i + 1] - CUTS[i], "p": Vector2(x, 6), "v": Vector2(randf_range(-24, 24), randf_range(0, 40)), "a": 0.0,
				"spin": randf_range(-3, 3), "low": low - 1.0, "wet": false})
	Game.fx.chips(global_position + Vector2(width * 0.5, 4), 9, Vector2(0, -90), Color("#776446"))
	Game.fx.smoke(global_position + Vector2(width * 0.5, 12), 5, 40.0, Color("#6b6a55"), 6.0)
	if duck.is_on_floor():
		duck.velocity.y = 30.0


func _draw() -> void:
	if mood != M.BROKEN:
		for x in range(0, int(width), 6):  # It bends most in the middle.
			var y := _sag * sin((x + 3.0) / width * PI)
			draw_texture_rect_region(PICTURE, Rect2(x, roundf(y), minf(6.0, width - x), 14), Rect2(x, 0, minf(6.0, width - x), 14))
		return
	for b in _bits:
		draw_set_transform(b.p, b.a)
		draw_texture_rect_region(PICTURE, Rect2(-b.wide * 0.5, -6, b.wide, 14), Rect2(b.from, 0, b.wide, 14))
	draw_set_transform(Vector2.ZERO)
	for i in 4:  # What still hangs on the beams.
		draw_line(Vector2(0, 2 + i * 3), Vector2(4 + (i * 5) % 9, 4 + i * 3), Color("#776446"), 2.0)
		draw_line(Vector2(width, 2 + i * 3), Vector2(width - 3 - (i * 7) % 9, 4 + i * 3), Color("#50493a"), 2.0)
