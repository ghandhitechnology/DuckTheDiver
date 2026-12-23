@tool
class_name ShopShelf
extends Node2D
## Supermarket shelves. To a duckling they are cliffs, with the shopping still on every ledge.
##
## Its position is the bottom left corner. Every board is something to stand on.

const BACK := preload("res://art/shop_back.png")
const BOARD := preload("res://art/shop_board.png")
const POST := preload("res://art/shop_post.png")
const GOODS := preload("res://art/shop_goods.png")
const IVY := preload("res://art/ivy.png")
const ROWS := {"cans": 0, "tins": 1, "boxes": 2, "bottles": 3, "jars": 4, "towels": 5, "bare": 6, "milk": 7, "stores": 8}

@export var width := 160.0
@export var tall := 210.0
## Every board: height above the floor, and from where to where.
@export var boards: PackedVector3Array = [Vector3(42, 0, 160), Vector3(84, 0, 160), Vector3(126, 0, 160), Vector3(168, 0, 160), Vector3(210, 0, 160)]
@export var goods: PackedStringArray = ["boxes", "cans", "bottles", "tins", ""]  ## What stands on each board.
@export var foot := "bare"  ## And at the very bottom.
@export var legs := 0.0  ## Free space under it.
@export var mossy := 0
@export var random_seed := 1


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -5
	if Engine.is_editor_hint():
		return
	for b in boards:
		ShopThing.ledge(self, Rect2(b.y, -b.x, b.z - b.y, 4))


func _draw() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = random_seed
	draw_texture_rect_region(BACK, Rect2(2, -tall, width - 4, tall - legs), Rect2(0, 0, width - 4, tall - legs))
	draw_rect(Rect2(0, -legs - 8.0, width, 8.0), Color("#1d2733"))
	draw_rect(Rect2(0, -legs - 8.0, width, 1), Color("#687a88"))
	_stock(legs + 8.0, 0.0, width, foot, r)
	for i in boards.size():
		_stock(boards[i].x, boards[i].y, boards[i].z, goods[i] if i < goods.size() else "", r)
	var posts := maxi(1, roundi(width / 170.0))
	for i in posts + 1:
		var x := clampf(width * i / posts - 4.0, 0.0, width - 8.0)
		draw_texture_rect_region(POST, Rect2(x, -tall - 4.0, 8, tall + 4.0), Rect2(0, 0, 8, tall + 4.0))
	for b in boards:
		draw_texture_rect_region(BOARD, Rect2(b.y, -b.x, b.z - b.y, 10), Rect2(r.randi_range(0, 127), 0, b.z - b.y, 10))
		for e: Array in [[b.y, -1.0], [b.z, 1.0]]:  # Boards that gave way end in a bent lip.
			if e[0] > 1.0 and e[0] < width - 1.0:
				draw_line(Vector2(e[0], -b.x + 2), Vector2(e[0] + e[1] * 9.0, -b.x + 9.0), Color("#495968"), 3.0)
				draw_line(Vector2(e[0], -b.x + 1), Vector2(e[0] + e[1] * 9.0, -b.x + 8.0), Color("#91a1aa"), 1.0)
	for i in mossy:
		var b := boards[r.randi_range(0, boards.size() - 1)]
		var x := r.randf_range(b.y, maxf(b.y + 1.0, b.z - 34.0))
		draw_texture_rect_region(IVY, Rect2(x, -b.x + 6.0, 34, 40), Rect2(r.randi_range(0, 90), 0, 34, 40))


## What stands on one board. The board above it throws a shadow over it.
func _stock(y: float, from: float, to: float, kind: String, r: RandomNumberGenerator) -> void:
	if not ROWS.has(kind) or to - from < 12.0:
		return
	var x := from + 7.0
	var u := float(r.randi_range(0, 17) * 14)
	while x < to - 8.0:
		var w := minf(256.0 - u, to - 8.0 - x)
		draw_texture_rect_region(GOODS, Rect2(x, -y - 34.0, w, 34), Rect2(u, ROWS[kind] * 34, w, 34))
		x += w
		u = 0.0
	draw_rect(Rect2(from + 2.0, -y - 34.0, to - from - 4.0, 12), Color(0.02, 0.04, 0.09, 0.34))
	draw_rect(Rect2(from + 2.0, -y - 22.0, to - from - 4.0, 8), Color(0.02, 0.04, 0.09, 0.16))
