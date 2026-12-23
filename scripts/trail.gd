class_name Trail
extends Node2D
## The ribbon a swing leaves in the air. It follows the real path of the umbrella, so linked
## swings draw one unbroken line.

const LIFE := 0.13
const COLORS: Array[Color] = [Color("#fffdf2"), Color("#fff0c4"), Color("#ffc489"), Color("#f0785c", 0.75), Color("#c23838", 0.45)]

var _cuts: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 7
	add_to_group("lights")


func shine(on: Node2D, _seen: Rect2) -> void:
	for i in range(0, _cuts.size(), 3):
		var c := _cuts[i]
		Dark.glow(on, c.b, 34.0, Color("#ffdf9e"), 0.4 * c.t / c.life)


## Adds the umbrella's position this step. heat from 0 to 1 makes the ribbon last longer.
func add(inner: Vector2, outer: Vector2, heat: float) -> void:
	var life := LIFE * (1.0 + heat * 0.9)
	_cuts.append({"a": inner, "b": outer, "t": life, "life": life, "joined": true})


## Starts a new ribbon instead of stretching the old one across the screen.
func cut() -> void:
	if not _cuts.is_empty():
		_cuts[-1].joined = false


func _process(dt: float) -> void:
	for c in _cuts:
		c.t -= dt
	while not _cuts.is_empty() and _cuts[0].t <= 0.0:
		_cuts.pop_front()
	queue_redraw()


func _draw() -> void:
	for i in _cuts.size() - 1:
		var p := _cuts[i]
		var q := _cuts[i + 1]
		if not p.joined:
			continue
		var old: float = 1.0 - clampf(p.t / p.life, 0.0, 1.0)
		var young: float = 1.0 - clampf(q.t / q.life, 0.0, 1.0)
		# It is widest at the umbrella and thins out towards the edge as it fades.
		var p_in: Vector2 = p.a.lerp(p.b, pow(old, 0.65))
		var q_in: Vector2 = q.a.lerp(q.b, pow(young, 0.65))
		var color := COLORS[clampi(int(old * COLORS.size()), 0, COLORS.size() - 1)]
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
				PackedVector2Array([p_in, p.b, q.b, q_in]), PackedColorArray([color]))
