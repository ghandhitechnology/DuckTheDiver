class_name StopRoom
extends CityRoom
## The Last Stop. A street like the others, until it starts to rain on him. When he is gone it is
## only a bus stop.

## A simple storm of its own. Turn it off once CityRoom brings the storm for every room.
const OWN_RAIN := false

var _far_wall := CollisionShape2D.new()  ## Closes the other side of the arena.
var _rain := AudioStreamPlayer.new()
var _patter := AudioStreamPlayer.new()
var _song: Song
var _song_was: Array[float] = []
var _song_part := 1.0  ## 0 is silent, 1 is as always.
var _home_part := 0.0  ## The radio alone, after the rain.
var _clear := 0.0  ## The evening light that comes back.


func _ready() -> void:
	super()
	var body := StaticBody2D.new()
	body.position = Vector2(arena.end.x + 10.0, 100)
	add_child(body)
	var box := RectangleShape2D.new()
	box.size = Vector2(20, 1200)
	_far_wall.shape = box
	_far_wall.disabled = true
	body.add_child(_far_wall)
	for v: Array in [[_rain, "stop_rain"], [_patter, "stop_patter"]]:
		v[0].stream = Game.loop(v[1])
		v[0].volume_db = -80.0
		add_child(v[0])
	_song = get_node_or_null("Song")
	if _song:
		_song_was = [_song.radio_db, _song.howl_db]
	if Game.done.has("good_boy"):  # What he left behind.
		var c := StopCollar.new()
		c.position = Vector2(arena.position.x + 262.0, 300.0)
		add_child(c)
		get_tree().call_group("stop_ball", "queue_free")


func _process(dt: float) -> void:
	super(dt)
	if wall_shape:
		if boss is GoodBoy and boss.awake() and not boss.active():  # The way out stays shut until he has got up.
			if wall_shape.disabled == boss.holds_you():
				wall_shape.set_deferred("disabled", not boss.holds_you())
		if _far_wall.disabled != wall_shape.disabled:
			_far_wall.set_deferred("disabled", wall_shape.disabled)
	_mix_song(dt)
	_patter_on_cloth(dt)


## Once he has been freed, only the radio is left here, far away. He is listening to it.
func _meet(b: Node2D) -> void:
	super(b)
	b.beaten.connect(func(): Music.place = "")


## If you die just as he gives in, you wake up beside him. There is nothing left to fight.
func _back_to_nest() -> void:
	super()
	if boss is GoodBoy and not boss.active() and boss.holds_you():
		duck.global_position = Vector2(clampf(boss.global_position.x - 130.0, arena.position.x + 30.0, arena.end.x - 30.0), boss.global_position.y - 2.0)


## The song stops while he fights. Afterwards only the radio is left, and now he listens to it.
func _mix_song(dt: float) -> void:
	if _song == null or _song._voices.is_empty() or boss == null:
		return
	var fighting: bool = boss.awake()
	_song_part = move_toward(_song_part, 0.0 if fighting else 1.0, dt * (1.5 if fighting else 0.4))
	_home_part = move_toward(_home_part, 1.0 if fighting and boss.hears() else 0.0, dt * 0.3)
	_song._voices[0].volume_db = _song_was[0] + maxf(linear_to_db(maxf(_song_part, 0.0001)), linear_to_db(maxf(_home_part, 0.0001)) + 7.0)
	_song._voices[1].volume_db = _song_was[1] + linear_to_db(maxf(_song_part, 0.0001))


# --------------------------------------------------------------------------- the rain

## The rain on the umbrella, right above your head, and on his back.
func _patter_on_cloth(dt: float) -> void:
	var under: float = _storm * smoothstep(0.3, 0.9, duck.umbrella.open) * (0.0 if duck.umbrella.flipped else 1.0)
	_play(_patter, under, -4.0)
	if under > 0.1 and randf() < dt * 60.0:
		Game.fx.drops(duck.canopy_center() + Vector2(randf_range(-14, 14), -10), 1, 0.45)
	if boss is GoodBoy and boss.visible and randf() < dt * 30.0 * _storm:
		Game.fx.drops(boss.body.hip().lerp(boss.body.chest(), randf()) + Vector2(0, -19), 1, 0.35)
	if randf() < dt * 30.0 * _storm:
		for b: StopBus in get_tree().get_nodes_in_group("stop_bus"):
			Game.fx.drops(b.global_position + Vector2(randf_range(-86, 100), -116), 1, 0.4)


func _weather(dt: float) -> void:
	super(dt)
	_clear = move_toward(_clear, 1.0 if boss is GoodBoy and boss.hears() else 0.0, dt * 0.25)
	if not OWN_RAIN:
		return
	var goal: float = boss.storm() if boss else 0.0
	_storm = move_toward(_storm, goal, dt * (0.9 if goal > _storm else 0.5))
	_play(_rain, _storm, -9.0)
	for i in 3:
		if randf() < dt * 55.0 * _storm:
			Game.fx.drops(Vector2(camera.position.x + randf_range(-320, 320), 300.0), 1, 0.35)


func _play(p: AudioStreamPlayer, much: float, loud: float) -> void:
	p.volume_db = loud + linear_to_db(maxf(much, 0.0001))
	if much > 0.01 and not p.playing and not Game.muted:
		p.play(randf() * 3.0)
	elif much <= 0.01 and p.playing:
		p.stop()


func _draw_front() -> void:
	super()
	var corner := camera.position - Vector2(320, 180)
	if OWN_RAIN and _storm > 0.02:
		_draw_rain(corner)
	if _clear > 0.01:  # The clouds open on the side where home is.
		for i in 5:
			var x := -60.0 + i * 92.0 + sin(_shake_t * 0.12 + i) * 14.0
			front.draw_colored_polygon(PackedVector2Array([corner + Vector2(x, 0), corner + Vector2(x + 46, 0), corner + Vector2(x + 250, 360), corner + Vector2(x + 150, 360)]),
					Color(1.0, 0.82, 0.55, _clear * (0.05 + 0.02 * sin(_shake_t * 0.5 + i * 1.7))))
