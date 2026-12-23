class_name Nest
extends Node2D
## Home: a few handfuls of straw. Your first one lies under a heat lamp that somebody left switched on.

const SLEEP_COST := 4
const HOOK := 150.0  ## Height of the hook the lamp hangs from.
const CORD := 78.0
const WORN_FOR := 38.0  ## Pixels that the nest comes along with somebody who no longer fits.

const STRAW := preload("res://art/nest_straw.png")
const LAMP := preload("res://art/lamp.png")
const LAMP_FINE := preload("res://art/warm_lamp_3.png")
const GLOW := preload("res://art/glow.png")
const BACK := [preload("res://art/warm_nest_back.png"), preload("res://art/warm_nest_back_3.png")]
const RIM := [preload("res://art/warm_nest_front.png"), preload("res://art/warm_nest_front_3.png")]
const WARM := Color(1.0, 0.68, 0.3)

@export var lamp_on := true  ## Only your first nest has a lamp.
@export var lamp_x := 0.0  ## The lamp may hang a little to the side.

var hint := ""
var power := 1.0  ## How brightly the lamp burns.
var shells := true  ## The two halves of your own egg lie beside it.
var fine := false  ## Seen from very close: use the finer pictures.
var angle := 0.0  ## The lamp swings.
var turn := 0.0

var _time := 0.0
var _glow: Texture2D = GLOW  # Other nests are made of this one, and use it too.
var _rim := Node2D.new()
var _light := Node2D.new()
var _moths: Array[Dictionary] = []
var _squash := 0.0  ## The nest gives way under somebody who has become too big for it.
var _squash_vel := 0.0
var _stuck := 0.0  ## Pixels that it is dragged along by somebody who is stuck in it.
var _lift := 0.0
var _lift_vel := 0.0
var _worn := 0.0  ## 1 while it hangs around somebody's hips.
var _was_in := false
var _crackle := 0.0


func _ready() -> void:
	z_index = 6
	add_to_group("usable")
	if not lamp_on:
		return
	add_to_group("airy")
	add_to_group("lights")
	_rim.z_as_relative = false
	_rim.z_index = 9  # In front of the duck, so that it sits in the straw and not on it.
	_rim.draw.connect(_draw_rim)
	add_child(_rim)
	_light.z_as_relative = false
	_light.z_index = 11
	_light.draw.connect(_draw_light)
	add_child(_light)
	if not Game.muted:  # You hear it from two rooms of plants away: here it is warm.
		var hum := AudioStreamPlayer2D.new()
		hum.stream = Game.loop("warm_lamp")
		hum.volume_db = -27.0
		hum.max_distance = 330.0
		hum.attenuation = 1.8
		hum.position = bulb()
		hum.autoplay = true
		add_child(hum)
	for i in 5:
		_moths.append({"w": i * 1.9, "r": randf_range(9.0, 21.0), "s": randf_range(1.2, 2.3), "fear": 0.0, "at": bulb()})


func use_text() -> String:
	return "{up}  SLEEP" if Game.player.food >= SLEEP_COST else "TOO HUNGRY TO SLEEP"


func in_reach(p: Vector2) -> bool:
	return absf(p.x - global_position.x) < 24.0 and absf(p.y - global_position.y) < 24.0


func use() -> void:
	if Game.player.food < SLEEP_COST:
		Game.sfx("hurt", -14.0)
		return
	Game.player.food -= SLEEP_COST
	Game.player.global_position.x = global_position.x
	Game.player.rest()
	if lamp_on and Game.player.grown:  # It was the right size once.
		_squash_vel = 13.0
		Game.sfx_at("warm_nest", global_position, -2.0, 0.05, 0.8)
		_straws(9)


## Where the lamp's bulb is, seen from the nest.
func bulb() -> Vector2:
	return Vector2(lamp_x, -HOOK) + Vector2(sin(angle), cos(angle)) * (CORD + 8.0)


func on_burst(at: Vector2, radius: float, strength: float, dir: Vector2) -> void:
	var to := global_position + bulb() - at
	if to.length() < radius * 1.5:
		turn += signf(to.x + dir.x * 40.0) * strength * 0.9
	for m in _moths:
		if (global_position + m.at - at).length() < radius * 1.6:
			m.fear = 1.0
	if absf(at.x - global_position.x) < radius + 20.0 and absf(at.y - global_position.y) < radius and strength > 0.5:
		_straws(int(3 * strength))


## Loose bits of the nest.
func _straws(count: int) -> void:
	if Game.fx and not fine:
		Game.fx.leaves(global_position + Vector2(randf_range(-16, 16), -6), Vector2(0, -60), count, Color("#c19750"))


func _physics_process(dt: float) -> void:
	if not lamp_on:
		return
	turn += (-sin(angle) * 9.8 * 34.0 / CORD - turn * 0.5 + sin(_time * 0.7) * 0.05) * dt
	angle = clampf(angle + turn * dt, -0.9, 0.9)
	_squash_vel += (-_squash * 210.0 - _squash_vel * 9.0) * dt
	_squash += _squash_vel * dt
	_too_small(dt)


## Half grown it barely fits in here. When it gets up, it wears the nest like a skirt for a few steps.
func _too_small(dt: float) -> void:
	var duck := Game.player
	if duck == null or not duck.grown:
		return
	var asleep := duck.state == Duckling.S.REST and absf(duck.global_position.x - global_position.x) < 20.0
	_worn = move_toward(_worn, 1.0 if _was_in and not asleep else (0.5 if asleep else 0.0), dt * 5.0)
	if asleep:
		_was_in = true
		_crackle -= dt
		if _crackle < 0.0:
			_crackle = randf_range(1.4, 3.2)
			_squash_vel += 2.0
			Game.sfx_at("warm_nest", global_position, -14.0, 0.2, 1.3)
			_straws(1)
		return
	if not _was_in:  # Back to where it belongs, in one hop.
		_stuck = move_toward(_stuck, 0.0, dt * 110.0)
		_lift_vel -= 500.0 * dt
		_lift += _lift_vel * dt
		if _lift < 0.0:
			_squash_vel += minf(8.0, absf(_lift_vel) * 0.06)
			_lift = 0.0
			_lift_vel = 0.0
		return
	_stuck = duck.global_position.x - global_position.x
	_lift = move_toward(_lift, 5.0 + 1.5 * absf(sin(duck.body.walk)), dt * 40.0)
	if absf(_stuck) > WORN_FOR or absf(duck.global_position.y - global_position.y) > 9.0:  # And off.
		_was_in = false
		_stuck = clampf(_stuck, -WORN_FOR, WORN_FOR)
		_lift_vel = 105.0
		_squash_vel = -9.0
		Game.sfx_at("pop", global_position, -9.0, 0.05, 1.4)
		_straws(6)


func _process(dt: float) -> void:
	_time += dt
	queue_redraw()
	if not lamp_on:
		return
	_rim.queue_redraw()
	_light.queue_redraw()
	for m in _moths:
		m.fear = move_toward(m.fear, 0.0, dt * 0.35)
		var a: float = _time * m.s + m.w
		var goal := bulb() + Vector2(cos(a) * m.r * (1.0 + 2.6 * m.fear), sin(a * 1.37 + m.w) * m.r * 0.55 - 26.0 * m.fear + sin(_time * 11.0 + m.w) * 1.6)
		m.at += (goal - m.at) * minf(1.0, dt * 5.0)


## For rooms that are dark, and for the first minute of the game.
func shine(on: Node2D, seen: Rect2) -> void:
	if not lamp_on or power <= 0.0 or not seen.grow(160.0).has_point(global_position):
		return
	var at := global_position + bulb()
	Dark.glow(on, at, 24.0 + 22.0 * power, Color("#ffd896"), 1.2 * power)
	Dark.beam(on, at + Vector2(0, 2), Vector2(global_position.x + angle * 60.0, global_position.y + 4.0), 9.0, 58.0 + 14.0 * power, Color("#ffd0a0"), 0.6 * power, 0.5 * power)
	Dark.glow(on, global_position + Vector2(0, -12), 52.0 + 44.0 * power, Color("#ffcb9c"), 0.6 * power)


func _flicker() -> float:
	return power * (0.94 + 0.06 * sin(_time * 11.0) * sin(_time * 3.7))


func _draw() -> void:
	if not lamp_on:
		draw_texture_rect(GLOW, Rect2(-60, -40, 120, 64), false, Color(0.75, 0.82, 1.0, 0.16))
		draw_texture(STRAW, Vector2(-27, -11))
		return
	var hook := Vector2(lamp_x, -HOOK)
	var lamp := hook + Vector2(sin(angle), cos(angle)) * CORD
	var f := _flicker()
	draw_line(hook, lamp, Color("#1b2830"), 1.0)
	draw_line(hook + Vector2(0.5, 0), lamp + Vector2(0.5, 0), Color("#5a5a4c", 0.5), 0.5)
	# A cone of warm light in flat steps, down to the nest. From close by, the light map does this.
	for i in 0 if fine else 4:
		var w := 56.0 - i * 11.0
		draw_colored_polygon(PackedVector2Array([lamp + Vector2(-5, 9), lamp + Vector2(5, 9), Vector2(w + angle * 40.0, -1), Vector2(-w + angle * 40.0, -1)]), Color(1.0, 0.74, 0.36, 0.1 * f))
	draw_texture_rect(GLOW, Rect2(-76, -48, 152, 76), false, Color(1.0, 0.6, 0.25, (0.12 if fine else 0.5) * f))
	if shells:
		_draw_shells()
	_nest(self, BACK)


## Both layers of the nest go through here, so they always move together.
func _nest(on: Node2D, pictures: Array) -> void:
	var s := Vector2(1.0 + _squash * 0.32, 1.0 - _squash * 0.4) * Vector2(1.0 - 0.42 * _worn, 1.0 + 0.12 * _worn)
	on.draw_set_transform(Vector2(_stuck, 6.0 * (1.0 - s.y) - _lift), 0.03 * sin(_stuck * 0.8) * _worn, s)
	if fine:
		on.draw_texture_rect(pictures[1], Rect2(-30, -14, 60, 22), false)
	else:
		on.draw_texture(pictures[0], Vector2(-30, -14))
	on.draw_set_transform(Vector2.ZERO)


func _draw_rim() -> void:
	_nest(_rim, RIM)


func _draw_shells() -> void:
	draw_set_transform(Vector2(33, -3), 2.5)
	WarmShell.half(self, true, Vector2(0.2, 0.9))
	draw_set_transform(Vector2(-37, -4), -0.3)
	WarmShell.half(self, false, Vector2(0.4, -0.9))
	draw_set_transform(Vector2.ZERO)


## The lamp itself is drawn last, with everything that circles around it.
func _draw_light() -> void:
	var lamp := Vector2(lamp_x, -HOOK) + Vector2(sin(angle), cos(angle)) * CORD
	var f := _flicker()
	_light.draw_texture_rect(GLOW, Rect2(lamp + Vector2(-48, -38), Vector2(96, 96)), false, Color(WARM, (0.4 if fine else 0.8) * f))
	if fine:  # A shaft of light in front of everything, so thin that you only see where it is.
		for i in 3:
			var w := 27.0 - i * 6.0
			_light.draw_colored_polygon(PackedVector2Array([lamp + Vector2(-3, 9), lamp + Vector2(3, 9), Vector2(w - 2.0 + angle * 60.0, 3), Vector2(-w - 2.0 + angle * 60.0, 3)]), Color(1.0, 0.86, 0.6, 0.05 * f))
	_light.draw_set_transform(lamp, -angle)
	if fine:
		_light.draw_texture_rect(LAMP_FINE, Rect2(-7.83, -1, 16, 13.33), false, Color(1, 1, 1).lerp(Color(0.45, 0.42, 0.45), clampf(1.0 - power, 0.0, 1.0)))
	else:
		_light.draw_texture(LAMP, Vector2(-7, -1))
	_light.draw_set_transform(Vector2.ZERO)
	if power > 0.5:
		for m in _moths:
			var up := int(_time * 15.0 + m.w * 3.0) % 2 == 0
			var p: Vector2 = m.at if fine else m.at.round()
			_light.draw_rect(Rect2(p + Vector2(-0.5, -0.5), Vector2(1, 1)), Color("#fff4c4"))
			_light.draw_rect(Rect2(p + Vector2(-2.5, -1.5 if up else 0.0), Vector2(2, 1)), Color("#ffdf96", 0.85))
			_light.draw_rect(Rect2(p + Vector2(0.5, -1.5 if up else 0.0), Vector2(2, 1)), Color("#ffdf96", 0.85))
