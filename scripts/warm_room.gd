class_name WarmRoom
extends SwampRoom
## The Warm Place: a broken greenhouse at the edge of the swamp, and the first minute of the game.
##
## The hatching (scripts/warm_hatch.gd) runs once in a new game. While it does, this room lends it the
## camera, the light and the silence.

var hatch: WarmHatch
var dark := NearDark.new()


## The light map of a dark room, but for a camera that can come closer.
class NearDark:
	extends Dark

	func look(corner: Vector2, zoom: float) -> void:
		_corner = corner
		_canvas.scale = Vector2.ONE * SCALE * zoom
		_canvas.position = -corner * SCALE * zoom
		_canvas.queue_redraw()


func _ready() -> void:
	add_child(dark)
	hatch = get_node_or_null("Hatch")
	var play := hatch != null and hatch.should_play()
	if play:
		Game._seen[place] = true  # Its name waits until there is somebody to read it.
	else:
		Game.done["hatched"] = true
	super()
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("noise", preload("res://art/noise.png"))
	m.set_shader_parameter("light_map", dark.texture)
	m.set_shader_parameter("ambient", Vector3(0.035, 0.05, 0.075))
	m.set_shader_parameter("mist", 0.1)
	dark.rest(not play)
	if play:
		hatch.begin(self)


func hatching() -> bool:
	return hatch != null and hatch.on


func _music() -> String:
	return "" if hatch != null and hatch.should_play() else track


func _wanted() -> Vector2:
	return hatch.focus if hatching() else super()


## Where the camera goes as soon as the duck has it back.
func usual_view() -> Vector2:
	return super._wanted()


func _process(dt: float) -> void:
	if hatching():
		_cam = hatch.focus
	super(dt)
	if not hatching():
		return
	# From close by, whole pixels of the world are too big a step.
	var z := hatch.zoom
	camera.zoom = Vector2(z, z)
	camera.position = (hatch.focus * z).round() / z + (_kick / z)
	camera.force_update_scroll()
	backdrop.follow(camera.position - Vector2(320, 180), 0.0)
	var corner := camera.position - Vector2(320, 180) / z
	dark.look(corner, z)
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("darkness", hatch.darkness)
	m.set_shader_parameter("view_corner", (corner * z).round())


## The scene is over: a room like any other.
func let_go() -> void:
	camera.zoom = Vector2.ONE
	(post.material as ShaderMaterial).set_shader_parameter("darkness", 0.0)
	dark.rest()


func _draw_front() -> void:
	if not hatching() or hatch.zoom < 1.02:
		super()
