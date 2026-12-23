class_name PullHandle
extends Node2D
## Something to hook the umbrella's handle on and pull: an iron ring on a chain that runs out of a box
## on the wall, or a lever if it is close to the floor. Once it gives way, Game.done[flag] stays set.
##
## Its position is the ring, or the top of the lever.

@export var flag := ""
@export var text := "{up}  HOOK IT"
@export var way := 1  ## Which side the duck pulls to.
@export var weight := 1.2  ## Seconds of pulling as hard as it can.
@export_enum("auto", "chain", "lever") var look := "auto"

const TRAVEL := 20.0  ## How far the ring comes out.
const TEETH := 7  ## Clicks from one end to the other.
const TILT := 1.15  ## How far a lever goes over.
const IRON: Array[Color] = [Color("#1d2733"), Color("#495968"), Color("#7f919c"), Color("#c4ced0")]
const RUST: Array[Color] = [Color("#4b3029"), Color("#925f3e"), Color("#d6ac79")]

var pulled := 0.0
var _hooked := false
var _shown := 0.0  ## Where it is right now. It moves in small jumps, tooth by tooth.
var _box := Vector2.ZERO  ## Where the chain comes out of the wall.
var _slack := 0.0
var _chain: Rope
var _foot := Vector2.INF  ## What a lever turns around.
var _long := 30.0
var _time := randf() * 9.0


func _ready() -> void:
	z_index = 5
	add_to_group("usable")
	add_to_group("airy")
	_set_up.call_deferred()  # The floor has to be there first.


func _set_up() -> void:
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	var down := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 34), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(down)
	if look == "lever" or (look == "auto" and not hit.is_empty()):
		_long = clampf(hit.position.y - global_position.y, 16.0, 34.0) if not hit.is_empty() else 30.0
		_foot = global_position + Vector2(way * sin(0.34), cos(0.34)) * _long / cos(0.34)
	else:
		_box = global_position + Vector2(-way * 7.0, -42.0)
		_chain = Rope.new(_box, global_position.distance_to(_box), 9)
	if Game.done.has(flag):
		pulled = 1.0
		_shown = 1.0


func use_text() -> String:
	return text if Game.player.knows_tug else "IT WON'T BUDGE"


func in_reach(p: Vector2) -> bool:
	return not Game.done.has(flag) and absf(p.x - global_position.x) < 30.0 and absf(p.y - global_position.y - 20.0) < 40.0


func use() -> void:
	Game.sfx_at("clank", global_position, -8.0)
	if _chain:
		for i in range(1, _chain.points.size()):
			_chain.push(i, Vector2(randf_range(-0.5, 0.5), 0))
	if Game.player.knows_tug:
		Game.player.start_tug(self)


# --------------------------------------------------------------------------- the tug

func tug_way() -> int:
	return way


func tug_point() -> Vector2:
	if _foot != Vector2.INF:
		return _foot + Vector2.UP.rotated(way * (-0.34 + TILT * _shown)) * _long
	return global_position + Vector2(way * (2.0 + TRAVEL * _shown), 3.0 * _shown)


func tug_step(dt: float, pull: float) -> bool:
	_hooked = true
	var before := int(pulled * TEETH)
	pulled = clampf(pulled + (pull / weight if pull > 0.0 else -1.5) * dt, 0.0, 1.0)
	if int(pulled * TEETH) > before:
		Game.sfx_at("tug_click", global_position, -3.0, 0.04, 0.8 + 0.06 * int(pulled * TEETH))
	return pulled >= 1.0


func tug_end(gave_way: bool) -> void:
	_hooked = false
	if gave_way:
		Game.done[flag] = true
		Game.sfx_at("clank", global_position, 0.0, 0.05, 0.7)
		Game.fx.dust(tug_point(), 5)
		if _chain:
			for i in range(1, _chain.points.size()):
				_chain.push(i, Vector2(way * 0.5, -0.8) * i * 0.2)


func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	if _chain == null:
		return
	for i in range(1, _chain.points.size()):
		var d := _chain.points[i] - at
		if d.length() < radius:
			_chain.push(i, (d.normalized() + dir) * power * 0.7 * (1.0 - d.length() / radius))


# --------------------------------------------------------------------------- looks

func _physics_process(dt: float) -> void:
	if not _hooked and pulled > 0.0 and pulled < 1.0:  # Winds itself back in.
		var before := int(pulled * TEETH)
		pulled = maxf(0.0, pulled - dt * 2.6)
		if int(pulled * TEETH) < before:
			Game.sfx_at("tug_click", global_position, -10.0, 0.05, 1.3)
	_hooked = _hooked and Game.player != null and Game.player.state == Duckling.S.TUG
	var tooth := (floorf(pulled * TEETH) + smoothstep(0.55, 1.0, fposmod(pulled * TEETH, 1.0))) / TEETH
	_shown = move_toward(_shown, tooth, dt * 5.0)
	if _chain == null:
		return
	var duck := Game.player
	_slack = move_toward(_slack, 8.0 if pulled >= 1.0 and not _hooked else 0.0, dt * 60.0)
	_chain.gap = (_box.distance_to(global_position + Vector2(way * (2.0 + TRAVEL * _shown) * float(_shown > 0.0 or _hooked), 0)) + _slack) / (_chain.points.size() - 1)
	if duck and not _hooked:
		for i in range(1, _chain.points.size()):
			var d := _chain.points[i] - duck.center()
			if d.length() < 11.0:
				_chain.push(i, Vector2(duck.velocity.x * dt * 0.05, 0))
	_chain.tick(dt, _box, 640.0, 1.5, tug_point() if _hooked else Vector2.INF)


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()


func _ring(at: Vector2, glint: float) -> void:
	draw_arc(at + Vector2(0, 1), 5.0, 0.0, TAU, 14, IRON[0], 3.0)
	draw_arc(at, 5.0, 0.0, TAU, 14, IRON[1], 2.0)
	draw_arc(at, 5.0, -2.6, -0.6, 7, IRON[3], 1.0)
	draw_arc(at, 5.0, 0.7, 2.2, 6, RUST[1], 1.0)
	if glint > 0.0:
		var r := 4.0 * glint
		draw_line(at + Vector2(3 - r, -4), at + Vector2(3 + r, -4), Color("#fff6c8", glint), 1.0)
		draw_line(at + Vector2(3, -4 - r), at + Vector2(3, -4 + r), Color("#fff6c8", glint), 1.0)


func _draw() -> void:
	# It catches the light now and then, as long as there is something to pull.
	var glint := maxf(0.0, sin(fmod(_time, 3.4) * 9.0)) * float(fmod(_time, 3.4) < 0.35 and pulled < 1.0)
	if _foot != Vector2.INF:
		_draw_lever(glint)
	elif _chain:
		_draw_chain(glint)


func _draw_chain(glint: float) -> void:
	var b := (_box - global_position).round()
	draw_rect(Rect2(b + Vector2(-9, -15), Vector2(18, 17)), IRON[0])
	draw_rect(Rect2(b + Vector2(-8, -14), Vector2(16, 14)), IRON[1])
	draw_rect(Rect2(b + Vector2(-8, -14), Vector2(16, 1)), IRON[3])
	draw_rect(Rect2(b + Vector2(7, -13), Vector2(1, 13)), IRON[2])
	draw_rect(Rect2(b + Vector2(-6, -3), Vector2(9, 3)), RUST[1])
	draw_circle(b + Vector2(0, -7), 4.5, IRON[0])
	for i in 6:  # The cog turns while the chain runs out.
		var d := Vector2.from_angle(i * PI / 3.0 + _shown * 5.0) * 4.0
		draw_line(b + Vector2(0, -7), b + Vector2(0, -7) + d, IRON[2], 1.0)
	draw_circle(b + Vector2(0, -7), 1.5, RUST[2])
	for i in _chain.points.size() - 1:
		var p := _chain.points[i] - global_position
		var q := _chain.points[i + 1] - global_position
		draw_line(p, q, IRON[0], 3.0)
		draw_line(p, q, IRON[2] if i % 2 else IRON[1], 1.0 if i % 2 else 2.0)
		draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(2, 2)), IRON[3] if i % 2 else RUST[1])
	_ring(_chain.tip() - global_position + (_chain.tip() - _chain.points[-2]).normalized() * 3.0, glint)


func _draw_lever(glint: float) -> void:
	var f := _foot - global_position
	var top := tug_point() - global_position
	var d := (top - f).normalized()
	draw_line(f, top - d * 4.0, IRON[0], 5.0)
	draw_line(f, top - d * 4.0, IRON[1], 3.0)
	draw_line(f + Vector2(1, 0), top - d * 4.0 + Vector2(1, 0), IRON[2], 1.0)
	draw_line(top - d * 13.0, top - d * 5.0, RUST[1], 3.0)
	draw_rect(Rect2(f.round() + Vector2(-13, -4), Vector2(26, 5)), IRON[0])
	draw_rect(Rect2(f.round() + Vector2(-12, -4), Vector2(24, 3)), IRON[1])
	draw_rect(Rect2(f.round() + Vector2(-12, -4), Vector2(24, 1)), IRON[3])
	draw_circle(f, 4.0, IRON[0])
	draw_circle(f, 3.0, RUST[1])
	draw_rect(Rect2(f.round() + Vector2(-1, -2), Vector2(1, 1)), RUST[2])
	_ring(top, glint)
