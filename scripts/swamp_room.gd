class_name SwampRoom
extends Room
## A room in The Quiet Mud. Every few minutes the plant's siren sounds, and then it rains.
##
## Stand-in: the "siren" builder fills this in. What other scripts may rely on:
##   event            CALM, WARNING, RAIN or OVER
##   start_siren()    begins it now
##   Game.siren       true from the first sound until the rain is over

enum { CALM, WARNING, RAIN, OVER }

@export var siren := true  ## False where it never comes: indoors, and where a boss lives.
## The smog rises up to this height, in world pixels. Below it nobody can breathe, except in a shelter.
@export var flood := 262.0

var event := CALM


func start_siren() -> void:
	pass
