"""The building kit for rooms in Empty Windows. Every room is a short Python file next to this one.

    from kit import *
    begin("Stairwell")                      # name of the scene's main node
    street(0, 1200)                         # ground, and a wall at each end
    house("Block", 100, 468, 0, ["hall", "kitchen"], [2, 1], [0, 1])
    door("Street", 60, G, "long_street", "StairwellDoor", "{up}  GO OUT")
    finish("stairwell", start=(60, 298), bounds=(0, -660, 1200, 1030))   # writes scenes/stairwell.tscn

Run a room's file again after every change:  python3 tools/rooms/stairwell.py
Never edit the scene by hand, or the next run will undo it.

Measurements that make a room playable, in pixels:
  G = 300 is the pavement. A storey is 190 high, so floor k of a house is at fl(k).
  The duck is 18 high and jumps 52. Steps between ledges should be 44 or less.
  Gliding goes about 2 across for every 1 down. Warm air lifts it to about 25 below the top of the zone.
  The screen shows 640 x 360, and rooms must be at least that big.
"""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
SCENES = os.path.join(HERE, "..", "..", "scenes")
G = 300
ST = 190

RESERVED = ("Backdrop", "Ground", "Duckling", "Fx", "Foreground", "Camera", "Post", "Hud", "Wind", "ArenaWall", "Heron")

_ext, _out, _count, _root = {}, [], {}, "Room"


class Raw(str):
    """Text that goes into the scene as it is."""


def ext(kind, path):
    key = path.split("/")[-1].split(".")[0]
    _ext.setdefault(key, (kind, path))
    return Raw('ExtResource("%s")' % key)


def script(name):
    return ext("Script", "res://scripts/%s.gd" % name)


def texture(name):
    return ext("Texture2D", "res://art/%s.png" % name)


def val(v):
    if isinstance(v, Raw):
        return str(v)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, tuple):
        return "Vector%d(%s)" % (len(v), ", ".join(map(str, v)))
    if isinstance(v, str):
        return '"%s"' % v.replace('"', '\\"')
    return str(v)


def node(name, typ, script_name=None, parent=".", **props):
    """Any node. Later nodes with the same name become Name2, Name3 and so on. Returns the name it got."""
    if parent == "." and script_name and name in RESERVED and script_name not in ("city_backdrop", "backdrop"):
        name += "_"  # The screen effects are in a node called Post. Letter boxes can't be called that too.
    n = _count[parent, name] = _count.get((parent, name), 0) + 1
    if n > 1:
        name += str(n)
    _out.append('[node name="%s" type="%s" parent="%s"]' % (name, typ, parent))
    if script_name:
        _out.append("script = " + script(script_name))
    _out.extend("%s = %s" % (k, val(v)) for k, v in props.items())
    _out.append("")
    return name


def scene(name, file, x, y, **props):
    """A copy of another scene, such as a boss."""
    _out.append('[node name="%s" parent="." instance=%s]' % (name, ext("PackedScene", "res://scenes/%s.tscn" % file)))
    _out.append("position = Vector2(%s, %s)" % (x, y))
    _out.extend("%s = %s" % (k, val(v)) for k, v in props.items())
    _out.append("")


def strs(*a): return Raw("PackedStringArray(%s)" % ", ".join('"%s"' % x for x in a))
def ints(*a): return Raw("PackedInt32Array(%s)" % ", ".join(map(str, a)))
def v3(*a): return Raw("PackedVector3Array(%s)" % ", ".join("%s, %s, %s" % t for t in a))
def v2(*a): return Raw("PackedVector2Array(%s)" % ", ".join("%s, %s" % t for t in a))


def fl(k):
    """Height of floor k of a house."""
    return G - ST * k


# --------------------------------------------------------------------------- ground and houses

def begin(root, backdrop="city_backdrop", mood=None):
    """mood is where the room is, for the sky behind it: street, high, yard, stop, inside or after.
    Leave it out and the backdrop picks the one that suits the room's name (scripts/city_backdrop.gd)."""
    global _root
    _ext.clear(), _out.clear(), _count.clear()
    _root = root
    if backdrop:
        node("Backdrop", "Node2D", backdrop, **({"mood": mood} if mood else {}))
    node("Ground", "Node2D", None, z_index=-10)


def solid(name, x, y, w, h, look="road", **props):
    """A block of ground. look: mud, concrete, pipe, iron or road. one_way=True for a ledge."""
    return node(name, "StaticBody2D", "solid", "Ground", position=(x, y), size=(w, h), look=look, **props)


def street(x0, x1, ends=True):
    solid("Street", x0 - 80, G, x1 - x0 + 200, 180)
    if ends:
        solid("LeftEnd", x0 - 80, -1500, 80, 1800, "concrete", visible=False)
        solid("RightEnd", x1, -1500, 120, 1800, "concrete", visible=False)


def house(name, x, w, look, rooms, left, right, holes=(), views=(), **props):
    """See scripts/house.gd. Good widths are 14 + 110 for every window + 14, so 248, 358, 468 or 578."""
    d = dict(position=(x, G), width=float(w), look=look, rooms=strs(*rooms), left=ints(*left), right=ints(*right))
    if holes:
        d["holes"] = v3(*holes)
    if views:
        d["views"] = v2(*views)
    d.update(props)
    return node(name, "Node2D", "house", **d)


def put(kind, x, k=0, **props):
    """Furniture from scripts/furniture.gd, on floor k, or at a height if k is not a small whole number."""
    y = fl(k) if isinstance(k, int) and abs(k) < 12 else k
    return node(kind.title().replace("_", ""), "Node2D", "furniture", position=(x, y), kind=kind, **props)


def curtain(x, y, w, l, color, torn=0.0):
    """color: teal, ochre, rose or green."""
    node("Curtain", "Node2D", "curtain", position=(x, y), width=float(w), length=float(l), color=color, torn=torn)


# --------------------------------------------------------------------------- air, plants, small life

def air(x, top, breath=None, phase=0.0, w=100, bottom=G):
    """Warm air that rises from a grate. breath=(seconds on, seconds off)."""
    if bottom == G:
        put("grate", x, 0)
    d = dict(position=(x - w // 2, top), size=(w, bottom - top), wind=(0, -285), fade_at_end=0.22)
    if breath:
        d.update(breath=breath, phase=phase)
    node("WarmAir", "Node2D", "wind_zone", **d)


def moth(x, y, roam=9.0): node("Moth", "Node2D", "critter", position=(x, y), kind="moth", roam=roam, regrow=22.0)
def leaves(x, w, n, y=G): node("Leaves", "Node2D", "litter", position=(x, y), width=float(w), count=n, random_seed=int(x) % 97)
def grass(x, w, tall=11.0, y=G): node("Grass", "Node2D", "grass", position=(x, y), width=float(w), per_pixel=0.1, tall=tall, random_seed=int(x) % 89)


# --------------------------------------------------------------------------- animals

def rat(x, y, c=0, roam=50.0, sight=130.0): node("CapRat", "CharacterBody2D", "cap_rat", position=(x, y), cap_color=c, roam=roam, sight=sight)
def crab(x, y, roam=50.0, sight=120.0): node("TinCrab", "CharacterBody2D", "tin_crab", position=(x, y), roam=roam, sight=sight)


def bat(x, y, length=96.0, color="teal"):
    """A curtain bat. x and y are the rail it hangs from, like curtain()."""
    node("CurtainBat", "CharacterBody2D", "curtain_bat", position=(x, y), length=float(length), color=color)


def wasp(x, y, roam=44.0, sight=105.0): node("Wasp", "CharacterBody2D", "wasp", position=(x, y), roam=roam, sight=sight)


def spitfish(x, y, sight=190.0):
    """Lives in water. x and y are where its pond's surface is."""
    node("Spitfish", "CharacterBody2D", "spitfish", position=(x, y), sight=sight)


def pigeon(x, y, roam=120.0): node("Pigeon", "CharacterBody2D", "pigeon", position=(x, y), roam=roam)


# --------------------------------------------------------------------------- things to use

def hint(x, y, text, reach=80.0):
    """Buttons: {move} {jump} {attack} {open} {dash} {eat} {up} {down}."""
    node("Hint", "Node2D", "hint", position=(x, y), text=text, reach=reach)


def door(name, x, y, to, leads_to, text, **props):
    """to is the file name of the other room, or "" for a door that never opens. text says what Up does."""
    assert (".", name) not in _count, "A door needs a name of its own: " + name
    node(name, "Node2D", "door", position=(x, y), scene="res://scenes/%s.tscn" % to if to else "", leads_to=leads_to, text=text, **props)


def edge(name, x, y, to, leads_to, way):
    """The side of a room. Walk past x and you are in the next one. way: -1 on the left, 1 on the right.
    y is the ground there. Put it about 10 inside the room's wall."""
    door(name, x, y, to, leads_to, "", edge=way)


def note(x, y, text, signed="", picture=None):
    d = dict(position=(x, y), text=text, signed_by=signed)
    if picture:
        d["picture"] = texture(picture)
    node("Note", "Node2D", "note", **d)


def nest(x, y, lamp=False, **props): node("Nest", "Node2D", "nest", position=(x, y), lamp_on=lamp, **props)


def handle(x, y, flag, text="{up}  HOOK IT", way=1):
    """Something to tug. Once it gives way, Game.done[flag] is set for good. way: which side the duck pulls to."""
    node("Handle", "Node2D", "pull_handle", position=(x, y), flag=flag, text=text, way=way)


def shutter(x, y, w, h, flag, look="metal"):
    """A closed way that opens for good once Game.done has this flag. x and y are its top left corner."""
    node("Shutter", "StaticBody2D", "shutter", position=(x, y), size=(w, h), flag=flag, look=look)


def song(x, y, howl_from=(1900, 380), radio_db=2.0, howl_db=1.0):
    """The radio's waltz and the dog's howl. x and y are where the radio is, even if that is outside this room."""
    node("Song", "Node2D", "song", position=(x, y), howl_from=howl_from, radio_db=radio_db, howl_db=howl_db)


# --------------------------------------------------------------------------- the swamp

def mud(name, x, y, w, h=200, look="mud", **props):
    """Ground with grass-coloured edges. The swamp's ground is where you put it, there is no street."""
    return solid(name, x, y, w, h, look, **props)


def walls(x0, x1, top=-1500, bottom=600):
    """Invisible ends of a room. Edges go about 10 inside them."""
    solid("LeftEnd", x0 - 80, top, 80, bottom - top, "concrete", visible=False)
    solid("RightEnd", x1, top, 80, bottom - top, "concrete", visible=False)


def water(x, y, w, depth=70.0): node("Water", "Node2D", "water", position=(x, y), width=float(w), depth=float(depth))


def deep(x, y, w, h, **props):
    """Water to float on. See scripts/sewer.gd for toxic, flow and colours."""
    return node("Deep", "Node2D", "sewer", position=(x, y), width=float(w), depth=float(h), deep=True, **props)


def reeds(x, w, tall=15.0, y=G, thick=0.2, front=False, seed=None):
    """Grass and reeds of the swamp. front=True draws them before the duck."""
    node("Reeds", "Node2D", "grass", position=(x, y), width=float(w), tall=float(tall), per_pixel=thick, random_seed=seed or int(x) % 89 + 1, z_index=12 if front else 2)


def prop(kind, x, y): node(kind.title(), "Node2D", "prop", position=(x, y), kind=kind)
def beetle(x, y, roam=30.0): node("Beetle", "Node2D", "critter", position=(x, y), kind="beetle", roam=roam)


def updraft(x, top, bottom, w=82):
    """Warm air from a vent on the ground at `bottom`."""
    prop("vent", x - 15, bottom)
    node("Updraft", "Node2D", "wind_zone", position=(x - w // 2, top), size=(w, bottom - top), wind=(0, -285))


def shelter(x, y, w, h):
    """A dry place for when the siren sounds. x and y are its top left corner. Draw a roof over it."""
    node("Shelter", "Node2D", "shelter", position=(x, y), size=(w, h))


def hot(x, y, radius=150.0, power=1.0):
    """Something that still gives off radiation. The counter clicks near it."""
    node("HotSpot", "Node2D", "hot_spot", position=(x, y), radius=float(radius), power=power)


def horn(x, y, post=30):
    """The siren on its post. It turns while it sounds. For roofs and towers. y is the foot of the post."""
    node("Horn", "Node2D", "siren_horn", position=(x, y), post=float(post))


# --------------------------------------------------------------------------- the end

def finish(file, start, bounds, room="city_room", place="EMPTY WINDOWS", look_up=58.0, arena=None, wall=None, **props):
    """Adds the duck, camera, screen effects and texts, and writes the scene.
    arena=(x, y, w, h) and wall=(x, y) are for a boss: the part of the room it locks, and the wall that closes it."""
    if wall:
        _out.extend(['[node name="ArenaWall" type="StaticBody2D" parent="."]', "position = Vector2(%s, %s)" % wall, "",
                     '[node name="Shape" type="CollisionShape2D" parent="ArenaWall"]', 'shape = SubResource("wall")', ""])
    duck = ext("PackedScene", "res://scenes/duckling.tscn")
    shader = ext("Shader", "res://shaders/post.gdshader")
    _out.extend(['[node name="Duckling" parent="." instance=%s]' % duck, "position = Vector2(%s, %s)" % start, ""])
    _out.extend(['[node name="Fx" type="Node2D" parent="."]', "script = " + script("fx"), "",
                 '[node name="Foreground" type="Node2D" parent="."]', "",
                 '[node name="Camera" type="Camera2D" parent="."]', "position = Vector2(320, 180)", "",
                 '[node name="Post" type="CanvasLayer" parent="."]', "layer = 5", "",
                 '[node name="Rect" type="ColorRect" parent="Post"]', 'material = SubResource("postmat")', "offset_right = 640.0", "offset_bottom = 360.0", "mouse_filter = 2", "",
                 '[node name="Hud" type="CanvasLayer" parent="."]', "layer = 10", "script = " + script("hud"), "",
                 '[node name="View" type="Control" parent="Hud"]', "layout_mode = 3", "anchors_preset = 15", "anchor_right = 1.0", "anchor_bottom = 1.0", "mouse_filter = 2", "",
                 '[node name="Wind" type="AudioStreamPlayer" parent="."]', "volume_db = -15.0", ""])
    root = ['[node name="%s" type="Node2D"]' % _root, "script = " + script(room), 'place = "%s"' % place, "look_up = %s" % look_up, "bounds = Rect2(%s, %s, %s, %s)" % bounds]
    if arena:
        root.append("arena = Rect2(%s, %s, %s, %s)" % arena)
    root += ["%s = %s" % (k, val(v)) for k, v in props.items()]
    head = "[gd_scene load_steps=%d format=3]\n\n" % (len(_ext) + 2 + bool(wall))
    head += "\n".join('[ext_resource type="%s" path="%s" id="%s"]' % (k, p, i) for i, (k, p) in _ext.items())
    head += '\n\n[sub_resource type="ShaderMaterial" id="postmat"]\nshader = %s\n' % shader
    if wall:
        head += '\n[sub_resource type="RectangleShape2D" id="wall"]\nsize = Vector2(20, 1200)\n'
    with open(os.path.join(SCENES, file + ".tscn"), "w") as f:
        f.write(head + "\n" + "\n".join(root) + "\n\n" + "\n".join(_out))
    print("Wrote scenes/%s.tscn" % file)
