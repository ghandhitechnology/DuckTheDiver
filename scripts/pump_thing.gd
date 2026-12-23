class_name PumpThing
extends Node2D
## The furniture of the pump house: the desk with its dials, a stool, the tool cupboard, the iron bridges, and
## the two lamps that still get a little power. Its position is on the floor, at its left side.

@export_enum("desk", "stool", "cupboard", "bridge", "lamp", "bulb", "alarm") var kind := "desk"
@export var width := 120.0  ## Of a bridge.

const DESK := preload("res://art/pump_desk.png")
const BOARD := preload("res://art/pump_board.png")
const STOOL := preload("res://art/pump_stool.png")
const CUPBOARD := preload("res://art/pump_cupboard.png")
const GLOW := preload("res://art/glow.png")
const DIALS: Array[Vector2] = [Vector2(16, 17), Vector2(40, 17), Vector2(64, 17)]
const IRON: Array[Color] = [Color("#0e1a1e"), Color("#20353a"), Color("#304b4e"), Color("#476664"), Color("#69877f"), Color("#9bb3a0")]

var _needle: Array[float] = [0.2, 0.5, 0.1]
var _vel: Array[float] = [0.0, 0.0, 0.0]
var _time := randf() * 9.0
var _bright := 1.0


func _ready() -> void:
	z_index = {"cupboard": -6, "bridge": -4, "lamp": 3, "bulb": 3, "alarm": -4}.get(kind, -5)
	match kind:
		"desk":
			add_child(YardThing.ledge(Rect2(0, -62, 150, 6)))
			add_child(YardThing.ledge(Rect2(12, -96, 116, 6)))
		"stool": add_child(YardThing.ledge(Rect2(0, -30, 34, 6)))
		"cupboard": add_child(YardThing.ledge(Rect2(12, -118, 80, 6)))
		"bridge": add_child(YardThing.ledge(Rect2(0, 0, width, 6)))
		"lamp", "bulb", "alarm": add_to_group("lights")


func _room() -> PumpRoom:
	return get_tree().current_scene as PumpRoom


func _process(dt: float) -> void:
	_time += dt
	var room := _room()
	if room == null:
		return
	match kind:
		"desk":  # Needles jump with every beat, and lie on their stops while the siren sounds.
			for i in 3:
				var goal: float = [0.3, 0.12, 0.62][i] + [0.34, 0.1, 0.2][i] * room.beat + 0.5 * room.trembling + 0.02 * sin(_time * 21.0 + i * 2.0)
				_vel[i] += ((goal - _needle[i]) * 190.0 - _vel[i] * 9.0) * minf(dt, 0.03)
				_needle[i] = clampf(_needle[i] + _vel[i] * minf(dt, 0.03), 0.0, 1.0)
			queue_redraw()
		"lamp", "bulb":
			_bright = 0.74 + 0.26 * room.beat + 0.05 * sin(_time * 17.0) - 0.34 * room.trembling * (0.5 + 0.5 * sin(_time * 13.0) * sin(_time * 5.1))
			queue_redraw()
		"alarm": queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	if not seen.grow(160.0).has_point(global_position):
		return
	match kind:
		"lamp":
			var at := global_position + Vector2(16, -26)
			Dark.glow(on, at + Vector2(6, 12), 104.0, Color("#ffc074"), 0.85 * _bright)
			Dark.glow(on, at + Vector2(2, 4), 24.0, Color("#ffe6b4"), 0.9 * _bright)
		"bulb":
			Dark.glow(on, global_position + Vector2(0, 14), 170.0, Color("#ffb868"), 0.7 * _bright)
			Dark.glow(on, global_position + Vector2(0, 4), 20.0, Color("#ffe6b4"), 1.0 * _bright)
		"alarm":
			var much := _alarm()
			if much > 0.01:
				Dark.glow(on, global_position, 190.0, Color("#ff4a2c"), 0.85 * much)


## Slow, like the lamps on the chimneys.
func _alarm() -> float:
	var room := _room()
	return room.alarm_now() * pow(0.5 + 0.5 * sin(room._shake_t * 3.4), 1.5) if room else 0.0


func _draw() -> void:
	match kind:
		"desk":
			draw_texture(DESK, Vector2(0, -62))
			draw_texture(BOARD, Vector2(12, -96))
			for i in 3:
				var c := Vector2(12, -96) + DIALS[i]
				for k in 5:
					var d := Vector2.from_angle(PI * (0.85 + 1.3 * k / 4.0))
					draw_rect(Rect2((c + d * 6.0).round(), Vector2.ONE), Color("#38505e"))
				draw_line(c, c + Vector2.from_angle(PI * (0.85 + 1.3 * _needle[i])) * 5.5, Color("#1a1210"), 1.0)
				draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Color("#1a1210"))
			var room := _room()
			var live := room.beat if room else 0.0
			for k in 4:  # One lamp still lives.
				var at := Vector2(94 + k * 8, -85)
				draw_rect(Rect2(at, Vector2(4, 3)), Color("#e08a3c").lerp(Color("#ffe0a0"), live) if k == 1 else Color("#1f2f2c"))
		"stool": draw_texture(STOOL, Vector2(0, -30))
		"cupboard": draw_texture(CUPBOARD, Vector2(0, -118))
		"bridge": _bridge()
		"lamp":  # Its neck is bent down to the paper on the desk.
			draw_rect(Rect2(-6, -3, 12, 3), IRON[1])
			draw_rect(Rect2(-6, -3, 12, 1), IRON[4])
			var last := Vector2(0, -3)
			for i in 7:
				var p := Vector2(16.0 * pow((i + 1) / 7.0, 2.0), -3.0 - 28.0 * sin((i + 1) / 7.0 * PI * 0.56))
				draw_line(last, p, IRON[3], 2.0)
				last = p
			draw_colored_polygon(PackedVector2Array([last + Vector2(-5, -1), last + Vector2(4, -3), last + Vector2(10, 5), last + Vector2(-5, 8)]), Color("#4d7163"))
			draw_line(last + Vector2(-5, -1), last + Vector2(4, -3), Color("#97af95"), 1.0)
			draw_line(last + Vector2(-4, 8), last + Vector2(9, 6), Color("#ffe6b0"), 2.0)
			draw_texture_rect(GLOW, Rect2(last + Vector2(-16, -8), Vector2(38, 34)), false, Color(1.0, 0.76, 0.42, 0.5 * _bright))
		"bulb":
			draw_line(Vector2(0, -40), Vector2.ZERO, IRON[0], 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, 3), Vector2(-3, -4), Vector2(3, -4), Vector2(10, 3)]), Color("#37574d"))
			draw_line(Vector2(-10, 3), Vector2(10, 3), Color("#6c8d7a"), 1.0)
			draw_rect(Rect2(-2, 4, 4, 4), Color("#ffeabc"))
			draw_texture_rect(GLOW, Rect2(-22, -16, 44, 44), false, Color(1.0, 0.72, 0.38, 0.55 * _bright))
		"alarm":
			var much := _alarm()
			draw_rect(Rect2(-6, 2, 12, 4), IRON[1])
			draw_rect(Rect2(-4, -6, 8, 8), Color("#4a1a16").lerp(Color("#ff5a3c"), much))
			draw_rect(Rect2(-3, -5, 2, 5), Color("#8a4438").lerp(Color("#ffc0a0"), much))
			for x in [-5, 0, 4]:
				draw_rect(Rect2(x, -7, 1, 9), IRON[3])
			if much > 0.02:
				draw_texture_rect(GLOW, Rect2(-24, -26, 48, 48), false, Color(1.0, 0.28, 0.16, 0.8 * much))


## A grating that hangs from the roof on rods.
func _bridge() -> void:
	for x: float in [6.0, width - 8.0]:
		draw_rect(Rect2(x, -global_position.y - 30.0, 2, global_position.y + 30.0), IRON[1])
		draw_rect(Rect2(x, -global_position.y - 30.0, 1, global_position.y + 30.0), IRON[3])
	draw_rect(Rect2(0, 0, width, 7), IRON[0])
	draw_rect(Rect2(0, 0, width, 1), IRON[5])
	draw_rect(Rect2(0, 1, width, 1), IRON[3])
	for i in int(width / 6.0):
		draw_rect(Rect2(2 + i * 6, 3, 4, 3), IRON[2])
	draw_rect(Rect2(0, 6, width, 1), IRON[1])
