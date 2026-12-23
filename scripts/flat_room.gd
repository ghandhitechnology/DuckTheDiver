class_name FlatRoom
extends CityRoom
## The flat of M. and his daughter. The wind stays outside, and so do the leaves. There is only dust in
## here, and it is golden wherever the lamp reaches.

@export var warm_from := 848.0  ## Everything right of this is lamplit.


func _ready() -> void:
	super()
	Game.echo(0.06, 0.3)
	music.volume_db = -25.0


## Here you only hear the radio, until there is nobody left to call.
func _music() -> String:
	return "after_rain" if Game.done.has("good_boy") else ""


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	for m in _motes:
		var p := Vector2(fposmod(m.p.x - corner.x * 0.9 * m.d - _shake_t * 4.0 * m.d + sin(_shake_t * 0.3 + m.w) * 9.0, 640.0),
				fposmod(m.p.y - corner.y * 0.9 * m.d + sin(_shake_t * 0.5 + m.w) * 12.0 - _shake_t * 1.2, 206.0) + 94.0 - corner.y)
		var warm := smoothstep(warm_from - 60.0, warm_from + 120.0, corner.x + p.x)
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.3 else 2.0)),
				Color(1.0, lerpf(0.9, 0.8, warm), lerpf(0.86, 0.5, warm), (0.1 + 0.16 * absf(sin(_shake_t * 0.8 + m.w))) * (1.0 + warm)))
