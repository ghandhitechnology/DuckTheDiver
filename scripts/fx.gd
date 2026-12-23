class_name Fx
extends Node2D
## Every short-lived visual: blows, sparks, smoke, water, feathers, trails and what the finishing move
## does to the whole screen. Anything in the game may call these. Reach it as Game.fx.
##
## Which one to use:
##   blow(at, dir, power)        something was hit. power 0 is a scratch, 1 a heavy hit, more is huge
##   parry(at), slip(at, from)   the two perfect answers
##   finish_stab, finish_burst   the two halves of the finishing move. Call them from the boss's take_hit
##   silhouettes(seconds)        only black shapes on one flat colour, for the greatest moments
##   warn(at)                    a strike is coming. Always drawn on top of the weather
##   swoosh(...)                 a trail that follows a beak, a claw or a tail while it moves
##   blade(...)                  a crescent of air thrown by a wing or a tail
##   landing(at, size, wet)      something heavy comes down: walls of water, or dust and cracked ground
##   thud, clink                 the same for a boss you should pity: dull on fur, bright on iron
##   skid(at, way, power, wet)   something heavy pushes off or slides to a stop
##   shock, bend                 push the picture itself outwards from a point, or away from a line
##   glow, rays, ring, smoke, dust, embers, ink, chips, sparks, feathers, drops, plume ...
##
## Everything is one picture (art/fx_sheet.png) in three layers: behind the fighters, light that is added
## to whatever is behind them, and in front of them. Each layer is a single draw call, however much is going on, and what
## fades falls apart in whole pixels (shaders/fx.gdshader).

const LIMIT := 620
const MAX_WAVES := 4
const MAX_CUTS := 5
const SHEET := preload("res://art/fx_sheet.png")
const SHEET_SIZE := Vector2(512, 1024)
const MATTER := preload("res://shaders/fx.gdshader")
const INK := Color("#101c2a")
const HOT := Color("#fffbe8")
const WARM := Color("#ffcf7a")
const FLAT := Color("#c4a67e")
const WATER := Color("#c4dfd6")

enum B { PUFF, SMOKE, FEATHER, LEAF, STREAK, SPARK, MOTE, EMBER, DROP, CHIP, SCRAP }

## Shockwaves bend the whole picture. The room hands them to the screen shader.
var waves: Array[Dictionary] = []
## Lines along which the whole picture is cut and pushed apart.
var cuts: Array[Dictionary] = []
## A line that pushes the air away to both sides: from, to, power, seconds left.
var bent := {}
## A disc of negative colours: where, how wide, seconds left.
var negative := {}
## While this runs, everything behind the fighters is one flat colour and the boss should be one flat shape.
var flat_left := 0.0
var flat_color := FLAT

## The stage of a boss fight, if there is one. It brings weather that all of this reacts to.
var stage: BossStage
## The sky while the plant's siren sounds. Its wind moves the same things.
var siren: SirenSky
## Smoke and water take on the light of the place.
var tint := Color.WHITE

## Effects have dice of their own, so that how a fight looks never changes how it goes.
var luck := RandomNumberGenerator.new()

# What flies about: one entry in every list for each bit.
var _n := 0
var _kind := PackedInt32Array()
var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _t := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _drag := PackedFloat32Array()
var _weight := PackedFloat32Array()
var _turn := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _color := PackedColorArray()

var _shapes: Array[Dictionary] = []
var _swooshes: Array[Swoosh] = []
var _behind: Batch
var _before: Batch
var _light: Batch
var _ground := INF
var _last_flash := -9.0


## A pile of four-cornered pieces of the sheet that are drawn together.
class Batch:
	const MOST := 1400
	static var order := PackedInt32Array()
	var node: Node2D
	var n := 0
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()

	func _init(on: Node2D) -> void:
		node = on
		pts.resize(MOST * 4)
		uvs.resize(MOST * 4)
		cols.resize(MOST * 4)
		if order.is_empty():
			order.resize(MOST * 6)
			for i in MOST:
				var k := i * 6
				var v := i * 4
				order[k] = v
				order[k + 1] = v + 1
				order[k + 2] = v + 2
				order[k + 3] = v
				order[k + 4] = v + 2
				order[k + 5] = v + 3
		node.draw.connect(flush)

	## Four corners in one colour, in the order you would walk around them.
	func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
		if n >= MOST:
			return
		var i := n * 4
		n += 1
		pts[i] = a
		pts[i + 1] = b
		pts[i + 2] = c
		pts[i + 3] = d
		for k in range(i, i + 4):
			uvs[k] = Vector2(0.992, 0.496)  # A white corner of the sheet.
			cols[k] = color

	## A piece of the sheet, in pixels, with its middle at `at`.
	func sprite(at: Vector2, from: Vector2, size: Vector2, color: Color, flip := false) -> void:
		if n >= MOST:
			return
		var i := n * 4
		n += 1
		var o := (at - size * 0.5).round()
		pts[i] = o
		pts[i + 1] = Vector2(o.x + size.x, o.y)
		pts[i + 2] = o + size
		pts[i + 3] = Vector2(o.x, o.y + size.y)
		var u := from / SHEET_SIZE
		var w := (from + size) / SHEET_SIZE
		if flip:
			var x := u.x
			u.x = w.x
			w.x = x
		uvs[i] = u
		uvs[i + 1] = Vector2(w.x, u.y)
		uvs[i + 2] = w
		uvs[i + 3] = Vector2(u.x, w.y)
		for k in range(i, i + 4):
			cols[k] = color

	## The same, stretched and turned. Only for light, which has no pixels to spoil.
	func turned(at: Vector2, from: Vector2, size: Vector2, x_axis: Vector2, y_axis: Vector2, color: Color) -> void:
		if n >= MOST:
			return
		var i := n * 4
		n += 1
		pts[i] = at - x_axis - y_axis
		pts[i + 1] = at + x_axis - y_axis
		pts[i + 2] = at + x_axis + y_axis
		pts[i + 3] = at - x_axis + y_axis
		var u := from / SHEET_SIZE
		var w := (from + size) / SHEET_SIZE
		uvs[i] = u
		uvs[i + 1] = Vector2(w.x, u.y)
		uvs[i + 2] = w
		uvs[i + 3] = Vector2(u.x, w.y)
		for k in range(i, i + 4):
			cols[k] = color

	func dot(at: Vector2, size: Vector2, color: Color) -> void:
		var o := at.round()
		quad(o, Vector2(o.x + size.x, o.y), o + size, Vector2(o.x, o.y + size.y), color)

	func line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
		var side := (b - a).normalized().orthogonal() * width * 0.5
		quad(a + side, b + side, b - side, a - side, color)

	## A long diamond, thickest partway along.
	func blade(a: Vector2, b: Vector2, width: float, color: Color, belly := 0.7) -> void:
		var side := (b - a).normalized().orthogonal() * width
		var m := a.lerp(b, belly)
		quad(a, m + side, b, m - side, color)

	## A crescent from angle a0 to a1, thick in the middle and pointed at both ends.
	func crescent(at: Vector2, radius: float, a0: float, a1: float, width: float, color: Color, pieces := 12, squeeze := 1.0) -> void:
		var out_was := Vector2.ZERO
		var in_was := Vector2.ZERO
		for i in pieces + 1:
			var f := float(i) / pieces
			var d := Vector2.from_angle(lerpf(a0, a1, f))
			d.y *= squeeze
			var outer := at + d * radius
			var inner := at + d * (radius - width * sin(f * PI))
			if i > 0:
				quad(out_was, outer, inner, in_was, color)
			out_was = outer
			in_was = inner

	func flush() -> void:
		if n > 0:
			RenderingServer.canvas_item_add_triangle_array(node.get_canvas_item(), order.slice(0, n * 6), pts.slice(0, n * 4), cols.slice(0, n * 4),
					uvs.slice(0, n * 4), PackedInt32Array(), PackedFloat32Array(), SHEET.get_rid())


## A trail with a body: thin where it began, thick in the middle, and pointed at the front. Feed it the
## moving point with add() for as long as the strike lasts, then call stop().
class Swoosh:
	var width := 6.0
	var color := Color.WHITE
	var life := 0.18
	var behind := true
	var stopped := false
	var pts: Array[Vector2] = []
	var left: Array[float] = []

	func add(at: Vector2) -> void:
		if pts.is_empty() or pts[-1].distance_squared_to(at) > 2.0:
			pts.append(at)
			left.append(life)

	func stop() -> void:
		stopped = true

	func tick(dt: float) -> bool:
		for i in left.size():
			left[i] -= dt
		while not left.is_empty() and left[0] <= 0.0:
			left.pop_front()
			pts.pop_front()
		return not (stopped and pts.size() < 2)

	func paint(on: Batch) -> void:
		var n := pts.size()
		if n < 2:
			return
		var up_was := Vector2.ZERO
		var down_was := Vector2.ZERO
		var core_up_was := Vector2.ZERO
		var core_down_was := Vector2.ZERO
		for i in n:
			var f := float(i) / (n - 1)
			var way := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var fresh := clampf(left[i] / life, 0.0, 1.0)
			var w := width * sin(pow(f, 0.75) * PI * 0.94 + 0.06) * (0.35 + 0.65 * fresh)
			var side := way.orthogonal() * w
			# The upper edge stays put and the lower one closes in, like a brush lifted off the paper.
			var up := pts[i] + side
			var down := pts[i] - side * (0.2 + 0.8 * fresh)
			var core_up := pts[i] + side * 0.62
			var core_down := pts[i] + side * (0.3 - 0.45 * fresh)
			if i > 0:
				on.quad(up_was, up, down, down_was, Color(color, fresh * 1.1))
				if fresh > 0.35:
					on.quad(core_up_was, core_up, core_down, core_down_was, Color(color.lerp(HOT, 0.7), minf(1.0, fresh * 1.6)))
			up_was = up
			down_was = down
			core_up_was = core_up
			core_down_was = core_down


func _ready() -> void:
	Game.fx = self
	add_to_group("airy")
	add_to_group("lights")
	z_index = 20
	var m := ShaderMaterial.new()
	m.shader = MATTER
	material = m
	var back := Node2D.new()
	back.z_as_relative = false
	back.z_index = 4
	back.material = m
	add_child(back)
	var front := Node2D.new()
	front.z_as_relative = false
	front.z_index = 4
	var plus := CanvasItemMaterial.new()
	plus.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	front.material = plus
	add_child(front)
	_behind = Batch.new(back)
	_before = Batch.new(self)
	_light = Batch.new(front)
	for list in [_kind, _p, _v, _t, _life, _size, _drag, _weight, _turn, _spin, _floor, _color]:
		list.resize(LIMIT)


## In the dark, every blow lights up what is around it.
func shine(on: Node2D, seen: Rect2) -> void:
	for s in _shapes:
		if s.k in ["plume", "gale", "bubble", "stab", "ink", "foam", "crack", "ray"] or s.get("wait", 0.0) > 0.0 or not seen.has_point(s.p):
			continue
		var f: float = s.t / s.life
		var wide: float = maxf(26.0, s.r * 1.7) if s.k != "lance" else maxf(26.0, s.p.distance_to(s.q) * 1.6)
		Dark.glow(on, s.p, wide, s.get("c", Color("#ffe2ac")), 0.55 * f)
	for i in _n:
		var k := _kind[i]
		if (k == B.SPARK or k == B.EMBER) and seen.has_point(_p[i]):
			Dark.glow(on, _p[i], 9.0, _color[i], 0.8 * _t[i] / _life[i])
		elif k == B.MOTE and seen.has_point(_p[i]):
			Dark.glow(on, _p[i], 7.0, _color[i], 0.7 * _t[i] / _life[i])


func on_burst(center: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in _n:
		var d := _p[i] - center
		var l := d.length()
		if l < radius:
			_v[i] += (d / maxf(l, 4.0) + dir * 0.8) * power * 150.0 * (1.0 - l / radius)


## The wind that only things too light to matter feel: the storm of a boss fight. It never moves the duck.
func breeze(at: Vector2) -> Vector2:
	var wind := stage.air_at(at) if stage else Vector2.ZERO
	return wind + siren.air_at(at) if siren else wind


## 1 while a boss's entrance holds its breath. Reeds and cloth stand still then.
func hush() -> float:
	return maxf(stage.hush if stage else 0.0, siren.room.hush_now() if siren else 0.0)


## True if the whole screen may become much brighter now. Lightning, impact frames and the finishing move
## all ask here, so there is never more than about one flash a second.
func may_flash() -> bool:
	if Game._impact_wait > 0.0:
		return false
	Game._impact_wait = 0.95
	return true


# --------------------------------------------------------------------------- bits

func _add(kind: int, p: Vector2, v: Vector2, life: float, size: float, color: Color, drag := 2.0, weight := 0.0) -> void:
	if _n >= LIMIT:
		return
	var i := _n
	_n += 1
	_kind[i] = kind
	_p[i] = p
	_v[i] = v
	_t[i] = life
	_life[i] = life
	_size[i] = size
	_color[i] = color
	_drag[i] = drag
	_weight[i] = weight
	_turn[i] = luck.randf() * TAU
	_spin[i] = luck.randf_range(-6, 6)
	_floor[i] = _ground if p.y < _ground else INF


func dust(at: Vector2, count: int, push := Vector2(0, -14)) -> void:
	for i in count:
		_add(B.PUFF, at + Vector2(luck.randf_range(-6, 6), luck.randf_range(-4, -1)),
				push + Vector2(luck.randf_range(-52, 52), luck.randf_range(-26, 4)),
				luck.randf_range(0.28, 0.6), luck.randi() % 3, Color("#b9a878"), 4.0, -14.0)


## Big rolling clouds, drawn behind the fighters.
func smoke(at: Vector2, count: int, spread := 40.0, color := Color("#9aa39a"), rise := 26.0) -> void:
	for i in count:
		_add(B.SMOKE, at + Vector2(luck.randf_range(-10, 10), luck.randf_range(-8, 2)),
				Vector2(luck.randf_range(-1.0, 1.0) * spread * 2.4, luck.randf_range(-1.0, -0.2) * rise),
				luck.randf_range(0.5, 1.1), luck.randi() % 3, color.darkened(luck.randf() * 0.2), 3.4, -10.0)


func sparks(at: Vector2, dir: Vector2, count: int, color: Color) -> void:
	for i in count:  # They start a little way out, because the picture often stands still just now.
		var d := dir.rotated(luck.randf_range(-0.95, 0.95))
		_add(B.SPARK, at + d * luck.randf_range(2.0, 20.0), d * luck.randf_range(70, 290), luck.randf_range(0.2, 0.55), 1.0, color, 1.7, 470.0)


## Warm breath in cold air.
func breath(at: Vector2, push: Vector2, count := 2, color := Color("#b9c8cc")) -> void:
	for i in count:
		_add(B.PUFF, at, push * luck.randf_range(0.6, 1.2) + Vector2(0, -8), luck.randf_range(0.4, 0.8), luck.randi() % 3, color, 2.6, -20.0)


## Glowing crumbs that float up and are carried off by the wind.
func embers(at: Vector2, count: int, push := Vector2(0, -30), color := Color("#ff9d4a")) -> void:
	for i in count:
		_add(B.EMBER, at + Vector2(luck.randf_range(-10, 10), luck.randf_range(-10, 6)), push + Vector2(luck.randf_range(-40, 40), luck.randf_range(-40, 10)),
				luck.randf_range(0.7, 1.9), 1.0, color, 1.4, -26.0)


## Crumbs of whatever the ground is made of.
func chips(at: Vector2, count: int, push := Vector2(0, -170), color := Color("#5d7068")) -> void:
	for i in count:
		_add(B.CHIP, at + Vector2(luck.randf_range(-12, 12), -2), push * luck.randf_range(0.5, 1.15) + Vector2(luck.randf_range(-110, 110), 0),
				luck.randf_range(0.5, 1.0), 1.0, color.lightened(luck.randf() * 0.2), 0.5, 640.0)


func drops(at: Vector2, count: int, power: float) -> void:
	for i in count:
		_add(B.DROP, at + Vector2(luck.randf_range(-5, 5), 0),
				Vector2(luck.randf_range(-55, 55), luck.randf_range(-150, -50)) * power,
				luck.randf_range(0.35, 0.7), 1.0, Color("#d8efe2"), 0.4, 520.0)


## Water torn off a surface and thrown along in one direction.
func spray(at: Vector2, push: Vector2, count: int, spread := 14.0) -> void:
	for i in count:
		_add(B.DROP, at + Vector2(luck.randf_range(-spread, spread), luck.randf_range(-3, 1)), push.rotated(luck.randf_range(-0.35, 0.35)) * luck.randf_range(0.45, 1.2),
				luck.randf_range(0.3, 0.75), 2.0 if luck.randf() < 0.3 else 1.0, Color("#d8efe2"), 1.1, 380.0)


## A bubble that swells on the surface of something foul, then pops.
func bubble(at: Vector2, color: Color) -> void:
	_shapes.append({"k": "bubble", "p": at, "a": 0.0, "r": luck.randf_range(1.6, 4.2), "t": 0.8, "life": 0.8, "w": 1.0, "c": color})


## Motes of poison that rise off something.
func fumes(at: Vector2, count: int, color := Color("#b6e04a")) -> void:
	for i in count:
		_add(B.MOTE, at + Vector2(luck.randf_range(-7, 7), luck.randf_range(-9, 3)), Vector2(luck.randf_range(-12, 12), luck.randf_range(-34, -12)),
				luck.randf_range(0.5, 1.1), 1.0, color, 1.2, -16.0)


func feathers(at: Vector2, push: Vector2, count: int, color := Color("#a4bcc2")) -> void:
	for i in count:
		_add(B.FEATHER, at + Vector2(luck.randf_range(-8, 8), luck.randf_range(-8, 8)),
				push + Vector2.from_angle(luck.randf() * TAU) * luck.randf_range(20, 130),
				luck.randf_range(0.8, 2.0), 1.0, color.lightened(luck.randf_range(0.0, 0.2)), 2.6, 46.0)


## Leaves and bits of reed.
func leaves(at: Vector2, push: Vector2, count: int, color := Color("#6d7a4a")) -> void:
	for i in count:
		_add(B.LEAF, at + Vector2(luck.randf_range(-12, 12), luck.randf_range(-8, 2)), push + Vector2.from_angle(luck.randf() * TAU) * luck.randf_range(10, 120),
				luck.randf_range(0.8, 1.9), 1.0, color.lightened(luck.randf() * 0.25), 2.2, 60.0)


## Something solid that tumbles, bounces and rolls: a can, a shell, a piece of armour.
func scrap(at: Vector2, push: Vector2, floor_y: float, color: Color) -> void:
	if _n < LIMIT:
		_add(B.SCRAP, at, push, 2.4, 5.0, color, 0.25, 760.0)
		_floor[_n - 1] = floor_y
		_spin[_n - 1] = signf(push.x) * 14.0


# --------------------------------------------------------------------------- blows

## Something was hit. A scratch is a small star and a cut. A heavy hit adds splashes, smoke and light.
func blow(at: Vector2, dir: Vector2, power: float, color := Color("#fff4d6"), dark := INK) -> void:
	dir = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
	power = clampf(power, 0.0, 2.5)
	sparks(at, dir, int(4 + power * 9.0), color)
	cut_mark(at, dir, 15.0 + power * 15.0)
	_shape("flash", at, 32.0, 0.1 + minf(power, 2.0) * 0.05, 1.0, color, {"kind": 0 if power >= 0.7 else 1})
	glow(at, 24.0 + power * 26.0, color, 0.16 + power * 0.06)
	if power >= 0.7:
		_shape("ink", at + dir * 6.0, 32.0, 0.26 + power * 0.05, 1.0, dark, {"kind": luck.randi() % 2, "flip": dir.x < 0.0})
		smoke(at + dir * 8.0, int(1 + power * 1.5), 26.0, Color("#8d9a98"), 14.0)
		shock(at, 50.0 + power * 45.0, 1.5 + power * 1.8, 0.28)


## A blow that lands in something soft: a dull thud, dust and tufts of fur. No star, nothing to be proud of.
func thud(at: Vector2, dir: Vector2, power: float, fur: Color) -> void:
	power = clampf(power, 0.0, 2.5)
	feathers(at, dir * 40.0, int(2 + power * 4.0), fur)
	for i in int(2 + power * 3.0):
		_add(B.PUFF, at, dir.rotated(luck.randf_range(-0.9, 0.9)) * luck.randf_range(20, 90), luck.randf_range(0.25, 0.5), luck.randi() % 3, fur.lerp(Color("#cfc6b4"), 0.5), 4.0, 10.0)
	_shape("ring", at, 9.0 + power * 9.0, 0.16, 2.0 + power, fur.lightened(0.5))
	if power >= 0.7:
		shock(at, 50.0 + power * 30.0, 1.5 + power, 0.26)


## A blow on iron: small, hard and bright, with splinters.
func clink(at: Vector2, dir: Vector2, power: float) -> void:
	power = clampf(power, 0.0, 2.5)
	_shape("flash", at, 32.0, 0.12 + power * 0.03, 1.0, Color("#ffe9b8"), {"kind": 1})
	sparks(at, Vector2(dir.x * -0.4, -1.0), int(7 + power * 10.0), Color("#ffdf8a"))
	cut_mark(at, dir, 13.0 + power * 10.0)
	glint(at + Vector2(luck.randf_range(-5, 5), luck.randf_range(-5, 5)))
	glow(at, 40.0 + power * 20.0, Color("#ffd890"), 0.2)
	chips(at, int(1 + power * 2.0), Vector2(dir.x * 60.0, -150.0), Color("#a07850"))
	if power >= 0.7:
		shock(at, 90.0, 3.0, 0.3)


## Something heavy slides to a stop, or pushes off: a wall of dust, or of water.
func skid(at: Vector2, way: float, power := 1.0, wet := false) -> void:
	if wet:
		for i in int(4 * power):
			plume(at + Vector2(way * i * 15.0, 0), 58.0 * power * (1.0 - i * 0.18), 5.0, i * 0.03, way)
		spray(at, Vector2(way * 190.0, -130.0) * power, int(18 * power), 26.0)
	else:
		smoke(at + Vector2(way * 10.0, 0), int(7 * power), 30.0, Color("#a79c94"), 20.0)
		for i in int(6 * power):
			dust(at + Vector2(way * i * 9.0, 0), 1, Vector2(way * 90.0, -24.0))
	chips(at, int(6 * power), Vector2(way * 90.0, -170.0), Color("#6d6a70"))


## A cut that opens, shows the dark inside, and closes again.
func cut_mark(at: Vector2, dir: Vector2, length: float) -> void:
	var d := dir.rotated(luck.randf_range(-0.5, 0.5)).normalized() * length
	_shape("cut", at - d, 0.0, 0.17, 1.6 + length * 0.09, HOT, {"q": at + d})


func stab(owner: Duckling, degrees: float, length: float, big: bool) -> void:
	_shapes.append({"k": "stab", "o": owner, "p": owner.center(), "a": deg_to_rad(degrees), "r": length, "t": 0.13, "life": 0.13,
		"w": 7.0 if big else 4.5})


func snap(at: Vector2, dir: Vector2, radius: float, power: float) -> void:
	_shapes.append({"k": "snap", "p": at, "a": dir.angle(), "r": radius, "t": 0.2, "life": 0.2, "w": 4.0 + power * 2.6})
	sparks(at + dir * radius * 0.7, dir, int(5 * power), Color("#ffe3a0"))
	if power > 2.0:
		bend(at, at + dir * radius * 1.6, 2.0 + power, 0.2)
		glow(at + dir * radius * 0.6, radius * 1.3, WARM, 0.2)


func whirl(at: Vector2, radius: float) -> void:
	_shapes.append({"k": "whirl", "p": at, "a": luck.randf() * TAU, "r": radius, "t": 0.16, "life": 0.16, "w": 3.0})


func bloom_ring(at: Vector2, dir: Vector2, radius: float, strength: float) -> void:
	_shapes.append({"k": "bloom", "p": at, "a": dir.angle(), "r": radius, "t": 0.22, "life": 0.22, "w": 2.0 + strength * 2.2})
	for i in int(5 + 5 * strength):
		var d := dir.rotated(luck.randf_range(-1.2, 1.2))
		_add(B.STREAK, at + d * 8.0, d * luck.randf_range(130, 260) * minf(strength, 2.2), luck.randf_range(0.1, 0.22), 1.0, Color("#f4efd8"), 5.0)


## The perfect parry: a star, two rings, and for an instant the colours around it turn inside out.
func parry(at: Vector2) -> void:
	_shape("star", at, 32.0, 0.3, 1.0, HOT)
	_shapes.append({"k": "ring", "p": at, "a": 0.0, "r": 64.0, "t": 0.36, "life": 0.36, "w": 5.0})
	_shapes.append({"k": "ring", "p": at, "a": 0.0, "r": 38.0, "t": 0.5, "life": 0.5, "w": 1.6})
	glow(at, 88.0, Color("#ffdc8c"), 0.34)
	rays(at, 8, 62.0, Color("#ffe9b0"), 0.26)
	sparks(at, Vector2.UP, 26, Color("#fff2b0"))
	sparks(at, Vector2.DOWN, 8, Color("#fff2b0"))
	negative = {"p": at, "r": 52.0, "t": 0.1, "life": 0.1}
	shock(at, 120.0, 3.6, 0.32)


## A last-moment dodge: a thin ring closes in on the duck and lines rush past.
func slip(at: Vector2, danger: Vector2) -> void:
	_shapes.append({"k": "close", "p": at, "a": 0.0, "r": 46.0, "t": 0.24, "life": 0.24, "w": 3.0})
	_shapes.append({"k": "close", "p": at, "a": 0.0, "r": 26.0, "t": 0.34, "life": 0.34, "w": 1.6})
	var past := (at - danger).normalized()
	bend(danger, at + past * 40.0, 3.0, 0.22)
	for i in 14:
		_add(B.STREAK, at + Vector2(luck.randf_range(-18, 18), luck.randf_range(-18, 12)), past * luck.randf_range(110, 280),
				luck.randf_range(0.14, 0.32), 1.0, Color("#d5fff0"), 3.0)


func ring(at: Vector2, radius: float) -> void:
	_shapes.append({"k": "ring", "p": at, "a": 0.0, "r": radius, "t": 0.34, "life": 0.34, "w": 3.6})


# --------------------------------------------------------------------------- big moments
# Made for bosses, but nothing here knows about any one of them.

## Light that falls on everything around it.
func glow(at: Vector2, radius: float, color: Color, seconds := 0.25) -> void:
	_shape("glow", at, radius, seconds, 1.0, color)


## The warning before a strike: a star with lines that run into it.
func warn(at: Vector2, color := Color("#ffe27a"), seconds := 0.24) -> void:
	_shape("warn", at, 30.0, seconds, 1.0, color, {"a": luck.randf() * TAU})


## A tiny star, for a drop that catches the sun.
func glint(at: Vector2, color := Color("#fff0c0")) -> void:
	_shape("glint", at, 8.0, luck.randf_range(0.3, 0.6), 1.0, color)


## A ring that bends everything on screen as it runs outwards. power is in pixels.
func shock(at: Vector2, radius: float, power: float, seconds := 0.45) -> void:
	if waves.size() >= MAX_WAVES:
		waves.pop_front()
	waves.append({"p": at, "r": radius, "w": power * lerpf(0.35, 1.0, Game.shaking), "t": seconds, "life": seconds})


## Pushes the air away to both sides of a line, for something fast that flew along it.
func bend(from: Vector2, to: Vector2, power: float, seconds := 0.2) -> void:
	bent = {"p": from, "q": to, "w": power * lerpf(0.35, 1.0, Game.shaking), "t": seconds, "life": seconds}


## The streak a fast beak, claw or tail leaves behind.
func lance(a: Vector2, b: Vector2, width: float, color: Color, seconds := 0.17) -> void:
	_shapes.append({"k": "lance", "p": a, "q": b, "a": 0.0, "r": 0.0, "t": seconds, "life": seconds, "w": width, "c": color})


## A trail that follows something. Keep what this returns, call add(point) on it while the thing moves,
## and stop() when it is done.
func swoosh(width: float, color: Color, life := 0.18, behind := true) -> Swoosh:
	var s := Swoosh.new()
	s.width = width
	s.color = color
	s.life = life
	s.behind = behind
	_swooshes.append(s)
	return s


## A crescent of air that a wing, a tail or an arm throws. It flies on by itself.
func blade(at: Vector2, dir: Vector2, radius: float, color := Color("#e8f0e4"), speed := 210.0, seconds := 0.5) -> void:
	_shape("blade", at, radius, seconds, radius * 0.24, color, {"a": dir.angle(), "v": dir.normalized() * speed})


## Long thin beams of light bursting out of a point.
func rays(at: Vector2, count: int, length: float, color: Color, seconds := 0.4) -> void:
	for i in count:
		_shapes.append({"k": "ray", "p": at, "a": TAU * (i + luck.randf() * 0.8) / count, "r": length * luck.randf_range(0.55, 1.0),
			"t": seconds, "life": seconds * luck.randf_range(0.75, 1.0), "w": luck.randf_range(3.0, 8.0), "c": color})


## A column of water thrown up behind the fighters. Starts after wait seconds.
func plume(at: Vector2, height: float, width: float, wait := 0.0, lean := 0.0) -> void:
	_shapes.append({"k": "plume", "p": at, "a": luck.randf() * TAU, "r": height * luck.randf_range(0.75, 1.15), "t": 0.6, "life": 0.6,
		"w": width, "wait": wait, "new": true, "lean": lean, "kind": luck.randi() % 2})


## Water thrown up in a row, running away from a point on both sides.
func plumes(at: Vector2, count: int, gap: float, height: float) -> void:
	for i in count:
		var f := 1.0 - float(i) / count
		for side: float in [-1.0, 1.0]:
			plume(at + Vector2(side * gap * (i + luck.randf_range(0.35, 0.95)), 0), height * f, 7.0 * f + 3.0, i * 0.045, side * 0.32)


## A flat ring that runs outwards over water or the ground.
func foam(at: Vector2, radius: float, seconds := 0.7, color := Color("#dcefe6")) -> void:
	_shape("foam", at, radius, seconds, 2.0, color)


## Cracks run out over dry ground and stay for a while.
func crack(at: Vector2, radius: float, seconds := 3.0) -> void:
	_shape("crack", at, radius, seconds, 1.0, INK, {"seed": luck.randi() % 1000})


## Something heavy came down here. size 1 is as heavy as a heron. In water it throws up walls that run
## to both sides, on dry ground it cracks the ground and raises dust.
func landing(at: Vector2, size := 1.0, wet := true, color := Color("#bfe9ff")) -> void:
	shock(at, 260.0 * size, 8.0 * size, 0.5)
	glow(at + Vector2(0, -10), 90.0 * size, color, 0.35)
	rays(at, int(9 * size), 74.0 * size, color, 0.26)
	chips(at, int(12 * size), Vector2(0, -230))
	if wet:
		plumes(at, int(6 * size), 29.0, 92.0 * size)
		foam(at, 90.0 * size)
		foam(at, 150.0 * size, 1.1)
		spray(at, Vector2(-180, -210) * size, int(12 * size))
		spray(at, Vector2(180, -210) * size, int(12 * size))
	else:
		smoke(at, int(12 * size), 80.0 * size, Color("#a89c86"), 34.0)
		crack(at, 80.0 * size, 2.6)
	dust(at, int(14 * size))


## A line of wind that ends in a curl.
func gale(at: Vector2, way: float, length: float, color := Color("#f6f3dc")) -> void:
	_shapes.append({"k": "gale", "p": at, "a": luck.randf() * TAU, "r": length, "t": 0.75, "life": 0.75,
		"w": way, "c": color, "curl": luck.randf_range(5.0, 10.0)})


# --------------------------------------------------------------------------- the finishing move

## Cuts the whole picture along a line through a point. push is how far the halves slide apart, in pixels.
func cut_screen(at: Vector2, angle: float, push: float, seconds: float, wait := 0.0) -> void:
	if cuts.size() < MAX_CUTS:
		cuts.append({"p": at, "a": angle, "w": push * lerpf(0.3, 1.0, Game.shaking), "t": seconds, "life": seconds, "wait": wait, "gone": 0.0})


## The first half: the umbrella goes in. One cut across everything, then more and more around it.
func finish_stab(at: Vector2, dir: Vector2) -> void:
	cuts.clear()
	var a := dir.angle() - 0.1 * signf(dir.x)
	cut_screen(at, a, 2.0, 9.0)
	for i in 4:  # The others pass by the fighters, so that they stay whole.
		cut_screen(at + [Vector2(-74, -40), Vector2(82, -34), Vector2(-104, 0), Vector2(118, 0)][i], a + [0.74, -0.62, 1.2, -1.1][i], 0.0, 9.0, 0.1 + i * 0.075)
	Game.sfx("cut_screen", -5.0, 0.03)
	blow(at, dir, 1.0)
	_shape("ink", at + dir * 20.0, 32.0, 0.5, 1.0, INK, {"kind": 0, "flip": dir.x < 0.0})
	bend(at - dir * 60.0, at + dir * 160.0, 6.0, 0.3)
	glow(at, 110.0, WARM, 0.5)


## Turns everything behind the fighters into one flat colour for a blink. The boss turns itself black for
## as long as flat_left runs. Does nothing and returns false if the last flash is too short a time ago.
func silhouettes(seconds := 0.13, color := FLAT) -> bool:
	var fine := Game.impact_left > 0.0 or may_flash()  # An impact frame that just began turns into this.
	Game.impact_left = 0.0
	if fine:
		flat_left = seconds
		flat_color = color
	return fine


## The second half: it opens inside. For a blink there are only shapes on one flat colour, then the
## screen lies in slices, and then everything rushes back.
func finish_burst(at: Vector2, dir: Vector2, color := FLAT) -> void:
	if cuts.is_empty():
		finish_stab(at, dir)
	Game.sfx("cut_back", -3.0, 0.03)
	silhouettes(0.13, color)
	for i in cuts.size():
		var c := cuts[i]
		c.wait = 0.0
		c.t = 0.6
		c.life = 0.6
		c.gone = 1.0
		c.w = [15.0, -12.0, 13.0, -10.0, 9.0][i] * lerpf(0.3, 1.0, Game.shaking)
	negative = {}
	_shape("star", at, 32.0, 0.42, 1.0, HOT)
	_shapes.append({"k": "ring", "p": at, "a": 0.0, "r": 130.0, "t": 0.5, "life": 0.5, "w": 11.0})
	_shapes.append({"k": "ring", "p": at, "a": 0.0, "r": 200.0, "t": 0.7, "life": 0.7, "w": 3.0})
	rays(at, 9, 230.0, Color("#ffe9b0"), 0.5)
	glow(at, 200.0, Color("#ffc870"), 0.6)
	for i in 3:
		_shape("ink", at + dir.rotated((i - 1) * 0.9) * 18.0, 32.0, 0.5, 1.0, INK, {"kind": i % 2, "flip": dir.x < 0.0})
	smoke(at, 9, 70.0, Color("#aab2a8"), 60.0)
	sparks(at, dir, 30, Color("#fff2b0"))
	sparks(at, -dir + Vector2.UP, 16, Color("#ffb45e"))


# --------------------------------------------------------------------------- moving it all

func _shape(kind: String, at: Vector2, radius: float, seconds: float, width: float, color: Color, more := {}) -> void:
	var s := {"k": kind, "p": at, "a": 0.0, "r": radius, "t": seconds, "life": seconds, "w": width, "c": color}
	s.merge(more, true)
	_shapes.append(s)


func _drop(i: int) -> void:
	_n -= 1
	if i == _n:
		return
	_kind[i] = _kind[_n]
	_p[i] = _p[_n]
	_v[i] = _v[_n]
	_t[i] = _t[_n]
	_life[i] = _life[_n]
	_size[i] = _size[_n]
	_drag[i] = _drag[_n]
	_weight[i] = _weight[_n]
	_turn[i] = _turn[_n]
	_spin[i] = _spin[_n]
	_floor[i] = _floor[_n]
	_color[i] = _color[_n]


func _move(dt: float) -> void:
	var i := 0
	while i < _n:
		var left := _t[i] - dt
		if left <= 0.0:
			_drop(i)
			continue
		_t[i] = left
		var k := _kind[i]
		var v := _v[i]
		var p := _p[i]
		var pull := minf(1.0, _drag[i] * dt)
		if k <= B.LEAF or k == B.EMBER:
			var wind := Game.wind_at(p) * 0.9
			if stage:
				wind += stage.air_at(p)
			v += (wind - v) * pull
		else:
			v -= v * pull
		v.y += _weight[i] * dt
		p += v * dt
		match k:
			B.FEATHER, B.LEAF:
				_turn[i] += _spin[i] * dt
				v.x += sin(left * 5.0 + _spin[i]) * 60.0 * dt
				if p.y > _floor[i] - 1.0 and v.y > 0.0:  # It comes to rest.
					p.y = _floor[i] - 1.0
					v = Vector2(v.x * 0.9, 0.0)
					_spin[i] = 0.0
			B.SPARK, B.CHIP:
				if p.y > _floor[i] and v.y > 0.0:
					p.y = _floor[i]
					v = Vector2(v.x * 0.6, -v.y * 0.42)
			B.DROP:
				if p.y > _floor[i] + 2.0:
					_t[i] = 0.0
			B.SCRAP:
				_turn[i] += _spin[i] * dt
				if p.y > _floor[i] - 3.0 and v.y > 0.0:
					p.y = _floor[i] - 3.0
					if v.y > 60.0:
						Game.sfx("clank", -16.0 + minf(8.0, v.y * 0.02), 0.15, 1.3)
					v = Vector2(v.x * 0.72, -v.y * 0.42)
					_spin[i] = v.x * 0.2
		_v[i] = v
		_p[i] = p
		i += 1


func _process(dt: float) -> void:
	var real := minf(dt / maxf(Engine.time_scale, 0.001), 0.05)  # A freeze that began in this very frame would make it huge.
	if Game.player and Game.player.on_floor:
		_ground = Game.player.global_position.y
	for list: Array[Dictionary] in [waves, _shapes]:
		for i in range(list.size() - 1, -1, -1):
			var s := list[i]
			if s.get("wait", 0.0) > 0.0:
				s.wait -= dt
				continue
			if s.has("new"):
				s.erase("new")
				drops(s.p, int(s.r * 0.12), clampf(s.r / 60.0, 0.5, 1.5))
			s.t -= dt
			if s.has("v"):
				s.p += s.v * dt * (0.4 + 0.6 * s.t / s.life)
			if s.t <= 0.0:
				list.remove_at(i)
	for i in range(cuts.size() - 1, -1, -1):  # In real time. These happen while everything else stands still.
		var c := cuts[i]
		if c.wait > 0.0:
			c.wait -= real
		else:
			c.gone = minf(1.0, c.gone + real * 11.0)
			c.t -= real
			if c.t <= 0.0:
				cuts.remove_at(i)
	flat_left = maxf(0.0, flat_left - real)
	for d: Dictionary in [bent, negative]:
		if not d.is_empty():
			d.t -= real if d == negative else dt
			if d.t <= 0.0:
				d.clear()
	for i in range(_swooshes.size() - 1, -1, -1):
		if not _swooshes[i].tick(dt):
			_swooshes.remove_at(i)
	_move(dt)
	_behind.n = 0
	_before.n = 0
	_light.n = 0
	if flat_left > 0.0:  # Only shapes now: the fighters, the cuts, and what flies.
		var c := get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO
		_behind.dot(c - Vector2(40, 40), Vector2(720, 440), flat_color)
	for s in _swooshes:
		s.paint(_behind if s.behind else _before)
	if flat_left <= 0.0 and (stage == null or stage.memory < 0.4):
		for s in _shapes:
			if s.get("wait", 0.0) <= 0.0:
				_draw_shape(s)
	_draw_bits()
	if flat_left > 0.0:  # Whatever flies about is a black shape too.
		_before.cols.fill(INK)
	queue_redraw()
	_behind.node.queue_redraw()
	if flat_left > 0.0 or (stage and stage.memory > 0.4):
		_light.n = 0
	_light.node.queue_redraw()


# --------------------------------------------------------------------------- drawing it all

func _draw_bits() -> void:
	for i in _n:
		var f := _t[i] / _life[i]
		var p := _p[i]
		var c := _color[i]
		match _kind[i]:
			B.PUFF:
				_before.sprite(p, Vector2((int(_size[i]) * 8 + mini(7, int((1.0 - f) * 8.0))) * 16, 352), Vector2(16, 16), Color(c * tint, 0.3 + f), _spin[i] < 0.0)
			B.SMOKE:
				_behind.sprite(p, Vector2(mini(7, int((1.0 - f) * 8.0)) * 32, int(_size[i]) * 32), Vector2(32, 32), Color(c * tint, minf(1.0, 0.2 + f * 1.4)), _spin[i] < 0.0)
			B.FEATHER:
				_before.sprite(p, Vector2(int(fposmod(_turn[i], PI) / PI * 7.99) * 16, 320), Vector2(16, 16), Color(c * tint.lerp(Color.WHITE, 0.4), f * 5.0))
			B.LEAF:
				_before.sprite(p, Vector2(int(fposmod(_turn[i], PI) / PI * 7.99) * 8, 336), Vector2(8, 8), Color(c * tint, f * 5.0))
			B.CHIP:
				_before.sprite(p, Vector2(int(fposmod(_turn[i] + f * 6.0, PI) / PI * 7.99) * 8, 344), Vector2(8, 8), Color(c * tint, f * 5.0))
			B.STREAK:
				_before.line(p, p - _v[i] * 0.045, 1.0, Color(c, f * 2.0))
			B.SPARK:  # White hot, then its own colour, then an ember.
				var hot := HOT if f > 0.62 else (c if f > 0.28 else c.darkened(0.35))
				_before.line(p, p - _v[i] * 0.03, 1.0, Color(hot, f * 4.0))
				_before.dot(p, Vector2(2, 1) if f > 0.45 else Vector2.ONE, hot)
			B.MOTE:
				_before.dot(p, Vector2.ONE * (2.0 if f > 0.6 else 1.0), Color(c, f * 2.0))
			B.EMBER:
				_before.dot(p, Vector2.ONE * (2.0 if f > 0.5 else 1.0), c if fmod(_t[i] * 9.0 + _spin[i], 2.0) < 1.5 else c.darkened(0.4))
			B.DROP:
				_before.dot(p, Vector2(_size[i], 2), Color(c * tint, f * 3.0))
			B.SCRAP:
				_draw_scrap(p.round(), snappedf(_turn[i], PI / 8.0), c, minf(1.0, f * 4.0))


func _draw_scrap(p: Vector2, turn: float, c: Color, a: float) -> void:
	var x := Vector2.from_angle(turn)
	var y := x.orthogonal() * -1.0
	for r: Array in [[Rect2(-7, -5, 14, 10), Color("#0a1a22")], [Rect2(-6, -4, 12, 8), c], [Rect2(-6, -4, 12, 2), c.lightened(0.45)], [Rect2(4, -4, 2, 8), c.darkened(0.45)]]:
		var b: Rect2 = r[0]
		_before.quad(p + x * b.position.x + y * b.position.y, p + x * b.end.x + y * b.position.y, p + x * b.end.x + y * b.end.y,
				p + x * b.position.x + y * b.end.y, Color(r[1], a))


func _draw_gale(s: Dictionary, f: float) -> void:
	var head := (1.0 - f) * 1.5
	for strand in 2:
		var last := Vector2.INF
		var low := strand * 5.0
		for i in 19:
			var u := head - 0.5 - strand * 0.12 + i * 0.5 / 18.0
			if u < 0.0 or u > 1.0:
				last = Vector2.INF
				continue
			var p := Vector2(minf(u, 0.72) / 0.72 * s.r, sin(u * 6.0 + s.a) * 4.0 + low)
			if u > 0.72:  # The curl.
				var c := (u - 0.72) / 0.28 * 5.2
				var r: float = (s.curl - strand * 3.0) * (1.0 - c / 8.0)
				p = Vector2(s.r + sin(c) * r, sin(4.32 + s.a) * 4.0 - s.curl + cos(c) * r + low)
			p = s.p + Vector2(p.x * s.w, p.y)
			if last != Vector2.INF:
				var thick := sin(i / 18.0 * PI)
				_behind.line(last, p, 1.0 if strand == 1 or thick < 0.8 else 2.0, Color(s.c * tint, s.c.a * (0.2 + 0.7 * thick)))
			last = p


func _draw_shape(s: Dictionary) -> void:
	var f: float = s.t / s.life
	var grow := 1.0 - f * f
	var hot := Color(HOT, minf(1.0, f * 1.8))
	var warm := Color(WARM, minf(1.0, f * 1.4) * 0.8)
	var at: Vector2 = s.p
	match s.k:
		"flash":
			_before.sprite(at, Vector2(s.kind * 256 + mini(3, int((1.0 - f) * 4.0)) * 64, 128), Vector2(64, 64), Color(s.c, 1.0))
		"ink":
			_behind.sprite(at + Vector2(-18.0 if s.get("flip", false) else 18.0, 0.0), Vector2(s.kind * 256 + mini(3, int((1.0 - f * f) * 4.0)) * 64, 192), Vector2(64, 64),
					Color(s.c * 2.0, 0.4 + f * 1.2), s.get("flip", false))
		"star":
			_behind.sprite(at, Vector2(mini(3, int((1.0 - f) * 4.0)) * 64, 256), Vector2(64, 64), hot)
		"warn":
			_before.sprite(at, Vector2(256 + mini(3, int((1.0 - f) * 4.0)) * 32, 256), Vector2(32, 32), HOT)
			for i in 6:  # Lines run into it.
				var d := Vector2.from_angle(s.a + i * TAU / 6.0)
				_before.blade(at + d * (9.0 + 26.0 * f), at + d * (15.0 + 36.0 * f), 1.4, s.c)
			_light.turned(at, Vector2(0, 384), Vector2(96, 96), Vector2(30, 0), Vector2(0, 30), Color(s.c, 0.8 * sin(f * PI)))
		"glint":
			var step := 2 if absf(f - 0.5) > 0.2 else 1  # Only ever a few pixels across.
			_before.sprite(at, Vector2(256 + (3 if step == 2 else 0) * 32, 256), Vector2(32, 32), s.c)
		"glow":
			var r: float = s.r * (0.75 + 0.35 * grow)
			_light.turned(at, Vector2(0, 384), Vector2(96, 96), Vector2(r, 0), Vector2(0, r), Color(s.c, 0.46 * f))
		"cut":
			# It opens fast, shows the dark inside, and closes from the ends.
			var wide: float = s.w * sin(minf(1.0, (1.0 - f) * 1.15 + 0.2) * PI)
			var a := at.lerp(s.q, 0.5 - 0.5 * minf(1.0, (1.0 - f) * 4.0 + 0.45))
			var b := s.q.lerp(at, maxf(0.0, 0.35 - f) * 1.3) as Vector2
			_before.blade(a, b, wide + 1.0, HOT, 0.55)
			if f < 0.75:
				_before.blade(a.lerp(b, 0.16), a.lerp(b, 0.86), wide * 0.55, INK, 0.55)
		"stab":
			if not is_instance_valid(s.o):
				return
			var o: Duckling = s.o
			var d := o.to_world_dir(Vector2.from_angle(s.a))
			var from: Vector2 = o.center() + d * (6.0 + 12.0 * grow)
			var to: Vector2 = o.center() + d * (s.r + 9.0)
			_before.blade(from - d * 4.0, to, s.w * f * 1.25, warm)
			_before.blade(from, to, s.w * f, hot)
		"snap":
			_before.crescent(at, s.r * (0.78 + 0.4 * grow), s.a - 1.25, s.a + 1.25, s.w * f * 1.7, Color(Color("#e9824e"), f))
			_before.crescent(at, s.r * (0.75 + 0.35 * grow), s.a - 1.15, s.a + 1.15, s.w * f * 1.3, warm)
			_before.crescent(at, s.r * (0.72 + 0.3 * grow), s.a - 0.95, s.a + 0.95, s.w * f, hot)
		"whirl":
			for k in 2:
				_before.crescent(at, s.r, s.a + k * PI + grow * 2.0, s.a + k * PI + grow * 2.0 + 1.9, s.w * f, hot)
		"bloom":
			var r: float = s.r * (0.45 + 0.75 * grow)
			var o: Vector2 = at - Vector2.from_angle(s.a) * 8.0
			_before.crescent(o, r, s.a - 1.25, s.a + 1.25, s.w * f, hot)
			_before.crescent(o, r * 0.86, s.a - 1.0, s.a + 1.0, s.w * f * 0.7, Color(WARM, f * 0.7))
			_before.crescent(o, r * 0.7, s.a - 0.8, s.a + 0.8, s.w * f * 0.4, Color(WARM, f * 0.45))
		"ring":
			# Two rough halves of a wave: bright in front, falling apart behind.
			for half in 2:
				_before.crescent(at, s.r * grow, half * PI, half * PI + PI, s.w * f, hot)
				_before.crescent(at, s.r * grow - s.w * f * 0.6, half * PI + 0.2, half * PI + PI - 0.2, s.w * f * 1.7, Color(WARM, f * 0.55))
		"close":
			for half in 2:
				_before.crescent(at, s.r * f + 6.0, half * PI + f * 1.2, half * PI + f * 1.2 + 2.8, s.w * (1.2 - f), Color("#eafff4"))
		"foam":
			for half in 2:
				_before.crescent(at + Vector2(0, -2), s.r * grow, half * PI + 0.1, half * PI + PI - 0.1, 2.0 + 3.0 * f, Color(s.c * tint, f * 0.9), 14, 0.075)
		"blade":
			for k in 3:
				_behind.crescent(at - Vector2.from_angle(s.a) * k * 7.0, s.r * (0.8 + 0.5 * grow), s.a - 0.95 + k * 0.12, s.a + 0.95 - k * 0.12, s.w * f * [1.0, 0.7, 0.45][k],
						Color(s.c * tint.lerp(Color.WHITE, 0.3), minf(1.0, f * 1.4) * [0.85, 0.5, 0.3][k]))
		"bubble":
			if f > 0.14:
				var r: float = s.r * minf(1.0, (1.0 - f) * 2.4)
				_before.crescent(at + Vector2(0, 0.5), r + 0.5, PI - 0.4, TAU + 0.4, 1.3, s.c, 7)
				_before.dot(at + Vector2(-r * 0.4, -r * 0.7), Vector2.ONE, Color("#f6ffd8"))
			else:
				for k in 3:
					_before.dot(at + Vector2((k - 1) * (3.0 + (0.14 - f) * 24.0), -4.0 - (k % 2) * 2.0), Vector2.ONE, s.c)
		"lance":
			var a := at.lerp(s.q, (1.0 - f) * 0.45)
			var on := _behind if s.w > 4.0 else _before
			on.blade(a, s.q, s.w * f * 1.3, Color(s.c, f * 0.9))
			on.blade(a, s.q, s.w * f * 0.8, Color(s.c.lightened(0.4), f * 1.6))
			on.blade(at.lerp(s.q, 0.2 + (1.0 - f) * 0.45), s.q, s.w * f * 0.4, hot)
		"ray":
			var d := Vector2.from_angle(s.a)
			_behind.blade(at + d * s.r * (0.12 + 0.6 * grow), at + d * s.r * (0.4 + 0.7 * grow), s.w * f * 0.55, Color(s.c, f * 1.5), 0.4)
		"plume":
			var h := clampf(s.r * 1.05, 12.0, 96.0)
			var from := Vector2(mini(7, int((1.0 - f) * 8.0)) * 48, 512 + s.kind * 96)
			_behind.sprite(at + Vector2(0, 1.0 - h * 0.5), from, Vector2(48, h), WATER * tint.lerp(Color.WHITE, 0.45), s.lean < 0.0)
		"crack":
			_draw_crack(s, f)
		"gale":
			_draw_gale(s, f)


## Ragged lines run out over the ground and glow for a moment.
func _draw_crack(s: Dictionary, f: float) -> void:
	var out := minf(1.0, (1.0 - f) * 9.0)
	for side: float in [-1.0, 1.0]:
		for branch in 2:
			var last: Vector2 = s.p + Vector2(0, 1)
			for i in int(9.0 * out):
				var h := fposmod(sin(float(s.seed) + i * 12.9 + branch * 7.7 + side * 3.1) * 437.5, 1.0)
				var next := last + Vector2(side * (3.0 + s.r / 14.0 * (0.4 + h)), (h - 0.42) * 5.0 * (1.0 + branch))
				_before.line(last, next, maxf(1.0, 3.0 - i * 0.3), Color(s.c, f * 3.0))
				if f > 0.75:
					_before.line(last, next, 1.0, Color(HOT, (f - 0.75) * 4.0))
				last = next
