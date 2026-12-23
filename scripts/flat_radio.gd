class_name FlatRadio
extends Node2D
## The radio that has played one song for thirty years. When the dog has come home there is nobody
## left to call, and it is quiet. Its position is the floor under its little table.

const PICTURE := preload("res://art/flat_radio.png")
const GLOW := preload("res://art/glow.png")
const BEAT := 0.62  ## The waltz.

var playing := true
var _time := 0.0
var _aerial := 0.0
var _aerial_vel := 0.0


func _ready() -> void:
	z_index = -5
	add_to_group("airy")
	playing = not Game.done.has("good_boy")


func on_burst(at: Vector2, radius: float, power: float, _dir: Vector2) -> void:
	if at.distance_to(global_position + Vector2(-20, -110)) < radius * 1.6:
		_aerial_vel += signf(global_position.x - at.x) * power * 5.0


func _process(dt: float) -> void:
	_time = fposmod(Game.minutes * 60.0, 29.76)  # In time with the song.
	_aerial_vel += (-_aerial * 420.0 - _aerial_vel * 4.0) * dt
	_aerial += _aerial_vel * dt
	queue_redraw()


func _draw() -> void:
	draw_texture(PICTURE, Vector2(-39, -98))
	var foot := Vector2(-22, -88)
	var tip := foot + Vector2(-0.3 + _aerial, -1.0).normalized() * 50.0
	draw_line(foot, tip, Color("#2b1812"), 2.0)
	draw_line(foot + Vector2(1, 0), tip + Vector2(1, 0), Color("#c4ced0"), 1.0)
	draw_rect(Rect2(tip.round() - Vector2(1, 1), Vector2(3, 3)), Color("#d6d3cb"))
	var dial := Rect2(5, -83, 20, 12)
	if not playing:
		draw_rect(dial, Color("#3a2c22"))
		draw_rect(Rect2(dial.position + Vector2(13, 1), Vector2(1, 10)), Color("#6d4632"))
		return
	var on_beat := pow(1.0 - fmod(_time, BEAT) / BEAT, 3.0)
	var bar := int(_time / (BEAT * 3.0)) + 1
	var quiet := bar in [4, 8, 12, 15, 16]  # It waits for an answer.
	var loud := 0.25 if quiet else 0.6 + 0.4 * on_beat
	draw_rect(dial, Color("#ffcf7a").lerp(Color("#fff3c8"), loud * 0.6))
	for i in 7:
		draw_rect(Rect2(dial.position + Vector2(2 + i * 3, 2 if i % 2 else 4), Vector2(1, 4 if i % 2 else 2)), Color("#8a5a2c"))
	draw_rect(Rect2(dial.position + Vector2(13, 1), Vector2(1, 10)), Color("#c0392b"))
	draw_texture_rect(GLOW, Rect2(dial.get_center() - Vector2(34, 30), Vector2(68, 60)), false, Color(1.0, 0.75, 0.4, 0.3 + 0.25 * loud))
	for i in 4:  # The cloth over the speaker trembles.
		var y := -80.0 + i * 5.0
		var push := roundf(sin(_time * 90.0 + i * 1.7) * loud * 1.2)
		draw_rect(Rect2(-24 + push, y + 2, 25, 1), Color("#d5b875", 0.35 * loud))
