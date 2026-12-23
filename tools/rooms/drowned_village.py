"""DrownedVillage."""
from kit import *

begin("DrownedVillage", backdrop="backdrop")
walls(0, 1400)
# Stand-in. The real room replaces everything between begin and finish, but keeps the names of its ways out.
mud("Floor", -80, G, 1560)
edge("Ponds", 12, G, "fish_ponds", "Village", -1)
edge("Water", 1388, G, "heron_water", "Village", 1)

finish("drowned_village", start=(60, 298), bounds=(0, -660, 1400, 1030), room="swamp_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud")
