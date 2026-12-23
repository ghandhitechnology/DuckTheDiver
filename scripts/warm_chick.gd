class_name WarmChick
extends Node2D
## You, in the first minute of your life: wet, wobbly, and then a ball of fluff. Only the hatching uses it.
## Dry and standing still it looks exactly like the duckling in duck_body.gd, which takes over from it.
##
## Its position is between its feet. x is forwards when `facing` is 1. Everything it does is a goal for four
## points with a little weight, as in the real body, so it flops, trips and shakes without any drawn frames.

enum { RUMP, CHEST, HEAD, TAIL }

const PULL: Array[float] = [420.0, 480.0, 300.0, 200.0]
const DRAG: Array[float] = [19.0, 21.0, 13.0, 9.0]
const SKIN := DuckBody.SKIN
const SHADE := DuckBody.SHADE
const WET := Color("#c4bba8")
const WET_SHADE := Color("#877d6c")
const WARM := DuckBody.WARM
const WARM_FAR := DuckBody.WARM_FAR
const EYE := DuckBody.EYE

const POSES := {
	"stand": [Vector2(-1.8, -6.6), Vector2(0.0, -8.8), Vector2(1.6, -15.6), Vector2(-7.8, -9.2)],
	"weak": [Vector2(-2.0, -5.2), Vector2(0.0, -7.0), Vector2(1.6, -13.0), Vector2(-7.0, -5.0)],
	"up": [Vector2(-2.0, -6.4), Vector2(-0.4, -8.8), Vector2(0.6, -16.0), Vector2(-8.0, -8.0)],
	"low": [Vector2(-2.0, -5.0), Vector2(0.4, -6.8), Vector2(1.0, -12.0), Vector2(-7.6, -6.4)],
	"hat": [Vector2(-1.4, -6.2), Vector2(0.2, -8.2), Vector2(0.8, -12.6), Vector2(-6.4, -6.6)],  # With an umbrella on its head.
	"fallen": [Vector2(-1.6, -6.4), Vector2(3.0, -4.4), Vector2(9.6, -4.6), Vector2(-7.0, -10.4)],
	"sit": [Vector2(-2.4, -3.9), Vector2(-0.4, -6.4), Vector2(1.4, -12.8), Vector2(-8.0, -4.6)],
}

var facing := 1
var pose := "weak"
var wet := 1.0  ## 1 is just hatched, 0 is dry.
var fluff := 0.0  ## Above 0 every feather stands on end.
var look := 0.0  ## Where the head points.
var eyes := 1.0  ## How far open. 0 is shut.
var glance := 0.0  ## Where it looks without moving its head, -1 to 1.
var beak := 0.0  ## Seconds that the beak stays open.
var cap := false  ## Half an eggshell on its head.
var cap_tilt := 0.35
var walk := 0.0
var speed := 0.0
var shaking := 0.0  ## 1 while it shakes itself like a dog.
var tremble := 0.0
var legs_up := 0.0  ## Kicking the air.
var sway := 0.0  ## Not used to having legs yet.
var hidden_head := false  ## Under the umbrella.
var fine := 3.0  ## How close the picture is. Hair is never thinner than a pixel.

var _p: Array[Vector2] = []
var _v: Array[Vector2] = []
var _look := 0.0
var _time := 0.0
var _blink := 1.4


func _init() -> void:
	for i in 4:
		_p.append(POSES.weak[i])
		_v.append(Vector2.ZERO)


func head() -> Vector2:
	return _p[HEAD]


## Puts it into a pose without any swinging.
func settle(into: String) -> void:
	pose = into
	for i in 4:
		_p[i] = POSES[into][i]
		_v[i] = Vector2.ZERO


func kick(by: Vector2) -> void:
	for i in 4:
		_v[i] += by * (0.7 + 0.3 * i)


func blink() -> void:
	_blink = 0.0


func tick(dt: float) -> void:
	_time += dt
	beak -= dt
	_blink -= dt
	if _blink < -0.13:
		_blink = randf_range(1.3, 3.4)
	_look = lerp_angle(_look, look, 1.0 - pow(0.001, dt * 1.6))
	if absf(speed) > 2.0:
		walk += dt * absf(speed) * 0.26
	else:
		walk = lerpf(walk, roundf(walk / PI) * PI, minf(1.0, dt * 9.0))
	var goals: Array = POSES[pose]
	var bob := absf(sin(walk)) * minf(1.0, absf(speed) / 14.0)
	var breath := sin(_time * 3.0) * 0.35
	for i in 4:
		var g: Vector2 = goals[i]
		if pose != "fallen":
			g.y += breath * [0.0, 0.5, 1.0, 0.3][i] - bob * 1.1
			g.x += sin(_time * 2.3) * sway * [0.3, 0.6, 1.5, -0.5][i] + sin(walk) * minf(1.0, absf(speed) / 14.0) * [-0.5, 0.0, 0.9, -0.8][i]
			g.y += maxf(0.0, sin(_time * 1.55 + 1.0)) * sway * [0.5, 0.5, 0.9, 0.3][i]
		g.x += sin(_time * 48.0 + i * 1.4) * 3.0 * shaking * [0.7, 0.8, 1.25, 1.3][i] + sin(_time * 63.0 + i) * 0.4 * tremble
		_v[i] += ((g - _p[i]) * PULL[i] - _v[i] * DRAG[i]) * dt
		_p[i] += _v[i] * dt
	_p[HEAD] = _p[CHEST] + (_p[HEAD] - _p[CHEST]).limit_length(9.0)
	_p[RUMP] = _p[CHEST] + (_p[RUMP] - _p[CHEST]).limit_length(6.5)
	_p[TAIL] = _p[RUMP] + (_p[TAIL] - _p[RUMP]).limit_length(8.5)
	scale.x = facing
	queue_redraw()


# --------------------------------------------------------------------------- drawing

func _tri(root: Vector2, dir: Vector2, length: float, half: float, color: Color) -> void:
	var s := dir.orthogonal() * half
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2]),
			PackedVector2Array([root - s, root + dir * length, root + s]), PackedColorArray([color]))


## Hair around one round part of the body. Wet, it hangs in a few pointed locks. Dry, it is a soft edge.
func _hair(at: Vector2, r: float, seed_: int, color: Color, dark: Color, from := 0.0, to := TAU) -> void:
	var count := 9 if wet > 0.5 else 17
	for i in count:
		var f := (i + 0.5) / count
		var a := lerpf(from, to, f)
		var out := Vector2.from_angle(a)
		var luck := fposmod(sin(seed_ * 12.9 + i * 78.2) * 43758.5, 1.0)
		var long: float
		var dir: Vector2
		if wet > 0.5:
			dir = (out + Vector2(-0.35, 0.95)).normalized()  # It hangs down and back.
			long = 1.1 + 1.7 * luck
		else:
			dir = out.rotated((luck - 0.5) * 0.9 + sin(_time * 9.0 + i) * 0.06)
			long = 0.5 + (0.8 + 2.2 * luck) * fluff
		if long * fine < 1.2:
			continue
		var under := out.y > 0.45
		_tri(at + out * (r - 0.8), dir, long + 0.8, 0.75 if wet > 0.5 else 0.6 + 0.35 * fluff, dark if under else color)


func _draw() -> void:
	var skin := SKIN.lerp(WET, wet)
	var shade := SHADE.lerp(WET_SHADE, wet)
	var puff := 1.25 * fluff
	var thin := 1.0 - 0.2 * wet
	var r := 4.6 * thin + puff
	var c := 4.2 * thin + puff * 0.8
	var n := 3.6 * (1.0 - 0.3 * wet) + puff * 0.6
	var h := 5.5 * (1.0 - 0.1 * wet) + puff * 0.8
	var rump := _p[RUMP]
	var chest := _p[CHEST]
	var tail := _p[TAIL]
	var top := _p[HEAD]
	_leg(0, rump)
	_leg(1, rump)
	for pass_no in 2:  # The shadow first, then the same shape a little higher.
		var up := Vector2(0, -0.8) * pass_no
		var color: Color = [shade, skin][pass_no]
		DuckBody.limb(self, rump + up, 3.4 * thin + puff * 0.5, tail + up * 0.5, 1.0, color)
		DuckBody.limb(self, rump + up, r, chest + up, c, color)
		DuckBody.limb(self, chest + up, n, top, n, color)
	draw_circle(top, h, skin)
	if (wet > 0.05 or fluff > 0.03) and not hidden_head:
		_hair(rump, r, 3, skin, shade, 0.4, TAU - 0.6)
		_hair(chest, c, 5, skin, shade, -0.5, PI * 0.75)
		if not hidden_head:
			_hair(top, h, 7, skin, shade, PI * 0.62, PI * 2.12)
		_tri(tail, (tail - rump).normalized(), 1.6 + 1.2 * fluff, 0.9, skin)
	if wet > 0.3:  # Dark, wet partings.
		for i in 6:
			var a := rump.lerp(chest, i / 5.0) + Vector2(-1.6 + sin(i * 2.7) * 0.8, -2.6 + 0.5 * sin(i * 5.1))
			draw_line(a, a + Vector2(-0.9, 2.6 + sin(i * 3.3) * 0.7), Color(shade, 0.85 * wet), 0.5)
		for i in 4:
			var a := top + Vector2(-3.6 + i * 1.5, -3.2 - 0.9 * sin(i * 1.0 + 0.4))
			draw_line(a, a + Vector2(-1.0, 2.0), Color(shade, 0.8 * wet), 0.5)
	_wing(chest, skin, shade)
	if not hidden_head:
		_face(top)
	if cap:
		draw_set_transform(top + Vector2(-0.4, -3.0).rotated(cap_tilt), cap_tilt, Vector2(0.92, 0.92))
		WarmShell.half(self, true, Vector2(-0.5, -0.8))
		draw_set_transform(Vector2.ZERO)


## A plain stub, folded against its side. It sticks out while the duckling fights for balance.
func _wing(chest: Vector2, skin: Color, shade: Color) -> void:
	var out := clampf(sway * 0.5 + shaking + legs_up * 0.8, 0.0, 1.0)
	var flap := sin(_time * (26.0 if shaking + legs_up > 0.1 else 9.0)) * out
	var tip := chest + Vector2(-3.4 - 1.6 * out, 2.2 - 3.2 * out + flap * 2.0)
	DuckBody.limb(self, chest + Vector2(-0.4, 0.4), 1.8, tip + Vector2(0, 0.5), 1.0, shade)
	DuckBody.limb(self, chest + Vector2(-0.4, 0.0), 1.8, tip, 1.0, skin)


func _leg(side: int, rump: Vector2) -> void:
	var color := WARM_FAR if side == 0 else WARM
	var hip := rump + Vector2(0.4 + side * 2.0, 3.0)
	var ph := walk + side * PI
	var foot := Vector2(-2.4 + side * 3.6, -0.6)
	foot += Vector2(cos(ph) * minf(absf(speed) * 0.14, 2.6), -maxf(0.0, sin(ph)) * minf(absf(speed) * 0.16, 2.6))
	if pose == "weak" and absf(speed) < 2.0:  # Feet far apart, for safety.
		foot.x += -1.6 + side * 2.6
	elif pose == "sit":
		hip = rump + Vector2(1.0 + side, 2.4)
		foot = Vector2(3.6 + side * 2.4, -1.4 - side * 0.5)
	if legs_up > 0.0:
		var air := rump + Vector2(-4.4 - side * 1.8, -1.2 + side * 1.2) + Vector2.from_angle(_time * 17.0 + side * PI) * 1.5
		foot = foot.lerp(air, legs_up)
	var wide := maxf(1.0 / fine, 0.9)
	draw_line(hip, foot, color, wide)
	if pose == "sit" or legs_up > 0.5:  # You see the soles.
		for k in 3:
			draw_line(foot, foot + Vector2(1.6, 0).rotated(-1.2 + k * 0.55 - legs_up * 1.4), color, wide)
	else:
		var up := maxf(0.0, sin(ph)) * minf(1.0, absf(speed) / 14.0) * 0.5  # Toes up while it steps.
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-0.5, -0.6), foot + Vector2(1.2, -0.75), foot + Vector2(3.1, 0.35 - up * 2.0), foot + Vector2(2.9, 0.75 - up * 2.0), foot + Vector2(-0.6, 0.7)]), color)


func _face(top: Vector2) -> void:
	var ahead := Vector2.from_angle(_look)
	var down := Vector2(-ahead.y, ahead.x)
	var root := top + ahead * (4.4 - 0.5 * wet) + down * 1.6
	if beak > 0.0:
		var gape := minf(1.0, beak * 14.0)
		_wedge(root + down * 0.9, ahead.rotated(0.5 * gape), 1.0, 2.9, WARM_FAR)
		_wedge(root - down * 0.7, ahead.rotated(-0.32 * gape), 1.3, 3.8, WARM)
	else:
		_wedge(root, ahead, 1.5, 3.9, WARM)
		draw_line(root + down * 0.3, root + ahead * 3.6 + down * 0.3, Color(WARM_FAR, 0.8), 0.34)
	if wet > 0.4:  # What it opened the egg with. It is gone in a day.
		draw_rect(Rect2(root + ahead * 2.6 - down * 1.5 - Vector2(0.35, 0.35), Vector2(0.8, 0.8)), Color("#fff6df"))
	var eye := top + ahead * 2.1 - down * 0.4 + ahead * glance * 0.7
	var open := eyes if _blink > 0.0 else 0.0
	if open < 0.15:
		draw_line(eye + Vector2(-1.5, 0.4), eye + Vector2(0.0, 0.8), EYE, 0.67)
		draw_line(eye + Vector2(0.0, 0.8), eye + Vector2(1.5, 0.4), EYE, 0.67)
		return
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		var y := sin(a) * 1.75
		pts.append(eye + Vector2(cos(a) * 1.3, y * (1.0 if y > 0.0 else open)))
	draw_colored_polygon(pts, EYE)
	if open > 0.55:
		draw_rect(Rect2(eye + Vector2(-0.8, -1.1), Vector2(0.9, 0.9)), Color("#fffdf2"))
		draw_rect(Rect2(eye + Vector2(0.3, 0.5), Vector2(0.4, 0.4)), Color("#c9a77a"))


func _wedge(root: Vector2, dir: Vector2, half: float, length: float, color: Color) -> void:
	var s := dir.orthogonal() * half
	draw_colored_polygon(PackedVector2Array([root - s, root + dir * length - s * 0.35, root + dir * length + s * 0.35, root + s]), color)
