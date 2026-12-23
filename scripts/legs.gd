class_name Legs
extends RefCounted
## Thin legs that really walk. A foot stays where it is until the body has moved too far from it,
## then it steps. Works on floors and on ceilings.

var stride := 8.0
var _feet: Array[Dictionary] = []


func _init(pairs: int, spread: float, step := 8.0) -> void:
	stride = step
	for i in pairs * 2:
		var f := (i / 2) / maxf(1.0, pairs - 1.0) * 2.0 - 1.0
		_feet.append({"x": f * spread + (1.5 if i % 2 else -1.5), "near": i % 2 == 1, "out": f, "p": Vector2.ZERO, "a": Vector2.ZERO, "b": Vector2.ZERO, "t": 1.0})


func plant(body: Vector2, ground_y: float) -> void:
	for f in _feet:
		f.p = Vector2(body.x + f.x * 1.9, ground_y)
		f.b = f.p
		f.t = 1.0


## up is -1 when standing on a floor and 1 when hanging from a ceiling.
func tick(dt: float, body: Vector2, speed: float, ground_y: float, up: float, holding := true) -> void:
	for i in _feet.size():
		var f := _feet[i]
		if not holding:  # In the air: curled and clawing.
			f.p = f.p.lerp(body + Vector2(f.x * 1.2 + f.out * 4.0, -up * 7.0 + sin(body.y * 0.3 + i) * 2.0), 1.0 - pow(0.001, dt * 2.5))
			f.b = f.p
			f.t = 1.0
			continue
		var home := Vector2(body.x + f.x * 1.9 + clampf(speed * 0.08, -9.0, 9.0), ground_y)
		if f.t >= 1.0:
			f.p.y = ground_y
			var other := _feet[(i + 2) % _feet.size()]
			if absf(f.p.x - home.x) > stride and (other.t >= 0.5 or absf(f.p.x - home.x) > stride * 2.2):
				f.a = f.p
				f.b = home + Vector2(signf(speed) * stride * 0.5, 0)
				f.t = 0.0
		else:
			f.t = minf(1.0, f.t + dt / clampf(9.0 / maxf(20.0, absf(speed)), 0.045, 0.16))
			f.p = f.a.lerp(f.b, f.t) + Vector2(0, up * sin(f.t * PI) * 5.0)


func draw(on: CanvasItem, origin: Vector2, body: Vector2, up: float, tall: float, color: Color, near: bool) -> void:
	for f in _feet:
		if f.near != near:
			continue
		var hip := body + Vector2(f.x * 0.55, 0) - origin
		var foot: Vector2 = f.p - origin
		var knee := hip.lerp(foot, 0.55) + Vector2(f.out * 6.0, up * tall)
		on.draw_line(hip, knee, color, 2.0)
		on.draw_line(knee, foot, color, 1.0)
		on.draw_rect(Rect2((knee - Vector2(0.5, 0.5)).round(), Vector2(2, 2)), color.lightened(0.18))
