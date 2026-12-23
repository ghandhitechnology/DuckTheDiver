class_name VillageShingles
extends Node2D
## A patch of shingles that has come loose. Stand on it and it creaks, then it slides down the roof with you
## and shoots out over the edge. Under it are bare boards, so there is always something to stand on. They
## lie where they were when you come back another time.
##
## Its position is on the roof, in the middle of the patch.

enum M { REST, CREAK, SLIDE, FALL, GONE }

const HOLDS := 0.28  ## Seconds of standing before it starts to give,
const CREAKS := 0.4  ## and before it lets go.
const PULL := 420.0
const MOST := 250.0
const FAR := 420.0  ## Out of sight.

@export var picture: Texture2D
@export var origin := Vector2.ZERO  ## Where the picture goes, seen from here.
@export var half := 23.0
@export var steep := 0.7  ## How much the roof falls for every pixel sideways,
@export var way := -1  ## and to which side.
@export var run := 60.0  ## How far the edge is.

var mood := M.REST
var _t := 0.0
var _on_for := 0.0
var _gone := 0.0  ## Pixels sideways since it let go.
var _speed := 0.0
var _off := Vector2.ZERO
var _vel := Vector2.ZERO
var _turn := 0.0
var _rattle := 0.0


func _ready() -> void:
	z_index = 13
	z_as_relative = false


## Does the duck stand on it?
func carries(duck: Duckling) -> bool:
	var d := duck.global_position - global_position - Vector2(way * _gone, _gone * steep)
	return duck.is_on_floor() and absf(d.x) < half + 3.0 and absf(d.y - d.x * way * steep) < 9.0


func _go(next: M) -> void:
	mood = next
	_t = 0.0


func _physics_process(dt: float) -> void:
	var duck := Game.player
	if duck == null:
		return
	_t += dt
	match mood:
		M.REST:
			_on_for = _on_for + dt if carries(duck) else 0.0
			if _on_for > HOLDS:
				_go(M.CREAK)
				Game.sfx_at("creak", global_position, -7.0, 0.1, 1.4)
		M.CREAK:
			if fmod(_t, 0.12) < dt:
				Game.fx.dust(global_position + Vector2(randf_range(-half, half), 0), 1, Vector2(way * 20.0, -10))
			if _t > CREAKS:
				_go(M.SLIDE)
				_speed = 40.0
				_gone = 0.0
				Game.sfx_at("village_slide", global_position, -3.0)
		M.SLIDE:
			_speed = minf(MOST, _speed + PULL * dt)
			var on := carries(duck)
			var by := _speed * cos(atan(steep)) * dt
			_gone += by
			if on:
				YardThing.carry(duck, Vector2(way * by, by * steep))
			_rattle -= dt
			if _rattle < 0.0:
				_rattle = 0.05
				Game.fx.chips(global_position + Vector2(way * _gone, _gone * steep) + Vector2(randf_range(-half, half), -1), 1, Vector2(way * 30.0, -60), Color("#5f776b"))
			_off = Vector2(way * _gone, _gone * steep)
			if _gone > run:
				_go(M.FALL)
				_vel = Vector2(way, steep).normalized() * _speed
				if on:
					duck.velocity = Vector2(way * _speed * 1.02, -96.0)
					duck.coyote = maxf(duck.coyote, 0.12)  # One last jump, off the edge of the roof.
					duck.gain_flow(0.12)
		M.FALL:
			_vel.y += 760.0 * dt
			_off += _vel * dt
			_turn += way * 2.6 * dt
			var water: VillageWater = get_tree().get_first_node_in_group("village_water")
			if _t > 3.0 or (water and global_position.y + _off.y > water.global_position.y - 2.0):
				if water:
					for i in 4:
						water.splash(global_position.x + _off.x + (i - 1.5) * half * 0.6, 0.5)
				_go(M.GONE)
		M.GONE:
			if absf(duck.global_position.x - global_position.x) > FAR:
				_off = Vector2.ZERO
				_gone = 0.0
				_turn = 0.0
				_on_for = 0.0
				_go(M.REST)
	visible = mood != M.GONE
	if mood != M.REST:
		queue_redraw()


func _draw() -> void:
	var shiver := Vector2(randf_range(-1, 1), randf_range(-1, 0)).round() if mood == M.CREAK else Vector2.ZERO
	draw_set_transform(_off.round() + shiver, _turn)
	draw_texture(picture, origin)
