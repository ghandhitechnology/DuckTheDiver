"""The playground between the blocks of flats. The merry-go-round in it is the way up to the washing lines."""
from kit import *


def thing(kind, x, y=G, **props):
    """Something from scripts/yard_thing.gd. x and y are the middle of its feet."""
    return node("Yard" + kind.title().replace("_", ""), "Node2D", "yard_thing", position=(x, y), kind=kind, **props)


def loose(kind, x, y, a, b):
    """Something light that rolls about, always between a and b."""
    node(kind.title(), "RigidBody2D", "yard_loose", position=(x, y), kind=kind, from_x=float(a), to_x=float(b))


def swing(x, y, phase): node("Swing", "Node2D", "yard_swing", position=(x, y), phase=phase)


W = 2600
HIGH = -250  # The balcony.
begin("Playground")
street(0, W)

# --- the flats on both sides, and the school behind its fence
house("Flats", -96, 440, 2, ["shut"] * 6, [0] * 6, [0] * 6, only_front=True, random_seed=5)
house("TallFlats", 1806, 440, 1, ["shut"] * 6, [0] * 6, [0] * 6, only_front=True, random_seed=9)
house("LastFlats", 2400, 440, 0, ["shut"] * 5, [0] * 5, [0] * 5, only_front=True, random_seed=13)
thing("school", 1235)
thing("fence", 1002 + 64, repeat=1); thing("fence", 1330 + 64, repeat=2)

# --- in over the rubble. The wall that fell on Long Street is a slide now
thing("heap", 190)
node("Fall", "Node2D", "yard_slide", path=v2((94, 108), (108, 108.8), (358, 296)), sound_pitch=0.7)
door("Street", 72, 108, "long_street", "OverRubble", "{up}  BACK OVER THE RUBBLE", reach=(20, 26), arrive=(24, -2))
leaves(150, 260, 40); grass(330, 90)

# --- swings
thing("swings", 540)
swing(498, 128, 0.0); swing(582, 128, 2.2)
hint(540, 108, "{move}  SWING       {jump}  LET GO", 70.0)
grass(400, 70); grass(480, 120, 8.0); leaves(420, 260, 34)

# --- the slide, and the sandpit it ends in
thing("slide", 870); thing("slide_edge", 870)
node("Slide", "Node2D", "yard_slide", position=(722, 120), path=v2((90, 52), (100, 52.6), (250, 165), (290, 169)))
node("Sand", "Node2D", "yard_sand", position=(1030, G), width=150.0)
loose("bucket", 1066, 286, 1034, 1176); loose("spade", 1092, 290, 1034, 1176); loose("star", 1128, 286, 1034, 1176); loose("car", 1154, 286, 1034, 1176)
leaves(740, 270, 26); grass(730, 110)
rat(912, G, 0, 44.0, 110.0)

# --- the school gate
thing("gate", 1262)
door("School", 1262, G, "school", "Gate", "{up}  GO TO SCHOOL", reach=(26, 26))
leaves(1190, 170, 30); grass(1184, 40); grass(1296, 60)
rat(1410, G, 1, 44.0, 110.0)

# --- the climbing frame, and the tree that came up in the middle of it
thing("tree", 1436); thing("climb", 1420)
for x, y in ((1352, 78), (1390, 66), (1372, 40)):
    moth(x, y, 8.0)
node("Beetle", "Node2D", "critter", position=(1376, 93), kind="beetle", roam=34.0)
leaves(1330, 220, 60); grass(1352, 130)

# --- the merry-go-round, and the balcony above it
node("Roundabout", "Node2D", "yard_roundabout", position=(1680, G))
hint(1680, 186, "{open}", 150.0)
grass(1548, 30); grass(1786, 40)
for x, y in ((1680, 150), (1668, 70), (1692, -20), (1676, -110), (1686, -190)):
    moth(x, y, 7.0)
thing("balcony", 1850, HIGH + 28)
thing("rail", 1850, HIGH)
door("Lines", 1862, HIGH, "washing_lines", "Yard", "{up}  UP TO THE WASHING LINES", reach=(24, 26))
node("Wash", "Node2D", "yard_wash", position=(1928, HIGH - 72), to=(470, 24), points=16, pieces=strs("hw", "sr", "sr", "pt", "bw", "do", "sg", "hg", "bw"))
node("LooseLine", "Node2D", "yard_wash", position=(1786, HIGH + 6), to=(0, 0), length=300.0, points=14, pieces=strs("st", "ho", "sw", "dr"))

# --- the seesaw. From the table you come down on it hard enough
thing("table", 1858)
node("Seesaw", "Node2D", "yard_seesaw", position=(2020, G))
rat(2090, 278, 2, 8.0, 110.0)
loose("ball", 1950, 280, 1790, 2330)
leaves(1900, 260, 44); grass(1910, 60); grass(2080, 80)
pigeon(2130, fl(1) - 36, 60.0); pigeon(2020, fl(2) - 36, 80.0)
solid("Sill", 2096, fl(1) - 36, 94, 5, "iron", one_way=True, visible=False)
solid("Sill", 1986, fl(2) - 36, 94, 5, "iron", one_way=True, visible=False)

# --- somewhere to rest before the last stop
thing("low_bench", 2226); node("Boots", "Node2D", "yard_boots", position=(2174, G - 24), gap=21.0)
thing("hut", 2352); nest(2350, G)
moth(2330, 262, 6.0); moth(2372, 236, 8.0); moth(2412, 200, 10.0)
leaves(2270, 280, 46); grass(2290, 60); grass(2400, 130)
put("street_lamp", 2456)
put("bus_sign", 2512)
door("Stop", 2562, G, "last_stop", "Yard", "{up}  TO THE LAST STOP", reach=(24, 26), arrive=(-14, -2))
song(-170, -300, (3070, 560), 2.0, 6.0)

finish("playground", start=(96, 106), bounds=(0, -660, W, 1030), track="high_lines")
