"""The fish ponds. Before the plant this was a fish farm: basins in rows, each with its own water level.
Three kinds of animals live here now, and off each other. Watch them for a while before you cross."""
from kit import *

LOW = 276     # Smog fills everything below. The bridges, the cart and the hut are higher, the rest has a roof.
FLOOR = 434   # The bottom of every basin.


def basin(name, x, x1, y, falls=0, **props):
    """Water between two walls. falls: how much deeper it stands once the valve in the pump house is turned."""
    node(name, "Node2D", "pond_water", position=(x, y), width=float(x1 - x), depth=float(FLOOR - y), falls=float(falls), **props)


def step(x, y, w=22): solid("Step", x, y, w, 7, "iron", one_way=True)
def thing(kind, x, y=G, **props): node("Pond" + kind.title(), "Node2D", "pond_thing", position=(x, y), kind=kind, **props)
def bridge(x, y, planks, lost=()): node("Bridge", "Node2D", "pond_bridge", position=(x, y), to=(planks * 14, 0), lost=ints(*lost))
def floating(kind, x, y): node("Floating", "Node2D", "pond_float", position=(x, y), kind=kind)
def island(name, x, x1): mud(name, x, G, x1 - x, 200, "concrete")


W = 3120
begin("FishPonds", backdrop="backdrop")
walls(0, W)
node("Rows", "Node2D", "pond_rows", position=(0, 316))
solid("Bottom", -80, FLOOR, W + 200, 100, "concrete")

# --- the shore. From behind these reeds you can watch for as long as you like
mud("Shore", -80, G, 380)
edge("Reeds", 12, G, "reeds", "Ponds", -1)
thing("boat", 92); shelter(44, 252, 96, 48)
reeds(20, 130, 15), reeds(150, 146, 30, 300, 0.24), reeds(150, 142, 17, 302, 0.3, front=True)
beetle(110, G, 40.0)
solid("Step", 270, 281, 24, 19, "concrete")

# --- the first basin. It belongs to the reeds now, and to somebody in it
basin("Basin1", 300, 560, 316, 44)
reeds(306, 110, 40, 319, 0.26), reeds(440, 112, 46, 319, 0.24, seed=5), reeds(330, 60, 22, 321, 0.2, front=True)
step(300, 338), step(538, 338)
bridge(294, 262, 19)
node("FirstShot", "Node2D", "pond_first_shot", position=(430, 270))
spitfish(430, 316)
wasp(424, 226)
moth(356, 236, 22.0)

# --- the wall where the fish were fed. A crab fishes here, on both sides
island("Wall1", 560, 700)
solid("Step", 566, 281, 24, 19, "concrete")
crab(640, G, 44.0)
beetle(620, G, 40.0)
reeds(690, 12, 14)
thing("post", 652); thing("post", 1030)
node("Cart", "Node2D", "pond_cart", position=(684, 258), from_x=644.0, to_x=1038.0)
hint(690, 224, "{open}  PUSH OFF", 44.0)

# --- open water, and the feeding cart above it
basin("Basin2", 700, 980, 318, 48)
step(700, 338), step(958, 338)
hint(790, 270, "{down} + {open}  FLOAT IN IT", 70.0)
floating("buoy", 760, 318); floating("buoy", 905, 318); floating("basket", 930, 318)
spitfish(850, 318)
moth(880, 230, 40.0)

# --- the foot of the watchtower. Under it runs a culvert, but nobody can see that yet
solid("Slab", 980, G, 200, 28, "concrete")
solid("Under", 980, 368, 200, 130, "concrete")
node("Culvert", "Node2D", "pond_culvert", position=(980, 328), size=(200, 40), mouth=28.0, side=50.0)
moth(1052, 348, 10.0), moth(1082, 346, 14.0), moth(1110, 350, 9.0), beetle(1070, 368, 22.0), beetle(1106, 368, 14.0)
note(1090, 368, "The first catch after the new dam.", picture="note_catch")
thing("tower", 1080, storeys=11)
thing("tank", 1150)
shelter(1032, 244, 98, 56)
door("Tower", 1080, G, "watchtower", "Down", "{up}  CLIMB THE TOWER")
reeds(984, 26, 13), reeds(1120, 58, 16, 300, 0.24)

# --- the high basin. The sluice at its end still works, if you hit it
basin("Basin3", 1180, 1494, 308, 58)
node("Pour", "Node2D", "pond_pour", position=(1202, 268))
step(1180, 338)
thing("pillar", 1331, 412); step(1310, 340, 42), step(1310, 313, 42)
floating("crate", 1236, 308); floating("buoy", 1420, 308)
reeds(1356, 90, 30, 311, 0.16), reeds(1372, 50, 18, 313, 0.16, front=True)
spitfish(1420, 308)
wasp(1300, 214)
solid("Sill", 1480, 380, 28, 120, "concrete")
step(1456, 338, 24), step(1508, 338, 24)
node("Sluice", "Node2D", "pond_sluice", position=(1494, G))

# --- the low basin, and the hut on stilts
basin("Basin4", 1494, 1800, 340, 26)
thing("hut", 1640, 386)
step(1512, 278, 26), step(1754, 278, 26), step(1778, 336)
shelter(1567, 188, 146, 70)
nest(1622, 256)
moth(1690, 158, 14.0), moth(1500, 238, 18.0)
floating("crate", 1700, 340); floating("basket", 1600, 340)
beetle(1716, 256, 12.0)

# --- the brick pump house
island("Wall2", 1800, 2060)
thing("pump", 1936)
horn(1936, 160, 12)
shelter(1900, 216, 72, 84)
door("Pumps", 1936, G, "pump_house", "Out", "{up}  GO INSIDE")
crab(1842, G, 26.0, 76.0)
wasp(1806, 212)
beetle(1880, G, 34.0), beetle(2020, G, 26.0)
reeds(1804, 40, 15), reeds(2006, 50, 26, 300, 0.26), reeds(2000, 56, 16, 302, 0.24, front=True)

# --- the basin that never freezes. Nothing lives here, and there is always warm air above it
basin("Basin5", 2060, 2300, 322, 0, steams=True)
thing("drums", 2262, 352)
hot(2262, 330, 190.0)
node("Updraft", "Node2D", "wind_zone", position=(2124, 92), size=(104, 230), wind=(0, -285), fade_at_end=0.22)

# --- where the nets dried and the catch was weighed
island("Wall3", 2300, 2680)
thing("shed", 2392)
shelter(2310, 216, 166, 84)
thing("table", 2532)
note(2550, G - 33, "Weighed today: 412 carp, all sound. The man from the works bought every one of them and told us not to put them back in the water. He wore gloves.", "Ada, at the ponds")
node("Net", "Node2D", "pond_net", position=(2584, 232), size=(82, 46), foot=68.0, random_seed=4)
moth(2430, 196, 26.0)
beetle(2500, G, 44.0)
crab(2636, G, 40.0)
reeds(2478, 14, 13), reeds(2660, 18, 15)

# --- the last basin, and what is left of its bridge
basin("Basin6", 2680, 2930, 314, 46)
step(2680, 338), step(2908, 338)
bridge(2672, 262, 19, (9, 10))
reeds(2690, 70, 34, 317, 0.22), reeds(2836, 88, 44, 317, 0.26), reeds(2850, 60, 20, 319, 0.2, front=True)
spitfish(2800, 314)
wasp(2812, 214)
floating("basket", 2742, 314)
moth(2880, 236, 22.0)

# --- on to the village
mud("Shore2", 2930, G, 300)
solid("Step", 2942, 281, 24, 19, "concrete")
reeds(2968, 80, 28, 300, 0.24), reeds(2966, 90, 17, 302, 0.3, front=True), reeds(3050, 66, 15)
beetle(3040, G, 30.0)
edge("Village", W - 12, G, "drowned_village", "Ponds", 1)

finish("fish_ponds", start=(60, 298), bounds=(0, -420, W, 840), room="swamp_room", place="THE QUIET MUD", look_up=58.0, track="quiet_mud", flood=float(LOW))
