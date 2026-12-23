"""Playground."""
from kit import *

begin("Playground")
street(0, 1000)
# Stand-in. The real room replaces everything between begin and finish, but keeps the doors' names.
door("Street", 60, G, "long_street", "OverRubble", "{up}  BACK OVER THE RUBBLE")
door("Lines", 360, G, "washing_lines", "Yard", "{up}  UP TO THE WASHING LINES")
door("School", 640, G, "school", "Gate", "{up}  GO TO SCHOOL")
door("Stop", 920, G, "last_stop", "Yard", "{up}  TO THE LAST STOP")

finish("playground", start=(60, 298), bounds=(0, -660, 1000, 1030))
