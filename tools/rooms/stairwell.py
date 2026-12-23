"""The stairwell: a climb through homes cut open like a doll's house.

The plan of the house, with every floor, wall and flight of steps, is at the top of tools/make_stairs_art.py,
because the painting and the solid parts have to agree. This file makes it solid and fills it with things.

You come in on floor 2 on the right, through the window the washing line hangs from. Floor 4 has the radio flat,
the ground floor has the street door. The lift hangs crooked between floors 2 and 3.
"""
import os
import sys

from kit import *

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import make_stairs_art as plan

F = plan.FLOOR


def thing(kind, x, k, **props):
    """What people left here. See scripts/stairs_thing.gd. k is a floor, or a height."""
    y = F[k] if isinstance(k, int) and 0 <= k < 6 else k
    return node("Old" + kind.title(), "Node2D", "stairs_thing", position=(x, y), kind=kind, **props)


def lamp(x, k, length=60, kind="rose"): node("SwingLamp", "Node2D", "stairs_lamp", position=(x, F[k + 1] + 14), length=float(length), kind=kind)
def cord(x, y, length, color=None): node("Cord", "Node2D", "cable", position=(x, y), length=float(length), **({"color": Raw('Color("%s")' % color)} if color else {}))


begin("Stairwell", backdrop=None)
node("Backdrop", "Node2D", "city_backdrop", lit=(-1.0, -1.0))  # You are inside the house with the lit window.
street(-20, 1100)
node("Block", "Node2D", "stairs_block", lit_door=(400.0, float(F[4])))

# --- the solid parts, straight from the plan
for i, (k, a, b) in enumerate(plan.SLABS):
    solid("Floor%d" % k, a, F[k], b - a, plan.SLAB, "concrete", visible=False)
solid("Roof", 46, F[5], 1014, plan.SLAB, "concrete", visible=False)
for x, w, top, low in plan.WALLS:
    solid("Wall", x, top, w, low - top, "concrete", visible=False)
for top, low in plan.CAGE:
    solid("Cage", 632, top, 6, low - top, "concrete", visible=False)
solid("ChuteLid", 0, -508, 46, 8, "iron", visible=False)
for y in plan.HALVES:
    solid("HalfLanding", plan.HALF, y, 632 - plan.HALF, 6, "concrete", one_way=True, visible=False)
for (x, y), way, gone in plan.FLIGHTS:
    node("Flight", "Node2D", "stairs_flight", position=(x, y), way=way, gone=ints(*gone), from_floor=y != 300)
solid("GasPipe", 474, 56, 48, 5, "iron", one_way=True, visible=False)
solid("Sill", 1020, -120, 40, 5, "iron", one_way=True, visible=False)

# --- the lift shaft. Warm air from the cellar, and the cabin in its way
air(688, -152, (3.4, 1.7), 0.0)
air(688, -640, (3.4, 1.7), 0.0, bottom=-226)
node("Cabin", "StaticBody2D", "stairs_cabin", position=(690, -244), cable=384.0)
cord(660, -636, 96), cord(716, -636, 210)
moth(688, 40, 24.0), moth(690, -420, 24.0), moth(676, -520, 20.0)

# --- ground floor: laundry, hall, and the caretaker's workshop
thing("machine", 162, 0), thing("linen", 76, 0)
node("Chute", "Node2D", "stairs_chute", position=(29, F[4] - 40), length=float(300 - F[4] + 40))
moth(92, 250, 16.0), moth(120, 226, 16.0), moth(134, 256, 14.0), moth(104, 200, 12.0)
put("boxes", 222, 0)
node("Bolt", "Node2D", "stairs_bolt", position=(286, 300))
door("Street", 286, G, "long_street", "StairwellDoor", "{up}  GO OUT", after="stairs_open", shut_text="BOLTED", reach=(30, 26))
node("Letters", "Node2D", "stairs_letters", position=(368, G), width=88.0, count=15, random_seed=4)
thing("pram", 536, 0)
leaves(380, 60, 8), leaves(250, 80, 12)
thing("bench", 830, 0), put("shelf", 992, 0), thing("bike", 906, 0)
rat(900, G, 1, 60.0, 120.0)
moth(990, 120, 14.0), moth(830, 236, 14.0)

# --- first floor: the piano, and a bedroom where a bookcase fell over
thing("piano", 190, 1)
node("Keys", "Node2D", "stairs_piano", position=(141, F[1] - 38))
put("chair", 268, 1, flip=True), put("clock", 116, F[2] + 14 + 52)
lamp(200, 1, 44)
thing("bookcase", 992, 1, flip=True), put("wardrobe", 812, 1), put("cases", 890, 1)
lamp(910, 1, 40, "tin"), rat(900, F[1], 2, 46.0, 110.0)
moth(1026, -58, 8.0), moth(850, 40, 14.0)

# --- second floor: dinner on the left, a child's room on the right
put("fridge", 120, 2)
node("Drawing", "Node2D", "stairs_drawing", position=(122, F[2] - 22), picture=texture("note_ducks"))
thing("tv", 88, F[2] - 126)
thing("shelf", 198, F[2] - 78)
thing("table", 236, 2), put("chair", 322, 2, flip=True)
node("Dinner", "Node2D", "stairs_crockery", position=(170, F[2] - 57))
lamp(236, 2, 34, "tin")
cord(76, F[3] - 2, 24)
thing("bed", 930, 2), nest(900, F[2] - 43)
thing("dollhouse", 800, 2), thing("chest", 1010, 2)
lamp(900, 2, 34, "mobile")
door("Lines", 1034, -120, "washing_lines", "Stairs", "{up}  OUT THE WINDOW", reach=(24, 46))
moth(842, -190, 14.0)

# --- third floor: the hole the television fell through, and the plants
put("sofa", 252, 3), put("picture", 226, F[4] + 14 + 62)
lamp(214, 3, 44)
node("Note", "Node2D", "note", position=(404, F[3] - 22), text="If he comes to your door, please send him up.\\nSame dog, same flat.\\nI'll wait as long as it takes.", signed_by="M., night shift")
thing("milk", 420, 2)
note(776, F[3] - 26, "Key is under the pot. Please water the plants.\\nBack on Thursday.")
thing("plant", 900, F[3]), thing("crown", 950, F[5] + 38)
thing("pots", 800, 3), thing("pots", 1010, 3, flip=True)
for x, y, way in ((912, -308, -1), (912, -341, 1), (914, -374, -1), (916, -407, 1), (960, -434, -1)):
    node("Leaf", "StaticBody2D", "stairs_leaf", position=(x, y), way=way)
moth(980, -330, 16.0), moth(850, -400, 16.0), moth(1000, -560, 16.0)

# --- fourth floor: a bathroom, the top landing, and a room that is half outside
thing("tub", 246, 4), thing("basin", 158, 4), thing("toilet", 104, 4), thing("hatch", 66, 4)
thing("bowl", 442, 4)
door("Flat", 400, F[4], "radio_flat", "Stairs", "{up}  FOLLOW THE MUSIC", reach=(24, 26))
put("wardrobe", 800, 4), put("radiator", 1006, 4)
lamp(506, 4, 118, "tin")
song(400, F[4] - 40, howl_from=(1500, 760))

# --- cloth. Three of these are not curtains
def rail(k, down=30): return F[k + 1] + 14 + down
curtain(222, rail(1), 24, 100, "rose", 0.3), curtain(308, rail(1), 26, 96, "rose", 0.5), bat(92, rail(1), 98, "rose")
curtain(74, rail(3), 24, 96, "ochre", 0.5), curtain(166, rail(3), 22, 100, "ochre", 0.3), bat(290, rail(3), 96, "ochre")
curtain(282, rail(4), 30, 104, "teal", 0.2), bat(196, rail(4), 100, "teal")
curtain(818, rail(1), 24, 98, "green", 0.4), curtain(904, rail(1), 22, 92, "green", 0.6)
curtain(882, rail(2), 20, 70, "ochre", 0.3), curtain(970, rail(2), 20, 74, "ochre", 0.4)
curtain(1072, -185, 26, 40, "teal", 0.1)  # Still pegged to the washing line.
finish("stairwell", start=(1034, -122), bounds=(-20, -700, 1120, 1070), room="stairs_room", look_up=56.0, track="empty_inside")
