class_name ShopPaper
extends Litter
## Receipts, price tags and special offers. They lie on the floor and flutter up like birds.

const SHEETS: Array[Color] = [Color("#c9c6b8"), Color("#b3b1ab"), Color("#c8b98c"), Color("#9db2b4"), Color("#d8d3c2")]

var _rustle := 0.0


func _wake(i: int, push: Vector2) -> void:
	super(i, push * 0.8)
	if _rustle <= 0.0 and push.length() > 20.0:
		_rustle = 0.35
		Game.sfx_at("shop_paper", to_global(_p[i]), -14.0, 0.2)


func _process(dt: float) -> void:
	_rustle -= dt
	super(dt)


func _draw() -> void:
	for i in _p.size():
		var c := SHEETS[i % SHEETS.size()]
		var half := 3.5 if i % 3 else 2.2
		if _still[i]:
			draw_rect(Rect2((_p[i] + Vector2(-half, -1)).round(), Vector2(half * 2.0, 1)), c.darkened(0.16))
			if i % 4 == 0:  # A corner sticks up.
				draw_rect(Rect2((_p[i] + Vector2(half - 1.0, -2)).round(), Vector2(1, 1)), c)
			continue
		var turn := Vector2.from_angle(_a[i]) * half
		var flat := Vector2(0, half * 1.2 * cos(_a[i] * 1.7))
		var at := _p[i] + Vector2(0, -2)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
				PackedVector2Array([at - turn - flat, at + turn - flat, at + turn + flat + Vector2(0, 0.5), at - turn + flat + Vector2(0, 0.5)]),
				PackedColorArray([c.darkened(0.22 * absf(sin(_a[i] * 1.7)))]))
