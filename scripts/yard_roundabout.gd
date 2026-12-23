class_name YardRoundabout
extends Node2D
## The merry-go-round. An open umbrella pushes it like a sail, and every bloom and every hit gives it
## a shove. Once it is fast enough it takes the air above it along: leaves begin to circle, and then
## the air climbs. See yard_whirl.gd.
##
## Its position is on the ground, under the pole. Seen from the side, everything on it passes in
## front of you and then behind you. `depth` is above zero in front.

const R := 88.0
const EDGE := 80.0  ## Further out than this you can step off.
const INNER := 38.0
const TOP := 13.0  ## Height of the turning floor.
const LEAN := 0.17  ## The same as in tools/make_yard_art.py.
const FASTEST := 6.0  ## Turns are measured in radians a second.

# --- What makes it turn, and what stops it.
const SAIL := 0.96  ## An umbrella held open while you stand on it.
const SAIL_LIMIT := 3.9
const BESIDE := 0.42  ## The same, standing next to it.
const SAIL_REACH := 220.0  ## The push gets weaker up to this height above it.
const SHOVE := 0.52  ## One bloom.
const HIT := 0.34
const RUB := 0.06
const RUB_STILL := 0.04

# --- The air above it.
const LIFT_FROM := 1.0
const LIFT_FULL := 2.7

const DISC := preload("res://art/y_disc.png")
const HORSES := preload("res://art/y_horses.png")
const FRAMES := 15  ## In a quarter of a turn.

@export var column := Vector2(190, 640)  ## How wide and how high the air climbs.

var spin := 0.0  ## Above zero the front goes to the right.
var angle := 0.4
var ride := 0.0  ## Where on the circle the duck stands.
var ride_r := 40.0
var riding := false
var _was_x := 0.0
var whirl: YardWhirl
var _back := Node2D.new()
var _front := Node2D.new()
var _creak := 0.0
var _bob := 0.0
var _ribbon := 0.12  ## How far the ribbons fly out.
var _ribbon_vel := 0.0
var _depth := 0.0


func _ready() -> void:
	add_to_group("airy")
	add_to_group("hittable")
	for n: Array in [[_back, 2], [_front, 9]]:
		n[0].z_index = n[1]
		add_child(n[0])
	_back.draw.connect(_paint.bind(_back, false))
	_front.draw.connect(_paint.bind(_front, true))
	var body := StaticBody2D.new()
	add_child(body)
	var shape := CollisionPolygon2D.new()  # Worn earth all round it, so you can simply walk on.
	shape.polygon = [Vector2(-R - 20, 4), Vector2(-R - 2, -TOP), Vector2(R + 2, -TOP), Vector2(R + 20, 4)]
	body.add_child(shape)
	whirl = YardWhirl.new()
	whirl.size = column
	whirl.position = Vector2(-column.x * 0.5, -TOP - column.y)
	whirl.wind = Vector2(0, -300)
	add_child(whirl)
	whirl.strength = 0.0


# --------------------------------------------------------------------------- what pushes it

func shove(way: float, power: float) -> void:
	if absf(spin) < 0.25 and way != 0.0:
		spin += signf(way) * power
	else:  # Once it turns, everything helps. Pushing the far side is as good as pushing the near side.
		spin += signf(spin if spin != 0.0 else 1.0) * power
	spin = clampf(spin, -FASTEST, FASTEST)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := at - global_position
	if power < 0.3 or absf(d.x) > R + radius * 0.7 or d.y > 10.0 or d.y < -TOP - 50.0 - radius:
		return
	var near := clampf(1.2 - maxf(0.0, -d.y - 50.0) / (radius + 20.0), 0.3, 1.0)
	shove(dir.x if absf(dir.x) > 0.2 else -d.x, SHOVE * minf(power, 2.2) * near)
	_creak += 0.3


## Hits only count on the disc and the horses. Nothing here can be beaten.
func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	var rim := Vector2(clampf(b.x, global_position.x - R, global_position.x + R), global_position.y - TOP - 14.0)
	return rim if Game.seg_dist(rim, a, b) < r + 9.0 else Vector2.INF


func hit_circle(_at: Vector2, _r: float) -> Vector2:
	return Vector2.INF


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF


func take_hit(hit: Dictionary) -> void:
	shove(hit.dir.x, HIT * clampf(hit.power, 0.5, 1.6))
	Game.sfx_at("clank", global_position + Vector2(0, -20), -17.0, 0.1, 1.5)
	Game.fx.sparks(hit.at, hit.dir, 3, Color("#d8c9a4"))


## An open umbrella catches the draught between the houses, and leans on whatever it is next to.
func _sail(duck: Duckling, dt: float) -> void:
	if not duck.umbrella.is_shield():
		return
	var d := duck.global_position - global_position
	var high := -d.y - TOP
	if absf(d.x) > R + 44.0 or high > SAIL_REACH or high < -TOP - 6.0:
		return
	var push := SAIL if absf(d.x) < R + 4.0 else BESIDE
	push *= duck.umbrella.area() * (1.0 - maxf(0.0, high) / SAIL_REACH)
	push += absf(duck.velocity.x) * 0.004 * float(not duck.is_on_floor())  # Gliding past.
	var room := 1.0 - absf(spin) / SAIL_LIMIT
	if room > 0.0:
		shove(duck.aim_dir().x if absf(duck.aim_dir().x) > 0.2 else float(duck.facing), push * minf(1.0, room * 2.2) * dt)


# --------------------------------------------------------------------------- turning

func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	if absf(duck.global_position.x - global_position.x) < 900.0:
		_sail(duck, dt)
	spin -= spin * RUB * dt
	spin = move_toward(spin, 0.0, RUB_STILL * dt)
	angle = fposmod(angle + spin * dt, TAU)
	whirl.strength = move_toward(whirl.strength, smoothstep(LIFT_FROM, LIFT_FULL, absf(spin)), dt * 1.2)
	whirl.spin = spin
	_carry(duck, dt)
	var out := clampf(spin * spin * 0.085, 0.0, 1.15) + 0.1
	_ribbon_vel += ((out - _ribbon) * 26.0 - _ribbon_vel * 3.2) * dt
	_ribbon += _ribbon_vel * dt
	_creak -= absf(spin) * dt
	if _creak <= 0.0 and absf(spin) > 0.12:  # Every eighth of a turn.
		_creak = TAU / 8.0
		var fast := absf(spin) / FASTEST
		Game.sfx_at("yard_creak", global_position + Vector2(0, -20), -17.0 + 6.0 * fast, 0.07, 0.62 + 1.0 * fast)


## The floor takes the duck round with it. You can walk on it all the same.
func _carry(duck: Duckling, dt: float) -> void:
	var d := duck.global_position - global_position
	var on := duck.is_on_floor() and absf(d.x) <= EDGE and absf(d.y + TOP) < 3.0 and duck.state != Duckling.S.DASH
	if on and not riding:  # You always get on at the front.
		ride_r = clampf(absf(d.x), INNER, EDGE)
		ride = -acos(clampf(d.x / ride_r, -1.0, 1.0))
		if absf(duck._fall_speed) > 200.0:
			_bob = 1.0
	riding = on
	if not on:
		_depth = move_toward(_depth, 0.0, dt * 200.0)
		return
	var x := d.x
	if absf(x - ride_r * cos(ride)) > 0.05:  # It walked.
		ride_r = clampf(absf(x), INNER, EDGE)
		var side := signf(sin(ride)) if absf(sin(ride)) > 0.001 else -1.0
		ride = side * acos(clampf(x / ride_r, -1.0, 1.0))
	elif duck.ix == 0.0:  # Standing still it leans inwards, or it would be flung off one day.
		ride_r = move_toward(ride_r, minf(ride_r, 56.0), 16.0 * dt * minf(2.0, absf(spin)))
	# While it walks, its feet decide. Else nobody could ever get off a fast one.
	ride = wrapf(ride + spin * dt * (1.0 if duck.ix == 0.0 else 0.14), -PI, PI)
	var to := ride_r * cos(ride)
	if absf(to - x) > 0.001:
		YardThing.carry(duck, Vector2(to - x, 0))
	_depth = -sin(ride) * ride_r


func _process(dt: float) -> void:
	_bob = move_toward(_bob, 0.0, dt * 3.0)
	var duck := Game.player
	if duck and absf(duck.global_position.x - global_position.x) < 560.0:
		_back.queue_redraw()
		_front.queue_redraw()


# --------------------------------------------------------------------------- looks

func _at(a: float, r: float, high: float) -> Vector2:
	return Vector2(cos(a) * r, -TOP - high - sin(a) * r * LEAN)


## Draws whatever is behind the duck, or whatever is in front of it.
func _paint(on: Node2D, front: bool) -> void:
	if not front:
		var k := int(angle / (PI * 0.5) * FRAMES) % FRAMES
		on.draw_texture_rect_region(DISC, Rect2(-91, -TOP - 17, 182, 44), Rect2(0, k * 44, 182, 44))
	var things: Array[Vector2] = []  # How near, and which one.
	for i in 4:
		things.append(Vector2(-sin(angle + i * PI * 0.5) * 66.0, i))
		things.append(Vector2(-sin(angle + (i + 0.5) * PI * 0.5) * 78.0, 4 + i))
	things.append(Vector2(0, 8))
	things.sort_custom(func(a, b): return a.x < b.x)
	for t in things:
		if (t.x > _depth) != front:
			continue
		var i := int(t.y)
		if i < 4:
			_horse(on, i)
		elif i < 8:
			_handle(on, angle + (i - 4 + 0.5) * PI * 0.5)
		else:
			_pole(on)


func _horse(on: Node2D, i: int) -> void:
	var a := angle + i * PI * 0.5
	var at := _at(a, 66.0, 0.0)
	at.y -= sin(angle * 2.0 + i * 1.7) * 1.6  # It rocks on its spring.
	var yaw := int(roundf(fposmod(-a - PI * 0.5, TAU) / TAU * 32.0)) % 32
	var shade := 0.74 + 0.26 * smoothstep(1.0, -0.6, sin(a))
	on.draw_texture_rect_region(HORSES, Rect2((at + Vector2(-24, -50)).round(), Vector2(48, 56)), Rect2(yaw * 48, i * 56, 48, 56), Color(shade, shade, shade * 1.04))


func _handle(on: Node2D, a: float) -> void:
	var pts := PackedVector2Array([_at(a, 82.0, 0.0), _at(a, 83.0, 22.0), _at(a, 78.0, 31.0), _at(a, 66.0, 35.0), _at(a, 8.0, 37.0)])
	var lit := smoothstep(1.0, -1.0, sin(a))
	on.draw_polyline(pts, Color("#1d2733"), 4.0)
	on.draw_polyline(pts, Color("#495968").lerp(Color("#91a1aa"), lit), 2.0)
	for k in 2:  # Where the hands have been, the paint is gone.
		on.draw_line(pts[k + 2], pts[k + 2].lerp(pts[k + 3], 0.5), Color("#b58253").lerp(Color("#d6ac79"), lit), 2.0)


func _pole(on: Node2D) -> void:
	on.draw_rect(Rect2(-4, -96, 8, 96 - TOP), Color("#1d2733"))
	on.draw_rect(Rect2(-3, -96, 6, 96 - TOP), Color("#406874"))
	on.draw_rect(Rect2(1, -96, 2, 96 - TOP), Color("#82aaaa"))
	for y in range(-90, -20, 14):
		on.draw_rect(Rect2(-3, y, 6, 4), Color("#925f3e"))
	on.draw_circle(Vector2(0, -98), 6.0, Color("#6a4f2a"))
	on.draw_circle(Vector2(0.5, -98.5), 5.0, Color("#b8944f"))
	on.draw_circle(Vector2(2, -100), 2.0, Color("#ead7a2"))
	for i in 7:  # Ribbons that were tied on for some birthday.
		var a := angle * 1.0 + i * TAU / 7.0
		var last := _at(a, 4.0, 80.0)
		var c: Color = [Color("#b8944f"), Color("#5b8890"), Color("#957f7c"), Color("#95a69a")][i % 4]
		for k in range(1, 7):
			var f := k / 6.0
			var r := 4.0 + sin(_ribbon * (0.6 + 0.6 * f)) * 34.0 * f
			var lag := a - spin * 0.09 * f * f - 0.1 * sin(angle * 3.0 + k)
			var p := _at(lag, r, 80.0 - cos(_ribbon * (0.6 + 0.6 * f)) * 34.0 * f)
			on.draw_line(last, p, c.darkened(0.3 if sin(a) > 0.0 else 0.0), 2.0 if k < 5 else 1.0)
			last = p
