class_name ReedsRoom
extends SwampRoom
## The reeds, the first walk. Adds the down of the cattails, places where the camera shows more than usual,
## and wires that sag from one mast to the next. Grass that nobody can see stands still, because there is a
## lot of it here.

## Where the camera looks a little further: from x, to x, above this height, and how far it moves.
const VIEWS := [
	[1226.0, 1372.0, 214.0, Vector2(104, 84)],  # The wide water.
	[1960.0, 2136.0, 190.0, Vector2(46, -14)],  # The top of the pumping block.
]
## The masts: where the wires hang on each, for the left and for the right arm.
const MASTS: Array[Vector2] = [Vector2(430, -72), Vector2(1500, -76), Vector2(2890, -146)]

var fluff := ReedsFluff.new()
var _view := Vector2.ZERO
var _wires := Node2D.new()
var _sleepy: Array[Node2D] = []
var _nap := 0.0


func _ready() -> void:
	add_child(fluff)
	_wires.z_index = -8
	_wires.draw.connect(_draw_wires)
	add_child(_wires)
	super()
	for g in get_tree().get_nodes_in_group("airy"):
		if g is Grass:
			_sleepy.append(g)
	_rest_grass()


func _wanted() -> Vector2:
	var at := super()
	return Vector2(clampf(at.x + _view.x, bounds.position.x + 320, bounds.end.x - 320),
			clampf(at.y + _view.y, bounds.position.y + 180, bounds.end.y - 180))


func _process(dt: float) -> void:
	var goal := Vector2.ZERO
	var at := duck.global_position
	for v: Array in VIEWS:
		if at.x > v[0] and at.x < v[1] and at.y < v[2] and (duck.on_floor or _view != Vector2.ZERO):
			goal = v[3]
	_view = _view.lerp(goal, 1.0 - exp(-dt * (0.9 if goal != Vector2.ZERO else 2.2)))
	super(dt)
	_nap -= dt
	if _nap < 0.0:
		_nap = 0.15
		_rest_grass()
	_wires.queue_redraw()


func _rest_grass() -> void:
	var left := _cam.x - 380.0
	for g in _sleepy:
		var seen: bool = g.position.x < left + 760.0 and g.position.x + g.width > left
		if g.visible != seen:
			g.visible = seen
			g.set_process(seen)


## Three wires on either side, from mast to mast, with a slow swing in them.
func _draw_wires() -> void:
	var left := camera.position.x - 330.0
	for i in MASTS.size() + 1:
		var a := MASTS[i - 1] if i > 0 else Vector2(-700, -90)
		var b := MASTS[i] if i < MASTS.size() else Vector2(3900, -60)
		if b.x < left or a.x > left + 660.0:
			continue
		for k in 3:
			var arm: float = [74.0, 88.0, 74.0][k]
			var from := a + Vector2(arm if i > 0 else 0.0, k * 41.0)
			var to := b + Vector2(-arm if i < MASTS.size() else 0.0, k * 41.0)
			var sag := 74.0 + 6.0 * k + 2.0 * sin(_shake_t * 0.5 + i + k)
			var last := Vector2.INF
			for s in 34:
				var x := left + s * 20.0
				var f := (x - from.x) / (to.x - from.x)
				if f < 0.0 or f > 1.0:
					last = Vector2.INF
					continue
				var p := Vector2(x, lerpf(from.y, to.y, f) + sag * 4.0 * f * (1.0 - f))
				if last != Vector2.INF:
					_wires.draw_line(last, p, Color("#2b4b50"), 1.0)
				last = p
