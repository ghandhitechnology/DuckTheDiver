"""The heron's water, the last room of The Quiet Mud. The heron's fight is measured for these places, so
the arena from 930 to 1570 stays as it is."""
from kit import *

begin("HeronWater", backdrop="backdrop")
walls(160, 1660)

# --- the shore: the last dry place, under a boat that somebody turned over
mud("Shore", 80, 280, 330, 220)
mud("Bank", 400, 268, 260, 232)
mud("Slope", 640, 284, 170, 216)
edge("Village", 172, 280, "drowned_village", "Water", -1)
reeds(180, 130, 24, 280), reeds(430, 190, 17, 268), reeds(650, 140, 20, 284), reeds(664, 130, 11, 286, 0.24, front=True)
nest(352, 280)
beetle(470, 267, 34.0), moth(560, 226, 30.0), moth(740, 230, 34.0)
hint(700, 170, "HOLD {open} TO SHIELD\\nOPEN IT JUST AS YOU ARE HIT TO PARRY\\nLET GO TO HIT BACK", 90.0)

# --- the arena
mud("ArenaFloor", 800, 300, 960)
solid("PipeLeft", 1040, 226, 84, 10, "concrete", one_way=True)
solid("PipeRight", 1386, 226, 84, 10, "concrete", one_way=True)
for x in (1056, 1108, 1402, 1454):
    prop("chain", x, 226)
prop("barrel", 842, 300)
reeds(806, 124, 20, 300, 0.3), reeds(806, 118, 11, 302, 0.24, front=True)
reeds(940, 640, 32, 300, 0.09, seed=9), reeds(930, 650, 10, 304, 0.05, front=True, seed=10)
water(926, 297, 664)
moth(860, 262, 40.0), moth(1082, 200, 34.0), moth(1428, 200, 34.0)
scene("Heron", "heron", 1330, 300)

# --- the road into the city
put("town_sign", 1520)
put("street_lamp", 1622, flip=True)
door("Road", 1604, G, "long_street", "Mud", "{up}  FOLLOW THE ROAD", after="heron", shut_text="NOT WHILE THE HERON WATCHES", reach=(30, 26))

finish("heron_water", start=(210, 278), bounds=(160, -150, 1500, 510), room="swamp_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud", siren=False,
       arena=(930, -150, 640, 510), wall=(922, 100))
