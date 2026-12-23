"""Reeds."""
from kit import *

begin("Reeds", backdrop="backdrop")
walls(0, 1400)
# Stand-in. The real room replaces everything between begin and finish, but keeps the names of its ways out.
mud("Floor", -80, G, 1560)
edge("Nest", 12, G, "warm_place", "Reeds", -1)
door("Drain", 700, G, "long_throat", "Mud", "{up}  CLIMB INTO THE DRAIN")
edge("Ponds", 1388, G, "fish_ponds", "Reeds", 1)

finish("reeds", start=(60, 298), bounds=(0, -660, 1400, 1030), room="swamp_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud")
