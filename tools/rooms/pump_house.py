"""The pump house over the fish ponds. It is a room to sit out the black rain in, and a small machine to climb.

The way: in at the left, past the coats and the desk under the window -> up the first pump -> over the two pistons ->
round on the flywheel -> the iron bridge with the steam valve -> up on the steam to the gallery with the sluice wheel,
which lets the ponds sink. Nothing here can trap you: the floor is free from one end to the other.
"""
from kit import *

W = 1300
TOP = -36


def pump(n, x): node("Pump", "Node2D", "pump_body", position=(x, G), number=n)
def thing(kind, x, y=G, **props): return node(kind.title(), "Node2D", "pump_thing", position=(x, y), kind=kind, **props)
def valve(x, y, flag, text, **props): node("Valve", "Node2D", "pump_valve", position=(x, y), flag=flag, text=text, **props)
def coat(kind, x): node("Coat", "Node2D", "pump_coat", position=(x, 168), kind=kind)


begin("PumpHouse", backdrop="backdrop")
walls(0, W)
node("Wall", "Node2D", "pump_wall", position=(0, G))
mud("Floor", -80, G, W + 160, 160, look="concrete")
solid("Roof", -80, TOP - 60, W + 160, 60, "concrete", visible=False)

# --- the way in, and the coats that nobody went back for
door("Out", 66, G, "fish_ponds", "Pumps", "{up}  GO OUT")
thing("alarm", 66, 118)
coat(0, 124); coat(2, 162); coat(1, 200)
node("Chain", "Node2D", "pump_chain", position=(244, 262), long=296.0)

# --- the desk under the window
thing("stool", 290)
thing("desk", 326)
thing("lamp", 466, G - 62)
note(452, G - 62, "If the pumps stop, the low ground drinks first.\\nPull the siren, then climb.\\nDo not go back for your coat.", "Pump 2")
node("Sill", "StaticBody2D", "solid", "Ground", position=(248, 175), size=(264, 6), one_way=True, visible=False)

# --- three pumps in a row. The second one still turns
pump(1, 560); pump(2, 724); pump(3, 960)
node("Engine", "Node2D", "pump_engine", position=(884, G))
hot(790, 210, 210, 0.75)
thing("bulb", 690, 44); thing("bulb", 1010, 30)

# --- the bridge with the steam valve, and the gallery over the tool cupboard
thing("bridge", 948, 122, width=116.0)
valve(1006, 122, "pump_steam", "{up}  LET THE STEAM OUT")
node("Steam", "Node2D", "pump_steam", position=(1082, 22), size=(76, G - 22), wind=(0, -285), fade_at_end=0.16)
thing("bridge", 1168, 74, width=132.0)
valve(1244, 74, "ponds_low", "{up}  OPEN THE SLUICE", pushes=3, high=28.0)
thing("cupboard", 1184)
thing("lamp", 1216, G - 74)  # Somebody stayed here for a while.
nest(1236, G)

# --- small life
crab(640, G - 2, roam=60.0, sight=100.0)
crab(1040, G - 2, roam=54.0, sight=90.0)
wasp(704, 96, roam=36.0, sight=84.0)
beetle(160, G); beetle(1160, G)
moth(478, 214, 8.0)
leaves(20, 180, 12)

finish("pump_house", start=(66, 298), bounds=(0, TOP, W, 396), room="pump_room", place="THE QUIET MUD", look_up=52.0, track="quiet_mud", siren=False, flood=152.0)
