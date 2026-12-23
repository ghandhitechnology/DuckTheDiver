"""RadioFlat."""
from kit import *

begin("RadioFlat")
street(0, 720)
# Stand-in. The real room replaces everything between begin and finish, but keeps the doors' names.
door("Stairs", 60, G, "stairwell", "Flat", "{up}  BACK TO THE STAIRS")

finish("radio_flat", start=(60, 298), bounds=(0, -660, 720, 1030))
