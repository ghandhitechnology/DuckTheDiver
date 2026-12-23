@tool
class_name Pour
extends Node2D
## Water, or worse, falling out of a pipe. Its top is where it leaves the pipe.

@export var width := 22.0
@export var drop := 120.0
@export var toxic := false
@export var mouth := true  ## Also draws the pipe it comes from.
@export var volume := -14.0

const MOUTH := preload("res://art/pipe_mouth.png")

var _time := randf() * 9.0
var _mist := 0.0


func _ready() -> void:
	z_index = -3
	if Engine.is_editor_hint():
		return
	if toxic:
		add_to_group("lights")
	if not Game.muted:
		var p := AudioStreamPlayer2D.new()
		p.stream = Game.loop("pour")
		p.volume_db = volume
		p.pitch_scale = clampf(26.0 / width, 0.6, 1.3)
		p.max_distance = 520.0
		p.attenuation = 1.8
		p.position = Vector2(0, drop)
		add_child(p)
		p.play(randf() * 3.0)


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or Game.player == null:
		return
	if absf(global_position.x - Game.player.global_position.x) > 460.0:
		return
	_time += dt
	_mist -= dt
	if _mist < 0.0:
		_mist = 0.05
		var at := global_position + Vector2(randf_range(-0.5, 0.5) * width, drop)
		if toxic:
			Game.fx.fumes(at, 1, Color("#b6e04a"))
		else:
			Game.fx.drops(at, 1, 0.4)
		get_tree().call_group("water", "poke", at.x, randf_range(6.0, 20.0))
	queue_redraw()


func shine(on: Node2D, seen: Rect2) -> void:
	if absf(seen.get_center().x - global_position.x) < 420.0:
		Dark.beam(on, global_position + Vector2(0, 8), global_position + Vector2(0, drop), width * 2.8, width * 3.6, Color("#9be03a"), 0.5, 0.6)
		Dark.glow(on, global_position + Vector2(0, drop), 60.0, Color("#9be03a"), 0.5)


func _draw() -> void:
	if mouth:
		draw_texture(MOUTH, Vector2(-32, -44))
	var tones: Array[Color] = [Color("#3f6b69"), Color("#7fb0a4"), Color("#d5eedd")]
	if toxic:
		tones = [Color("#33561a"), Color("#6f9c26"), Color("#cbe85c")]
	var w := int(width)
	for i in w:  # Each column falls at its own speed.
		var x := i - w * 0.5
		var edge := absf(x) / (w * 0.5)
		var spill := (1.0 - edge) * 5.0
		draw_rect(Rect2(x, 6.0 - spill, 1, drop - 6.0 + spill), Color(tones[0], 0.9 - edge * 0.35))
		var speed := 190.0 + 60.0 * sin(i * 12.9)
		for k in 3:
			var ln := 16.0 + 14.0 * sin(i * 7.3 + k * 2.1)
			var y := fposmod(_time * speed + i * 37.7 + k * drop * 0.37, drop + ln) - ln
			var a := maxf(y, 4.0 - spill)
			var b := minf(y + ln, drop)
			if b > a and k < 2 + int(edge < 0.5):
				draw_rect(Rect2(x, a, 1, b - a), tones[1 + k % 2])
	for i in 7:  # Foam where it lands.
		var x := (i - 3) * w / 5.0 + sin(_time * 7.0 + i * 2.0) * 1.5
		var r := 2.0 + absf(sin(_time * 5.0 + i * 1.7)) * 2.4
		draw_rect(Rect2(roundf(x - r), roundf(drop - r), roundf(r * 2.0), roundf(r)), tones[2 if i % 2 else 1])
