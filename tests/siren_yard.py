"""A piece of swamp with a bit of everything, for the tests of the siren: high and low ground, a hut, a ledge,
a shallow pond, a deep one and a nest. Run it from the project folder:  python3 tests/siren_yard.py
It is never part of the game."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools", "rooms"))
import kit
from kit import *

kit.SCENES = os.path.dirname(os.path.abspath(__file__))
begin("SirenYard", backdrop="backdrop")
walls(0, 2600)
mud("High", -80, 236, 380)            # Above the smog.
mud("StepA", 300, 268, 60)
mud("Low", 360, 300, 340)             # Below it.
mud("PondBed", 700, 306, 300)
water(700, 302, 300)
mud("StepB", 960, 270, 60)
mud("Hut", 1000, 240, 220)
solid("HutRoof", 1040, 178, 120, 8, "concrete", one_way=True)
shelter(1044, 180, 112, 62)
mud("Dip", 1220, 320, 180)
solid("Ledge", 1250, 228, 110, 8, "iron", one_way=True)
deep(1400, 316, 260, 120)
mud("PoolBed", 1400, 436, 260, 60)
mud("Bank", 1660, 312, 140)
mud("Far", 1800, 240, 900)
nest(120, 236)
reeds(20, 260, 24, 236)
reeds(380, 300, 34, 300)
reeds(1230, 160, 26, 320)
reeds(1820, 700, 26, 240)
reeds(1820, 500, 18, 240, front=True)
prop("barrel", 520, 300)
prop("greenhouse", 2100, 240)
for x, y in ((200, 236), (440, 300), (2000, 240)):
    beetle(x, y)
moth(420, 250)
finish("siren_yard", start=(200, 234), bounds=(0, -500, 2600, 900), room="swamp_room", place="", look_up=46.0, track="quiet_mud", flood=268.0)
