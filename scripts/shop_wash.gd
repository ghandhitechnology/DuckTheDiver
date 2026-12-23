class_name ShopWash
extends Node2D
## A hole in the storeroom floor. Far below runs the big sewer. You hear it long before you see it.

const PICTURE := preload("res://art/shop_hole.png")

@export var cover: NodePath  ## Its light stays behind this until you are in the room.

var _time := 0.0


func _ready() -> void:
	z_index = 2
	add_to_group("lights")
	if Game.muted:
		return
	var wash := AudioStreamPlayer2D.new()
	wash.stream = Game.loop("shop_wash")
	wash.volume_db = -3.0
	wash.max_distance = 620.0
	wash.attenuation = 2.2
	wash.autoplay = true
	add_child(wash)


func _seen() -> float:
	var c := get_node_or_null(cover) as ShopCover
	return 1.0 - c.shown if c else 1.0


func shine(on: Node2D, _seen_part: Rect2) -> void:
	var a := _seen()
	if a > 0.0:
		var wave := 0.7 + 0.3 * sin(_time * 1.57)
		Dark.glow(on, global_position + Vector2(0, 8), 120.0, Color("#5fd8c0"), 0.55 * a * wave)
		Dark.beam(on, global_position, global_position + Vector2(0, -90), 100.0, 130.0, Color("#5fd8c0"), 0.4 * a * wave, 0.0)


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _draw() -> void:
	draw_texture(PICTURE, Vector2(-64, -2))
	for i in 9:  # Damp air, coming up between the bars.
		var f := fposmod(_time * 0.16 + i * 0.37, 1.0)
		var at := Vector2(-44.0 + i * 11.0 + sin(_time * 0.7 + i) * 7.0, -f * 70.0)
		draw_rect(Rect2(at.round(), Vector2.ONE * (1.0 if i % 2 else 2.0)), Color(0.75, 1.0, 0.92, 0.4 * sin(f * PI)))
