class_name Mob
extends CharacterBody2D
## A small animal that fights back. It hurts to touch, and one good combo finishes it.
##
## A new kind only has to fill in _act (what it does) and _draw_mob (what it looks like).
##
## Some mobs also live a life of their own: they get hungry, hunt each other, eat, rest and hide. That part
## is further down, under "the living world". Give one a `kin` and it takes part. Those without one (rats,
## bats, pigeons and everything in the pipe) only know the duck.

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

# --- The living world
## What it is busy with while no duck is on its mind.
enum W { NONE, REST, LOOK, HUNT, GUARD, EAT, FLEE }

const HUNGRY_AFTER := 52.0  ## Seconds until a full animal is as hungry as it gets.
const HUNTS_AT := 0.5  ## This hungry, it goes looking for something.
const TEMPTED := 120.0  ## Prey this close is more interesting than the duck.
const PATIENCE := 17.0  ## Seconds until it gives up on what it hunts.
const TIRED_FOR := 13.0  ## How long it is slow and full after it has won.
const HEALS := 0.03  ## Part of its health that comes back every second while nobody hits it.
const LEFT := 0.4  ## Part of its health that others always leave it, unless this is the end.
const PEACE := 26.0  ## At least this long between two deaths that the duck had nothing to do with.

var kin := ""  ## What the others take it for: "crab", "wasp", "spitfish". Empty takes no part.
var prey: Array[String] = []  ## The kin it hunts. "small" is beetles and moths.
var fears: Array[String] = []  ## The kin it keeps an eye on.
var hunger := 0.0  ## 0 is full, 1 is starving.
var whim := W.NONE
var whim_t := 0.0  ## Seconds in the current whim.
var quarry: Node2D  ## What it is after right now, a Mob or a Critter.
var hunter: Mob  ## Who is after it.
var rival: Mob  ## Who hurt it last.
var full := 0.0  ## Seconds left of being slow and full.
var cross := 0.0  ## Seconds left in which nothing but the duck matters, because the duck hit it.
var alarm := false  ## The siren sounds, or the rain that comes with it is falling.
var weak := 0.0  ## 1 after standing in the black rain. It wears off.
var doomed := false  ## If this hunt goes badly for it, it dies. Most of the time it only runs away.
var food: PondLeftover  ## What it is eating.

## Its life has dice of its own, so that everything else in the room still rolls the same.
var dice := RandomNumberGenerator.new()
var _looks_up := 26.0  ## How far above and below itself it notices the duck.
var _wary := 96.0  ## How close a hunter has to come before it minds.
var _attention := 1.0  ## How far it looks for the duck. Less while it is busy with something else.
var _known := 0.0  ## Seconds that it has been near the screen.
var _starts_at := 3.0  ## So many seconds after you arrive, life goes on.
var _spell := 3.0  ## How long this whim lasts.
var _think := 0.0
var _part := 0  ## Steps of a hunt.
var _part_t := 0.0
var _sulk := 0.0  ## Seconds until it tries again after a hunt that went wrong.

static var _whose_turn: Mob  ## Whose turn it is to go for the duck,
static var _turn_ends := 0.0  ## and until when.
static var _last_death := -99.0
static var _reed_check := -1.0
static var _in_reeds := false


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
	if kin != "":
		_fresh_start()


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
	if hit.has("by"):
		_bitten(hit)
		return
	if kin != "":  # Whatever it was doing, now it minds the duck.
		cross = 7.0
		_whim(W.NONE)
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
	if kin != "":
		_fresh_start()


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
	if alarm and kin == "":
		_cower(dt)
	else:
		_act(dt)
	move_and_slide()


## Can it see the duck, and is the duck near the same height?
func sees(height: float) -> bool:
	var duck := Game.player
	if duck == null or duck.hp <= 0 or duck.state == Duckling.S.REST:
		return false
	var d := duck.center() - center()
	return absf(d.x) < sight * _attention and absf(d.y) < height and absf(duck.global_position.x - _home.x) < roam + sight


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


# --------------------------------------------------------------------------- the living world
#
# How to make an animal take part:
#   in _ready, before super():   kin = "crab", prey = ["spitfish", "small"], fears = ["wasp"]
#   first thing in _act:         if _live(dt): return
#   and fill in what you need of _rest, _look_about, _hunt, _guard, _eat and _flee. Each of them moves the
#   animal for one step. Hits between animals go through bite(), and from there through take_hit().
#
# mood 0 has to be the one in which it just wanders about. In any other mood it is busy: with the duck, or
# with lying on its back.

## Begins again with an ordinary appetite, as after a night's sleep.
func _fresh_start() -> void:
	dice.seed = hash([global_position, Game.time])
	hunger = dice.randf_range(0.3, 0.75)
	whim = W.NONE
	whim_t = 0.0
	quarry = null
	hunter = null
	rival = null
	food = null
	full = 0.0
	cross = 0.0
	weak = 0.0
	doomed = false
	_attention = 1.0
	_known = 0.0
	_starts_at = dice.randf_range(2.6, 5.0)
	_spell = dice.randf_range(2.0, 5.0)
	_sulk = 0.0


## Lives its own life. True if that took care of how it moves in this step.
func _live(dt: float) -> bool:
	hunger = minf(1.0, hunger + dt / HUNGRY_AFTER)
	full -= dt
	cross -= dt
	_sulk -= dt
	whim_t += dt
	_part_t += dt
	if cross <= 0.0 and weak <= 0.0 and mood == 0:
		hp = minf(max_hp, hp + max_hp * HEALS * dt)
	_known = _known + dt if near_screen() else 0.0
	_feel_rain(dt)
	if alarm:
		_attention = 0.0
		if mood == 0 or whim != W.NONE:
			_sit_out(dt)
			return true
		return false
	if mood != 0:  # Fighting the duck, or upside down.
		if whim != W.NONE:
			_whim(W.NONE)
		return false
	_attention = _pays_attention()
	if _reel > 0.0:
		return false
	_think -= dt
	if _think <= 0.0:
		_think = 0.2
		_make_up_mind()
	match whim:
		W.REST: _rest(dt)
		W.LOOK: _look_about(dt)
		W.HUNT:
			if _still_there(quarry):
				_hunt(dt)
			else:
				_lost_it()
		W.GUARD:
			if _still_there(rival):
				_guard(dt)
			else:
				_whim(W.NONE)
		W.EAT: _eat(dt)
		W.FLEE: _flee(dt)
		_: return false
	return true


## Changes what it is busy with. The old quarry can breathe again.
func _whim(next: int) -> void:
	if is_instance_valid(quarry) and quarry is Mob and quarry.hunter == self and next != W.HUNT:
		quarry.hunter = null
	if next != W.HUNT:
		quarry = null
	if next != W.EAT:
		food = null
	whim = next as W
	whim_t = 0.0
	_part = 0
	_part_t = 0.0
	_spell = dice.randf_range(3.5, 7.0)


func _next_step(next: int) -> void:
	_part = next
	_part_t = 0.0


## How far it looks for the duck, from 0 to a little more than its usual sight.
func _pays_attention() -> float:
	if cross > 0.0:
		return 1.5
	var a := 1.0
	if whim in [W.HUNT, W.GUARD, W.EAT]:
		a = 0.42
	elif whim == W.FLEE:
		a = 0.0
	elif full > 0.0 or whim == W.REST:
		a = 0.55
	return a * (0.45 if duck_in_reeds() else 1.0)


func _make_up_mind() -> void:
	if cross > 0.0 or _known < _starts_at:
		if whim != W.NONE:
			_whim(W.NONE)
		return
	if whim in [W.NONE, W.REST, W.LOOK, W.EAT] and _in_danger():
		return
	if whim in [W.HUNT, W.GUARD, W.EAT, W.FLEE]:
		if whim == W.HUNT and whim_t > PATIENCE:
			_lost_it()
		elif whim in [W.HUNT, W.EAT] and _part < 2 and whim_t > 1.0 and sees(_looks_up):  # You came too close after all.
			_whim(W.NONE)
			_sulk = 3.0
		return
	var duck_near := sees(_looks_up)
	if hunger > HUNTS_AT and full <= 0.0 and _sulk <= 0.0:
		var found := _find_prey()
		if found and duck_near:  # Busy with you, it still can't resist when somebody it likes to eat is closer.
			var far := found.global_position.distance_to(global_position)
			if not found is Mob or far > TEMPTED or far > Game.player.global_position.distance_to(global_position):
				found = null
		if found:
			_whim(W.HUNT)
			quarry = found
			if found is Mob:
				found.hunter = self
				found.doomed = dice.randf() < 0.3 and _may_die()
			return
	if duck_near:
		if whim != W.NONE:
			_whim(W.NONE)
		return
	if whim_t > _spell:
		var next := W.NONE
		if whim == W.NONE:
			next = W.REST if dice.randf() < (0.75 if full > 0.0 else 0.4) else W.LOOK
		_whim(next)


## Somebody it fears is after it, and close.
func _in_danger() -> bool:
	if hunter == null or not is_instance_valid(hunter) or hunter.dead or hunter.whim != W.HUNT:
		hunter = null
		return false
	if hunter.kin in fears and hunter.center().distance_to(center()) < _wary:
		rival = hunter
		_whim(W.GUARD)
		return true
	return false


## The best thing to eat that isn't too far away. Never something that somebody else is after.
func _find_prey() -> Node2D:
	var best: Node2D = null
	var least := 230.0
	for n in get_tree().get_nodes_in_group("mobs"):
		if not n is Mob or n == self or not n.kin in prey or not n.can_be_hunted() or not _in_reach(n):
			continue
		if n.hunter != null and is_instance_valid(n.hunter) and n.hunter != self and n.hunter.quarry == n:
			continue
		var far: float = n.center().distance_to(center()) - 60.0 * hunger
		if far < least:
			least = far
			best = n
	if "small" in prey:
		for c: Critter in get_tree().get_nodes_in_group("small"):
			var far := c.global_position.distance_to(center()) + 50.0
			if far < least and c.there() and _in_reach(c):
				least = far
				best = c
	return best


## Close enough to home to go after. Kinds that can't get everywhere say more.
func _in_reach(what: Node2D) -> bool:
	return absf(what.global_position.x - _home.x) < roam + 130.0


func can_be_hunted() -> bool:
	return not dead and not alarm and near_screen()


func _still_there(what: Variant) -> bool:  # Anything may have been freed in the meantime.
	if not is_instance_valid(what) or not near_screen(120.0):
		return false
	return what.there() if what is Critter else not what.dead


func _lost_it() -> void:
	_sulk = dice.randf_range(4.0, 9.0)
	_whim(W.LOOK if dice.randf() < 0.5 else W.NONE)


## It got what it wanted. Now it is slow and happy for a while.
func _won(ate: float) -> void:
	hunger = maxf(0.0, hunger - ate)
	if ate > 0.5:
		full = TIRED_FOR


## One animal hurts another. Goes through the same functions as everything the duck does.
func bite(other: Mob, damage: float, dir: Vector2, kind := "bite") -> void:
	other.take_hit({"damage": damage, "poise": damage, "at": other.center(), "dir": dir, "power": 0.8, "kind": kind, "by": self})


## Hurt by another animal. It nearly always gets away with it.
func _bitten(hit: Dictionary) -> void:
	rival = hit.by
	hp -= hit.damage
	if not doomed:
		hp = maxf(hp, minf(hp + hit.damage, max_hp * LEFT))
	_reel = 0.34
	_flash = 0.7
	_squash = Vector2(1.3, 0.72)
	charging = false
	velocity = Vector2(hit.dir.x * 85.0, minf(velocity.y, -60.0))
	Game.sfx_at("hit", center(), -9.0, 0.08, 1.3)
	Game.fx.sparks(hit.at, hit.dir, 4, Color("#fff4d6"))
	_on_hurt(hit)
	if hp <= 0.0:
		_die_out_there(hit)
	elif not helpless:
		go(0)
		_whim(W.FLEE)


## Killed by another animal: no freeze, no shaking. Some of it is left over for whoever comes by.
func _die_out_there(hit: Dictionary) -> void:
	dead = true
	rig.visible = false
	_last_death = Game.time
	Game.sfx_at("pop", center(), -5.0, 0.05, 0.85)
	Game.fx.dust(center(), 6, hit.dir * 30.0)
	_on_death(hit)
	var left := PondLeftover.new()
	left.position = center()
	left.velocity = Vector2(hit.dir.x * 20.0, -90.0)
	get_parent().add_child.call_deferred(left)
	if is_instance_valid(hit.by) and hit.by is Mob:
		hit.by._sit_down_to(left)


## Sits down to a meal. The duck can still take it.
func _sit_down_to(meal: PondLeftover) -> void:
	_whim(W.EAT)
	food = meal
	_won(0.8)


## A room never runs empty by itself: one in four at most, and never two in quick succession.
func _may_die() -> bool:
	if Game.time - _last_death < PEACE:
		return false
	var all := 0
	var gone := 0
	for m in get_tree().get_nodes_in_group("mobs"):
		if m is Mob and m.kin != "":
			all += 1
			gone += int(m.dead)
	return (gone + 1) * 4 <= all


## The animals take turns with the duck, one at a time. Ask this right before an attack.
func my_turn() -> bool:
	if kin == "":
		return true
	if is_instance_valid(_whose_turn) and _whose_turn != self and not _whose_turn.dead and Game.time < _turn_ends and Game.time > _turn_ends - 3.0:
		return false
	_whose_turn = self
	_turn_ends = Game.time + 1.25
	return true


## Close enough to the picture that somebody could see it.
func near_screen(margin := 70.0) -> bool:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return false
	var d := (global_position - camera.global_position).abs()
	return d.x < 320.0 + margin and d.y < 210.0 + margin


## True while the duck stands still behind reeds. Nobody minds it there.
func duck_in_reeds() -> bool:
	if absf(Game.time - _reed_check) < 0.25:
		return _in_reeds
	_reed_check = Game.time
	_in_reeds = false
	var duck := Game.player
	if duck == null or duck.velocity.length() > 24.0 or duck.umbrella.wants_open:
		return false
	for g in get_tree().get_nodes_in_group("airy"):
		if g is Grass and g.tall >= 14.0 and g.z_index > 5:
			var d: Vector2 = duck.global_position - g.global_position
			if d.x > 2.0 and d.x < g.width - 2.0 and absf(d.y) < 26.0:
				_in_reeds = true
	return _in_reeds


## Slower when it is full, and when the rain got it.
func vigour() -> float:
	return (0.6 if full > 0.0 else 1.0) * (1.0 - 0.45 * weak)


# What it does in each whim. The plain versions are enough for something that walks.

func _rest(dt: float) -> void:
	_stand(dt)


func _look_about(dt: float) -> void:
	_stand(dt)


func _hunt(_dt: float) -> void:
	_lost_it()


func _guard(dt: float) -> void:
	_stand(dt)
	if whim_t > 2.0:
		_whim(W.NONE)


func _eat(dt: float) -> void:
	_stand(dt)
	if whim_t > 4.0:
		_whim(W.REST)


func _flee(dt: float) -> void:
	_stand(dt)
	if whim_t > 1.0:
		_whim(W.NONE)


func _stand(dt: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 420.0 * dt)
	velocity.y = minf(400.0, velocity.y + 900.0 * dt)


# --------------------------------------------------------------------------- the siren

## The siren of the plant. Everybody runs for cover, trembles, and comes out again hungry.
func siren(on: bool) -> void:
	if alarm == on:
		return
	alarm = on
	if kin == "":
		return
	_whim(W.NONE)
	hunter = null
	if on:
		_run_for_cover()
	else:
		hunger = 1.0
		_sulk = 0.0
		_known = 0.0
		_starts_at = dice.randf_range(1.2, 3.0)
		_come_out()


## Where it wants to be while the siren sounds.
func _run_for_cover() -> void:
	pass


func _come_out() -> void:
	pass


## Every step from the siren until the air is clear.
func _sit_out(dt: float) -> void:
	_stand(dt)


## Mobs without a life of their own just sit still and tremble.
func _cower(dt: float) -> void:
	charging = false
	_stand(dt)


## True where the rain doesn't fall. The same places keep the duck dry.
func is_dry() -> bool:
	var room := get_tree().current_scene as SwampRoom
	return room == null or room.under_roof(center())


static func black_rain(tree: SceneTree) -> bool:
	return tree.current_scene is SwampRoom and tree.current_scene.event == SwampRoom.RAIN


## The rain burns them too, but it never kills them.
func _feel_rain(dt: float) -> void:
	if not alarm or not black_rain(get_tree()) or is_dry():
		weak = maxf(0.0, weak - dt / 24.0)
		return
	weak = minf(1.0, weak + dt / 3.0)
	hp = maxf(minf(hp, max_hp * 0.4), hp - max_hp * 0.09 * dt)
	if dice.randf() < dt * 5.0:
		Game.fx.fumes(center(), 1, Color("#7f9a8a"))


## A small shake for something that is afraid.
func tremble() -> Vector2:
	return Vector2(roundf(sin(_time * 47.0) * 0.8), 0.0) if alarm and velocity.length() < 20.0 else Vector2.ZERO


# --------------------------------------------------------------------------- looks

func _process(_dt: float) -> void:
	if dead:
		return
	(rig.material as ShaderMaterial).set_shader_parameter("flash_amount", minf(0.9, _flash))
	rig.position = Game.rattle() if _flash > 0.0 else (tremble() if alarm else Vector2.ZERO)
	if kin != "":  # Soaked in black rain it looks as ill as it feels.
		rig.self_modulate = Color.WHITE.lerp(Color("#8a9a86"), weak * 0.8)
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
