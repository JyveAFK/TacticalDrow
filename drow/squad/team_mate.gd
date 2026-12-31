class_name TeamMate
extends Fighter
## One of your team. The Squad says where to be, and what its orders are; it fights from cover near there, holds its fire until somebody opens it,
## and gets others up who are down.

var nodSquad: Squad
## Where you were when the Squad last gave it a place.
var vc3PlacedBy: Vector3 = Vector3.INF
## It has to come along now, fight or not.
var bolPulled: bool = false
## Whom it is getting up, or null.
var nodHelps: HitBody


func setup_mate(nodNewSquad: Squad, nodNewFight: Fight, nodNewNav: NavTiles, colLine: Color) -> void:
	nodSquad = nodNewSquad
	setup_fighter(nodNewFight, nodNewNav, load("res://drow/squad/mate.tres") as FighterSettings, HitBody.Party.TEAM, PersonModel.drow(colLine))


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	vc3PlacedBy -= vc3Offset


## Not before the shooting has started: you may want to look first.
func alarm() -> void:
	if nodSquad.bolLoose:
		super()


func is_fighting() -> bool:
	return bolAlert and nodFoe != null and not _is_busy()


func _is_busy() -> bool:
	return bolPulled or nodHelps != null


func _round() -> Vector3:
	return nodSquad.round_for(self)


func _roam() -> float:
	return nodSquad.roam()


## With orders to stay or follow it doesn't run after them.
func _search(vc3Foe: Vector3) -> void:
	if nodSquad.enmOrder == Squad.Order.ATTACK:
		super(vc3Foe)
	else:
		go_to(nodSquad.place_for(self))
