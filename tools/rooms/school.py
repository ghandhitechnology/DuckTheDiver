"""The school. Nothing in it fights, and nothing in it sings. Its lowest floor is under water."""
from kit import *


def thing(kind, x, y=G, **props):
    """Something from scripts/yard_thing.gd. x and y are the middle of its feet."""
    return node("School" + kind.title().replace("_", ""), "Node2D", "yard_thing", position=(x, y), kind=kind, **props)


def stairs(x, y, to, **props): node("Stairs", "Node2D", "school_stairs", position=(x, y), to=to, **props)
def floating(kind, x): node("Floating", "Node2D", "school_float", position=(x, WATER), kind=kind, from_x=486.0, to_x=998.0)
def drawing(which, x, y, **props): node("Drawing", "Node2D", "school_drawing", position=(x, y), which=which, floor_y=float(UP), **props)
def plane(x, y, tone="1"): node("Plane", "Node2D", "school_plane", position=(x, y), from_x=72.0, to_x=1060.0)


W = 1238
UP = fl(1)  # The top floor.
WATER = 322
begin("School")
solid("Outside", -300, G, 300, 260)
solid("Under", -300, 490, W + 500, 90)
node("House", "Node2D", "school_house", position=(0, 490), width=float(W), look=2, rooms=strs("hall", "hall", "living"), left=ints(0, 0, 0), right=ints(0, 0, 0),
     holes=v3((1, 470, 1010), (2, 14, 60), (2, 1072, 1224)), views=v2((1, 288), (1, 640), (1, 806), (2, 872)),
     zones=v3((1, 1012, 2), (2, 0, 2), (2, 376, 1), (2, 856, 2)), random_seed=4)
solid("LeftWall", 456, 314, 14, 180, "concrete", visible=False)
solid("RightWall", 1010, 314, 14, 180, "concrete", visible=False)

# --- the corridor
thing("doors", 88)
door("Gate", 88, G, "playground", "School", "{up}  OUT TO PLAY", reach=(26, 26))
thing("hooks", 214, G - 74)
node("Coats", "Node2D", "school_coats", position=(148, G - 76), coats="o-tr-gb-")
thing("shoes", 214)
node("Nest", "Node2D", "school_nest", position=(402, G), lamp_on=False)
node("Beetle", "Node2D", "critter", position=(300, 299), kind="beetle", roam=70.0)
node("Bell", "Node2D", "school_bell", position=(456, 178))

# --- the water
node("Water", "Node2D", "school_water", position=(14, WATER), width=float(W - 28), depth=168.0, deep=True)
stairs(470, G, (124, 88), rail=False); stairs(1010, G, (-124, 88), rail=False)
floating("table", 640); floating("table", 868); floating("chair", 556); floating("chair", 754); floating("boat", 708); floating("chair", 948)
node("Drips", "Node2D", "drips", position=(490, 230), width=510.0, count=6, random_seed=4)
moth(752, 236, 14.0)
hint(600, 252, "{down} + {open}  FLOAT IN IT", 60.0)

# --- up the stairs
thing("lockers", 1170)
stairs(1026, G, (124, -88)); solid("Landing", 1150, G - 88, 74, 6, "iron", one_way=True, z_index=7)
stairs(1166, G - 128, (-94, -62))

# --- the landing, and a duck
thing("long_shelf", 976, UP); thing("brown_duck", 962, UP - 82)
solid("Lintel", 850, UP - 176, 12, 62, "concrete"); solid("Lintel", 370, UP - 176, 12, 62, "concrete")

# --- the classroom
node("Board", "Node2D", "school_board", position=(604, UP), text="For Monday: draw something\nyou saw this week.")
thing("teacher", 446, UP); node("Globe", "Node2D", "school_globe", position=(474, UP - 54))
for x in (560, 640, 720, 800):
    thing("small_chair", x + 26, UP); thing("desk", x, UP)
drawing(0, 736, -38); drawing(4, 778, -42); drawing(1, 820, -36)
drawing(2, 736, 2, picture=texture("sc_drawing_dog")); drawing(7, 778, 0); drawing(5, 820, 4)
drawing(6, 402, -30); drawing(3, 444, -34)
for x, y in ((560, 73), (638, 73), (716, 73), (806, 73), (676, 108), (760, 108), (880, 108), (520, 108), (420, 55)):
    plane(x, y)
node("Beetle", "Node2D", "critter", position=(700, 109), kind="beetle", roam=80.0)

# --- the last window
node("View", "Node2D", "school_view", position=(72, UP - 164))
curtain(60, UP - 172, 30, 118, "rose", 0.3); curtain(338, UP - 172, 30, 120, "rose", 0.5)
moth(330, 84, 6.0); moth(120, 40, 10.0); moth(270, 20, 12.0)

finish("school", start=(88, 298), bounds=(-90, -116, W + 90, 616), room="school_room", look_up=40.0)
