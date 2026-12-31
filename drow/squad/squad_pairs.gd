class_name SquadPairs
extends RefCounted
## Moving by twos: you and one mate (your partner) are one pair, the other two the second. While you move up, the second pair stays where it is and
## covers. Once you have stopped a little way on, or got too far off or out of their sight, they come up to you while your partner covers; when they
## are in position it is your turn again. The Squad asks where each of them is to be; nothing here keeps you from moving when you like.

## COVERING: the second pair stands and covers. CLOSING: it comes up to you.
enum Phase { COVERING, CLOSING }

## They come when you are this far from where they stand and have stopped for so long, metres and seconds; or have been out of their sight for so long.
const FLT_LEAST: float = 5.5
const FLT_STOPPED: float = 0.6
const FLT_HIDDEN: float = 1.5
## Stopped or not, they come when you are this far off, metres.
const FLT_MOST: float = 13.0
## They have arrived this near to their spot; after so long they stay where they have got to, metres and seconds.
const FLT_THERE: float = 1.3
const FLT_LONGEST: float = 9.0
## New spots once you have gone on this far while they come, metres.
const FLT_GONE_ON: float = 2.5
## A spot that has come to be this far in front of you, because you turned round, is left, metres.
const FLT_AHEAD: float = 1.5
## Their spots beside you: to the side and behind, metres; the nearer ones are for tight places.
const ARR_SPOTS: Array[Vector2] = [Vector2(2.6, 0.6), Vector2(-2.6, 0.9), Vector2(3.4, 2.0), Vector2(-3.4, 2.2), Vector2(1.6, 2.2), Vector2(-1.6, 2.4), Vector2(0.6, 3.2), Vector2(-0.4, 4.2)]
const FLT_APART: float = 1.6
## They kneel where they still see this far over what is in front of them, metres.
const FLT_SEES: float = 7.0
const FLT_KNEELING_EYE: float = 1.05

var nodSquad: Squad
var enmPhase: Phase = Phase.COVERING
## Where each of the second pair stands or is going.
var dicSpots: Dictionary[TeamMate, Vector3] = {}
var vc3Picked: Vector3 = Vector3.INF
var fltStill: float = 0.0
var fltHidden: float = 0.0
var fltClosing: float = 0.0
## How many times they have come up (F4 and the checks).
var intMoves: int = 0


func _init(nodNewSquad: Squad) -> void:
	nodSquad = nodNewSquad


func shift(vc3Offset: Vector3) -> void:
	vc3Picked -= vc3Offset
	for nodMate: TeamMate in dicSpots:
		dicSpots[nodMate] -= vc3Offset


## Everybody stays with you again.
func clear() -> void:
	dicSpots.clear()
	enmPhase = Phase.COVERING
	vc3Picked = Vector3.INF
	fltStill = 0.0
	fltHidden = 0.0


## The first who can: the others are the second pair.
func partner() -> TeamMate:
	for nodMate: TeamMate in nodSquad.arrMates:
		if not nodMate.nodBody.bolDown and nodMate != nodSquad.nodFlanker:
			return nodMate
	return null


func is_second(nodMate: TeamMate) -> bool:
	return dicSpots.has(nodMate)


## Where one of the second pair is to be.
func spot_of(nodMate: TeamMate) -> Vector3:
	return dicSpots[nodMate]


func is_coming(nodMate: TeamMate) -> bool:
	return enmPhase == Phase.CLOSING and dicSpots.has(nodMate) and nodMate.global_position.distance_to(dicSpots[nodMate]) > FLT_THERE


## Now and then, with the order to cover (Squad).
func tick(vc3You: Vector3, fltSince: float) -> void:
	_sort()
	if dicSpots.is_empty():
		return
	fltStill = fltStill + fltSince if nodSquad.nodPlayer.nodWalker.fltSpeed < 0.5 else 0.0
	if enmPhase == Phase.COVERING:
		if _is_their_turn(vc3You, fltSince):
			enmPhase = Phase.CLOSING
			fltClosing = 0.0
			intMoves += 1
			_pick(vc3You)
			for nodMate: TeamMate in dicSpots:
				nodMate.drop_cover()
		return
	fltClosing += fltSince
	if vc3You.distance_to(vc3Picked) > FLT_GONE_ON:
		_pick(vc3You)
	var bolAll: bool = true
	for nodMate: TeamMate in dicSpots:
		bolAll = bolAll and not is_coming(nodMate)
	if bolAll or fltClosing > FLT_LONGEST:
		enmPhase = Phase.COVERING
		fltHidden = 0.0
		for nodMate: TeamMate in dicSpots:
			if nodMate.global_position.distance_to(dicSpots[nodMate]) > FLT_THERE:
				dicSpots[nodMate] = nodSquad.nodNav.nearest(nodMate.global_position)
			nodMate.bolKneels = _sees_kneeling(dicSpots[nodMate])


## Who is in the second pair now: somebody may have gone down, got up or gone round the side.
func _sort() -> void:
	var nodPartner: TeamMate = partner()
	for nodMate: TeamMate in nodSquad.arrMates:
		var bolSecond: bool = nodMate != nodPartner and not nodMate.nodBody.bolDown and nodMate != nodSquad.nodFlanker and nodMate.nodHelps == null
		if bolSecond and not dicSpots.has(nodMate):
			dicSpots[nodMate] = nodSquad.nodNav.nearest(nodMate.global_position)
			nodMate.bolKneels = false
		elif not bolSecond:
			dicSpots.erase(nodMate)


func _is_their_turn(vc3You: Vector3, fltSince: float) -> bool:
	var fltFar: float = 0.0
	var bolHidden: bool = true
	var bolAhead: bool = false
	var vc3Way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, front(vc3You))
	for nodMate: TeamMate in dicSpots:
		var vc3Off: Vector3 = dicSpots[nodMate] - vc3You
		if absf(vc3Off.y) > Squad.FLT_FLOOR * 0.8:
			return true
		fltFar = maxf(fltFar, vc3Off.length())
		bolHidden = bolHidden and not nodSquad._can_see(nodMate.global_position, vc3You)
		bolAhead = bolAhead or vc3Off.dot(vc3Way) > FLT_AHEAD
	fltHidden = fltHidden + fltSince if bolHidden else 0.0
	return fltFar > FLT_MOST or (fltFar > FLT_LEAST and (fltStill > FLT_STOPPED or fltHidden > FLT_HIDDEN)) or (bolAhead and fltStill > FLT_STOPPED)


## Which way is forward: to the nearest guard they know of on this floor, or else the way the team faces.
func front(vc3You: Vector3) -> float:
	var nodFoe: HitBody = nodSquad.nodFight.nearest_known(HitBody.Party.TEAM, vc3You)
	if nodFoe == null:
		return nodSquad.fltYaw
	var vc3Off: Vector3 = nodSquad.nodFight.last_seen(HitBody.Party.TEAM, nodFoe) - vc3You
	return atan2(-vc3Off.x, -vc3Off.z)


## Spots beside you, each to whoever is nearest to it.
func _pick(vc3You: Vector3) -> void:
	vc3Picked = vc3You
	var basTeam: Basis = Basis(Vector3.UP, front(vc3You))
	var arrFree: Array[Vector3] = []
	for vc2Spot: Vector2 in ARR_SPOTS:
		var vc3Want: Vector3 = vc3You + basTeam * Vector3(vc2Spot.x, 0.0, vc2Spot.y)
		var vc3On: Vector3 = nodSquad.nodNav.nearest(vc3Want)
		if vc3On.distance_to(vc3Want) > 1.0 or not nodSquad._is_beside(vc3You, vc3On):
			continue
		var bolRoom: bool = true
		for vc3Other: Vector3 in arrFree:
			bolRoom = bolRoom and vc3Other.distance_to(vc3On) > FLT_APART
		if bolRoom:
			arrFree.append(vc3On)
		if arrFree.size() >= dicSpots.size():
			break
	for nodMate: TeamMate in dicSpots.keys():
		var vc3Best: Vector3 = nodSquad.nodNav.nearest(vc3You)
		var fltBest: float = INF
		for vc3Free: Vector3 in arrFree:
			if vc3Free.distance_to(nodMate.global_position) < fltBest:
				fltBest = vc3Free.distance_to(nodMate.global_position)
				vc3Best = vc3Free
		arrFree.erase(vc3Best)
		dicSpots[nodMate] = vc3Best


func _sees_kneeling(vc3At: Vector3) -> bool:
	var vc3Eye: Vector3 = vc3At + Vector3.UP * FLT_KNEELING_EYE
	return nodSquad.nodFight.is_clear(vc3Eye, vc3Eye + Vector3.FORWARD.rotated(Vector3.UP, nodSquad.fltYaw) * FLT_SEES)


## Which way one of them looks from its spot: past you, the way you are going; with you standing still among them, one looks back.
func facing(nodMate: TeamMate, vc3You: Vector3) -> float:
	var vc3To: Vector3 = vc3You + Vector3.FORWARD.rotated(Vector3.UP, front(vc3You)) * 8.0 - nodMate.global_position
	if fltStill > 2.0 and nodMate == dicSpots.keys()[-1] and nodMate.global_position.distance_to(vc3You) < FLT_LEAST:
		return front(vc3You) + PI
	return atan2(-vc3To.x, -vc3To.z)


## For the screen.
func text(vc3You: Vector3) -> String:
	if dicSpots.is_empty():
		return "Covering"
	if enmPhase == Phase.CLOSING:
		return "Two moving up"
	for nodMate: TeamMate in dicSpots:
		if dicSpots[nodMate].distance_to(vc3You) > FLT_LEAST:
			return "Two covering you"
	return "In position: move up"
