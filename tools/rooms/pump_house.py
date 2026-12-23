"""PumpHouse."""
from kit import *

begin("PumpHouse", backdrop="backdrop")
walls(0, 900)
# Stand-in. The real room replaces everything between begin and finish, but keeps the names of its ways out.
mud("Floor", -80, G, 1060, look="concrete")
door("Out", 80, G, "fish_ponds", "Pumps", "{up}  GO OUT")

finish("pump_house", start=(60, 298), bounds=(0, -660, 900, 1030), room="swamp_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud", siren=False)
