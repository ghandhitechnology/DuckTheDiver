class_name SkySwarm
extends MeshInstance2D
## Leaves, dust, seeds, fireflies, rain, birds or bats. One of these is a whole swarm in one draw call,
## and all of its movement happens in shaders/sky_swarm.gdshader.

const KINDS := ["leaf", "dust", "seed", "firefly", "rain", "flock", "lone", "bat"]
const BITS := preload("res://art/sky_bits.png")
const LOOK := preload("res://shaders/sky_swarm.gdshader")

var paint := ShaderMaterial.new()


static func make(kind: String, count: int, tint: Color, near := 1.0) -> SkySwarm:
	var s := SkySwarm.new()
	s.mesh = _squares(count, KINDS.find(kind) + int(near * 7.0))
	s.texture = BITS
	s.paint.shader = LOOK
	s.paint.set_shader_parameter("kind", KINDS.find(kind))
	s.paint.set_shader_parameter("tint", tint)
	s.paint.set_shader_parameter("near", near)
	s.paint.set_shader_parameter("tones", PackedVector3Array([Vector3(0.44, 0.45, 0.28), Vector3(0.55, 0.52, 0.32), Vector3(0.62, 0.52, 0.32),
			Vector3(0.5, 0.36, 0.24), Vector3(0.34, 0.39, 0.27)]))
	s.material = s.paint
	return s


## All squares of a swarm. The shader does not care where they are, only which numbers they carry.
static func _squares(count: int, seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 977 + 5
	var at := PackedVector2Array()
	var uv := PackedVector2Array()
	var luck := PackedColorArray()
	var order := PackedInt32Array()
	for i in count:
		var p := Vector2(r.randf() * 640.0, r.randf() * 360.0)
		var c := Color(r.randf(), r.randf(), r.randf(), r.randf())
		for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			at.append(p)
			uv.append(k)
			luck.append(c)
		var b := i * 4
		order.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = at
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_COLOR] = luck
	data[Mesh.ARRAY_INDEX] = order
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	m.custom_aabb = AABB(Vector3(-100, -100, 0), Vector3(840, 560, 1))  # Never taken for off screen.
	return m


## Between 0, when it is not drawn at all, and 1.
func many(amount: float) -> void:
	visible = amount > 0.01
	if visible:
		paint.set_shader_parameter("amount", amount)


func follow(corner: Vector2, gone: float) -> void:
	if visible:
		paint.set_shader_parameter("corner", corner)
		paint.set_shader_parameter("gone", gone)
