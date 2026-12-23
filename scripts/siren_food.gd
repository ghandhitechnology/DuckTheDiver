class_name SirenFood
extends Critter
## After the black rain everything that lives in the mud comes up for air: worms, and the beetles that hunt them.
## For half a minute the swamp is a feast, and then they are gone again.

const STAY := Vector2(24.0, 32.0)

var worm := false
var wait := 0.0  ## Seconds until it comes out.
var stay := 25.0

var _up := 0.0  ## 0 is under the ground, 1 is all the way out.


## Finds good places all over the room, more of them near the duck.
static func come_out(room: SwampRoom) -> void:
	var map := room.sky.map
	var luck := Game.fx.luck
	var duck_x := room.duck.global_position.x
	var taken: Array[float] = []
	var many := 0
	for tries in 260:
		if many >= 26:
			break
		var near := tries < 120
		var x := duck_x + luck.randf_range(-330, 330) if near else luck.randf_range(room.bounds.position.x + 30.0, room.bounds.end.x - 30.0)
		if x < room.bounds.position.x + 24.0 or x > room.bounds.end.x - 24.0:
			continue
		var y := map.roof(x)
		if near and many >= 13 or map.is_water(x) or map.thick(x) < 5.0 or y > room.bounds.end.y - 4.0:
			continue
		if absf(map.roof(x - 12.0) - y) > 1.0 or absf(map.roof(x + 12.0) - y) > 1.0 or taken.any(func(q: float) -> bool: return absf(q - x) < 26.0):
			continue
		taken.append(x)
		var f := SirenFood.new()
		f.worm = many % 3 != 2 and map.thick(x) > 30.0  # Nothing lives in a plank but beetles.
		f.kind = "beetle"
		f.roam = 10.0
		f.wait = luck.randf_range(0.0, 2.6) if near else luck.randf_range(0.0, 5.0)
		f.stay = luck.randf_range(STAY.x, STAY.y)
		f.position = Vector2(x, y)
		room.add_child(f)
		many += 1


func _ready() -> void:
	super()
	add_to_group("siren_food")
	regrow = 9999.0
	visible = false


func _process(dt: float) -> void:
	if wait > 0.0:
		wait -= dt
		if wait <= 0.0:
			visible = true
			Game.fx.dust(global_position, 2)
			if randf() < 0.4:
				Game.sfx_at("squelch", global_position, -16.0, 0.2, 1.7)
		return
	stay -= dt
	_up = move_toward(_up, 1.0 if stay > 0.8 else 0.0, dt * 1.6)
	if _gone > 0.0 or (stay <= 0.0 and _up <= 0.0):
		queue_free()
		return
	if stay < 0.8 and not worm:
		_dir = signf(_dir)
	super(dt)


func _draw() -> void:
	if not worm:
		if _up > 0.4:
			super()
		return
	# It stands out of the mud and feels around.
	var tall := 9.0 * _up
	var last := Vector2(0, 0)
	for i in 6:
		var f := (i + 1) / 6.0
		var p := Vector2(sin(_t * 2.3 + f * 3.4) * 3.6 * f + sin(_t * 0.9) * 2.0 * f, -tall * f)
		draw_line(last, p, Color("#8c4a4e") if i < 2 else Color("#d08a80"), 2.0)
		last = p
	draw_rect(Rect2((last - Vector2(1, 1)).round(), Vector2(2, 2)), Color("#f3bda6"))
	draw_rect(Rect2(-3, -1, 6, 1), Color("#1c2f2c"))
