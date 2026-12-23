"""FishPonds."""
from kit import *

begin("FishPonds", backdrop="backdrop")
walls(0, 1400)
# Stand-in. The real room replaces everything between begin and finish, but keeps the names of its ways out.
mud("Floor", -80, G, 1560)
edge("Reeds", 12, G, "reeds", "Ponds", -1)
door("Tower", 500, G, "watchtower", "Down", "{up}  CLIMB THE TOWER")
door("Pumps", 900, G, "pump_house", "Out", "{up}  GO INSIDE")
edge("Village", 1388, G, "drowned_village", "Ponds", 1)

finish("fish_ponds", start=(60, 298), bounds=(0, -660, 1400, 1030), room="swamp_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud")
