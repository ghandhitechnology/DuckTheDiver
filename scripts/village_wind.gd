@tool
class_name VillageWind
extends WindZone
## The wind over the drowned village. It comes in gusts, once from one side and once from the other. The
## weathercocks turn into it before it is there, the water shows it, and somewhere below a bell answers.
##
## Boats sail in it, cloth and reeds bend in it, and a duck feels it only in a glide.

signal gust(way: float)  ## It has turned and will be here in a moment.

const POWER := 118.0
const WARNING := 1.5  ## Seconds from the turning of the weathercocks to the first breath,
const BLOWS := 5.2  ## seconds that it blows,
const PAUSE := 8.0  ## and seconds of quiet after it.
const BREEZE := 9.0  ## There is always a little.

var way := 1.0  ## The side it blows to: 1 is right.
var riding := false  ## The duck stands in a boat, and the boat takes the wind for both of them.
var _t := 3.0  ## Since the last gust was announced.
var _streaks: Array[Vector4] = []


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	add_to_group("village_wind")
	z_index = 20
	_motes.clear()
	strength = 0.0
	for i in 34:
		_streaks.append(Vector4(randf() * 700.0, randf() * 330.0, randf_range(0.7, 1.5), randf_range(18.0, 60.0)))


## Pixels a second, with a sign, for everything that is not the duck.
func now() -> float:
	return way * (BREEZE + POWER * strength)


## Turns the wind at once. Ringing one of the bells does it. side: where it comes from, -1 is the left.
func call_from(side: float) -> void:
	way = -side
	_t = 0.0
	gust.emit(way)


func _level() -> float:
	return smoothstep(WARNING, WARNING + 0.7, _t) * (1.0 - smoothstep(WARNING + BLOWS, WARNING + BLOWS + 1.6, _t))


func wind_at(point: Vector2) -> Vector2:
	var p := to_local(point)
	if p.x < 0.0 or p.x > size.x or p.y < 0.0 or p.y > size.y:
		return Vector2.ZERO
	var duck := Game.player
	if duck and point.distance_squared_to(duck.center()) < 4.0 and (riding or duck.on_floor or duck.umbrella.open < 0.12 or duck.velocity.y < -60.0):
		return Vector2.ZERO
	return Vector2(now(), 0.0) * clampf((size.y - p.y) / 24.0, 0.0, 1.0)


func _physics_process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += dt
	if _t > WARNING + BLOWS + PAUSE:
		call_from(way)
	var was := strength
	strength = _level()
	if was < 0.03 and strength >= 0.03 and Game.player:
		Game.sfx_at("village_gust", Game.player.global_position + Vector2(-way * 200.0, -60.0), -2.0)


func _process(dt: float) -> void:
	if Engine.is_editor_hint():
		return
	if strength > 0.02:
		for i in _streaks.size():
			var m := _streaks[i]
			m.x = fposmod(m.x + now() * m.z * 3.0 * dt, 760.0)
			_streaks[i] = m
		if randf() < strength * dt * 5.0 and Game.player:
			var at := Game.player.global_position + Vector2(randf_range(-330, 330) - way * 160.0, randf_range(-150, 40))
			Game.fx.leaves(at, Vector2(now() * 1.4, randf_range(-20, 12)), 1, [Color("#c49a4a"), Color("#8f7b3e"), Color("#5d6b44")].pick_random())
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 1, 1, 0.08))
	if strength < 0.02:
		return
	var corner := -get_global_transform_with_canvas().origin
	for m in _streaks:
		var p := corner + Vector2(m.x - 60.0, m.y)
		if p.y > size.y - 6.0:
			continue
		var bend := sin(m.x * 0.02 + m.y) * 2.2
		var f := strength * (0.6 + 0.4 * sin(m.x * 0.011 + m.y))
		var a := p - Vector2(way * m.w * 0.5, bend)
		draw_line(p.round(), a.round(), Color(1.0, 0.94, 0.76, 0.24 * f), 1.0)
		draw_line(a.round(), (p - Vector2(way * m.w, 0)).round(), Color(1.0, 0.94, 0.76, 0.11 * f), 1.0)
