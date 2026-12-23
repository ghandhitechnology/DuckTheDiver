class_name VillageRoom
extends SwampRoom
## The drowned village. The picture is always framed so that you see the water and what it mirrors, and it looks
## ahead of a boat that runs. Fireflies come out over the water and hide from the siren.

const WATER := 312.0
const SEEN := 112.0  ## The middle of the picture is this far above the water,
const HEAD := 50.0  ## unless you climb so high that this would no longer fit above you.
const AHEAD := 74.0  ## How far it looks ahead of a boat at full speed.

var _flies := SkySwarm.make("firefly", 26, Color("#ffe59a"))
var _lead := 0.0
var _boats: Array[Node] = []


func _ready() -> void:
	super()
	_fore = preload("res://art/vl_fore.png")
	_flies.z_as_relative = false
	_flies.z_index = 16  # Over the water, so their light goes by in front of it.
	_flies.paint.set_shader_parameter("ground", WATER + 6.0)
	add_child(_flies)
	_boats = get_tree().get_nodes_in_group("village_boats")


func _wanted() -> Vector2:
	var goal := super()
	goal.x = clampf(goal.x + _lead, bounds.position.x + 320.0, bounds.end.x - 320.0)
	goal.y = minf(WATER - SEEN, duck.global_position.y + HEAD)
	return Vector2(goal.x, clampf(goal.y, bounds.position.y + 180.0, bounds.end.y - 180.0))


func _process(dt: float) -> void:
	var run := 0.0
	for b: VillageBoat in _boats:
		if b._rider:
			run = b.speed / VillageBoat.RUN * AHEAD
	_lead = lerpf(_lead, run, 1.0 - exp(-1.6 * dt))
	super(dt)
	var corner := camera.position - Vector2(320, 180)
	_flies.global_position = corner
	_flies.many(1.0 if event == CALM else 0.0)
	_flies.follow(corner, 0.0)
