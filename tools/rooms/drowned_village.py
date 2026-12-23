"""The drowned village. The dam was left alone, and the river came up to the windows.

The plan of the houses is at the top of tools/make_village_art.py, because the paintings and the solid parts
have to agree. W is the height of the water, and heights here are counted up from it: h(60) is 60 above it.

From left to right: the shore with a turned boat, the jetty and the first sail, the blue house with loose
shingles and a warm chimney, the washing between the houses, the green house whose attic floor gives way, the
well with its sweep, the bell tower that fell into the water, the church, the wide water, Number 4, a house of
which only the roof is left, the last house with a nest under its roof, and the shore of the heron's water.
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
        a, b = p["gives_way"]
        props["gap"] = (a, b)
        node("RottenFloor", "Node2D", "village_floor", position=(p["x"] + a, h(p["eaves"])), width=float(b - a))
    node("House" + name.title(), "Node2D", "village_house", position=(p["x"], W), look=name, width=float(p["w"]), eaves=float(p["eaves"]),
         rise=float(p["rise"]), over=float(p["over"]), attic=p["attic"], holes=v2(*p["holes"]), **props)
    steep = p["rise"] / (p["w"] / 2)
    for i, (a, b) in enumerate(p["loose"]):
        picture, origin = plan.loose_piece(name, i)
        middle = (a + b) / 2
        way = -1 if middle < p["w"] / 2 else 1
        run = (middle if way < 0 else p["w"] - middle) + p["over"]
        node("Shingles", "Node2D", "village_shingles", position=(p["x"] + middle, h(plan.roof_h(p, middle))), picture=texture(picture),
             origin=origin, half=(b - a) / 2, steep=round(steep, 4), way=way, run=float(run))
    if "chimney" in p:
        x, tall = p["chimney"]
        warm(p["x"] + x, plan.roof_h(p, x) + tall - 14, plan.roof_h(p, x) - 24, 330)


def warm(x, up, low, top, chimney=False):
    """A chimney that is still warm. Its mouth is `up` above the water. The air rises around it from `low` to `top`."""
    node("Smoke", "Node2D", "village_smoke", position=(x, h(up)), chimney=chimney)
    node("Warmth", "Node2D", "wind_zone", position=(x - 36, h(top)), size=(72, top - low), wind=(0, -285), fade_at_end=0.26)
    solid("ChimneyTop", x - 15, h(up), 30, 6, "iron", one_way=True, visible=False)


def thing(kind, x, up=0): node("Thing", "Node2D", "village_thing", position=(x, h(up)), kind=kind)
def boat(name, x, a, b, look="blue", **props): node(name, "Node2D", "village_boat", position=(x, W), from_x=float(a), to_x=float(b), look=look, **props)
def far(look, x, depth, hazy, flip=False, lower=0): node("FarHouse", "Node2D", "village_far", position=(x, W), look=look, depth=depth, hazy=hazy, flip=flip, lower=float(lower))


begin("DrownedVillage", backdrop="backdrop", mood="village")
walls(0, 3520)
edge("Ponds", 12, h(14), "fish_ponds", "Village", -1)
edge("Water", 3508, h(14), "heron_water", "Village", 1)

# --- air and water
node("Gusts", "Node2D", "village_wind", position=(0, h(520)), size=(3520, 530))
node("Lake", "Node2D", "village_water", position=(136, W), width=3235.0, depth=100.0, deep=True)
solid("Bed", 100, h(-94), 3300, 40, "mud", visible=False)  # However hard you dive, there is a bottom.
node("MistBehind", "ColorRect", "village_mist", z_index=-16, strength=0.5, near=0.8, high=76.0)
node("MistBefore", "ColorRect", "village_mist", z_index=17, strength=0.26, near=1.25, high=34.0)

# --- the second row, too far away to reach
far("green", 418, 0.3, 0.4, True, 44), far("blue", 1340, 0.26, 0.4, False, 20), far("four", 2010, 0.3, 0.46, True, 24)
far("blue", 2350, 0.24, 0.38, True, 14), far("green", 3040, 0.3, 0.46, False, 34)
node("Wires", "Node2D", "village_wires", position=(0, W), poles=v3((-60, 0.02, -8), (196, -0.05, 6), (470, 0.08, 14), (884, -0.03, 4), (1318, 0.06, 12),
     (1960, -0.07, 10), (2350, 0.05, 20), (2620, -0.02, 8), (3112, 0.09, 16), (3540, -0.04, 0), (3720, 0.0, -8)))

# --- the shore, and a boat that somebody wanted to paint in spring
mud("Shore", -80, h(14), 216, 200)
thing("turned_boat", 72, 14)
shelter(28, h(70), 88, 58)
reeds(-20, 60, 22, h(14)), reeds(100, 40, 16, h(14)), reeds(108, 40, 10, h(12), 0.24, front=True)
thing("fence", 6, 12)
beetle(92, h(15), 24.0)

# --- the jetty and the first sail
thing("jetty", 130)
node("Cock", "Node2D", "village_cock", position=(256, h(14)), tall=118.0)
boat("BoatA", 312, 264, 512)
hint(312, h(96), "HOLD {open} IN THE BOAT", 110.0)
moth(420, h(66), 34.0)

# --- the blue house: shingles that let go, and a chimney that is still warm
thing("firewood", 534, 0)
village_house("blue")
node("Cock", "Node2D", "village_cock", position=(685, h(158)), tall=14.0)

# --- the washing, and a boat that was ready to go
thing("wash_pole", 848), thing("wash_pole", 904)
node("Wash", "Node2D", "village_wash", position=(848, h(80)), to=(56, 0), pieces=v3((5, 18, 34), (31, 15, 24)))
boat("Ready", 876, 830, 924, "ochre", tied=True)
note(886, h(20), "Three days, they said.\\nWe took the good plates down so they won't break.")

# --- the green house: walk quickly, or see its downstairs
village_house("green", ways=v3((1, 40, 36)))
g = plan.HOUSES["green"]["x"]
node("Table", "Node2D", "village_float", position=(g + 176, W), kind="table", from_x=float(g + 126), to_x=float(g + 236))
node("Chair", "Node2D", "village_float", position=(g + 250, W), kind="chair", from_x=float(g + 238), to_x=float(g + 300))
solid("StoveTop", g + 24, h(23), 104, 6, "iron", one_way=True, visible=False)
solid("Trunk", g + 68, h(84), 34, 5, "iron", one_way=True, visible=False)
thing("crate", g + 52, 60)
moth(g + 196, h(28), 20.0), moth(g + 60, h(44), 14.0)

# --- the well
thing("firewood", 1282, 0)
mud("Island", 1300, h(8), 116, 160)
reeds(1300, 60, 15, h(8)), reeds(1352, 62, 20, h(8)), reeds(1296, 120, 9, h(6), 0.2, front=True)
thing("well", 1340, 8)
node("Sweep", "Node2D", "village_beam", position=(1376, h(112)))
hot(1340, h(20), 130.0, 0.8)
beetle(1392, h(9), 14.0), crab(1392, h(8), 16.0, 90.0)
thing("wasp_nest", 1268, 50)
wasp(1300, h(96), 40.0), spitfish(1450, W)

# --- the bell tower lies in the water, and the church it belonged to
(ax, ah), (bx, bh) = plan.TOWER
thing("tower", ax, 0)
node("GreatBell", "Node2D", "village_deep_bell", position=(1448, h(-34)))
node("FallenTower", "StaticBody2D", "village_ramp", position=(ax, W), points=v2((0, -ah), (bx - ax, -bh), (bx - ax, 100), (0, 100)))
c = plan.CHURCH
thing("church", c["x"], 0)
solid("ChurchWalls", c["x"], h(c["top"]), c["w"], c["top"] + 100, "concrete", visible=False)
crab(c["x"] + 66, h(c["top"]), 34.0, 110.0)
thing("porch", c["x"] + c["w"], 0)
shelter(c["x"] + c["w"], h(68), 58, 60)
thing("pier", 1840), thing("barrel", 1862, 14)
node("BellLeft", "Node2D", "village_bell", position=(1906, h(14)), side=-1)

# --- the wide water. Ring for the wind, and sail.
boat("BoatB", 1962, 1920, 2562)
thing("hut", 2236)
moth(2236, h(56), 26.0), moth(2420, h(60), 40.0)
spitfish(2100, W), wasp(2330, h(118), 60.0, 92.0)

# --- Number 4
thing("pier", 2564), thing("barrel", 2622, 14)
node("BellRight", "Node2D", "village_bell", position=(2578, h(14)), side=1)
village_house("four", pane=Raw("Rect2(72, -52, 50, 42)"))
f = plan.HOUSES["four"]["x"]
node("Number4", "Node2D", "village_her", position=(f + 164, h(62)))
thing("bowl", f + 56, 62)
solid("Drawers", f + 217, h(94), 28, 5, "iron", one_way=True, visible=False)
note(f + 240, h(94), "I am not getting on a bus.\\nSomeone has to feed the chickens.", "Number 4")

# --- a roof without a house, and a fire that never went out
s = plan.SUNK
node("Ridge", "Node2D", "village_ridge", position=(s["x"], h(s["ridge"])), width=float(s["w"]))
warm(s["x"] + 55, 62, 8, 300, True)
spitfish(3086, W)

# --- the last house, with a nest that nobody finds
village_house("last", pane=Raw("Rect2(80, -45, 28, 26)"))
l = plan.HOUSES["last"]["x"]
thing("bindweed", l + 196, 82)
thing("crate", l + 204, 58)
nest(l + 74, h(58))
moth(l + 130, h(80), 16.0)

# --- the heron's shore
mud("FarShore", 3370, h(14), 260, 200)
reeds(3376, 50, 12, h(14)), reeds(3420, 160, 26, h(14)), reeds(3410, 150, 12, h(12), 0.2, front=True)
thing("bench", 3456, 14), thing("heron_sign", 3490, 14)
beetle(3420, h(15), 30.0)
node("Watcher", "Node2D", "village_watcher", position=(3392, h(12)), camera_x=3200.0)

finish("drowned_village", start=(60, h(16)), bounds=(0, -420, 3520, 800), room="village_room", place="THE QUIET MUD", track="drowned", flood=float(h(50)))
