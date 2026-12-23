"""The Warm Place: the greenhouse where you hatch, and the only safe corner in the world."""
from kit import *

NEST, LAMP = 112, 90


def thing(kind, x, y=G, **props): node(kind.title().replace("_", ""), "Node2D", "warm_thing", position=(x, y), kind=kind, **props)
def plant(kind, x, y=G, tall=70, **props): return node(kind.title(), "Node2D", "warm_plant", position=(x, y), kind=kind, tall=float(tall), lamp_x=float(LAMP), **props)
def loose(kind, x, y=G, **props): node("Loose", "Node2D", "warm_loose", position=(x, y), kind=kind, **props)


begin("WarmPlace", backdrop="backdrop")
walls(0, 1180)
mud("Floor", -80, G, 1340)
edge("Reeds", 1168, G, "reeds", "Nest", 1)  # Before the grass, which has the same name in the scene.

# --- the greenhouse. Its posts stand at 16, 202, 388, 574 and 760
thing("house", 394)
nest(NEST, G, lamp=True, lamp_x=LAMP - NEST)
node("Hatch", "Node2D", "warm_hatch", position=(NEST, G))
loose("feather", NEST + 45)
shelter(16, 60, 748, 242)

thing("butt", 40)
plant("sunflower", 66, tall=96, pick=1), plant("weed", 24, pick=0)
plant("sunflower", 166, tall=112), plant("sunflower", 186, tall=78, pick=2), plant("weed", 178, pick=2)
plant("vine", 134, 118, 60), plant("vine", 150, 128, 84), plant("vine", 176, 150, 52), plant("vine", 34, 132, 66)
hint(196, 192, "{move} MOVE    {jump} JUMP", 62.0)
reeds(140, 60, 9, G, 0.3), reeds(20, 60, 9, G, 0.3)

thing("crate", 226)
loose("pane", 224, 256, ground=G)  # Leaning on the low wall, where somebody meant to put it in.
thing("table_a", 330)
note(312, 226, "Day 9 with no birds.\nTurned off everything they told me to.\nLeft one lamp on by the greenhouse.\nIt is only a lamp. Nobody will check.", "- M., night shift")
beetle(282, G - 1, 26.0)
bud = node("Bud", "Node2D", "warm_bud", position=(424, G), lamp_x=float(LAMP))
loose("can", 390, 226, flower=Raw('NodePath("../%s")' % bud))
plant("basket", 295, 150, 34)
reeds(254, 150, 8, G, 0.22)

thing("table_b", 502)
loose("pane", 604, 256, ground=G)
loose("pot", 448, G, pick=2), loose("pot", 556, G, pick=1), loose("pot", 572, G, pick=0)
plant("sunflower", 590, tall=122, pick=1), plant("weed", 600, pick=1), plant("sunflower", 606, tall=88)
plant("vine", 392, 150, 70), plant("vine", 408, 138, 46), plant("vine", 466, 150, 40), plant("vine", 570, 150, 88), plant("vine", 584, 140, 58)
plant("basket", 545, 150, 26)
moth(500, 176, 26.0)
reeds(420, 160, 8, G, 0.22)

thing("table_c", 650)
plant("weed", 700, pick=2), plant("weed", 566, pick=0)

# --- out of the door that is no longer there
thing("door", 790)
plant("weed", 816, pick=0), plant("weed", 772, pick=1)
thing("barrow", 888)
thing("pumpkin", 846), thing("pumpkin", 948, flip=True)
plant("weed", 940, pick=1), plant("weed", 976, pick=2)
reeds(764, 230, 13, G, 0.26), reeds(780, 200, 9, G + 2, 0.16, front=True)
beetle(930, G - 1, 40.0), moth(1010, 250, 30.0)
water(972, 297, 76, 16)
reeds(990, 190, 24, G, 0.16), reeds(1048, 130, 13, G + 2, 0.2, front=True)

finish("warm_place", start=(NEST, 298), bounds=(0, -660, 1180, 1030), room="warm_room", place="THE WARM PLACE", look_up=46.0, track="quiet_mud", siren=False)
