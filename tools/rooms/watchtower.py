"""Watchtower."""
from kit import *

begin("Watchtower", backdrop="backdrop")
walls(0, 900)
# Stand-in. The real room replaces everything between begin and finish, but keeps the names of its ways out.
mud("Floor", -80, G, 1060)
door("Down", 80, G, "fish_ponds", "Tower", "{up}  BACK TO THE PONDS")

finish("watchtower", start=(60, 298), bounds=(0, -660, 900, 1030), room="swamp_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud")
