"""The washing lines, high between two blocks of flats. Bounce, glide, bounce.

You come in at the bottom left and climb: right along the slanted work line, up the right block, back
across with the wind to the nest, up the children's line to the top of the mast, and with the next
gust over to the open window. High above it hangs one more line.
"""
from kit import *

L, R, MAST = 400, 1400, 900  # Where the left block ends, where the right one begins, and what stands between.


def thing(kind, x, y, **props):
    """See scripts/lines_thing.gd."""
    return node(kind.title().replace("_", ""), "Node2D", "lines_thing", position=(x, y), kind=kind, **props)


def line(name, x0, y0, x1, y1, slack, *washing, **props):
    """A washing line between two hooks. washing: what hangs there, and how far from the left hook."""
    return node(name, "Node2D", "washing_line", position=(x0, y0), to=(x1 - x0, y1 - y0), slack=float(slack), washing=strs(*washing), **props)


def gust(x, y, w, h, wind, breath, phase=0.0):
    node("Gust", "Node2D", "lines_gust", position=(x, y), size=(w, h), wind=wind, breath=breath, phase=phase, fade_at_end=0.0)


begin("WashingLines")
node("Behind", "Node2D", "lines_behind")
street(0, 1800)

# --- the two blocks, and the mast with its pulleys
node("LeftBlock", "Node2D", "lines_block", position=(L - 440, G), across=4, storeys=5, look=1, corner=1, bare=v2((3, 1), (3, 3), (2, 3)), random_seed=4)
node("RightBlock", "Node2D", "lines_block", position=(R, G), across=4, storeys=6, look=2, corner=-1, bare=v2((0, 2), (0, 3)), random_seed=9)
thing("mast", MAST, G, tall=990.0)

# --- the balcony you come from
door("Yard", 306, fl(1), "playground", "Lines", "{up}  DOWN TO THE PLAYGROUND", reach=(20, 26))
thing("way_down", 306, fl(1)); thing("balcony", 200, fl(1)); thing("balcony", 336, fl(1))
thing("pots", 176, fl(1))
hint(520, 40, "{jump}  HOLD IT WHILE THE LINE PUSHES BACK", 150.0)

# --- first line: sheets
line("Sheets", 404, 128, 816, 112, 26, "sheet 82", "shirt 170", "mended 252", "stripes 342")
thing("arms", MAST, 112); thing("stand", MAST + 14, 58)  # Walk off it to the right and you land on the next line.

# --- the work line, slanting up to the right. Bounce along it like a staircase
line("Work", 984, 100, 1396, -30, 20, "overalls 60", "trousers 120", "overalls 186", "towel 246", "trousers 300", "shirt 356")
hint(1190, 60, "{down}  LET IT SLIP THROUGH", 120.0)
pigeon(1106, -92, 130.0); pigeon(1196, -104, 130.0); pigeon(1290, -118, 130.0)
line("Socks", 984, -92, 1396, -146, 18, "sock 40", "odd_sock 62", "sock 96", "odd_sock 140", "sock 176", "sock 204", "odd_sock 262", "sock 300", "odd_sock 334", "sock 372", frayed=True, pegs=9)
thing("arms", MAST, -92)

# --- up the right block, from sill to sill
thing("shut_door", 1455, fl(2)); thing("balcony", 1468, fl(2))
thing("flowers", 1566, -112); thing("cooler", 1506, -168); thing("cooler", 1574, -206); thing("flowers", 1546, -238)
thing("shut_door", 1452, fl(3)); thing("slab", 1468, fl(3))
hint(1440, -330, "{open}  WAIT FOR THE WASHING TO MOVE", 90.0)

# --- back across with the wind, to the nest
gust(330, -470, 1110, 330, (-265, -66), (4.0, 2.6), 3.2)
line("Dog", 404, -172, 816, -158, 22, "blanket 90", "towel 160", "blanket 250", "sock 312")
thing("arms", MAST, -158)
thing("shut_door", 236, fl(3)); thing("balcony", 200, fl(3)); thing("balcony", 336, fl(3))
nest(316, fl(3)); thing("pots", 180, fl(3)); thing("pots", 372, fl(3), flip=True)

# --- the children's line, one jumper for every year, and then nothing but pegs
thing("flowers", 366, -306)
line("Children", 404, -322, 816, -338, 22, "kid0 34", "kid1 72", "kid2 114", "kid3 162", "kid4 216", "kid5 276", pegs=8)
line("Shirts", 404, -406, 816, -468, 14, "stripes 70", "shirt 150", "towel 214", "stripes 280", "trousers 350")
thing("arms", MAST, -338); thing("arms", MAST, -468); thing("stand", MAST + 14, -500)
pigeon(560, -574, 130.0); pigeon(676, -570, 130.0)

# --- the last line, and the window
line("Last", 984, -466, 1396, -376, 18, "sheet 96", "mended 214", "sheet 330")
gust(930, -648, 640, 218, (280, -95), (3.4, 2.8), 0.0)
hint(1010, -560, "{down} + {attack}  THE HIGHEST BOUNCE", 90.0)
thing("way_in", 1455, -515); thing("slab", 1468, -515)
curtain(1428, -611, 26, 78, "rose", 0.4)
door("Stairs", 1455, -515, "stairwell", "Lines", "{up}  IN THROUGH THE WINDOW", reach=(22, 26), arrive=(-14, -2))

# --- the top line: one dress, the whole city, and the only light in it
line("Rotten", 404, -590, 816, -566, 14, "odd_sock 60", "trousers 330", frayed=True)
line("Top", 404, -694, 1396, -694, 32, "dress 700", pegs=12)
thing("arms", MAST, -566)
thing("lit", 1455, -705)
for x, y in ((930, -700), (1010, -706), (1100, -712), (1180, -708), (1260, -716), (1330, -730)): moth(x, y, 8.0)

# --- the courtyard. Falling only costs time
line("Tarp", 984, 196, 1396, 178, 30, look="tarp")
line("Awning", 404, 214, 540, 236, 8, look="awning")
air(620, 104); air(MAST, 26, w=90)
put("bench", 700); put("boxes", 1180); put("cases", 1300); put("car_tree", 780, flip=True)
leaves(410, 980, 120); grass(420, 120); grass(660, 210); grass(960, 180); grass(1200, 190)
moth(620, 200); moth(620, 130); moth(905, 170); moth(560, 30, 12.0); moth(720, 26, 12.0); moth(1240, -30, 12.0); moth(700, -420, 12.0)

song(1476, -745, howl_from=(1900, 1150))
finish("washing_lines", start=(306, 108), bounds=(0, -940, 1800, 1310), track="high_lines")
