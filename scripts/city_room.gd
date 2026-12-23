class_name CityRoom
extends Room
## A street in Empty Windows: dusk, falling leaves, and houses that make small noises to themselves.
## The sky behind it is city_backdrop.gd and the air in front of it is sky_air.gd. If there is a boss
## here, his storm() closes the sky, and when it is over one beam of light falls where he stood.

const FORE := preload("res://art/city_fore.png")
const FORE_LOW := preload("res://art/city_fore_low.png")
## Things you hear and never see: name, loudness, lowest and highest pitch.
const UNSEEN := [["creak", -17.0, 0.6, 0.9], ["creak", -19.0, 1.0, 1.4], ["clank", -25.0, 0.3, 0.5], ["drip", -16.0, 0.7, 1.1],
	["cloth", -15.0, 0.6, 0.9], ["tink", -24.0, 0.5, 0.8]]

var air := SkyAir.new()
var _heard_in := 6.0
var _rain_sound := AudioStreamPlayer.new()
var _high_wind := AudioStreamPlayer.new()
var _fore_shown := 1.0



## After the dog has gone home, the whole city has one quiet piece. Where nothing played, nothing does.
func _music() -> String:
	return "after_rain" if track != "" and Game.done.has("good_boy") else track

func _ready() -> void:
	super()
	Game.echo(0.1, 0.6)
	music.stream = Game.loop("street_wind")
	music.volume_db = -15.0
	if not Game.muted:
		music.play()
	for v: Array in [[_rain_sound, "sky_rain"], [_high_wind, "sky_wind"]]:
		v[0].stream = Game.loop(v[1])
		v[0].volume_db = -80.0
		add_child(v[0])
	add_child(air)
	air.settle(self, backdrop.mood if backdrop is CityBackdrop else "inside")
	if backdrop is CityBackdrop:
		air.wind = backdrop.wind
		backdrop.lightning.connect(_thunder)
		backdrop.birds_rose.connect(func(at: Vector2): Game.sfx_at("sky_flock", at, -13.0, 0.0, randf_range(0.9, 1.1)))


func _process(dt: float) -> void:
	super(dt)
	air.follow(camera.position - Vector2(320, 180), dt)


func _weather(dt: float) -> void:
	super(dt)
	music.volume_db = lerpf(-15.0, -9.0, _storm)
	if backdrop is CityBackdrop:
		backdrop.storm = _storm
		air.tear = backdrop.tear
		air.after = backdrop.after
		_play(_high_wind, smoothstep(180.0, 620.0, backdrop.height()) * (1.0 - 0.7 * air.indoors), -13.0)
	air.storm = _storm
	if air.tear < 0.01:  # Once it is open it stays where it is.
		air.tear_at = boss.global_position.x if boss else duck.global_position.x
	if backdrop is CityBackdrop:
		backdrop.tear_x = clampf(air.tear_at - camera.position.x + 400.0, 90.0, 560.0)
	_play(_rain_sound, _storm * (1.0 - 0.6 * air.indoors), -8.0)
	if _storm > 0.05:
		var y: Variant = air.street_y(camera.position - Vector2(320, 180))
		if y != null and randf() < dt * 70.0 * _storm:
			Game.fx.drops(Vector2(camera.position.x + randf_range(-320, 320), y), 1, 0.35)
	_heard_in -= dt
	if _heard_in < 0.0 and duck.hp > 0:
		_heard_in = randf_range(4.0, 11.0)
		var s: Array = UNSEEN.pick_random()
		Game.sfx_at(s[0], duck.global_position + Vector2((1.0 if randf() < 0.5 else -1.0) * randf_range(220, 460), randf_range(-160, 20)), s[1], 0.0, randf_range(s[2], s[3]))


## A loop that is only there when there is something to hear.
func _play(p: AudioStreamPlayer, much: float, loud: float) -> void:
	p.volume_db = loud + linear_to_db(maxf(much, 0.0001))
	if much > 0.01 and not p.playing and not Game.muted:
		p.play(randf() * 3.0)
	elif much <= 0.01 and p.playing:
		p.stop()


## The storm is far away, so the sound takes its time.
func _thunder() -> void:
	await get_tree().create_timer(randf_range(1.1, 2.4)).timeout
	if is_inside_tree():
		Game.sfx("sky_thunder", -9.0, 0.0, randf_range(0.8, 1.05))


## A few dark shapes close to the camera, above and below the place where you play.
func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	_fore_shown = move_toward(_fore_shown, 0.35 if _locked else 0.92, 0.02)
	var mood: String = backdrop.mood if backdrop is CityBackdrop else "inside"
	if mood == "inside" or mood == "high":
		return
	for f: Array in [[FORE, 420.0, -112.0 - clampf(absf(corner.y) * 0.3, 0.0, 90.0)], [FORE_LOW, 0.0, 306.0 - (corner.y - 10.0) * 1.3]]:
		if f[2] > 360.0 or f[2] < -188.0 or (f[0] == FORE and mood == "stop"):
			continue
		var x := -fposmod(corner.x * 1.3 + f[1], 1280.0)
		while x < 640.0:
			front.draw_texture(f[0], (corner + Vector2(x, f[2])).round(), Color(1, 1, 1, _fore_shown))
			x += 1280.0
