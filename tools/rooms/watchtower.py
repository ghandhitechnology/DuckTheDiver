"""The watchtower. First it was for catching fish thieves, then for counting birds, then for the army.

The plan of its floors, ledges and hide is at the top of tools/make_village_art.py, because the painting and the
solid parts have to agree. Everything here is in world heights: the ground is at 300, the roof at -1034.

How it is climbed: up what is left of the ladder, over the crossbeams, up in the hoist, over to the warm chimney and
back on the wind, past the wasps, up on a gust, and through the hatch into the hide.
"""
import os
import sys

from kit import *

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import make_village_art as plan

CX, F, H, S = plan.CX, plan.FLOORS, plan.HIDE, plan.STACK


def thing(kind, x, y=G, flip=False): node("Thing", "Node2D", "tower_thing", position=(x, y), kind=kind, flip=flip)
def ribbon(x, y, long=34, strips=2): node("Ribbon", "Node2D", "tower_ribbon", position=(x, y), long=float(long), strips=strips)


def gust(x, y, w, h, wind, on, off, phase=0.0, push=0.4):
    """Wind that comes and goes. The ribbons show it first."""
    node("Gust", "Node2D", "tower_gust", position=(x, y), size=(w, h), wind=wind, breath=(on, off), phase=phase, push=push, fade_at_end=0.2)


begin("Watchtower", backdrop="backdrop", mood="tower")
walls(0, 1000, -2600)

# --- the ground: a fence, and the man of post 9
mud("Floor", -80, G, 1160)
door("Down", 80, G, "fish_ponds", "Tower", "{up}  BACK TO THE PONDS")
thing("house", 80)
shelter(38, G - 52, 86, 52)
thing("fence", 236), thing("gate", 846), thing("fence", 744), thing("fence", 950, flip=True)
thing("guard", 224)
thing("helmet", 288)
node("Counter", "Node2D", "siren_counter", position=(308, G))
note(268, G, "They said one hour.\\nNobody came to relieve me.\\nThe counter still works. Take it.", "Post 9")
thing("sentry", 156)
shelter(136, G - 78, 40, 78)
thing("sandbags", 566), thing("boxes", 640)
reeds(-20, 130, 15), reeds(170, 190, 17), reeds(350, 260, 11), reeds(700, 330, 22), reeds(196, 80, 9, G + 2, 0.3, front=True), reeds(660, 340, 12, G + 3, 0.2, front=True), reeds(-20, 90, 10, G + 3, 0.2, front=True)
beetle(440, G - 1), beetle(880, G - 1), moth(520, 240, 40.0)
hot(312, G - 6, 170.0, 1.0)

# --- the tower itself
ledges = [(x, y, w) for x, y, w, look in plan.RUNGS] + [(CX, y, round(plan.half_at(y) * 2 + 16)) for y in F[1:-1]]
node("Frame", "Node2D", "tower_frame", position=(CX, G), ledges=v3(*ledges))
thing("light", 600, F[1]), thing("boxes", 500, F[1])
ribbon(CX + plan.half_at(F[1]) + 4, F[1] - 32), ribbon(646, 74, 28)
gust(420, F[2] - 40, 330, 170, (150, 0), 1.7, 3.4, 0.6)
crab(470, F[1], 40.0, 100.0)

curtain(392, F[2] + 12, 60, 82, "green", 0.7)  # What is left of a net that was to hide all this.

# --- the hoist, on the outside of its left leg
thing("sandbags", 560, F[2])
node("Hoist", "Node2D", "tower_hoist", position=(336, F[3] - 96), low=float(F[2] - F[3] + 96), high=96.0)
moth(300, -130, 26.0)

# --- over to the chimney of the peat works, up in its warm air, and back on the wind
thing("birdboxes", 456, F[3]), thing("boxes", 560, F[3], True)
thing("stack", S["x"], G + 20)
thing("ring", S["x"], S["mouth"] + 74)
node("Smoke", "Node2D", "village_smoke", position=(S["x"], S["mouth"] + 2))
solid("Mouth", S["x"] - 34, S["mouth"], 68, 8, "iron", one_way=True, visible=False)
node("Warmth", "Node2D", "wind_zone", position=(S["x"] - 46, -590), size=(92, S["mouth"] + 590 + 40), wind=(0, -285), fade_at_end=0.16)
gust(600, -620, 260, 210, (-210, -30), 2.6, 3.0, 2.0)
ribbon(676, -434, 40), ribbon(CX + plan.half_at(F[3]) + 6, F[3] - 32)
moth(S["x"], -330, 30.0), moth(S["x"], -470, 30.0)

# --- the wasps' floor: they hang under the next one
node("WaspNest", "Node2D", "village_thing", position=(536, F[5] + 11), kind="wasp_nest")
wasp(540, -556, 40.0, 110.0)
gust(330, -624, 360, 150, (170, 0), 1.5, 3.2, 1.0)
ribbon(CX - plan.half_at(F[4]) - 4, F[4] - 32), ribbon(CX + plan.half_at(-540), -540, 26)

# --- a sheet of iron throws the wind upwards. Open the umbrella when it comes.
gust(380, F[6] - 50, 104, F[5] - F[6] + 66, (0, -330), 2.6, 2.2, 0.0, 0.0)
thing("sheet", 398, F[5] + 24, True), thing("stool", 540, F[6])
ribbon(CX - plan.half_at(F[5]) - 4, F[5] - 32, 40, 3), ribbon(CX - plan.half_at(F[6]) - 2, F[6] - 30, 30)
thing("birdboxes", 556, F[5])
gust(420, H["floor"] + 6, 170, F[6] - H["floor"] - 10, (-190, 0), 1.6, 3.0, 1.4)

# --- the hide
node("Hide", "Node2D", "tower_hide", position=(H["left"], H["floor"]), width=float(H["right"] - H["left"]), tall=float(H["floor"] - H["roof"]))
nest(H["left"] + 44, H["floor"])
note(H["left"] + 172, H["floor"] - 24, "Forty-two. Forty-two. Forty-two.\\nThe pair by the greenhouse has a nest. One egg, very late this year.\\nDon't tell the night shift, M. will give it a name.", "J.")
moth(H["left"] + 120, H["floor"] - 60, 20.0)
ribbon(H["right"] + 14, H["roof"] - 4, 44, 3)

finish("watchtower", start=(60, 298), bounds=(0, -1340, 1000, 1700), room="tower_room", place="THE QUIET MUD", look_up=46.0, track="quiet_mud", flood=190.0,
       roof_y=float(H["roof"]), roof_left=float(H["left"] - 24), roof_right=float(H["right"] + 24))
