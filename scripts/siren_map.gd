class_name SirenMap
extends RefCounted
## What the sky can see. For every few pixels of a room it knows the first thing that rain falls on, how thick
## that is, and the ground that smog lies on. The shaders of the siren read it as a picture, so rain ends on every
## roof and ledge, and smog fills every hollow, without anybody having to say where they are.
##
## Boats and lids move, so it keeps looking: a few places every step, going round and round over what is on screen.

const STEP := 4.0

var from := 0.0
var count := 0
var texture: ImageTexture
var lowest := 0.0  ## The deepest place that smog can lie in.

var _data := PackedFloat32Array()  ## Four numbers for every place: roof, ground, thickness (0 is water), and 1 if it is land.
var _room: Node2D
var _high := 0.0
var _deep := 0.0
var _flood := 0.0
var _down := PhysicsRayQueryParameters2D.new()
var _under := PhysicsRayQueryParameters2D.new()
var _dirty := false
var _next := 0
var _waters: Array[Node] = []
var _roofs: Array[Shelter] = []


func _init(room: Node2D, flood: float) -> void:
	_room = room
	_flood = flood
	var b: Rect2 = room.bounds
	from = b.position.x - 40.0
	count = mini(4096, int((b.size.x + 80.0) / STEP))
	_high = b.position.y - 40.0
	_deep = b.end.y + 60.0
	_data.resize(count * 4)
	for w in room.find_children("*", "Node2D", true, false):
		if w is MarshWater:
			_waters.append(w)
		elif w is Shelter:
			_roofs.append(w)
	_down.collision_mask = 1
	_under.collision_mask = 1
	_under.hit_from_inside = true
	lowest = flood
	for i in count:
		look(i)
		if _data[i * 4 + 1] < _deep:
			lowest = maxf(lowest, _data[i * 4 + 1])
	_upload()


func place(x: float) -> int:
	return clampi(int((x - from) / STEP), 0, count - 1)


## The first thing that rain hits at x.
func roof(x: float) -> float:
	return _data[place(x) * 4]


func ground(x: float) -> float:
	return _data[place(x) * 4 + 1]


func thick(x: float) -> float:
	return _data[place(x) * 4 + 2]


func is_water(x: float) -> bool:
	return _data[place(x) * 4 + 2] <= 0.0


func look(i: int) -> void:
	var space := _room.get_world_2d().direct_space_state
	var x := from + (i + 0.5) * STEP
	_down.from = Vector2(x, _high)
	_down.to = Vector2(x, _deep)
	var hit := space.intersect_ray(_down)
	var top := _deep
	var thickness := 60.0
	if not hit.is_empty():
		top = hit.position.y
		var on: Object = hit.collider
		if on is Solid:
			thickness = on.global_position.y + on.size.y - top
		elif not on is StaticBody2D or on.is_in_group("one_way"):
			thickness = 6.0
	_under.from = Vector2(x, _flood - 1.0)
	_under.to = Vector2(x, _deep)
	hit = space.intersect_ray(_under)
	var bottom: float = _deep if hit.is_empty() else hit.position.y
	if not hit.is_empty() and hit.normal == Vector2.ZERO:
		bottom = -9999.0  # It began inside the ground: this place stands out of the smog.
	for w in _waters:
		if is_instance_valid(w) and x > w.global_position.x and x < w.global_position.x + w.width:
			var y: float = w.global_position.y
			if y < top:
				top = y
				thickness = 0.0
			if bottom > _flood:
				bottom = minf(bottom, y)
	for s in _roofs:
		if is_instance_valid(s) and x > s.global_position.x and x < s.global_position.x + s.size.x and s.global_position.y < top:
			top = s.global_position.y
			thickness = 6.0
	var k := i * 4
	if _data[k] != top or _data[k + 1] != bottom or _data[k + 2] != thickness:
		_data[k] = top
		_data[k + 1] = bottom
		_data[k + 2] = thickness
		_data[k + 3] = 1.0
		_dirty = true


## Looks again at a few places on the screen.
func refresh(left: float, many := 10) -> void:
	var a := place(left - 24.0)
	var wide := int(690.0 / STEP)
	for i in many:
		_next = (_next + 1) % wide
		if a + _next < count:
			look(a + _next)
	if _dirty:
		_upload()


func _upload() -> void:
	_dirty = false
	var picture := Image.create_from_data(count, 1, false, Image.FORMAT_RGBAF, _data.to_byte_array())
	if texture == null:
		texture = ImageTexture.create_from_image(picture)
	else:
		texture.update(picture)
