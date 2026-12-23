class_name VillageDry
extends Shelter
## The dry part of a house: everything under its roof, down to the attic floor. See shelter.gd.

var house: VillageHouse


func covers(p: Vector2) -> bool:
	return house.dry(p)
