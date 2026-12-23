"""WashingLines."""
from kit import *

begin("WashingLines")
street(0, 720)
# Stand-in. The real room replaces everything between begin and finish, but keeps the doors' names.
door("Yard", 60, G, "playground", "Lines", "{up}  DOWN TO THE PLAYGROUND")
door("Stairs", 640, G, "stairwell", "Lines", "{up}  IN THROUGH THE WINDOW")

finish("washing_lines", start=(60, 298), bounds=(0, -660, 720, 1030))
