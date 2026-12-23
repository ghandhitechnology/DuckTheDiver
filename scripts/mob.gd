class_name Mob
extends CharacterBody2D
## A small animal that fights back. It hurts to touch, and one good combo finishes it.
##
## A new kind only has to fill in _act (what it does) and _draw_mob (what it looks like).

@export var roam := 60.0  ## How far it strays from where it was placed.
@export var sight := 120.0
@export var facing := -1

var hp := 1.0
var max_hp := 1.0
var middle := Vector2(0, -7)  ## Centre of the body, seen from its feet.
var bulk := 7.0  ## Radius that hits land on.
var hurt_r := 5.0  ## Radius that hurts to touch. A little smaller than it looks.
var meals := 2
var t := 0.0  ## Seconds in the current mood.
var mood := 0
var dead := false
var charging := false  ## The dangerous part of an attack. Can be parried.
var helpless := false  ## Harmless, and takes extra damage.

var _reel := 0.0  ## Harmless for a moment after every hit, so a combo is never punished.
var _home := Vector2.ZERO
var _flash := 0.0
var _tell := 0.0
var _time := 0.0
var _squash := Vector2.ONE
var rig := CanvasGroup.new()
var art := Node2D.new()


func _ready() -> void:
	for g in ["mobs", "hittable", "touchy", "airy"]:
		add_to_group(g)
	collision_layer = 0
	collision_mask = 1
	z_index = 5
	_home = global_position
	_time = randf() * 9.0
	hp = max_hp
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(10, 9)
	shape.shape = box
	shape.position = Vector2(0, -4.5)
	add_child(shape)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/outline.gdshader")
	m.set_shader_parameter("rim_amount", 0.4)
	rig.material = m
	add_child(rig)
	rig.add_child(art)
	art.draw.connect(_draw_mob)


func center() -> Vector2:
	return global_position + middle


# --------------------------------------------------------------------------- hits, both ways

func hit_segment(a: Vector2, b: Vector2, r: float) -> Vector2:
	if dead or Game.seg_dist(center(), a, b) > r + bulk:
		return Vector2.INF
	return Geometry2D.get_closest_point_to_segment(center(), a, b).lerp(center(), 0.4)


func hit_circle(at: Vector2, r: float) -> Vector2:
	return hit_segment(at, at + Vector2(0.1, 0), r)


func nearest_point(_from: Vector2) -> Vector2:
	return Vector2.INF if dead else center()


func touch_at(at: Vector2, r: float) -> Vector2:
	if dead or helpless or _reel > 0.0 or at.distance_to(center()) > r + hurt_r:
		return Vector2.INF
	return at.lerp(center(), 0.5)


func touch_hit() -> Dictionary:
	return {"damage": 1, "force": 0.8, "strain": 0.25, "strike": charging}


func touched(answer: String) -> void:
	var away := signf(global_position.x - Game.player.global_position.x)
	charging = false
	if answer == "parry":
		_knocked_over()
		velocity = Vector2(away * 130.0, -190.0)
	else:
		_reel = 0.3
		velocity = Vector2(away * 120.0, -70.0)
		go(0)


func take_hit(hit: Dictionary) -> void:
	if dead:
		return
	hp -= hit.damage * (1.5 if helpless else 1.0)
	_reel = 0.34
	_flash = 0.8
	_squash = Vector2(1.35, 0.7)
	charging = false
	velocity = Vector2(hit.dir.x * 75.0 * minf(hit.power, 1.6), minf(velocity.y, hit.dir.y * 60.0 - 50.0))
	Game.sfx("hit", -4.0, 0.06, 1.15 + 0.25 * Game.player.flow)
	Game.fx.sparks(hit.at, hit.dir, 6, Color("#fff4d6"))
	Game.fx.cut_mark(hit.at, hit.dir, 11.0)
	_on_hurt(hit)
	if hp <= 0.0:
		_die(hit)
	elif not helpless:
		go(0)


func _die(hit: Dictionary) -> void:
	dead = true
	rig.visible = false
	Game.hitstop(0.09)
	Game.shake(0.22)
	Game.sfx("pop", 0.0)
	Game.fx.ring(center(), 26.0)
	Game.fx.rays(center(), 7, 34.0, Color("#fff0c4"), 0.25)
	Game.fx.dust(center(), 9, hit.dir * 40.0)
	_on_death(hit)
	for i in meals:
		var m := Morsel.new()
		m.velocity = Vector2(randf_range(-70, 70), randf_range(-170, -110))
		m.floor_y = _home.y
		m.position = center()
		get_parent().add_child.call_deferred(m)


## Sleeping, or waking up in the nest, brings them all back.
func come_back() -> void:
	dead = false
	charging = false
	helpless = false
	hp = max_hp
	velocity = Vector2.ZERO
	global_position = _home
	rig.visible = true
	go(0)


## Shoved by air: a bloom, a wing beat, the end of a combo.
func on_burst(at: Vector2, radius: float, power: float, dir: Vector2) -> void:
	var d := center() - at
	if dead or d.length() > radius:
		return
	var push := power * (1.0 - d.length() / radius)
	velocity += (d.normalized() + dir * 1.2) * push * 120.0
	if push > 0.55 and not helpless:
		_knocked_over()


# --------------------------------------------------------------------------- brain

func go(next: int) -> void:
	mood = next
	t = 0.0


func _physics_process(dt: float) -> void:
	if dead:
		return
	t += dt
	_time += dt
	_reel -= dt
	_tell -= dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	_squash = _squash.lerp(Vector2.ONE, 1.0 - pow(0.001, dt * 2.4))
	_act(dt)
	move_and_slide()


## Can it see the duck, and is the duck near the same height?
func sees(height: float) -> bool:
	var duck := Game.player
	if duck == null or duck.hp <= 0 or duck.state == Duckling.S.REST:
		return false
	var d := duck.center() - center()
	return absf(d.x) < sight and absf(d.y) < height and absf(duck.global_position.x - _home.x) < roam + sight


## Mobs never chase you far from their own ground, so the nest is always safe.
func at_leash(way: float) -> bool:
	return (global_position.x - _home.x) * way > roam + sight


func look() -> void:
	var d := signf(Game.player.global_position.x - global_position.x)
	if d != 0.0:
		facing = int(d)


func glint() -> void:
	_tell = 0.2
	Game.sfx("tell", -7.0, 0.02, 1.2)


func ground_ahead(way: float) -> bool:
	return test_move(global_transform.translated(Vector2(way * 9.0, 0)), Vector2(0, 8)) \
			and not test_move(global_transform.translated(Vector2(0, -2)), Vector2(way * 4.0, 0))


func _act(_dt: float) -> void:
	pass


func _knocked_over() -> void:
	pass


func _on_hurt(_hit: Dictionary) -> void:
	pass


func _on_death(_hit: Dictionary) -> void:
	pass


# --------------------------------------------------------------------------- looks

func _process(_dt: float) -> void:
	if dead:
		return
	(rig.material as ShaderMaterial).set_shader_parameter("flash_amount", minf(0.9, _flash))
	rig.position = Game.rattle() if _flash > 0.0 else Vector2.ZERO
	art.queue_redraw()


func _draw_mob() -> void:
	pass


## The same warning star every animal gives before it strikes.
func draw_glint(at: Vector2) -> void:
	if _tell <= 0.0:
		return
	var r := 9.0 * sin(clampf(_tell / 0.2, 0.0, 1.0) * PI)
	art.draw_line(at - Vector2(r, 0), at + Vector2(r, 0), Color("#fff6c8"), 1.0)
	art.draw_line(at - Vector2(0, r), at + Vector2(0, r), Color("#fff6c8"), 1.0)
	art.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
