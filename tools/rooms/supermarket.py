"""The supermarket. You go in under the bent shutter, over the shelves, across the hall and back below them.

The way round, from left to right and back again:
  the front (two windows, a safe place to learn about curtains) -> the tills and M.'s note -> up the first shelves ->
  the gallery -> over the tops -> the glide past the tree under the hole in the roof -> the milk aisle and the nest ->
  down, and back through the low passage under the shelves -> the cellar shutter -> out through the flap beside the tills.
You see the shutter through the fence long before you can stand in front of it.
"""
from kit import *

ROOF = -300
UP = 100  # The gallery.
LOW = 404  # The landing in front of the cellar.
CELLAR = 500


def floor(x0, x1, y, h=300, look="tiles", **props):
    return node("Floor", "StaticBody2D", "shop_floor", position=(x0, y), size=(x1 - x0, h), look=look, **props)


def shelf(x, y, w, boards, foot="bare", **props):
    """boards: (height, goods) or (height, goods, from, to). The highest one is the top."""
    b = [(q[0], q[2] if len(q) > 2 else 0, q[3] if len(q) > 3 else w) for q in boards]
    props = dict(dict(tall=float(max(q[0] for q in boards)), random_seed=int(x) % 91), **props)
    return node("Shelf", "Node2D", "shop_shelf", position=(x, y), width=float(w), boards=v3(*b), goods=strs(*[q[1] for q in boards]), foot=foot, **props)


def thing(kind, x, y=G, **props): return node(kind.title().replace("_", ""), "Node2D", "shop_thing", position=(x, y), kind=kind, **props)
def light(kind, x, y, **props): node("Light", "Node2D", "shop_light", position=(x, y), kind=kind, **props)
def sign(kind, x, chain, **props): node("Sign", "Node2D", "shop_sign", position=(x, ROOF + 4), kind=kind, chain=float(chain), **props)
def rail(x, y, w, wires=0.0): node("Rail", "Node2D", "shop_rail", position=(x, y), width=float(w), wires=float(wires))
def cans(x, y, rows, loose, width=120, label=0): node("Cans", "Node2D", "shop_cans", position=(x, y), rows=rows, loose=loose, width=float(width), label=label)
def paper(x, w, n, y=G): node("Paper", "Node2D", "shop_paper", position=(x, y), width=float(w), count=n, random_seed=int(x) % 97)
def draught(x, y, w, h, breath, phase=0.0): node("Draught", "Node2D", "wind_zone", position=(x, y), size=(w, h), wind=(26, -150), fade_at_end=0.1, breath=breath, phase=phase)


begin("Supermarket")
W = 2940
node("Wall", "Node2D", "shop_wall", position=(0, G), size=(W, G - ROOF), windows=v2((226, -190), (466, -190), (1372, -384)), shutter=(20, -164), hole=(2200, 2376))
for name, x in (("LeftEnd", -80), ("RightEnd", W)):
    solid(name, x, -900, 80, 1600, "concrete", visible=False)

# --- the ground, the steps down to the cellar, and the cellar under the hall
floor(-80, 1360, G, edges=2)
for k in range(3):
    floor(1360 + 38 * k, 1398 + 38 * k, G + 26 * (k + 1), 200, "bare", edges=2)
floor(1474, 1690, LOW, 196, "bare", edges=2)
floor(1590, 2140, G, 22, edges=1)
floor(2140, W + 80, G, edges=0)
floor(1690, 1730, LOW + 32, 164, "bare", edges=2); floor(1730, 1770, LOW + 64, 132, "bare", edges=2); floor(1770, 2140, CELLAR, 100, "bare", edges=0)

# --- the front: one window with two curtains, and one with a curtain and something else
door("Front", 148, G, "long_street", "Shop", "{up}  CRAWL OUT", reach=(34, 26))
light("exit", 108, 46, rod=48.0, reach=150.0)
leaves(70, 240, 34); paper(210, 470, 17); grass(96, 70, 8.0)
curtain(234, 122, 36, 104, "ochre"); curtain(356, 122, 34, 100, "ochre", 0.35)
draught(232, 118, 162, 84, (2.6, 1.6))
curtain(474, 122, 36, 104, "teal"); bat(594, 122, 104, "teal")
draught(470, 118, 164, 84, (2.6, 1.6), 1.0)
hint(420, 176, "{open}  TEST THE CURTAINS", 74.0)
thing("trolley_down", 52)
thing("poster", 680, 222, pick=0); thing("poster", 1236, 250, pick=2)

# --- the tills. He took one bag, and paid for it
thing("till", 800)
node("Belt", "StaticBody2D", "shop_belt", position=(713, G - 45), width=110.0)
thing("coins", 866, G - 44)
note(888, G - 44, "Took one bag of dog food. Nobody here to pay.\\nI will come by on Monday.", "M., night shift")
thing("dogfood", 1012)
light("tube", 850, 34, rod=44.0, reach=232.0, luck=0.6)
sign("bread", 1010, 384)
paper(700, 420, 14)
moth(980, 170, 14.0)

# --- the first cliff, and the fence behind it
shelf(1140, G, 160, [(40, "boxes"), (80, "cans", 30, 160), (120, "bottles", 0, 116), (160, "cans", 40, 160), (200, "")], "boxes", mossy=2)
node("Gate", "StaticBody2D", "shop_gate", position=(1322, 256), tall=44.0, fence=140.0)

# --- the gallery: a table where nobody waits for coffee any more
floor(1300, 2000, UP, 16, "deck", hangs=9)
put("chair", 1352, UP); put("table", 1440, UP); put("chair", 1532, UP, flip=True)
rat(1470, UP, 1, 60.0, 120.0)
moth(1400, 0, 12.0)
shelf(1566, UP, 130, [(40, "jars"), (80, "bare", 0, 88), (120, "tins", 30, 130), (160, "")], "tins", mossy=1)
rail(1692, -46, 152)
curtain(1704, -46, 36, 104, "rose"); bat(1750, -46, 104, "rose"); curtain(1796, -46, 36, 104, "rose", 0.2)
shelf(1840, UP, 156, [(40, "towels"), (80, "boxes", 40, 156), (120, "cans", 0, 110), (160, "")], "cans", mossy=2)
light("tube", 1770, -104, rod=20.0, reach=190.0, luck=0.45)
moth(1770, 40, 12.0)

# --- the hall. A tree has found the hole in the roof
put("car_tree", 2262)
air(2300, -196, w=110)
for x, y in ((2080, -30), (2160, 10), (2300, 40), (2300, -40), (2300, -120), (2390, -90), (2470, -30)): moth(x, y, 8.0)
leaves(2110, 330, 70); grass(2150, 230, 12.0)
for x, long in ((1240, 150), (1640, 96), (1900, 62), (2010, 120), (2600, 170), (2660, 110)): sign("panel", x, long)
sign("fish", 2090, 150); sign("milk", 2470, 214, broken=True)
rail(2018, 146, 114, 440)
bat(2030, 146, 104, "ochre"); curtain(2084, 146, 36, 104, "ochre", 0.15)
thing("trolley_down", 2168)
cans(2230, G, 4, 4, 150, 0)
crab(2220, G, 46.0); crab(2440, G, 46.0)
node("Trolley", "AnimatableBody2D", "shop_trolley", position=(2432, G), roll=(-60, 60))

# --- the milk aisle has gone very wrong
shelf(2530, G, 160, [(40, "milk"), (80, "milk", 0, 118), (120, "milk", 36, 160), (160, "milk", 0, 132), (200, "jars"), (238, "")], "milk", mossy=5)
thing("fridge", 2756); thing("fridge_on", 2870)
thing("chest_on", 2730); thing("mushrooms", 2560, pick=1); thing("mushrooms", 2652, pick=2); thing("mushrooms", 2580, G - 80, pick=0); thing("mushrooms", 2660, G - 120, pick=1); thing("mushrooms", 2894, pick=0)
rat(2700, G, 2, 60.0, 110.0)
grass(2530, 300, 9.0)
thing("towels", 2868, G - 196); nest(2868, G - 196)
moth(2790, 60, 12.0)
light("exit", 2700, -20, rod=52.0, reach=140.0)

# --- back under the shelves
solid("Mass", 1690, UP + 16, 310, G - 30 - UP - 16, "concrete", visible=False)
shelf(1690, G, 310, [(70, "bare"), (110, "boxes"), (150, "bottles")], "stores", legs=30.0, tall=184.0, mossy=6)
crab(1650, G, 26.0, 90.0); cans(1634, G, 3, 2, 80, 0)
cans(1880, G, 0, 3, 200, 1); paper(1700, 300, 9)

# --- the way down that has to wait
light("exit", 1560, UP + 16, rod=34.0, reach=280.0, power=1.7)
shutter(1590, G + 22, 16, LOW - G - 22, "shop_shutter")
thing("mark", 1516, 366); thing("stripes", 1594, LOW)
handle(1560, LOW - 30, "shop_shutter", way=-1)
node("Cover", "Node2D", "shop_cover", position=(1606, G + 16), size=(534, 284), lamps=v2((200, 30), (400, 30)))
shelf(1800, CELLAR, 160, [(40, "stores"), (80, "tins"), (120, "stores")], "stores")
for x, flip in ((1986, False), (2026, True), (1782, False)):
    node("Sack", "Node2D", "shop_sack", position=(x, CELLAR), flip=flip)
node("Sack", "Node2D", "shop_sack", position=(1850, CELLAR - 120))
for x, y, kind in ((1720, 380, "moth"), (1890, 350, "moth"), (1960, 420, "moth"), (1830, CELLAR, "beetle"), (1930, CELLAR, "beetle"), (2060, CELLAR, "beetle")):
    node("Critter", "Node2D", "critter", position=(x, y), kind=kind, roam=22.0, regrow=30.0)
node("Wash", "Node2D", "shop_wash", position=(2080, CELLAR), cover=Raw('NodePath("../Cover")'))
door("Belly", 2080, CELLAR, "", "", "TOO DARK TO GO DOWN", reach=(40, 26))

# The radio is outside, up and to the left, and the howl far away to the right. Both come through the wall.
node("Song", "Node2D", "song", position=(-600, -600), howl_from=(6000, 1020), radio_db=4.0, howl_db=-1.0, muffle=0.45)
hot(2080, 500, 190, 0.7)  # Whatever lies under the grating, on the way down to The Belly, is still hot.

finish("supermarket", start=(148, 298), bounds=(0, -420, W, 990), room="shop_room", track="empty_inside")
