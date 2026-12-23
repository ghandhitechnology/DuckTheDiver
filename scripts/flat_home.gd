class_name FlatHome
extends Node2D
## The place on the floor beside the chair. It is empty until the dog has come home. After that he
## sleeps here, and you can sleep against his side.
##
## The first time you do, it is a long sleep. Seasons of light pass over the window, and you wake up
## half grown. That is the end of the first chapter. Its position is the floor under the middle of him.

const SPOT := 14.0  ## Where you curl up, seen from the middle of him.
const SLEEP := 13.6  ## Seconds of seasons, as long as the song.
const DUSK := 2.2  ## Seconds until it is dark.
const DAWN := 1.8
const CARD_AFTER := 6.2  ## The card waits until the message about growing has gone.

## What comes by outside: the light, the sky, and what falls past the window.
const SEASONS := [
	[Color("#ff9d5c"), Color("#e79a6a"), Color("#b5653a"), Vector2(-22, 40)],  # Leaves.
	[Color("#c4dcff"), Color("#b9c9dd"), Color("#ffffff"), Vector2(-8, 26)],  # Snow.
	[Color("#d5f2b4"), Color("#a9cfd6"), Color("#ffd3dd"), Vector2(16, 18)],  # Petals.
	[Color("#ffe08a"), Color("#8fc4e6"), Color("#fff6c4"), Vector2(9, -7)],  # Seeds, going up.
]

@export var window := Rect2(881, 150, 62, 88)  ## The glass, in the world.

var t := -1.0  ## Seconds into the long sleep, or below zero.
var _card_in := -1.0
var _slide := 0.0
var _just_woke := false  ## Nobody wants to be told to sleep again right away.
var _outside := Node2D.new()
var _night := ColorRect.new()
var _look := ShaderMaterial.new()
var _music := AudioStreamPlayer.new()


func _ready() -> void:
	add_to_group("usable")
	_outside.z_as_relative = false
	_outside.z_index = -8  # Behind the wall, so it only shows in the window.
	_outside.draw.connect(_draw_outside)
	add_child(_outside)
	_look.shader = preload("res://shaders/flat_seasons.gdshader")
	_look.set_shader_parameter("man", FlatMan.PICTURE)
	_night.material = _look
	_night.size = Vector2(640, 360)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.z_as_relative = false
	_night.z_index = 61
	_night.visible = false
	add_child(_night)
	add_child(_music)
	if home():
		var dog := GoodBoyAsleep.new()
		dog.name = "GoodBoyAsleep"
		dog.flip = true  # His head is by the boots.
		add_child(dog)
		var ball := get_parent().get_node_or_null("Ball") as Node2D
		if ball:  # He went and got it.
			ball.position.x = position.x - 44.0


## Has he come back?
func home() -> bool:
	return Game.done.has("good_boy")


func use_text() -> String:
	if Game.player.grown and Game.player.food < Nest.SLEEP_COST:
		return "TOO HUNGRY TO SLEEP"
	return "{up}  SLEEP BESIDE HIM"


func in_reach(p: Vector2) -> bool:
	return home() and t < 0.0 and not _just_woke and absf(p.x - global_position.x) < 84.0 and absf(p.y - global_position.y) < 24.0


func use() -> void:
	var duck := Game.player
	if duck.grown:
		if duck.food < Nest.SLEEP_COST:
			Game.sfx("hurt", -14.0)
			return
		duck.food -= Nest.SLEEP_COST
	else:  # Nobody has to pay for this one.
		duck.dreaming = true
		t = 0.0
	duck.rest()
	duck.respawn_at = global_position + Vector2(SPOT, -1)
	_just_woke = true
	_slide = 0.6


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if _just_woke and duck and absf(duck.global_position.x - global_position.x) > 90.0:
		_just_woke = false
	if _slide > 0.0 and duck and duck.state == Duckling.S.REST:  # It shuffles up against him.
		_slide -= dt
		duck.face(1 if duck.global_position.x < global_position.x + SPOT else -1)
		duck.global_position.x = lerpf(duck.global_position.x, global_position.x + SPOT, 1.0 - pow(0.001, dt * 1.6))


func _process(dt: float) -> void:
	if _card_in > 0.0:
		_card_in -= dt
		if _card_in <= 0.0:
			get_tree().call_group("hud", "chapter_card", "THE DUCKLING", "END OF THE FIRST CHAPTER")
			Game.sfx("chime", -6.0, 0.0, 0.75)
	if t < 0.0:
		return
	t += dt
	if t - dt < DUSK * 0.4 and t >= DUSK * 0.4 and not Game.muted:
		_music.stream = preload("res://audio/flat_lullaby.wav")
		_music.volume_db = -7.0
		_music.play()
	_shine()
	if t > DUSK + SLEEP + DAWN:
		_wake()


func _wake() -> void:
	t = -1.0
	_night.visible = false
	_outside.queue_redraw()
	Game.player.grow()
	_card_in = CARD_AFTER


## 0 to 4: which season it is, with the part after the point as how far into it.
func _year() -> float:
	return clampf((t - DUSK) / SLEEP, 0.0, 0.9999) * SEASONS.size()


## Every season is a few days long. The sun comes up, wanders across the floor and is gone.
func _sun() -> float:
	if t < DUSK or t > DUSK + SLEEP:
		return 0.0
	return pow(maxf(0.0, sin(fmod(_day(), 1.0) * PI)), 0.8)


func _day() -> float:
	return (t - DUSK) / SLEEP * 9.0


func _shine() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var corner := (cam.get_screen_center_position() - Vector2(320, 180)).round()
	var season: Array = SEASONS[int(_year())]
	_night.visible = true
	_night.global_position = corner
	_look.set_shader_parameter("corner", corner)
	_look.set_shader_parameter("glass", Vector4(window.position.x, window.position.y, window.size.x, window.size.y))
	_look.set_shader_parameter("floor_y", global_position.y)
	var man := get_parent().get_node_or_null("Man") as Node2D
	if man:
		var size := FlatMan.PICTURE.get_size()
		_look.set_shader_parameter("man_at", Vector4(man.global_position.x - 60.0, man.global_position.y - 121.0, size.x, size.y))
	_look.set_shader_parameter("dark", smoothstep(0.0, DUSK, t) * (1.0 - smoothstep(DUSK + SLEEP, DUSK + SLEEP + DAWN, t)))
	_look.set_shader_parameter("sun", _sun())
	_look.set_shader_parameter("lean", lerpf(1.5, 0.05, fmod(maxf(0.0, _day()), 1.0)))
	_look.set_shader_parameter("tint", season[0])
	_outside.queue_redraw()


func _draw_outside() -> void:
	if t < 0.0:
		return
	_outside.draw_set_transform(-global_position)
	var season: Array = SEASONS[int(_year())]
	var a := smoothstep(DUSK * 0.5, DUSK, t) * (1.0 - smoothstep(DUSK + SLEEP, DUSK + SLEEP + DAWN, t))
	var bright := _sun()
	_outside.draw_rect(window, Color(Color("#0a0f22").lerp(season[1], bright), a))
	for i in 7:  # Stars, when it is dark enough.
		var at := window.position + Vector2(fposmod(i * 23.7, 58.0) + 2.0, fposmod(i * 37.1, 60.0) + 3.0)
		_outside.draw_rect(Rect2(at.round(), Vector2.ONE), Color(0.9, 0.93, 1.0, a * (1.0 - bright) * (0.5 + 0.5 * sin(t * 3.0 + i))))
	var falls: Vector2 = season[3]
	for i in 16:
		var near := 0.7 + fposmod(i * 0.37, 1.0) * 0.6
		var p := Vector2(fposmod(i * 17.3 + falls.x * t * near + sin(t * 1.4 + i) * 5.0, window.size.x), fposmod(i * 29.9 + falls.y * t * near * 1.6, window.size.y))
		_outside.draw_rect(Rect2((window.position + p).round(), Vector2(2, 1 if int(_year()) != 1 else 2)), Color(season[2], a * (0.35 + 0.65 * bright)))
