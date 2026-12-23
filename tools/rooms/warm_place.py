"""WarmPlace."""
from kit import *

begin("WarmPlace", backdrop="backdrop")
walls(0, 900)
# Stand-in. The real room replaces everything between begin and finish, but keeps the names of its ways out.
mud("Floor", -80, G, 1060)
nest(120, G, lamp=True)
shelter(20, 120, 200, 180)
edge("Reeds", 888, G, "reeds", "Nest", 1)

finish("warm_place", start=(60, 298), bounds=(0, -660, 900, 1030), room="swamp_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud", siren=False)
