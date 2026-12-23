"""The radio flat: the home of M. and his daughter, at the top of the stairs. The heart of the city.

Long Street shows its window from outside (scripts/lit_window.gd). In here everything is the other way
round: his chair is left of the radio, and the hand with the lead hangs down between them.
"""
from kit import *

W = 1200
ROOMS = [270.0, 610.0, 836.0]  # Left edges of the walls between the four rooms.
CHAIR, RADIO, LAMP = 912, 1040, 1116
PANE = 922  # Left edge of the window you can see from the street.


def flat(kind, x, y=G, **props):
    node(kind.title(), "Node2D", "flat_things", position=(x, y), kind=kind, **props)


def drape(x, y, w, l, color, torn=0.0):
    """Like curtain(), but it hangs behind the furniture."""
    node("Curtain", "Node2D", "curtain", "Drapes", position=(x, y), width=float(w), length=float(l), color=color, torn=torn)


begin("RadioFlat", None)
node("Backdrop", "Node2D", "city_backdrop", lit=(-1, -1))  # The only lit window is the one you are behind.
node("Rooms", "Node2D", "flat_rooms", position=(0, G), width=float(W), parts=Raw("PackedFloat32Array(%s)" % ", ".join(map(str, ROOMS))),
     views=v3((500, 84, 72), (640, 58, 86), (PANE, 62, 62)), door_x=52.0, lamp=(LAMP, -134))

node("Drapes", "Node2D", z_index=-15)

# --- the hall: small shoes, a gap where big ones stood, and an empty basket
door("Stairs", 52, G, "stairwell", "Flat", "{up}  BACK TO THE STAIRS")
flat("coats", 146, G - 74)
flat("shoes", 112)
flat("basket", 206)
node("Ball", "Node2D", "flat_ball", position=(146, G))
put("picture", 228, G - 116)

# --- her room: the bed is made, and there is a red umbrella in every drawing
put("bed", 384)
flat("plush", 322, G - 42)
for i, (x, y, a) in enumerate(((318, 176, 0.0), (360, 148, 0.05), (404, 180, 0.0), (446, 142, -0.04), (468, 194, 0.0))):
    flat("drawing", x, y, which=i, tilt=a)
flat("stand", 489)
flat("desk", 551)
nest(549, G)
note(440, G, "Me, him and Dad. The umbrella was big enough.", picture="flat_drawing_rain")
note(530, G - 44, "The ducks came back! I counted them twice.", picture="flat_drawing_pond")
drape(496, G - 164, 26, 92, "rose", 0.2)

# --- the kitchen: his bowl is still full
put("stove", 664)
put("fridge", 738)
flat("calendar", 797, G - 92)
flat("bowls", 800)
drape(636, G - 178, 18, 84, "green", 0.3)

# --- the room with the radio
node("Man", "Node2D", "flat_man", position=(CHAIR, G))
node("Radio", "Node2D", "flat_radio", position=(RADIO, G))
flat("lamp", LAMP)
drape(PANE - 4, G - 154, 22, 96, "ochre", 0.1)
put("picture", 1052, G - 146)
node("Home", "Node2D", "flat_home", position=(1038, G), window=Raw("Rect2(%d, %d, 62, 88)" % (PANE, G - 150)))
note(1160, G, "She won't sleep without him, so I came back.\nHe isn't here.\nI'll leave the radio on.\nHe always comes home for this song.", "M., night shift")
moth(1096, 146, 14.0); moth(1132, 138, 12.0); moth(1118, 176, 16.0); moth(1078, 162, 12.0)
song(RADIO, G - 74, howl_db=-3.0)

finish("radio_flat", start=(60, 298), bounds=(0, G - 316, W, 360), room="flat_room", look_up=58.0)
