class_name DogPicture
extends SubViewport
## A picture of The Good Boy that anything can show: he himself, his afterimages, his shadow on the mist
## and what he remembers. StopDogBody puts the lines together, shaders/dog_shape.gdshader melts them into
## one soft body, and his eyes, his nose and the buckle are drawn on top.

const SIZE := Vector2i(330, 226)
const FEET := Vector2(165, 206)  ## Where the ground under him is in the picture.
const MOST_JOINTS := 128
const MOST_PARTS := 16
enum { BACK, FAR, NEAR, CURL, JAW, TONGUE, HEAD, EAR, BACK_EAR }

var shape := Node2D.new()
var marks := Node2D.new()
var _joints := PackedVector4Array()
var _balls := PackedVector4Array()
var _parts := PackedVector4Array()
var _material := ShaderMaterial.new()


func _init() -> void:
	size = SIZE
	transparent_bg = true
	disable_3d = true
	gui_disable_input = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_material.shader = preload("res://shaders/dog_shape.gdshader")
	for c: Array in [["fur", StopDogBody.FUR], ["shade", StopDogBody.SHADE], ["pink", StopDogBody.PINK], ["leather", StopDogBody.LEATHER]]:
		_material.set_shader_parameter(c[0], c[1])
	shape.material = _material
	shape.position = FEET
	marks.position = FEET
	add_child(shape)
	add_child(marks)
	shape.draw.connect(func(): shape.draw_rect(_around(), Color.WHITE))


## Only this much of the picture has him in it.
func _around() -> Rect2:
	var box := Rect2()
	for b in _balls:
		var one := Rect2(b.x - b.z, b.y - b.z, b.z * 2.0, b.z * 2.0)
		box = one if box.size == Vector2.ZERO else box.merge(one)
	box = box.grow(6.0).intersection(Rect2(-FEET, SIZE))
	return Rect2(box.position.floor(), box.size.ceil() + Vector2.ONE)


func clear() -> void:
	_joints.clear()
	_balls.clear()
	_parts.clear()


## One line of his body, as thick as radii says. blend is how softly it joins his back.
func add(points: PackedVector2Array, radii: PackedFloat32Array, what: int, blend := 0.0) -> void:
	if _parts.size() >= MOST_PARTS or _joints.size() + points.size() > MOST_JOINTS:
		push_warning("The dog has too many joints")
		return
	var first := _joints.size()
	var box := Rect2(points[0], Vector2.ZERO)
	for i in points.size():
		_joints.append(Vector4(points[i].x, points[i].y, radii[i], 0.0))
		box = box.expand(points[i])
	var middle := box.get_center()
	var far := 0.0
	for i in points.size():
		far = maxf(far, middle.distance_to(points[i]) + radii[i])
	_balls.append(Vector4(middle.x, middle.y, far, blend))
	_parts.append(Vector4(first, _joints.size() - 1, what, 0.0))


## Takes the picture, in this frame.
func take(strap_at := Vector2.ZERO, neck := Vector2.UP, tug := Vector2.ZERO, worn := true, height := 0.0, leaning := 0.0, facing := 0.0) -> void:
	var joints := _joints.duplicate()
	joints.resize(MOST_JOINTS)
	var balls := _balls.duplicate()
	balls.resize(MOST_PARTS)
	var parts := _parts.duplicate()
	parts.resize(MOST_PARTS)
	_material.set_shader_parameter("joint", joints)
	_material.set_shader_parameter("ball", balls)
	_material.set_shader_parameter("part", parts)
	_material.set_shader_parameter("parts", _parts.size())
	_material.set_shader_parameter("strap", Vector4(strap_at.x, strap_at.y, neck.x, neck.y))
	_material.set_shader_parameter("tug", tug)
	_material.set_shader_parameter("worn", float(worn))
	_material.set_shader_parameter("ground", height)
	_material.set_shader_parameter("crease", leaning)
	_material.set_shader_parameter("facing", facing)
	shape.queue_redraw()
	marks.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## The same lines as another picture, for an afterimage.
func copy(from: DogPicture) -> void:
	_joints = from._joints.duplicate()
	_balls = from._balls.duplicate()
	_parts = from._parts.duplicate()


## Shows it on something, with the ground under him at (0, 0).
func put(on: Node2D, offset := Vector2.ZERO) -> void:
	on.draw_texture(get_texture(), offset - FEET)
