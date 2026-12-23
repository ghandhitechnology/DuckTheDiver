class_name ShopRoom
extends CityRoom
## The supermarket. The street stays outside: here it is dark, and the last light comes from a hole
## in the roof, two shop windows, and whatever still gets a little power. It is a gentler darkness than
## The Long Throat's. You can always see where you are going.

@export var ambient := Color(0.38, 0.44, 0.55)
@export var mist := 0.16
@export var roof := -300.0  ## Above this it is still evening.

## Things you hear and never see: name, loudness, lowest and highest pitch.
const NEARBY := [["can_hit", -20.0, 0.7, 1.0], ["creak", -17.0, 0.6, 1.0], ["drip", -13.0, 0.7, 1.2], ["trolley_roll", -25.0, 0.6, 0.8],
	["bat_click", -21.0, 0.7, 0.9], ["shop_paper", -17.0, 0.7, 1.0], ["skitter", -19.0, 0.9, 1.3], ["cloth", -16.0, 0.6, 0.9]]

var _dark := Dark.new()
var _specks: Array[Dictionary] = []


func _ready() -> void:
	add_child(_dark)
	super()
	Game.echo(0.2, 0.7)
	add_to_group("lights")
	music.stream = Game.loop("shop_air")
	music.volume_db = -14.0
	if not Game.muted:
		music.play()
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("darkness", 1.0)
	m.set_shader_parameter("ambient", Vector3(ambient.r, ambient.g, ambient.b))
	m.set_shader_parameter("mist", mist)
	m.set_shader_parameter("noise", preload("res://art/noise.png"))
	m.set_shader_parameter("light_map", _dark.texture)
	for i in 34:
		_specks.append({"p": Vector2(randf() * 700, randf() * 400), "d": randf_range(0.6, 1.4), "w": randf() * 9.0})


func shine(on: Node2D, seen: Rect2) -> void:
	if duck.hp > 0:
		Dark.glow(on, duck.center(), 165.0, Color("#e2e2dc"), 0.5)
		Dark.glow(on, duck.center(), 44.0, Color("#fbf4e4"), 0.42)
	if duck.umbrella.open > 0.4:
		Dark.glow(on, duck.canopy_center(), 46.0, Color("#ff9a80"), 0.3)
	if duck.umbrella.tension > 0:
		Dark.glow(on, duck.canopy_center(), 50.0, Color("#ffd070"), 0.2 * duck.umbrella.tension)
	if seen.position.y < roof:  # The open sky over the roof.
		on.draw_rect(Rect2(seen.position.x, seen.position.y, seen.size.x, roof - seen.position.y), Color(0.5, 0.5, 0.5))


func _weather(dt: float) -> void:
	_heard_in -= dt
	if _heard_in < 0.0 and duck.hp > 0:
		_heard_in = randf_range(4.0, 10.0)
		var s: Array = NEARBY.pick_random()
		Game.sfx_at(s[0], duck.global_position + Vector2((1.0 if randf() < 0.5 else -1.0) * randf_range(240, 460), randf_range(-160, 20)), s[1], 0.0, randf_range(s[2], s[3]))


func _screen() -> void:
	super()
	var corner := camera.position - Vector2(320, 180)
	_dark.follow(corner)
	(post.material as ShaderMaterial).set_shader_parameter("view_corner", corner.round())


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	for m in _specks:  # Thirty years of dust. It only shows where there is light.
		var p := Vector2(fposmod(m.p.x - corner.x * 0.85 * m.d + sin(_shake_t * 0.3 + m.w) * 14.0, 660.0) - 10.0,
				fposmod(m.p.y - corner.y * 0.85 * m.d + _shake_t * 3.0 * m.d, 380.0) - 10.0)
		front.draw_rect(Rect2((corner + p).round(), Vector2.ONE * (1.0 if m.d < 1.15 else 2.0)),
				Color(1.0, 0.92, 0.82, 0.12 + 0.34 * absf(sin(_shake_t * 0.6 + m.w))))
