class_name PumpEngine
extends Node2D
## What still turns after thirty years: a flywheel, and two pistons that it drives. Nobody knows what it pumps.
## Every beat gives the wheel a push, and then it runs on until the next one, so all of it moves like something
## that breathes. You can stand on the tables of the pistons and ride the treads of the wheel over the top.
##
## Its position is on the ground under the middle of the wheel. The pistons stand to the left of it.

const BEAT := 2.3  ## Seconds from one beat to the next.
const HUB := Vector2(0, -160)
const R := 58.0
const TREADS := 5
const TREAD := Vector2(30, 6)
const SPEED := 0.4  ## Radians a second, on average.
const TABLE := Vector2(44, 6)
const PISTONS: Array[Dictionary] = [{"x": -123.0, "y": -129.0, "way": 25.0, "at": 0.0}, {"x": -80.0, "y": -169.0, "way": 27.0, "at": PI}]
const GEAR := 3.0  ## The pistons go up and down so many times while the wheel goes round once.
const FOOT := -96.0  ## Where the rods go into the pump.

const TABLE_ART := preload("res://art/pump_table.png")
const IRON: Array[Color] = [Color("#0e1a1e"), Color("#20353a"), Color("#304b4e"), Color("#476664"), Color("#69877f"), Color("#9bb3a0")]
const BRASS: Array[Color] = [Color("#3c2d19"), Color("#876631"), Color("#d3af60")]

var angle := 0.3
var turning := 1.0
var _beat := 0.4
var _tables: Array[StaticBody2D] = []
var _treads: Array[StaticBody2D] = []
var _was_way: Array[float] = [0.0, 0.0]
var _front := Node2D.new()
var _pebbles: Array[Vector2] = []  ## Loose screws on the floor. x, and how high they hop.
var _hops: Array[float] = []


func _ready() -> void:
	z_index = -3
	_front.z_index = 6
	_front.draw.connect(_draw_front)
	add_child(_front)
	for p in PISTONS:
		_tables.append(YardThing.ledge(Rect2(-TABLE.x * 0.5, 0, TABLE.x, TABLE.y)))
	for i in TREADS:
		_treads.append(YardThing.ledge(Rect2(-TREAD.x * 0.5, 0, TREAD.x, TREAD.y)))
	for b: StaticBody2D in _tables + _treads:
		(b.get_child(0) as CollisionShape2D).one_way_collision_margin = 5.0
		add_child(b)
	for i in 9:
		_pebbles.append(Vector2(-150.0 + i * 37.0 + 9.0 * sin(i * 3.1), 0.0))
		_hops.append(0.0)
	_put(0.0)


func table_y(i: int) -> float:
	var p := PISTONS[i]
	return p.y - p.way * sin(angle * GEAR + p.at)


func tread_at(i: int) -> Vector2:
	return HUB + Vector2.from_angle(angle + TAU * i / TREADS) * R


## Moves everything, and takes the duck along if it stands on something.
func _put(dt: float) -> void:
	var duck := Game.player
	for i in _tables.size() + _treads.size():
		var table := i < _tables.size()
		var body: StaticBody2D = _tables[i] if table else _treads[i - _tables.size()]
		var to := Vector2(PISTONS[i].x, table_y(i)) if table else tread_at(i - _tables.size())
		var by := to - body.position
		if duck and dt > 0.0 and duck.is_on_floor() and duck.state != Duckling.S.DEAD:
			var d := duck.global_position - global_position - body.position
			if absf(d.x) < (TABLE.x if table else TREAD.x) * 0.5 + 5.0 and absf(d.y) < 4.0:
				duck.global_position += by
		body.position = to


func _physics_process(dt: float) -> void:
	_beat -= dt
	if _beat <= 0.0:
		_beat = BEAT
		_strike()
	var since := (BEAT - _beat) / BEAT
	turning = 0.45 + 1.9 * exp(-since * 3.2)  # A push, and then it coasts.
	angle = fposmod(angle + SPEED * turning * 0.98 * dt, TAU)
	_put(dt)
	for i in 2:
		var way := cos(angle * GEAR + PISTONS[i].at)
		if way * _was_way[i] < 0.0 and Game.player and absf(Game.player.global_position.x - global_position.x) < 420.0:
			Game.sfx_at("pump_clunk", global_position + Vector2(PISTONS[i].x, FOOT), -13.0, 0.06, 0.9 if way < 0.0 else 0.75)
			Game.fx.dust(global_position + Vector2(PISTONS[i].x, FOOT), 2, Vector2(0, -16))
		_was_way[i] = way


## You hear it in the floor.
func _strike() -> void:
	var room := get_tree().current_scene as PumpRoom
	if room:
		room.beat = 1.0
	Game.sfx_at("pump_beat", global_position + Vector2(-60, -40), -1.0, 0.02)
	var duck := Game.player
	if duck and absf(duck.global_position.x - global_position.x) < 260.0:
		Game.kick += Vector2(0, 0.35)
		if duck.on_floor and duck.state == Duckling.S.FREE:
			duck.body.squash_vel += Vector2(0.9, -1.2)
	for i in _hops.size():
		_hops[i] = randf_range(26.0, 52.0)


func _process(dt: float) -> void:
	for i in _pebbles.size():
		_hops[i] -= 420.0 * dt
		_pebbles[i].y = maxf(0.0, _pebbles[i].y + _hops[i] * dt)
	queue_redraw()
	_front.queue_redraw()


# --------------------------------------------------------------------------- looks

func _draw() -> void:
	# The stand: two legs with a cross bar.
	for side: float in [-1.0, 1.0]:
		draw_line(HUB, Vector2(side * 24.0, -2), IRON[0], 7.0)
		draw_line(HUB, Vector2(side * 24.0, -2), IRON[2], 5.0)
		draw_line(HUB + Vector2(-1.5, 0), Vector2(side * 24.0 - 1.5, -2), IRON[3], 1.0)
		draw_rect(Rect2(side * 24.0 - 9.0, -5, 18, 5), IRON[1])
		draw_rect(Rect2(side * 24.0 - 9.0, -5, 18, 1), IRON[4])
	draw_rect(Rect2(-17, -66, 34, 4), IRON[1])
	draw_rect(Rect2(-17, -66, 34, 1), IRON[3])
	# The rods.
	for i in 2:
		var x: float = PISTONS[i].x
		var y := table_y(i) + 10.0
		draw_rect(Rect2(x - 4, y, 8, FOOT - y + 4.0), IRON[0])
		draw_rect(Rect2(x - 3, y, 6, FOOT - y + 4.0), IRON[4])
		draw_rect(Rect2(x - 3, y, 2, FOOT - y + 4.0), IRON[5])
		draw_rect(Rect2(x + 1, y, 1, FOOT - y + 4.0), IRON[2])
		draw_rect(Rect2(x - 9, FOOT - 2, 18, 8), IRON[1])  # The gland it slides through, always wet with oil.
		draw_rect(Rect2(x - 9, FOOT - 2, 18, 1), IRON[4])
		draw_rect(Rect2(x - 6, FOOT - 4, 12, 2), BRASS[1])
	_wheel()


func _wheel() -> void:
	for i in 6:  # Spokes that get thinner towards the rim.
		var a := angle + TAU * i / 6.0
		var d := Vector2.from_angle(a)
		var s := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([HUB + d * 8.0 + s * 4.0, HUB + d * (R - 6.0) + s * 2.0, HUB + d * (R - 6.0) - s * 2.0, HUB + d * 8.0 - s * 4.0]), IRON[1])
		var lit := s if s.y < 0.0 else -s
		draw_line(HUB + d * 8.0 + lit * 3.0, HUB + d * (R - 6.0) + lit * 1.5, IRON[3], 1.0)
	draw_arc(HUB, R - 3.0, 0.0, TAU, 72, IRON[0], 11.0)
	draw_arc(HUB, R - 3.0, 0.0, TAU, 72, IRON[2], 9.0)
	draw_arc(HUB, R + 0.5, PI * 1.05, PI * 1.95, 40, IRON[5], 1.0)
	draw_arc(HUB, R - 6.5, PI * 0.1, PI * 0.9, 40, IRON[3], 1.0)
	for i in 20:  # Worn paint that shows how it turns.
		if i % 5 != 2:
			var a := angle + TAU * i / 20.0
			draw_arc(HUB, R - 3.0, a, a + 0.09, 4, IRON[1], 5.0)
	draw_circle(HUB, 11.0, IRON[0])
	draw_circle(HUB, 9.5, IRON[2])
	draw_circle(HUB, 5.0, BRASS[1])
	draw_circle(HUB + Vector2(-1, -1), 2.0, BRASS[2])


func _draw_front() -> void:
	for i in TREADS:
		var p := tread_at(i).round()
		_front.draw_rect(Rect2(p + Vector2(-TREAD.x * 0.5, 0), TREAD), IRON[0])
		_front.draw_rect(Rect2(p + Vector2(-TREAD.x * 0.5 + 1, 0), Vector2(TREAD.x - 2, 4)), BRASS[1])
		_front.draw_rect(Rect2(p + Vector2(-TREAD.x * 0.5 + 1, 0), Vector2(TREAD.x - 2, 1)), BRASS[2])
		for k in 5:
			_front.draw_rect(Rect2(p + Vector2(-TREAD.x * 0.5 + 4 + k * 5, 2), Vector2(2, 1)), BRASS[0])
	for i in 2:
		_front.draw_texture(TABLE_ART, Vector2(PISTONS[i].x - 22.0, table_y(i)).round())
	for p in _pebbles:
		_front.draw_rect(Rect2(Vector2(p.x, -2.0 - p.y).round(), Vector2(2, 2)), BRASS[1])
