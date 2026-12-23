@tool
class_name TowerGust
extends LinesGust
## A gust between the iron legs. An open umbrella catches all of it. A closed one leaves only you for it to
## push, but you are very light. The ribbons on the railing feel it first.

@export var push := 0.4  ## How much of it gets hold of you in the air without an umbrella.


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		add_to_group("tower_gusts")


func wind_at(point: Vector2) -> Vector2:
	var duck := Game.player
	if duck and point.distance_squared_to(duck.center()) < 4.0 and duck.umbrella.open < 0.12:
		return Vector2.ZERO if duck.on_floor else wind * _inside(to_local(point), 36.0) * strength * push
	return super(point)
