"""The reeds: the first walk, from the greenhouse to the fish ponds. It teaches everything by letting you do it."""
from kit import *

LOW = 300  # Water and mud. The smog of the siren fills this first.
W = 3250


def thing(kind, x, y=LOW, **props): return node(kind.title(), "Node2D", "reeds_thing", position=(x, y), kind=kind, **props)
def cattail(x, y, count=3, tall=40): node("Cattail", "Node2D", "reeds_cattail", position=(x, y), count=count, tall=float(tall), random_seed=x % 97)
def flies(x, y, w=90, count=5, tall=34): node("Flies", "Node2D", "reeds_flies", position=(x, y), width=float(w), count=count, tall=float(tall), random_seed=x % 91)
def walk(x, y, planks, piles, deep=110): node("Walk", "Node2D", "reeds_walk", position=(x, y), planks=planks, piles=ints(*piles), deep=float(deep))
def floating(kind, x, y=LOW - 3, **props): node(kind.title(), "Node2D", "reeds_float", position=(x, y), kind=kind, **props)
def eyes(x, y=LOW - 3): node("Eyes", "Node2D", "reeds_eyes", position=(x, y))


begin("Reeds", backdrop="backdrop")
walls(0, W)

# The doors come first, so that no grass takes their names.
edge("Nest", 12, LOW, "warm_place", "Reeds", -1)
door("Drain", 1786, 348, "long_throat", "Mud", "{up}  CLIMB INTO THE DRAIN")
edge("Ponds", W - 12, 262, "fish_ponds", "Reeds", 1)

# --- 1. walking, jumping, and something that runs across your path and tastes good
mud("Shore", -80, LOW, 420, 220)
mud("Rise1", 330, 272, 150, 250)
mud("Rise2", 470, 240, 360, 280)
thing("fence", 250, LOW + 2)
reeds(30, 300, 15, LOW, 0.24), reeds(120, 210, 40, LOW, 0.16), reeds(80, 250, 12, LOW + 2, 0.16, front=True)
beetle(190, LOW - 1, 26.0), beetle(268, LOW - 1, 22.0), moth(300, 236, 24.0)
reeds(334, 140, 17, 272, 0.26), beetle(400, 271, 30.0)
flies(230, LOW, 120, 6, 40)

# --- 2. things to hit that don't hit back
thing("pylon", 440, 276)
hint(556, 150, "{attack}  ATTACK", 74.0)
for x, n, h in ((536, 3, 42), (566, 4, 48), (598, 3, 38)):
    cattail(x, 240, n, h)
node("Scarecrow", "Node2D", "reeds_scarecrow", position=(668, 240))
for x, n, h in ((722, 4, 50), (756, 3, 40)):
    cattail(x, 240, n, h)
reeds(476, 346, 15, 240, 0.24), reeds(500, 290, 11, 242, 0.12, front=True)
moth(790, 190, 26.0)

# --- 3. the first tin crab, and 4. a dash
mud("Flat", 820, 262, 370, 260)
crab(920, 262, 34.0, 84.0)
reeds(826, 210, 16, 262, 0.24)
thing("warning", 856, 264)
hint(1054, 164, "{dash}  DASH    PRESS {attack} IN IT TO CUT THROUGH", 72.0)
node("Thicket", "Node2D", "reeds_thicket", position=(1086, 262), width=52.0, tall=54.0, random_seed=5)
cattail(1040, 262, 2, 36), cattail(1130, 262, 3, 44)
reeds(1030, 160, 15, 262, 0.22)

# --- 5. a high place over wide water, a glide, and a boat to land in
walk(1136, 224, "===", (0, 2), 44), walk(1180, 186, "========", (0, 4, 7), 130)
hint(1270, 86, "JUMP, THEN HOLD {open} TO GLIDE", 84.0)
moth(1240, 140, 16.0)
mud("Bed", 1180, LOW, 520, 220)
walk(1210, 276, "=== =-= ==  =", (0, 4, 8), 80)
thing("pylon", 1440, LOW + 34)
water(1202, LOW - 3, 486, 160)
node("Boat", "Node2D", "reeds_boat", position=(1544, LOW - 3))
thing("pile", 1440, LOW + 100)
for x, k in ((1432, 0), (1464, 2), (1640, 1), (1662, 0)):
    floating("pad", x, pick=k)
eyes(1390), eyes(1486), eyes(1630)
flies(1410, LOW, 60, 4, 30)
moth(1360, 150, 14.0), moth(1410, 176, 14.0), moth(1470, 204, 14.0)
reeds(1190, 60, 26, LOW, 0.3), reeds(1340, 90, 30, LOW, 0.14), reeds(1610, 80, 34, LOW, 0.3), reeds(1630, 50, 12, LOW + 1, 0.24, front=True)
# Under the boardwalk: somebody made a duck out of wood, and painted it as ducks were.
floating("decoy", 1258, roam=26.0)
beetle(1236, LOW - 1, 14.0), beetle(1280, LOW - 1, 14.0)
cattail(1202, LOW, 3, 26)

# --- 6. the pit: warm air that carries you up, and a drain that leads down
mud("Bank", 1680, 262, 60, 260)
solid("PitFloor", 1740, 348, 170, 170, "concrete")
solid("PitStep", 1740, 306, 24, 8, "concrete", one_way=True)
solid("Block", 1900, 176, 180, 340, "concrete")
thing("mouth", 1784, 350)
updraft(1856, 14, 348, 102)  # As wide as the shaft, so that nobody hangs at the wall beside it.
hint(1848, 230, "HOLD {open} IN THE WARM AIR TO RISE", 62.0)
hot(1786, 340, 120.0, 0.5)
thing("drum", 1726, 262)
reeds(1684, 50, 14, 262, 0.24), reeds(1746, 60, 7, 348, 0.2)

# --- 7. the hut of the bird watchers, and a stork's nest that only a bloom reaches
thing("hide", 1990, 176)
shelter(1924, 84, 132, 94)
note(1950, 176, "", picture="reeds_chart")
hint(1950, 40, "IN THE AIR: {down} + {open} KICKS YOU HIGHER", 74.0)
thing("pile", 1930, 84), thing("perch", 1930, 20)
for x in (1904, 1926, 1950):
    moth(x, -30, 9.0)
reeds(1902, 24, 10, 176, 0.24), reeds(2056, 24, 12, 176, 0.24)

# --- 8. the shield, the parry, and somebody with a sting
mud("Down1", 2080, 206, 60, 320), mud("Down2", 2130, 236, 60, 290)
mud("Meadow", 2180, 262, 330, 260)
hint(2236, 150, "HOLD {open} TO SHIELD\\nOPEN IT JUST AS YOU ARE HIT TO PARRY\\nLET GO TO HIT BACK", 86.0)
crab(2296, 262, 40.0, 120.0)
wasp(2440, 190, 40.0, 105.0)
thing("fence", 2390, 264)
reeds(2084, 50, 13, 206, 0.24), reeds(2134, 46, 14, 236, 0.24), reeds(2186, 310, 18, 262, 0.24), reeds(2240, 220, 11, 264, 0.12, front=True)
cattail(2210, 262, 3, 40), cattail(2380, 262, 4, 46), cattail(2486, 262, 3, 40)
flies(2360, 262, 80, 4, 36)
node("HintEat", "Node2D", "reeds_hint", position=(2296, 180), text="HOLD {eat} TO MAKE AN EGG OUT OF THREE SEEDS")

# --- 9. bells to bounce on
mud("Pond", 2500, LOW, 240, 220)
water(2512, LOW - 3, 190, 150)
hint(2532, 150, "IN THE AIR: {down} + {attack} BOUNCES YOU", 62.0)
for i, x in enumerate((2552, 2604, 2656)):
    floating("buoy", x, pick=i)
floating("pad", 2528, pick=1), floating("pad", 2682, pick=2), eyes(2630)
solid("Shelf", 2666, 200, 54, 8, "iron", one_way=True)
moth(2680, 182, 8.0), moth(2702, 176, 8.0), moth(2690, 158, 8.0)
reeds(2506, 20, 24, LOW, 0.3)

# --- 10. what the plant has to say, and the first time it says it
mud("Hollow", 2716, LOW, 350, 220)
thing("horn", 2722, LOW + 2)
thing("board", 2756, LOW + 1)
note(2756, LOW, "KEEP CLEAR WHEN THE SIREN SOUNDS.\\nLow ground fills first.\\nIf you can't get inside, get up high.", "- posted by the plant, 3rd notice")
node("SirenLesson", "Node2D", "siren_lesson", position=(2810, LOW), reach=26.0)
thing("over", 2960, LOW + 2)
shelter(2880, 244, 162, 60)
reeds(2776, 100, 15, LOW, 0.24), reeds(2782, 80, 10, LOW + 2, 0.2, front=True), reeds(2890, 150, 6, LOW, 0.14)
beetle(2990, LOW - 1, 22.0)

# --- 11. high ground, a mast that still hums, and somewhere to sleep
mud("Foot", 3050, 262, 30, 260), mud("Mound", 3066, 224, 100, 300), mud("Last", 3160, 262, 180, 260)
thing("pylon", 3112, 228)
nest(3112, 224)
reeds(3070, 92, 13, 224, 0.24), reeds(3170, 90, 17, 262, 0.26), reeds(3180, 60, 11, 264, 0.18, front=True)
flies(3190, 262, 60, 4, 34)
moth(3060, 180, 20.0)

finish("reeds", start=(60, 298), bounds=(0, -660, W, 1090), room="reeds_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud", flood=279.0)
