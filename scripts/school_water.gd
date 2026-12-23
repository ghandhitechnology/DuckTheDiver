class_name SchoolWater
extends Sewer
## Thirty years of rain, standing in the school. It is clean, dark and quite still. You float on it,
## and you can see that it goes on below.


func _ready() -> void:
	super()
	_mesh_mat.shader = preload("res://shaders/school_water.gdshader")
	_mesh_mat.set_shader_parameter("noise", preload("res://art/noise.png"))
	_mesh_mat.set_shader_parameter("depth", depth)
	var under := Node2D.new()  # The dining hall. It is drawn here, so the water always covers all of it.
	under.z_as_relative = false
	under.z_index = -6
	add_child(under)
	under.draw.connect(func(): under.draw_texture(preload("res://art/sc_deep.png"), Vector2(0, depth - 176.0)))


## Somewhere under the surface something shifts, once in a while.
func _process(dt: float) -> void:
	super(dt)
	if visible and randf() < dt * 0.5:
		poke(global_position.x + randf() * width, randf_range(-7, 7))
	if randf() < dt * 0.14 and Game.player:
		Game.sfx_at("school_lap", Vector2(clampf(Game.player.global_position.x + randf_range(-260, 260), global_position.x, global_position.x + width), global_position.y), -14.0, 0.2)
