"""Supermarket."""
from kit import *

begin("Supermarket")
street(0, 1000)
# Stand-in. The real room replaces everything between begin and finish, but keeps the doors' names.
door("Front", 60, G, "long_street", "Shop", "{up}  CRAWL OUT")
handle(620, G - 30, "shop_shutter")
shutter(700, G - 190, 16, 190, "shop_shutter")
door("Belly", 920, G, "", "", "TOO DARK TO GO DOWN")

finish("supermarket", start=(60, 298), bounds=(0, -660, 1000, 1030))
