@tool
class_name SchoolHouse
extends House
## The school. A house like the others, with its own walls and warmer light in its windows.

const SCHOOL_WALLS := preload("res://art/sc_walls.png")

## Floor, from where, and which wall: 0 tiles, 1 classroom, 2 landing, 3 corridor.
@export var zones: PackedVector3Array = []


func _paper(which: int, from: float, y: float, part: Rect2) -> void:
	var k := roundi((-y + SLAB) / STOREY) - 1
	var x := part.position.x
	while x < part.end.x:
		var u := fposmod(x - from, 256.0)
		var w := minf(256.0 - u, part.end.x - x)
		var pick := which
		for z in zones:
			if int(z.x) == k and x >= z.y - 0.5:
				pick = int(z.z)
			elif int(z.x) == k and x < z.y and x + w > z.y:
				w = z.y - x
		draw_texture_rect_region(SCHOOL_WALLS, Rect2(x, y + part.position.y, w, part.size.y), Rect2(u, pick * 176 + part.position.y, w, part.size.y))
		x += w


## Behind a hole in a floor the wall goes on.
func _draw() -> void:
	for h in holes:
		var y := -h.x * STOREY
		_paper(3, WALL, y, Rect2(h.y, 0, h.z - h.y, SLAB))
		draw_rect(Rect2(h.y, y, h.z - h.y, SLAB), Color(0.05, 0.06, 0.14, 0.5))
		draw_rect(Rect2(h.y, y, h.z - h.y, 2), Color("#10161f"))
	super()


## The evening stands right in front of the windows on this side.
func _view(at: Vector2) -> void:
	for i in 12:
		var f := i / 11.0
		draw_rect(Rect2(at + Vector2(0, i * 7), Vector2(84, 7)), Color(Color("#e2a27c").lerp(Color("#ffe0a6"), f), 0.12 + 0.42 * f))
	super(at)


func _draw_light() -> void:
	for v in views:
		var at := Vector2(v.y, -(int(v.x) + 1) * STOREY + SLAB + 36.0)
		var floor_y := -int(v.x) * STOREY
		for i in 4:
			var e := i * 6.0
			_light.draw_colored_polygon(PackedVector2Array([at + Vector2(e, e), at + Vector2(84 - e, e),
					Vector2(at.x + 170 - e, floor_y), Vector2(at.x + 52 + e, floor_y)]), Color(1.0, 0.75, 0.46, 0.062))
