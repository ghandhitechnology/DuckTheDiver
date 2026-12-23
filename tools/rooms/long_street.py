"""Long Street, the first street of Empty Windows."""
from kit import *

begin("LongStreet")
street(0, 3700)

# --- arriving
house("Behind1",-60,560,2,["shut"]*3,[0]*3,[0]*3,only_front=True,random_seed=5)
put("barrier",96); put("town_sign",212)
door("Mud", 46, G, "test_room", "Road", "{up}  BACK TO THE MUD", arrive=(8, -2))
put("car_tree",372); put("car",360)
rat(330,G,0,60.0)
hint(300,176,"{open}  BLOWS THE CAP OFF",95.0)
leaves(20,560,70); grass(10,120); grass(440,110)
air(560,-60); hint(556,150,"{open}  RIDE THE WARM AIR",70.0)
moth(560,170); moth(556,110); moth(566,56)
# --- A: a kitchen, and the bedroom above it
house("HouseA",640,468,0,["shut","kitchen","bedroom"],[0,1,0],[0,1,1],[(2,336,420)],[(1,150),(2,60)],random_seed=3)
put("table",770,1); put("chair",690,1); put("chair",852,1,flip=True); put("stove",916,1); put("shelf",1038,1); put("cases",972,1)
put("lamp",770,G-ST*2+14+58); put("clock",880,G-ST*2+14+44)
curtain(656,G-ST-134,34,100,"ochre",0.4); curtain(1058,G-ST-134,34,96,"teal",0.7); curtain(786,G-ST*2+46,22,86,"ochre",0.3)
put("bed",770,2); put("radiator",905,2); put("picture",850,G-ST*3+14+66); put("cases",905,2,flip=True)
curtain(1056,G-ST*2-134,36,104,"rose",0.3); curtain(696,G-ST*3+46,24,84,"rose",0.5)
moth(700,40,16.0); moth(960,-130,14.0); moth(800,-140,16.0)
# --- the first gap
air(1206,-90); moth(1206,30); moth(1206,-30); moth(1262,-60)
leaves(1112,184,34); grass(1112,40); grass(1256,40)
put("bench",1156)
# --- B: the tree house
house("HouseB",1300,468,1,["hall","living","bedroom"],[2,1,1],[0,0,1],[(1,150,310),(2,150,310),(3,130,330)],[(1,350),(2,350)],random_seed=8)
put("house_tree",1530)
put("post",1372,G-54); put("boxes",1700,0); rat(1640,G,1,34.0,110.0)
put("sofa",1395,1); put("tv",1700,1); put("picture",1386,G-ST*2+14+62)
put("wardrobe",1384,2); put("chair",1742,2,flip=True)
nest(1684, fl(2))
curtain(1316,G-ST-134,32,98,"green",0.5); curtain(1316,G-ST*2-134,32,100,"rose",0.4); curtain(1718,G-ST*2-134,34,98,"ochre",0.6); curtain(1652,G-ST*2+46,24,86,"green",0.3); curtain(1722,G-ST*3+46,24,84,"ochre",0.5)
leaves(1330,400,30); leaves(1330,110,10,fl(1)); leaves(1640,90,10,fl(2)); leaves(1310,110,16,fl(3)); leaves(1636,110,14,fl(3))
moth(1450,70,14.0); moth(1610,-150,14.0); moth(1590,170,14.0)
hint(1690,-370,"FALL FORWARD, THEN {open}",60.0)
# --- the big glide
air(1880,-250); 
put("bus",2220); rat(2200,G-152,2,110.0,120.0); hint(2050,40,"{down} + {attack}  ON THE CAP",80.0)
put("street_lamp",2040); put("street_lamp",2440,flip=True)
air(2520,-240,(3.0,1.7),0.0); air(2700,-330,(3.0,1.7),2.4)
for x,y in ((1815,-250),(1880,-180),(1880,-110),(1990,-190),(2080,-150),(2180,-110),(2290,-70),(2400,-30),(2520,-60),(2520,-140),(2610,-170),(2700,-160)): moth(x,y,7.0)
leaves(1770,1020,110); grass(1770,90); grass(2470,40); grass(2570,110); grass(2740,50)
put("car_tree",2622,flip=True)
# --- C: the last house before the end of the street
house("HouseC",2800,468,2,["shut","living","kitchen"],[0,1,1],[0,1,0],[(2,250,330)],[(1,240),(2,130)],random_seed=11)
put("sofa",2918,1); put("shelf",3122,1); put("chair",3010,1); put("cases",3040,1); rat(2960,fl(1),1,60.0,120.0)
put("table",2990,2); put("stove",2860,2); put("fridge",3214,2); put("chair",2920,2); put("lamp",2990,G-ST*3+14+58)
curtain(2816,G-ST-134,34,100,"teal",0.4); curtain(2816,G-ST*2-134,34,100,"ochre",0.5); curtain(3218,G-ST-134,34,98,"rose",0.4); curtain(3036,G-ST*2+46,24,86,"teal",0.4)
moth(3160,40,14.0); moth(3060,-150,14.0)
# --- the end, and the only light in the city
house("Behind2",3290,440,1,["shut"]*4,[0]*4,[0]*4,only_front=True,random_seed=8)
node("LitWindow","Node2D","lit_window",position=(3424,fl(3)+44))
solid("Sill", 3410, fl(3)+134, 90, 5, "iron", one_way=True, visible=False)
song(3444, fl(3)+92)
air(3344,-250); moth(3344,60); moth(3344,-20); moth(3344,-100)
put("bench",3530); put("bus_sign",3600); put("rubble",3650)
leaves(3276,400,54); grass(3400,50); grass(3520,150)
door("StairwellDoor", 3455, G, "stairwell", "Street", "{up}  GO UPSTAIRS", after="stairs_open", shut_text="BOLTED FROM THE INSIDE", reach=(18, 26))
door("Shop", 3565, G, "supermarket", "Front", "{up}  CRAWL UNDER THE SHUTTER", reach=(30, 26))
door("OverRubble", 3672, 184, "playground", "Street", "{up}  OVER THE RUBBLE", reach=(26, 30), arrive=(-12, -2))

finish("long_street", start=(60, 298), bounds=(0, -660, 3700, 1030))
