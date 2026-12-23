class_name Grate
extends Node2D
## An opening to the world above. Its light is the only safe place in the pipe: crawlers stay out
## of it, poison leaves your body, and it is where you wake up if you die.
##
## Put it where the shaft meets the ceiling.

@export var color := Color("#ffd488")
@export_range(0.0, 2.0) var power := 1.0
@export var width := 92.0
@export var drop := 230.0  ## How far below the ground is.
@export var lean := 18.0  ## The beam lands this far to the side.
@export var shaft := 110.0  ## How high the shaft goes.
@export_enum("leaves", "slime", "shimmer") var falling := "leaves"
@export var sound := ""  ## What you hear of the place above.
@export var volume := -10.0
@export var note := 0  ## Which note of the flock's song it gives.

const SONG := [1.0, 1.3348, 1.4983, 1.5874, 1.4983, 1.1892, 1.3348]

var _time := randf() * 9.0
var _found := false
var _motes: Array[Vector3] = []


func _ready() -> void:
	add_to_group("lights")
	add_to_group("safe_light")
	z_index = -9
	for i in 34:
		_motes.append(Vector3(randf_range(-0.5, 0.5), randf(), randf_range(0.4, 1.3)))
	if sound != "" and not Game.muted:
		var p := AudioStreamPlayer2D.new()
		p.stream = Game.loop(sound)
		p.volume_db = volume
		p.max_distance = 620.0
		p.attenuation = 1.9
		p.position = Vector2(0, 60)
		add_child(p)
		p.play()


func covers(p: Vector2) -> bool:
	var f := (p.y - global_position.y) / drop
	return f > -0.6 and f < 1.15 and absf(p.x - global_position.x - lean * f) < width * lerpf(0.5, 0.72, f)


func _process(dt: float) -> void:
	_time += dt
	var duck := Game.player
	if duck and duck.hp > 0 and duck.on_floor and not duck.afloat and covers(duck.center()):
		duck.respawn_at = duck.global_position
		if not _found:
			_found = true
			Game.sfx("chime", -6.0, 0.0, SONG[note % SONG.size()])
			for i in 16:
				Game.fx.fumes(duck.center() + Vector2(randf_range(-20, 20), randf_range(-6, 10)), 1, color.lightened(0.4))
	if duck and absf(duck.global_position.x - global_position.x) < 420.0:
		match falling:
			"leaves":
				if randf() < dt * 0.9:
					Game.fx.feathers(global_position + Vector2(randf_range(-0.4, 0.4) * width, -shaft * 0.7), Vector2(0, 26), 1, Color("#c98f3a"))
			"slime":
				if randf() < dt * 2.2:
					Game.fx.drops(global_position + Vector2(randf_range(-0.4, 0.4) * width, 4), 1, 0.12)
	queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	if absf(seen.get_center().x - global_position.x) > 330.0 + width * 1.5:
		return
	var p := power * (0.95 + 0.05 * sin(_time * 1.7))
	if falling == "shimmer":
		p *= 0.92 + 0.08 * sin(_time * 3.1) * sin(_time * 1.9)
	var top := global_position + Vector2(-lean * shaft / drop, -shaft)
	var land := global_position + Vector2(lean, drop)
	Dark.beam(on, top, land + Vector2(lean * 0.2, 46), width * 0.95, width * 1.5, color, 1.25 * p, 0.62 * p)
	Dark.beam(on, top, land, width * 0.4, width * 0.62, color, 0.55 * p, 0.2 * p)
	Dark.glow(on, land + Vector2(0, -8), 150.0, color, 0.5 * p)  # Light that bounces off the ground.
	Dark.glow(on, global_position, width * 1.3, color, 0.4 * p)
	# The same light again in the water below.
	Dark.beam(on, land, land + Vector2(0, 74), width * 1.4, width * 0.9, color, 0.55 * p, 0.05)


func _draw() -> void:
	if absf(get_global_transform_with_canvas().origin.x - 320.0) > 330.0 + width:
		return
	var w := width * 0.5
	# Sky at the end of the shaft, then the bars across it.
	for i in 8:
		var y := -shaft + i * shaft / 8.0
		draw_rect(Rect2(-w, y, width, shaft / 8.0 + 1.0), color.lerp(Color("#22343a"), smoothstep(0.0, 0.9, i / 8.0)))
	for y: float in [-shaft + 16.0, -shaft * 0.45]:
		draw_rect(Rect2(-w, y, width, 5), Color("#1d1512"))
		draw_rect(Rect2(-w, y, width, 1), Color("#8f5637"))
	for i in int(width / 15.0) + 1:
		var x := -w + 3.0 + i * 15.0
		draw_rect(Rect2(x, -shaft, 4, shaft * 0.62), Color("#1d1512"))
		draw_rect(Rect2(x + 3, -shaft, 1, shaft * 0.62), Color("#a86a42"))
	draw_rect(Rect2(-w - 6, -4, width + 12, 9), Color("#2e4145"))
	draw_rect(Rect2(-w - 6, 4, width + 12, 2), Color("#8ba294"))
	draw_rect(Rect2(-w - 6, 6, width + 12, 1), Color("#131d21"))
	# Dust turning in the beam.
	for m in _motes:
		var f := fposmod(m.y + _time * 0.02 * m.z, 1.0)
		var p := Vector2(m.x * width * lerpf(0.95, 1.4, f) + lean * f + sin(_time * 0.7 * m.z + m.x * 20.0) * 7.0, f * drop)
		draw_rect(Rect2(p.round(), Vector2.ONE * (1.0 if m.z < 1.05 else 2.0)),
				Color(color.lightened(0.45), 0.75 * sin(f * PI) * absf(sin(_time * 0.8 * m.z + m.y * 30.0))))
