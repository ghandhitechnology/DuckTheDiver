class_name VillageDeepBell
extends Node2D
## The great bell went down with the tower. When the wind blows the water moves it a little, and you hear
## it from below. It answers when somebody rings one of the small bells.
##
## Its position is where it hangs, under the water.

const BELL := preload("res://art/vl_great_bell.png")
const GLOW := preload("res://art/glow.png")

var _a := 0.0
var _vel := 0.0
var _shine := 0.0
var _bubble := 0.0
var _water: VillageWater
var _shimmer := Node2D.new()  ## What you see of it through the water.


func _ready() -> void:
	add_to_group("village_deep_bell")
	z_index = -4
	_shimmer.z_as_relative = false
	_shimmer.z_index = 16
	_shimmer.draw.connect(_draw_shimmer)
	add_child(_shimmer)
	await get_tree().process_frame
	_water = get_tree().get_first_node_in_group("village_water")
	for w: VillageWind in get_tree().get_nodes_in_group("village_wind"):
		w.gust.connect(func(_way: float): toll(0.35, 2.4))


func answer(after: float) -> void:
	toll(1.0, after)


## hard: 0 to 1. after: seconds, because sound takes its time down there.
func toll(hard: float, after := 0.0) -> void:
	if after > 0.0:
		await get_tree().create_timer(after, false).timeout
		if not is_inside_tree():
			return
	var duck := Game.player
	if duck == null:
		return
	_vel += 1.5 * hard * (1.0 if _a <= 0.0 else -1.0)
	_shine = maxf(_shine, hard)
	# Water carries sound far. It is never further away than the edge of hearing.
	var at := global_position
	at.x = clampf(at.x, duck.global_position.x - 330.0, duck.global_position.x + 330.0)
	Game.sfx_at("village_deep_bell", at, lerpf(-11.0, -1.0, hard), 0.0)
	if _water and absf(duck.global_position.x - global_position.x) < 500.0:
		for i in 6:
			_water.poke(global_position.x + (i - 2.5) * 16.0, -14.0 * hard)


func _process(dt: float) -> void:
	if Game.player == null or absf(Game.player.global_position.x - global_position.x) > 460.0:
		return
	_vel += (-_a * 5.0 - _vel * 0.5) * dt
	_a += _vel * dt
	_shine = move_toward(_shine, 0.0, dt * 0.22)
	_bubble -= dt * (1.0 + _shine * 14.0)
	if _bubble < 0.0 and _water:
		_bubble = randf_range(1.0, 2.6)
		var x := global_position.x + randf_range(-20, 20)
		_water.poke(x, -4.0)
		Game.fx.bubble(Vector2(x, _water.global_position.y - 1.0), Color("#e8e0b8"))
	_shimmer.queue_redraw()


## In rows, and every row a little beside the last one, because the water never quite lies still.
func _draw_shimmer() -> void:
	var beat := 0.8 + 0.2 * sin(Game.time * 1.7)
	_shimmer.draw_texture_rect(GLOW, Rect2(-62, -34, 124, 108), false, Color(1.0, 0.78, 0.4, 0.13 * beat + 0.5 * _shine))
	var size := BELL.get_size()
	for y in range(0, int(size.y), 2):
		var bend := sin(Game.time * 1.9 + y * 0.32) * (0.8 + 1.8 * _shine) + _a * y * 0.8
		var there := (0.4 + 0.45 * _shine) * (1.0 - 0.45 * y / size.y)
		_shimmer.draw_texture_rect_region(BELL, Rect2(roundf(-size.x * 0.5 + bend), y, size.x, 2), Rect2(0, y, size.x, 2), Color(1.0, 0.94, 0.74, there))
