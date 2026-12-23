"""Stairwell."""
from kit import *

begin("Stairwell")
street(0, 720)
# Stand-in. The real room replaces everything between begin and finish, but keeps the doors' names.
door("Street", 60, G, "long_street", "StairwellDoor", "{up}  GO OUT")
door("Lines", 360, G, "washing_lines", "Stairs", "{up}  OUT TO THE WASHING LINES")
door("Flat", 640, G, "radio_flat", "Stairs", "{up}  FOLLOW THE MUSIC")

finish("stairwell", start=(60, 298), bounds=(0, -660, 720, 1030))
