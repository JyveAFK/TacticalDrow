class_name Fight
extends Node3D
## Everybody who fights: both sides' HitBodies, what each side knows of the other, who hears what, and where there is cover. One in the world.
## Fighters ask it; it never tells them what to do.

## They are forgotten when nobody has seen them for this long, seconds.
const FLT_FORGET: float = 14.0
## A bullet this close by makes a bot keep its head down, metres.
const FLT_CLOSE_BY: float = 1.6
## Shots are heard this much less far from another floor.
const FLT_OTHER_FLOOR: float = 0.4
const FLT_FLOOR: float = 2.5
## Somebody is lost to sight when less than this share of them comes through the gas.
const FLT_THROUGH_GAS: float = 0.15
## What hides people from each other: the city and the traffic.
const INT_SIGHT_MASK: int = 1 | 4
## Somebody unseen is seen all the same from this near, metres.
const FLT_BUMPS_INTO: float = 1.3
## Steps behind a wall, a window or a shut door are heard only this share as far; what stops them, and how high over the floor they are listened for, metres.
const FLT_THROUGH_WALLS: float = 1.0 / 3.0
const INT_SOUND_MASK: int = 1 | Tower.INT_GLASS_LAYER
const FLT_EARS: float = 1.3
## Spots looked at when somebody wants cover.
const INT_TRIES: int = 14
const FLT_CAR_ROOM: float = 0.7


class Seen:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	var fltAgo: float = 0.0


class Cover:
	extends RefCounted
	var vc3At: Vector3 = Vector3.ZERO
	## Where to step out to, to shoot; the same as vc3At where you stand up to shoot over it.
	var vc3Out: Vector3 = Vector3.ZERO
	var bolLow: bool = false


var nodNav: NavTiles
var nodTraffic: CityTraffic
var nodOrigin: CityOrigin
var nodCombat: Combat
## Smoke and tear gas hide people too. Null: there is none here.
var nodGrenades: Grenades
## What the guards' Suppressors put down (TowerMission makes it), or null.
var nodHolds: GuardHolds
var arrBodies: Array[HitBody] = []
var arrBots: Array[Fighter] = []
## What a side knows: by side, then by who.
var arrKnown: Array[Dictionary] = [{}, {}]
## The physics tick in which somebody last looked for cover: one a tick.
var intCoverTick: int = -1
## func(vc3At: Vector3) -> bool: whether a spot is no place to hide (the lift).
var cbBarred: Callable = Callable()


func setup(nodNewNav: NavTiles, nodNewTraffic: CityTraffic, nodNewOrigin: CityOrigin, nodNewCombat: Combat) -> void:
	nodNav = nodNewNav
	nodTraffic = nodNewTraffic
	nodOrigin = nodNewOrigin
	nodCombat = nodNewCombat
	nodCombat.flew.connect(_on_flew)


func shift(vc3Offset: Vector3) -> void:
	for dicKnown: Dictionary in arrKnown:
		for nodWho: HitBody in dicKnown:
			(dicKnown[nodWho] as Seen).vc3At -= vc3Offset


func join(nodBody: HitBody) -> void:
	arrBodies.append(nodBody)


func leave(nodBody: HitBody) -> void:
	arrBodies.erase(nodBody)
	for dicKnown: Dictionary in arrKnown:
		dicKnown.erase(nodBody)
	for nodBot: Fighter in arrBots: # Or it might shoot at somebody who is gone, until it next looks.
		if nodBot.nodFoe == nodBody:
			nodBot.nodFoe = null
			nodBot.bolSees = false


func forget_all() -> void:
	for dicKnown: Dictionary in arrKnown:
		dicKnown.clear()


func _physics_process(fltDelta: float) -> void:
	for dicKnown: Dictionary in arrKnown:
		for nodWho: HitBody in dicKnown.keys():
			var objSeen: Seen = dicKnown[nodWho]
			objSeen.fltAgo += fltDelta
			if objSeen.fltAgo > FLT_FORGET or nodWho.bolDown:
				dicKnown.erase(nodWho)


# ---------------------------------------------------------------- who knows what

func report(enmSide: HitBody.Party, nodWho: HitBody, vc3At: Vector3) -> void:
	var dicKnown: Dictionary = arrKnown[enmSide]
	if not dicKnown.has(nodWho):
		dicKnown[nodWho] = Seen.new()
	(dicKnown[nodWho] as Seen).vc3At = vc3At
	(dicKnown[nodWho] as Seen).fltAgo = 0.0


## Whom of the others a side knows about, nearest to a spot, or null. fltHigh: on the same floor only, within this much up or down.
func nearest_known(enmSide: HitBody.Party, vc3At: Vector3, fltHigh: float = FLT_FLOOR) -> HitBody:
	var nodOut: HitBody = null
	var fltBest: float = INF
	for nodWho: HitBody in arrKnown[enmSide]:
		var vc3There: Vector3 = (arrKnown[enmSide][nodWho] as Seen).vc3At
		if vc3There.distance_to(vc3At) < fltBest and absf(vc3There.y - vc3At.y) < fltHigh:
			fltBest = vc3There.distance_to(vc3At)
			nodOut = nodWho
	return nodOut


func last_seen(enmSide: HitBody.Party, nodWho: HitBody) -> Vector3:
	return (arrKnown[enmSide][nodWho] as Seen).vc3At if arrKnown[enmSide].has(nodWho) else nodWho.global_position


## Two of a side have changed places (DreamWalk): whoever minded the one minds the other now, who is where the first was.
func swap(nodOne: HitBody, nodTwo: HitBody) -> void:
	for dicKnown: Dictionary in arrKnown:
		var varOne: Variant = dicKnown.get(nodOne)
		var varTwo: Variant = dicKnown.get(nodTwo)
		dicKnown.erase(nodOne)
		dicKnown.erase(nodTwo)
		if varOne != null:
			dicKnown[nodTwo] = varOne
		if varTwo != null:
			dicKnown[nodOne] = varTwo
	for nodBot: Fighter in arrBots:
		if nodBot.nodFooledBy == nodOne:
			nodBot.nodFooledBy = nodTwo
		elif nodBot.nodFooledBy == nodTwo:
			nodBot.nodFooledBy = nodOne
		if nodBot.nodFoe == nodOne:
			nodBot.nodFoe = nodTwo
		elif nodBot.nodFoe == nodTwo:
			nodBot.nodFoe = nodOne


func foes_of(enmSide: HitBody.Party) -> Array[HitBody]:
	var arrOut: Array[HitBody] = []
	for nodBody: HitBody in arrBodies:
		if nodBody.enmSide != enmSide and not nodBody.bolDown and not nodBody.bolAbsent:
			arrOut.append(nodBody)
	return arrOut


func is_clear(vc3From: Vector3, vc3To: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, INT_SIGHT_MASK)).is_empty()


## Whether somebody can be seen from a spot: their chest or their head, and not through smoke, but for who sees their heat. How far is up to whoever looks.
func can_see(vc3Eye: Vector3, nodWho: HitBody, bolHeat: bool = false) -> bool:
	if nodWho.bolUnseen and nodWho.chest().distance_to(vc3Eye) > FLT_BUMPS_INTO:
		return false
	if not is_clear(vc3Eye, nodWho.chest()) and not is_clear(vc3Eye, nodWho.eye()):
		return false
	return bolHeat or nodGrenades == null or nodGrenades.seen_through(vc3Eye, nodWho.chest()) > FLT_THROUGH_GAS


## Whether steps at vc3Steps that carry fltFar metres are heard by who stands at vc3Ears. They carry that far straight on, and round a corner or through an open door along
## the way somebody would walk; through walls and shut doors only FLT_THROUGH_WALLS of it.
func hears_steps(vc3Ears: Vector3, vc3Steps: Vector3, fltFar: float) -> bool:
	var fltOff: float = vc3Ears.distance_to(vc3Steps)
	if fltOff >= fltFar:
		return false
	if fltOff < fltFar * FLT_THROUGH_WALLS or _carries(vc3Steps, vc3Ears):
		return true
	var pckWay: PackedVector3Array = nodNav.way_within(vc3Steps, vc3Ears, fltFar)
	for intI: int in range(1, pckWay.size()):
		if not _carries(pckWay[intI - 1], pckWay[intI]): # The map knows nothing of doors that are shut.
			return false
	return not pckWay.is_empty()


func _carries(vc3From: Vector3, vc3To: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From + Vector3.UP * FLT_EARS, vc3To + Vector3.UP * FLT_EARS, INT_SOUND_MASK)).is_empty()


## Something loud of nodBy's at vc3At that is no shot: the guards within fltFar metres go for it.
func noise(nodBy: HitBody, vc3At: Vector3, fltFar: float) -> void:
	for nodBot: Fighter in arrBots:
		if nodBot.nodBody.enmSide == nodBy.enmSide or nodBot.nodBody.bolDown:
			continue
		if vc3At.distance_to(nodBot.global_position) < fltFar * (1.0 if absf(vc3At.y - nodBot.global_position.y) < FLT_FLOOR else FLT_OTHER_FLOOR):
			nodBot.hear(nodBy, vc3At + Vector3.UP * 1.5)


## Shots: heard by the other side, a silenced gun from close by only, and too close for comfort for whoever they pass.
func _on_flew(vc3From: Vector3, vc3To: Vector3, nodBy: HitBody, fltLoud: float) -> void:
	if nodBy == null:
		return
	if fltLoud > RifleSettings.FLT_QUIET:
		nodBy.fltFlash = DarkSettings.shared().fltFlash
	for nodBot: Fighter in arrBots:
		if nodBot.nodBody.enmSide == nodBy.enmSide or nodBot.nodBody.bolDown:
			continue
		var vc3Head: Vector3 = nodBot.nodBody.chest()
		if Geometry3D.get_closest_point_to_segment(vc3Head, vc3From, vc3To).distance_to(vc3Head) < FLT_CLOSE_BY:
			nodBot.keep_down(0.22)
		var fltHears: float = nodBot.resFighter.fltHears * fltLoud * (1.0 if absf(vc3From.y - vc3Head.y) < FLT_FLOOR else FLT_OTHER_FLOOR)
		if vc3From.distance_to(vc3Head) < fltHears:
			nodBot.hear(nodBy, vc3From)


# ---------------------------------------------------------------- where

## Where the others stand.
func spots(nodFor: Bot) -> PackedVector3Array:
	var pckOut: PackedVector3Array = PackedVector3Array()
	for nodBody: HitBody in arrBodies:
		if nodBody.get_parent() != nodFor and not nodBody.bolDown and not nodBody.bolAbsent:
			pckOut.append(nodBody.global_position)
	return pckOut


## Cover from vc3Foe (their eyes) within fltRoam of vc3Round, for nodFor to get to; null if none was found, or somebody else looked in this tick.
## Low things to stand up behind, and corners to step out from.
func find_cover(nodFor: Fighter, vc3Foe: Vector3, vc3Round: Vector3, fltRoam: float) -> Cover:
	if intCoverTick == Engine.get_physics_frames():
		return null
	intCoverTick = Engine.get_physics_frames()
	var intFrom: int = Time.get_ticks_usec()
	var objOut: Cover = _best_cover(nodFor, vc3Foe, vc3Round, fltRoam)
	LagRecorder.add(DrowLag.intCover, Time.get_ticks_usec() - intFrom)
	return objOut


func _best_cover(nodFor: Fighter, vc3Foe: Vector3, vc3Round: Vector3, fltRoam: float) -> Cover:
	var objOut: Cover = null
	var fltBest: float = -INF
	for intI: int in range(INT_TRIES):
		var vc3Want: Vector3 = vc3Round + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * fltRoam
		var objTry: Cover = _cover_near(vc3Want, vc3Foe)
		if objTry == null or _is_taken(objTry.vc3At, nodFor) or (cbBarred.is_valid() and bool(cbBarred.call(objTry.vc3At))):
			continue
		var fltWalk: float = nodNav.walk(nodFor.global_position, objTry.vc3At, 40.0)
		if fltWalk == INF:
			continue
		var fltCost: float = nodFor.spot_cost(objTry.vc3Out, vc3Foe)
		if fltCost == INF:
			continue
		var fltScore: float = -fltWalk * 0.45 - absf(objTry.vc3At.distance_to(vc3Foe) - nodFor.likes_from(vc3Foe)) * 0.6 - fltCost + randf() * 3.0
		if objTry.vc3At.distance_to(vc3Foe) < 4.0:
			fltScore -= 10.0
		if fltScore > fltBest:
			fltBest = fltScore
			objOut = objTry
	return objOut


## Goes from a spot towards the foe to the first thing in between, and sees whether that hides you and lets you shoot past it.
func _cover_near(vc3Want: Vector3, vc3Foe: Vector3) -> Cover:
	var vc3On: Vector3 = nodNav.nearest(vc3Want)
	if vc3On.distance_to(vc3Want) > 1.5:
		return null
	var vc3Way: Vector3 = vc3Foe - vc3On
	vc3Way.y = 0.0
	vc3Way = vc3Way.normalized()
	var vc3Low: Vector3 = vc3On + Vector3.UP * 0.6
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3Low, vc3Low + vc3Way * 4.5, INT_SIGHT_MASK))
	if dicHit.is_empty() or absf((dicHit["normal"] as Vector3).y) > 0.5:
		return null
	var vc3At: Vector3 = nodNav.nearest((dicHit["position"] as Vector3) - vc3Way * 0.62 + Vector3.DOWN * 0.6)
	if is_clear(vc3Foe, vc3At + Vector3.UP * 0.7):
		return null
	var objOut: Cover = Cover.new()
	objOut.vc3At = vc3At
	objOut.vc3Out = vc3At
	if is_clear(vc3At + Vector3.UP * 1.62, vc3Foe):
		objOut.bolLow = true
		return objOut
	for fltSide: float in [1.0, -1.0] if randf() < 0.5 else [-1.0, 1.0]:
		for fltFar: float in [0.9, 1.5]:
			var vc3Step: Vector3 = vc3At + vc3Way.rotated(Vector3.UP, PI * 0.5 * fltSide) * fltFar
			var vc3Out: Vector3 = nodNav.nearest(vc3Step)
			if vc3Out.distance_to(vc3Step) < 0.5 and is_clear(vc3Out + Vector3.UP * 1.62, vc3Foe):
				objOut.vc3Out = vc3Out
				return objOut
	return null


func _is_taken(vc3At: Vector3, nodFor: Fighter) -> bool:
	for nodBot: Fighter in arrBots:
		if nodBot != nodFor and not nodBot.nodBody.bolDown and nodBot.wants_spot(vc3At):
			return true
	return false


## Which way to get out of the way of a car that will be at vc3At within fltSoon seconds; zero if none will.
func car_way(vc3At: Vector3, fltSoon: float) -> Vector3:
	if nodTraffic == null or nodTraffic.objGraph == null:
		return Vector3.ZERO
	var vc2At: Vector2 = Vector2(nodOrigin.world_x(vc3At.x) - nodTraffic.objGraph.fltBaseX, nodOrigin.world_z(vc3At.z) - nodTraffic.objGraph.fltBaseZ)
	for objCar: TrafficCar in nodTraffic.near(vc2At):
		if objCar == nodTraffic.objYou or objCar.fltSpeed < 1.5 or absf(objCar.fltHeight - vc3At.y) > 2.5:
			continue
		var vc2Off: Vector2 = vc2At - objCar.vc2At
		var fltAhead: float = vc2Off.dot(objCar.vc2Way)
		var fltAcross: float = objCar.vc2Way.cross(vc2Off)
		if fltAhead < -objCar.fltHalf or fltAhead > objCar.fltHalf + objCar.fltSpeed * fltSoon or absf(fltAcross) > objCar.fltHalfWide + FLT_CAR_ROOM:
			continue
		var vc2Out: Vector2 = Vector2(-objCar.vc2Way.y, objCar.vc2Way.x) * (1.0 if fltAcross >= 0.0 else -1.0)
		return Vector3(vc2Out.x, 0.0, vc2Out.y)
	return Vector3.ZERO
