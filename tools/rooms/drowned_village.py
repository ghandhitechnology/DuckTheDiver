"""The drowned village. The dam was left alone, and the river came up to the windows.

The plan of the houses is at the top of tools/make_village_art.py, because the paintings and the solid parts
have to agree. W is the height of the water, and most heights here are counted up from it.
"""
import os
import sys

from kit import *

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import make_village_art as plan

W = plan.W


def h(up): return W - up


def village_house(name, **props):
    p = plan.HOUSES[name]
    if "gives_way" in p:
        props["gap"] = p["gives_way"]
    return node("House" + name.title(), "Node2D", "village_house", position=(p["x"], W), look=name, width=float(p["w"]), eaves=float(p["eaves"]),
                rise=float(p["rise"]), over=float(p["over"]), attic=p["attic"], holes=v2(*p["holes"]), **props)


begin("DrownedVillage", backdrop="backdrop")
walls(0, 3400)
edge("Ponds", 12, h(14), "fish_ponds", "Village", -1)
edge("Water", 3388, h(14), "heron_water", "Village", 1)

mud("Shore", -80, h(14), 230, 200)
mud("FarShore", 3250, h(14), 260, 200)
node("Deep", "Node2D", "village_water", position=(130, W), width=3140.0, depth=100.0, deep=True)

for name in plan.HOUSES:
    village_house(name)

finish("drowned_village", start=(60, h(16)), bounds=(0, -400, 3400, 780), room="village_room", place="THE QUIET MUD", track="quiet_mud", flood=float(h(60)))
