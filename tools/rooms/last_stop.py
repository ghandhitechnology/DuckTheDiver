"""LastStop."""
from kit import *

begin("LastStop")
street(0, 1400)
# Stand-in. The real room replaces everything between begin and finish, but keeps the doors' names.
door("Yard", 60, G, "playground", "Stop", "{up}  BACK TO THE PLAYGROUND")
door("Lights", 1340, G, "", "", "THE BRIDGE IS OUT")

finish("last_stop", start=(60, 298), bounds=(0, -660, 1400, 1030))
