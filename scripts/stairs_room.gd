class_name StairsRoom
extends CityRoom
## The stairwell of a block of flats. It is taller than it is wide, so the camera looks where you are
## falling, every sound has an echo, and most of the dust hangs in the light from the roof.

const ABOVE := 56.0  ## Where the camera looks: this far above the duck, or below it while it falls.
const BELOW := -46.0
const AWAKE := 330.0  ## Cloth and cords further up or down than this stand still. Nobody can see them.

## The shaft of light, at the top and further down: left, right and height.
const BEAM := [Vector3(452, 584, -640), Vector3(356, 540, 180)]

var _gaze := ABOVE
var _falling_for := 0.0
var _sleepers: Array[Node2D] = []
var _look_in := 0.0


func _ready() -> void:
	super()
	Game.echo(0.3, 0.8)
	music.stream = Game.loop("stairs_air")
	music.volume_db = -13.0
	if not Game.muted:
		music.play()
	for n in find_children("*", "Node2D", true, false):
		if n is Curtain or n is Cable or n is StairsLamp or n is StairsCrockery or n is StairsLeaf:
			_sleepers.append(n)


func _process(dt: float) -> void:
	var down := not duck.is_on_floor() and duck.velocity.y > 50.0
	_falling_for = minf(1.0, _falling_for + dt) if down else maxf(0.0, _falling_for - dt * 4.0)
	var peek := duck.is_on_floor() and duck.iy > 0.0 and duck.ix == 0.0 and duck.state == Duckling.S.FREE
	_gaze = lerpf(_gaze, BELOW if _falling_for > 0.3 or peek else ABOVE, 1.0 - pow(0.12 if not peek else 0.04, dt))
	look_up = _gaze
	_look_in -= dt
	if _look_in < 0.0:
		_look_in = 0.25
		for n in _sleepers:
			if is_instance_valid(n):
				n.set_physics_process(absf(n.global_position.y - duck.global_position.y) < AWAKE)
	super(dt)


func _draw_front() -> void:
	var corner := camera.position - Vector2(320, 180)
	for m in _motes:  # Dust. You only really see it where the light falls.
		var p := corner + Vector2(fposmod(m.p.x - corner.x * 0.9 * m.d + sin(_shake_t * 0.2 + m.w) * 20.0, 640.0),
				fposmod(m.p.y - corner.y * 0.9 * m.d + sin(_shake_t * 0.5 + m.w) * 9.0 + _shake_t * 5.0 * m.d, 360.0))
		var u := inverse_lerp(BEAM[0].z, BEAM[1].z, p.y)
		var lit := 0.0
		if u > 0.0 and u < 1.0:
			var a := lerpf(BEAM[0].x, BEAM[1].x, u)
			var b := lerpf(BEAM[0].y, BEAM[1].y, u)
			lit = clampf(minf(p.x - a, b - p.x) / 30.0, 0.0, 1.0) * (1.0 - u)
		front.draw_rect(Rect2(p.round(), Vector2.ONE * (1.0 if m.d < 1.15 else 2.0)), Color(1.0, 0.88, 0.74, 0.1 + 0.5 * lit * absf(sin(_shake_t * 0.6 + m.w))))
