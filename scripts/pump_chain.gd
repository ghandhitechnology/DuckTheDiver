class_name PumpChain
extends Node2D
## The chain of the siren on the roof. Pull it, and it sounds, whenever you like. While the plant sounds it by
## itself, the chain jerks up and down as if somebody was still pulling.
## Its position is the handle at its lower end.

@export var long := 200.0

const REST := 60.0  ## Seconds until it can be pulled again.

var _rope: Rope
var _pull := 0.0
var _time := 0.0


func _ready() -> void:
	z_index = -3
	add_to_group("usable")
	add_to_group("airy")
	_rope = Rope.new(global_position - Vector2(0, long), long, 12)


## Nobody has told the duck what it is for before it has heard one.
func _free() -> bool:
	var room := get_tree().current_scene as SwampRoom
	return room != null and room.event == SwampRoom.CALM and Game.done.has("heard_siren")


func use_text() -> String:
	return "{up}  PULL THE SIREN" if SirenClock.after > REST else "IT IS STILL TREMBLING"


func in_reach(p: Vector2) -> bool:
	return _free() and absf(p.x - global_position.x) < 18.0 and absf(p.y - global_position.y - 12.0) < 40.0


func use() -> void:
	if not _free() or SirenClock.after <= REST:
		Game.sfx_at("clank", global_position, -16.0, 0.05, 1.3)
		return
	_pull = 1.0
	Game.sfx_at("tug_click", global_position, -2.0, 0.04, 0.7)
	Game.sfx_at("clank", global_position, -8.0, 0.05, 0.8)
	Game.player.body.squash_vel += Vector2(-3.0, 6.0)
	(get_tree().current_scene as SwampRoom).start_siren()


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	for i in range(1, _rope.points.size()):
		var d := _rope.points[i] - at
		if d.length() < radius:
			_rope.push(i, (d.normalized() + dir) * power * 0.8 * (1.0 - d.length() / radius))


func _physics_process(dt: float) -> void:
	_time += dt
	_pull = move_toward(_pull, 0.0, dt * 1.6)
	var room := get_tree().current_scene as PumpRoom
	var jerk := room.trembling * maxf(0.0, sin(_time * 7.0)) * 7.0 if room else 0.0
	_rope.tick(dt, global_position - Vector2(0, long - 12.0 * _pull - jerk), 640.0, 1.5)


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	var last := _rope.points[0] - global_position
	for i in range(1, _rope.points.size()):
		var p := _rope.points[i] - global_position
		draw_line(last, p, Color("#0e1a1e"), 2.0)
		for k in 3:
			var q := last.lerp(p, (k + 0.5) / 3.0).round()
			draw_rect(Rect2(q - Vector2(k % 2, 1), Vector2(1 + k % 2, 2)), Color("#69877f") if k % 2 else Color("#9bb3a0"))
		last = p
	draw_set_transform(last, (last - (_rope.points[-2] - global_position)).angle() - PI / 2.0)
	draw_line(Vector2(0, 0), Vector2(-5, 7), Color("#876631"), 2.0)
	draw_line(Vector2(0, 0), Vector2(5, 7), Color("#876631"), 2.0)
	draw_line(Vector2(-6, 8), Vector2(6, 8), Color("#d3af60"), 3.0)
	draw_line(Vector2(-6, 9), Vector2(6, 9), Color("#604824"), 1.0)
	draw_set_transform(Vector2.ZERO)
