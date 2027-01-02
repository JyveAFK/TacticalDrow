class_name DrowLinks
extends RefCounted
## Where this game is joined to the city and the vehicles, which know nothing of it or of each other: it gives the city the vehicles for its roads
## and its sky. Called first thing, by GameSettings.setup().

static var bolJoined: bool = false


static func join() -> void:
	if bolJoined:
		return
	bolJoined = true
	TrafficFleet.objNow = DrowTraffic.new()
	SkyFleet.objNow = DrowSky.new()
