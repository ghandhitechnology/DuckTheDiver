class_name SirenClock
## The plant's own time. All rooms of the swamp share it, and it runs on while you walk from one to the next:
## a siren that starts by the reeds goes on by the ponds, at the same second.
##
## Rooms move it along (swamp_room.gd). Everything you see and hear of the siren is worked out from `event`
## and `t` alone, so it always fits, wherever you come in.

const WARNING := 8.0
const RAIN := 20.0
const OVER := 10.0
const LASTS: Array[float] = [INF, WARNING, RAIN, OVER]
const EVERY := Vector2(150.0, 240.0)  ## Seconds of quiet between two sirens.
const FORGET := 4.0  ## Out of the swamp for longer than this, and it passes without you.

static var event := 0  ## SwampRoom.CALM, WARNING, RAIN or OVER.
static var t := 0.0  ## Seconds since this event began.
static var wait := 195.0  ## Seconds until the next siren, while it is calm.
static var after := 999.0  ## Seconds since the last one was over. Things dry slowly.

static var _seen := -99.0
static var _scene := ""


## Quiet again, with a new wait ahead. After dying in it, everything is dry at once.
static func rest(dry := true) -> void:
	event = 0
	t = 0.0
	after = 999.0 if dry else 0.0
	wait = randf_range(EVERY.x, EVERY.y)


## Every swamp room calls this before anything else. Walking in from next door, the siren goes on where it was.
## Starting the same room again, waking up in a saved game or coming from far away begins with a clear sky.
static func enter(scene: String, saved: bool) -> void:
	if saved or scene == _scene or Game.time - _seen > FORGET or not Game.done.has("heard_siren"):
		if event != 0 or saved:
			rest()
	_scene = scene
	_seen = Game.time


## Moves on. True when the next event has begun.
static func step(dt: float) -> bool:
	_seen = Game.time
	t += dt
	after += dt
	if t < LASTS[event]:
		return false
	var past := t - LASTS[event]
	event = (event + 1) % 4
	t = past
	if event == 0:
		rest(false)
	return true
