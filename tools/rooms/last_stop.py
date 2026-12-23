"""The Last Stop. Everybody who left the city left it here, and one of them is still waiting."""
from kit import *

L = 1290          # where the arena starts
W = 740           # and how wide it is
DOG = L + 268     # exactly where he was told to stay

begin("LastStop")
END = 2256        # the last solid ground
solid("Street", -80, G, END + 80, 180)
solid("Bridge", END, G, 200, 30, "concrete", visible=False)
solid("LeftEnd", -80, -1500, 80, 1800, "concrete", visible=False)
solid("RightEnd", 2396, -1500, 120, 1800, "concrete", visible=False)


def prop(kind, x, y=G, **p): node("Prop", "Node2D", "stop_prop", position=(x, y), kind=kind, **p)
def old_bus(x, look, flip=False): node("OldBus", "Node2D", "stop_bus", position=(x, G), look=look, flip=flip)
def tyre(x): node("Tyre", "Node2D", "stop_tyre", position=(x, G))


# --- in from the playground
house("Behind", -60, 358, 1, ["shut"] * 3, [0] * 3, [0] * 3, only_front=True, random_seed=9)
prop("gate", 66)
door("Yard", 66, G, "playground", "Stop", "{up}  BACK TO THE PLAYGROUND")
note(262, G - 14, "BUSES LEAVE AT TWO.\\nYou will be away for three days.\\nBring papers, food and something warm.\\nNo animals.")
put("street_lamp", 372)
leaves(20, 420, 44); grass(110, 130); grass(330, 60)
moth(372, 92, 12.0)
# --- the first bus never left. Somebody slept on its step
put("bus", 640)
prop("pile", 392); prop("cases", 556)
nest(768, G)
moth(520, 96, 14.0); moth(700, 104, 14.0)
leaves(430, 440, 50); grass(850, 60)
# --- the queue, still in order
put("street_lamp", 900, flip=True)
prop("cases", 936); prop("pile", 1072, flip=True)
moth(900, 92, 12.0); moth(1010, 214, 12.0)
grass(1010, 150, 9.0); leaves(880, 380, 40)
prop("shelter", 1196); prop("sign", 1102)
put("bench", 1212)
note(1186, G - 16, "This is my dog. Please don't move him.\\nI told him to stay.\\nI'm back in three days.")
node("Ball", "Node2D", "stop_tyre", position=(1254, G), ball=True)

# --- the arena
old_bus(L + 118, 0, True); old_bus(L + 370, 1); old_bus(L + 622, 2)
prop("spot", DOG)
tyre(L + 60); tyre(L + 486); tyre(L + W - 40)
put("street_lamp", L + 244)
moth(L + 118, 148, 10.0); moth(L + 622, 148, 10.0)
leaves(L + 10, W - 20, 60); grass(L + 226, 26, 8.0); grass(L + 478, 28, 8.0)
scene("GoodBoy", "good_boy", DOG, G)

# --- the way on, one day
prop("far_side", 2330, 352); prop("bridge", END + 118, G + 156)
prop("cases", 2130, flip=True); put("barrier", 2222); put("street_lamp", 2080)
leaves(2050, 200, 26); grass(2060, 120)
door("Lights", 2352, G, "", "", "THE BRIDGE IS OUT")
song(-1500, -700, howl_from=(1500 + DOG, 1000 - 110))

finish("last_stop", start=(66, 298), bounds=(0, -660, 2420, 1030), room="stop_room", arena=(L, -150, W, 510), wall=(L - 10, 100), track="last_stop")
