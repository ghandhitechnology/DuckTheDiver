class_name PondCulvert
extends Node2D
## A culvert through the wall between two basins, with a small room in the middle of it. As long as the ponds are
## full it is under water, and nobody knows. Its position is the top left corner of the wall it goes through.

const FILL := preload("res://art/fill_concrete.png")
const ROOM := preload("res://art/pond_room.png")

@export var size := Vector2(200, 40)
@export var mouth := 28.0  ## How high the two openings are, measured from its floor.
@export var side := 46.0  ## How long the passage is on each side of the room.

var _shown := 0.0
var _plugs: Array[CollisionShape2D] = []
var _cover := Node2D.new()


func _ready() -> void:
	z_index = -8
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for x: float in [4.0, size.x - 4.0]:  # Nobody gets in while it is under water.
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(8, mouth)
		shape.shape = box
		shape.position = Vector2(x, size.y - mouth * 0.5)
		body.add_child(shape)
		add_child(body)
		_plugs.append(shape)
	for side_: float in [-1.0, 1.0]:  # A slope of rubble under water, so that you can swim right in.
		var edge := 0.0 if side_ < 0.0 else size.x
		var body := StaticBody2D.new()
		var slope := CollisionPolygon2D.new()
		slope.polygon = PackedVector2Array([Vector2(edge, size.y), Vector2(edge + side_ * 16.0, size.y + 14.0), Vector2(edge, size.y + 14.0)])
		body.add_child(slope)
		add_child(body)
	_cover.z_as_relative = false
	_cover.z_index = 14
	_cover.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_cover)
	_cover.draw.connect(_draw_cover)


func dry() -> bool:
	return Game.done.has("ponds_low")


func _process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	for p in _plugs:
		if p.disabled != dry():
			p.set_deferred("disabled", dry())
	var inside := Rect2(global_position, size).grow(2.0).has_point(duck.center())
	_shown = move_toward(_shown, 1.0 if inside else 0.0, dt * 2.6)
	_cover.modulate.a = 1.0 - smoothstep(0.0, 1.0, _shown)
	_cover.queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(FILL, Rect2(Vector2.ZERO, size), Rect2(global_position, size), Color(0.35, 0.42, 0.45))
	draw_texture_rect_region(ROOM, Rect2(Vector2.ZERO, size), Rect2(Vector2.ZERO, ROOM.get_size()))
	for x: float in [0.0, size.x - side]:
		draw_rect(Rect2(x, 0, side, size.y), Color("#0a161c", 0.6))


## The wall as it looks from outside: one block, like all the others. Once the water is low, there are two holes in it.
func _draw_cover() -> void:
	var tall := size.y + 84.0
	_cover.draw_texture_rect_region(FILL, Rect2(0, -5, size.x, tall), Rect2(global_position - Vector2(0, 5), Vector2(size.x, tall)))
	var y := -10.0  # As dark as Solid makes a block that begins 28 above this.
	var dark := 0.0
	while y < tall - 5.0:
		dark = minf(0.72, dark + 0.12)
		_cover.draw_rect(Rect2(0, maxf(y, -5.0), size.x, minf(14.0, y + 19.0)), Color(0.02, 0.07, 0.1, dark))
		y += 14.0
	_cover.draw_rect(Rect2(0, -5, 1, tall), Color("#6f8b7e", 0.55))
	_cover.draw_rect(Rect2(size.x - 2, -5, 2, tall), Color("#e0b87a", 0.4))
	for k in 5:  # Where the water has stood.
		_cover.draw_rect(Rect2(19 + k * 37 + (k * k * 11) % 23, 4 + k * 5 % 9, 1 + k % 2, 16 + (k * 29) % 26), Color("#0f2a30", 0.5))
	if not dry():
		return
	for x: float in [0.0, size.x - 16.0]:
		_cover.draw_rect(Rect2(x, size.y - mouth, 16, mouth), Color("#071117"))
		_cover.draw_rect(Rect2(x, size.y - mouth - 3.0, 18 if x == 0.0 else 16, 3), Color("#4a6e71"))
		for k in 4:
			_cover.draw_line(Vector2(x + 2.0 + k * 4.0, size.y - mouth), Vector2(x + 2.0 + k * 4.0, size.y - mouth + 5.0 + (k * 5) % 7), Color("#506a49"), 1.0)
