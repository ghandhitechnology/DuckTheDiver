"""The Warm Place: the greenhouse where you hatch."""
from kit import *

NEST = 122

begin("WarmPlace", backdrop="backdrop")
walls(0, 1180)
mud("Floor", -80, G, 1340)
nest(NEST, G, lamp=True, lamp_x=-22.0)
node("Hatch", "Node2D", "warm_hatch", position=(NEST, G))
shelter(20, 40, 760, 262)
edge("Reeds", 1168, G, "reeds", "Nest", 1)

finish("warm_place", start=(NEST, 298), bounds=(0, -660, 1180, 1030), room="warm_room", place="THE WARM PLACE", look_up=46.0, track="quiet_mud", siren=False)
