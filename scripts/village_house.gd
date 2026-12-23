@tool
class_name VillageHouse
extends Node2D
## A fisherman's house that sank up to its windows. You see its gable. Its roof is a road, and where the
## attic is open the gable melts away as you go in.
##
## Its position is its left wall, at the height of the water. The plan is at the top of
## tools/make_village_art.py, and tools/rooms/drowned_village.py hands it over.

const ART := {
	"blue": [preload("res://art/vl_blue_front.png"), preload("res://art/vl_blue_roof.png"), null],
	"green": [preload("res://art/vl_green_front.png"), preload("res://art/vl_green_roof.png"), preload("res://art/vl_green_in.png")],
	"four": [preload("res://art/vl_four_front.png"), preload("res://art/vl_four_roof.png"), preload("res://art/vl_four_in.png")],
	"last": [preload("res://art/vl_last_front.png"), preload("res://art/vl_last_roof.png"), preload("res://art/vl_last_in.png")],
}
const MARGIN := 40.0  ## The same as in the plan.
const ABOVE := 50.0
const BELOW := 100.0
const WALL := 12.0
const THICK := 12.0  ## How thick the roof is, straight down.

@export var look := "blue"
@export var width := 250.0
@export var eaves := 56.0  ## Height of the attic floor above the water.
@export var rise := 88.0  ## From there up to the ridge.
@export var over := 16.0  ## How far the roof sticks out.
@export var attic := false
@export var holes: PackedVector2Array = []  ## Gaps in the roof: from x to x, seen from the left wall.
@export var gap := Vector2.ZERO  ## Part of the attic floor that somebody else looks after.
## Openings in the walls at the water: 0 left or 1 right, how far down and how far up from the water.
@export var ways: PackedVector3Array = []

## The attic's back window, seen from the left end of the attic floor. The evening falls in through it.
@export var pane := Rect2()

var shown := 1.0  ## How much of the gable you see.
var _light := Node2D.new()
var _front := Node2D.new()
var _roof := Node2D.new()
var _cut := ShaderMaterial.new()


func _ready() -> void:
	z_index = -7
	_cut.shader = preload("res://shaders/dissolve.gdshader")
	for n: Array in [[_front, 12, 0], [_roof, 13, 1]]:
		n[0].z_as_relative = false
		n[0].z_index = n[1]
		n[0].draw.connect(func(): n[0].draw_texture(ART[look][n[2]], corner()))
		add_child(n[0])
	if attic:
		_front.material = _cut
		_light.z_as_relative = false
		_light.z_index = 9
		_light.draw.connect(_draw_light)
		add_child(_light)
		var roofed := VillageDry.new()
		roofed.house = self
		add_child(roofed)
	if not Engine.is_editor_hint():
		_build()


## Where the pictures start, seen from here.
func corner() -> Vector2:
	return Vector2(-MARGIN, -eaves - rise - ABOVE)


## How high the roof is above the water, x pixels from the left wall.
func roof_at(x: float) -> float:
	var half := width * 0.5
	return eaves + rise * (1.0 - absf(x - half) / half)


## How much the roof falls for every pixel sideways.
func slope() -> float:
	return rise / (width * 0.5)


## Under this roof, on the attic floor or in the room below it?
func inside(p: Vector2) -> bool:
	var q := p - global_position
	return attic and q.x > 4.0 and q.x < width - 4.0 and q.y > -roof_at(q.x) + THICK - 2.0


## Dry, and above the smog: only the attic is.
func dry(p: Vector2) -> bool:
	return inside(p) and p.y < global_position.y - eaves + 4.0


func _build() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	var stops := PackedFloat32Array([0.0, width * 0.5, width])
	for h in holes:
		stops.append_array([h.x, h.y])
	stops.sort()
	for i in stops.size() - 1:
		var middle := (stops[i] + stops[i + 1]) * 0.5
		var open := false
		for h in holes:
			open = open or (middle > h.x and middle < h.y)
		if not open and stops[i + 1] - stops[i] > 1.0:
			_slab(body, stops[i], stops[i + 1])
	var eave := StaticBody2D.new()  # You can jump up past the part that sticks out.
	eave.add_to_group("one_way")
	add_child(eave)
	_slab(eave, -over, 0.0, true)
	_slab(eave, width, width + over, true)
	if not attic:
		_block(body, Rect2(0, -eaves, width, eaves + BELOW))
		return
	for side in 2:
		var x := 0.0 if side == 0 else width - WALL
		var from := -eaves
		for w in ways:
			if int(w.x) == side:
				_block(body, Rect2(x, from, WALL, -w.z - from))
				from = w.y
		_block(body, Rect2(x, from, WALL, BELOW - from))
	if gap == Vector2.ZERO:
		_block(body, Rect2(WALL, -eaves, width - WALL * 2.0, 13))
	else:
		_block(body, Rect2(WALL, -eaves, gap.x - WALL, 13))
		_block(body, Rect2(gap.y, -eaves, width - WALL - gap.y, 13))


func _block(body: StaticBody2D, r: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	shape.position = r.get_center()
	body.add_child(shape)


func _slab(body: StaticBody2D, a: float, b: float, one_way := false) -> void:
	var shape := CollisionShape2D.new()
	var s := ConvexPolygonShape2D.new()
	s.points = PackedVector2Array([Vector2(a, -roof_at(a)), Vector2(b, -roof_at(b)), Vector2(b, THICK - roof_at(b)), Vector2(a, THICK - roof_at(a))])
	shape.shape = s
	shape.one_way_collision = one_way
	body.add_child(shape)


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or not attic:
		return
	var duck := Game.player
	if shown < 1.0 and pane.has_area():
		_light.queue_redraw()
	var goal := 0.0 if duck and inside(duck.center()) else 1.0
	if goal != shown:
		shown = move_toward(shown, goal, dt * (3.4 if goal < shown else 2.2))
		_cut.set_shader_parameter("show", shown)
		_front.visible = shown > 0.0


func _draw() -> void:
	if ART[look][2]:
		draw_texture(ART[look][2], corner())


## Dust hangs in it.
func _draw_light() -> void:
	if not pane.has_area() or shown >= 1.0:
		return
	var a := pane.position + Vector2(0, -eaves)
	var much := (1.0 - shown) * (0.0 if Game.siren else 1.0)
	for i in 3:
		var e := i * 5.0
		_light.draw_colored_polygon(PackedVector2Array([a + Vector2(e, e), a + Vector2(pane.size.x - e, e), Vector2(a.x + pane.size.x * 1.9 + 34.0 - e, -eaves), Vector2(a.x + pane.size.x * 0.7 + 30.0 + e, -eaves)]),
				Color(1.0, 0.8, 0.5, 0.055 * much))
	for i in 9:
		var f := fposmod(i * 0.377 + Game.time * 0.02 * (1.0 + i % 3), 1.0)
		var p := a + Vector2(pane.size.x * (0.3 + 0.9 * fposmod(i * 0.61, 1.0)) + f * 40.0 + sin(Game.time * 0.6 + i) * 4.0, f * -a.y - f * eaves)
		_light.draw_rect(Rect2(p.round(), Vector2.ONE), Color(1.0, 0.92, 0.7, 0.55 * much * sin(f * PI)))
