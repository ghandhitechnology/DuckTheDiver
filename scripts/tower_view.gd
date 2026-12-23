class_name TowerView
extends Node2D
## Everything you see from the top of the watchtower. Backdrop puts it over its own layers there.
##
## Down at the foot it is not there at all. The tower stands in a bank of mist, and while the mist hides
## everything, this takes the place of the swamp's usual background. From above, the mist is a sea that
## reaches to the horizon. Step out on the roof, `open` rises from 0 to 1, and the whole world of the game
## lies there: the plant, the swamp, the greenhouse, the village, the city, the mountains and the sea.

const SKY := preload("res://art/bg_sky.png")
const GLOW := preload("res://art/glow.png")
const FAR := preload("res://art/tower_view_far.png")
## Painting, how much it slides sideways, where it begins below the horizon, and how much of the painting is above that.
const SHEETS := [
	[preload("res://art/tower_view_plain.png"), 0.05, 0.0, 84.0],
	[preload("res://art/tower_view_swamp.png"), 0.1, 24.0, 26.0],
	[preload("res://art/tower_view_near.png"), 0.18, 66.0, 30.0],
]
const START := -60.0  ## The paintings are wider than the screen.
const MIDDLE := 180.0  ## Where the camera has them in the middle.
const LOW := Vector2(-690, -290)  ## The bank of mist: its top and its bottom, in the world.
const HORIZON := Vector2(240, 196)  ## Before and after it opens.
const LIT_ROOM := Vector2(645, 58)  ## In the paintings: the one window in the city, the light in the greenhouse,
const GREENHOUSE := Vector2(234, 67)
const CHIMNEYS: Array[Vector2] = [Vector2(191, 19), Vector2(201, 31), Vector2(75, 39)]  ## and what still smokes.
const INK := Color("#2b4348")

var shown := 0.0  ## 0 below the mist, 1 above it.
var open := 0.0
var smog := 0.0
var flock := -1.0  ## Seconds since it came into view, or below zero.

var _time := 0.0
var _corner := Vector2.ZERO
var _sheets: Array[Node2D] = []
var _sky := Node2D.new()
var _mist := ColorRect.new()
var _paint := ShaderMaterial.new()
var _birds: Array[Dictionary] = []
var _twinkle: Array[Vector3] = []


func _ready() -> void:
	add_child(_sky)
	_sky.draw.connect(_draw_sky)
	for i in SHEETS.size():
		var n := Node2D.new()
		n.draw.connect(_draw_sheet.bind(i, n))
		add_child(n)
		_sheets.append(n)
	_paint.shader = preload("res://shaders/tower_mist.gdshader")
	_paint.set_shader_parameter("noise", preload("res://art/noise.png"))
	_mist.material = _paint
	_mist.size = Vector2(640, 360)
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mist)
	for i in 42:  # Two long arms behind a leader. One place near the end is empty.
		if i == 36:
			continue
		var side := -1.0 if i % 2 else 1.0
		var row := (i + 1) / 2
		var bow := sin(row * 0.21) * 2.6  # No arm is as straight as a ruler.
		_birds.append({"at": Vector2(-row * 3.5 + randf_range(-0.8, 0.8), (row * 1.25 + bow) * side + randf_range(-0.7, 0.7) + (row * 0.35 if side > 0.0 else 0.0)), "w": randf() * TAU, "f": randf_range(6.4, 7.6)})
	for i in 34:
		_twinkle.append(Vector3(randf_range(-1, 1), randf(), randf() * TAU))


func horizon() -> float:
	return lerpf(HORIZON.x, HORIZON.y, smoothstep(0.0, 1.0, open))


func follow(corner: Vector2, dt: float) -> void:
	_time += dt
	_corner = corner
	var middle := corner.y + 180.0
	shown = 1.0 if middle < (LOW.x + LOW.y) * 0.5 else 0.0  # Nobody sees the change: the mist is thickest there.
	if flock >= 0.0:
		flock += dt
		if flock > 40.0:
			flock = -1.0
	_sky.visible = shown > 0.0
	for n in _sheets:
		n.visible = shown > 0.0
		n.queue_redraw()
	_sky.queue_redraw()
	_mist.visible = middle < LOW.y + 260.0
	_paint.set_shader_parameter("top", LOW.x - corner.y)
	_paint.set_shader_parameter("bottom", LOW.y - corner.y)
	_paint.set_shader_parameter("horizon", horizon())
	_paint.set_shader_parameter("sea", shown)
	_paint.set_shader_parameter("open", smoothstep(0.0, 1.0, open))
	_paint.set_shader_parameter("smog", smog * shown)
	_paint.set_shader_parameter("slide", corner.x)


func _x(speed: float) -> float:
	return roundf(START - (_corner.x - MIDDLE) * speed)


## Where a sheet's painting starts. Before it opens, everything is pushed together at the horizon.
func _y(i: int) -> float:
	var s: Array = SHEETS[i]
	return roundf(horizon() + s[2] * lerpf(0.42, 1.0, smoothstep(0.0, 1.0, open)) - s[3])


func _draw_sky() -> void:
	var up := roundf(horizon() - 242.0)
	_sky.draw_texture(SKY, Vector2(0, up))
	_sky.draw_rect(Rect2(0, 360.0 + up, 640, 80), Color("#c9a274"))
	for i in 26:  # The first stars.
		var p := Vector2(fposmod(i * 137.7, 640.0), fposmod(i * 41.3, 92.0))
		_sky.draw_rect(Rect2(p.round(), Vector2.ONE), Color(1.0, 0.96, 0.82, (0.25 + 0.3 * absf(sin(_time * 0.8 + i * 1.7))) * open * (1.0 - p.y / 100.0)))
	_sky.draw_texture(FAR, Vector2(_x(0.02), roundf(horizon()) - 96.0))
	_draw_flock()


func _draw_flock() -> void:
	if flock < 0.0:
		return
	var lead := Vector2(286.0 + flock * 21.0, horizon() - 42.0 - flock * 0.9 + sin(flock * 0.4) * 2.0)
	var here := smoothstep(0.0, 5.0, flock)
	for b in _birds:
		var p: Vector2 = lead + b.at + Vector2(sin(_time * 0.7 + b.w) * 0.8, cos(_time * 0.9 + b.w) * 0.6)
		var a := here * smoothstep(652.0, 610.0, p.x)
		if a <= 0.0:
			continue
		var up: float = sin(_time * b.f + b.w)
		p = p.round()
		var c := Color(INK, a)
		_sky.draw_rect(Rect2(p, Vector2(2, 1)), c)
		_sky.draw_rect(Rect2(p + Vector2(0, -1.0 if up > 0.0 else 1.0), Vector2.ONE), c)


func _draw_sheet(i: int, n: Node2D) -> void:
	var s: Array = SHEETS[i]
	var at := Vector2(_x(s[1]), _y(i))
	if i == 0:
		_draw_smoke(n, at)
	n.draw_texture(s[0], at)
	n.draw_rect(Rect2(0, at.y + s[0].get_height(), 640, 200), [Color("#6f7a62"), Color("#22444a"), Color("#0f252c")][i])
	match i:
		0:
			if fmod(_time, 2.4) < 1.2:
				for c in CHIMNEYS:
					n.draw_rect(Rect2(at + c - Vector2(0, 7), Vector2(2, 1)), Color("#ff5a3c"))
					n.draw_texture_rect(GLOW, Rect2(at + c - Vector2(6, 13), Vector2(14, 14)), false, Color(1, 0.3, 0.15, 0.4))
			_light(n, at + LIT_ROOM, 11.0, 0.8)
		1:
			_light(n, at + GREENHOUSE, 17.0, 1.0)
			_draw_glitter(n, at)


## Somebody is still at home there. Or a lamp is.
func _light(n: Node2D, p: Vector2, r: float, power: float) -> void:
	var beat := 0.86 + 0.14 * sin(_time * 7.0 + p.x) * sin(_time * 2.6)
	n.draw_texture_rect(GLOW, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.7, 0.32, 0.8 * beat * power))
	n.draw_rect(Rect2(p, Vector2(2, 2)), Color(1.0, 0.86, 0.5, power))


## The smoke of the plant leans with the wind, all the way out of the picture.
func _draw_smoke(n: Node2D, at: Vector2) -> void:
	for tone in 2:
		for i in 54:
			var c := CHIMNEYS[i % 3]
			var f := fposmod(i / 54.0 + _time * 0.011, 1.0)
			var p := at + c + Vector2(-f * 150.0, -6.0 - sqrt(f) * 40.0 + sin(i * 3.1 + _time * 0.2) * 5.0 * f)
			var r := (1.6 + f * 11.0) * minf(1.0, f * 14.0) * smoothstep(1.0, 0.5, f) - tone * (0.8 + f * 1.6)
			if r > 0.6:
				n.draw_circle((p + Vector2(1, -1) * tone * r * 0.2).round(), roundf(r), Color("#6b8881") if tone == 0 else Color("#8ba094"))


## Water that catches the light for a moment.
func _draw_glitter(n: Node2D, at: Vector2) -> void:
	for t in _twinkle:
		var on := sin(_time * 1.6 + t.z)
		if on > 0.55:
			var y := 30.0 + t.y * 118.0
			var p := Vector2(at.x + 512.0 + t.x * (9.0 + y * 0.3), at.y + y).round()
			n.draw_rect(Rect2(p, Vector2(2.0 + t.y * 3.0, 1)), Color(1.0, 0.97, 0.84, (on - 0.55) * 2.0 * open))
