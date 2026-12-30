class_name Squad
extends Node3D
## Your team: three team mates who keep a loose wedge behind you, stand looking outwards when you stop, and are fetched when they can't keep up:
## to a spot behind your back, where you don't see them arrive.

const INT_MATES: int = 3
## Where each keeps to: to the right and behind, metres.
const ARR_PLACES: Array[Vector2] = [Vector2(-1.9, 2.0), Vector2(2.0, 2.6), Vector2(-0.3, 4.4)]
## Which way each looks when you stand still, from the way you were going, radians.
const ARR_FACING: Array[float] = [1.2, -1.2, PI]
const ARR_LINES: Array[Color] = [Color(0.1, 0.9, 1.0), Color(1.0, 0.45, 0.1), Color(0.4, 1.0, 0.35)]
## The team is looked at one at a time, this often, seconds.
const FLT_EVERY: float = 0.07
## The team only turns round with you once you have gone some way, metres.
const FLT_TURN_AFTER: float = 1.2
## Fetched when further off than this, or this far under or over you, metres; or after being stuck so many times.
const FLT_LOST: float = 60.0
const FLT_LOST_HIGH: float = 12.0
const INT_LOST_STUCK: int = 5
## How long before the same one is fetched again, seconds.
const FLT_FETCH_AGAIN: float = 3.0
## The room left beside a passing car, metres.
const FLT_CAR_ROOM: float = 0.7

var nodPlayer: DrowPlayer
var nodNav: NavTiles
var nodTraffic: CityTraffic
var nodOrigin: CityOrigin
var arrMates: Array[TeamMate] = []
var arrFetched: Array[float] = [0.0, 0.0, 0.0]
var fltWait: float = 0.0
var fltYaw: float = 0.0
var vc3Turned: Vector3 = Vector3.INF
## Whose turn it was last.
var intNext: int = 0
var bolOut: bool = false
## How many times one was fetched (F4 and the checks).
var intFetched: int = 0


func setup(nodNewPlayer: DrowPlayer, nodNewNav: NavTiles, nodNewTraffic: CityTraffic, nodNewOrigin: CityOrigin) -> void:
	nodPlayer = nodNewPlayer
	nodNav = nodNewNav
	nodTraffic = nodNewTraffic
	nodOrigin = nodNewOrigin
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


func _on_origin_shifted(vc3Offset: Vector3) -> void:
	for nodMate: TeamMate in arrMates:
		nodMate.shift(vc3Offset)
	vc3Turned -= vc3Offset


## Out of the world until you are next on your feet somewhere, then all of them with you.
func recall() -> void:
	for nodMate: TeamMate in arrMates:
		nodMate.queue_free()
	arrMates.clear()
	bolOut = false


## Where the others and you stand.
func spots(nodFor: TeamMate) -> PackedVector3Array:
	var pckOut: PackedVector3Array = PackedVector3Array()
	for nodMate: TeamMate in arrMates:
		if nodMate != nodFor:
			pckOut.append(nodMate.global_position)
	if nodPlayer.can_shoot():
		pckOut.append(nodPlayer.nodWalker.global_position)
	return pckOut


## Which way to get out of the way of a car that will be at vc3At within fltSoon seconds; zero if none will.
func car_way(vc3At: Vector3, fltSoon: float) -> Vector3:
	if nodTraffic.objGraph == null:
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


func _physics_process(fltDelta: float) -> void:
	for intI: int in range(arrFetched.size()):
		arrFetched[intI] = maxf(arrFetched[intI] - fltDelta, 0.0)
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = FLT_EVERY
	if not nodPlayer.can_shoot():
		return
	var vc3You: Vector3 = nodPlayer.nodWalker.global_position
	if not nodNav.has_tile(vc3You):
		return
	if not bolOut:
		if nodPlayer.nodWalker.is_on_floor() and nodNav.nearest(vc3You).distance_to(vc3You) < 1.0:
			_bring_out(vc3You)
		return
	_turn(vc3You)
	intNext = (intNext + 1) % arrMates.size()
	var nodMate: TeamMate = arrMates[intNext]
	nodMate.bolHurry = nodPlayer.nodWalker.fltSpeed > nodPlayer.fltWalk + 0.5
	nodMate.fltFace = fltYaw + (0.0 if nodPlayer.nodWalker.fltSpeed > 0.5 else ARR_FACING[intNext])
	if nodMate.vc3PlacedBy.distance_to(vc3You) > 0.4:
		nodMate.vc3PlacedBy = vc3You
		nodMate.go_to(_place(intNext, vc3You))
	if arrFetched[intNext] <= 0.0 and _is_lost(nodMate, vc3You):
		_fetch(intNext, vc3You)


func _bring_out(vc3You: Vector3) -> void:
	fltYaw = nodPlayer.fltCamYaw
	vc3Turned = vc3You
	bolOut = true
	for intI: int in range(INT_MATES):
		var nodMate: TeamMate = TeamMate.new()
		nodMate.name = "Mate%d" % (intI + 1)
		nodMate.setup(self, nodNav, ARR_LINES[intI])
		nodMate.fltWalkSpeed = nodPlayer.fltWalk
		nodMate.fltRunSpeed = nodPlayer.fltRun * 1.1 # A little faster than you, to catch up.
		add_child(nodMate)
		arrMates.append(nodMate)
		var vc3At: Vector3 = _place(intI, vc3You)
		nodMate.put_at(vc3At if _is_free(vc3At) else vc3You, fltYaw)
		nodMate.go_to(vc3At)
		nodMate.vc3PlacedBy = vc3You


## The way the team faces: the way you have been going lately, not where you look.
func _turn(vc3You: Vector3) -> void:
	var vc3Gone: Vector3 = vc3You - vc3Turned
	vc3Gone.y = 0.0
	if vc3Gone.length() < FLT_TURN_AFTER:
		return
	vc3Turned = vc3You
	if vc3Gone.length() < 10.0:
		fltYaw = lerp_angle(fltYaw, atan2(-vc3Gone.x, -vc3Gone.z), 0.5)


## Where the one with this number should be: its place in the wedge, or closer in where there is a wall in between.
func _place(intI: int, vc3You: Vector3) -> Vector3:
	var basTeam: Basis = Basis(Vector3.UP, fltYaw)
	for fltShare: float in [1.0, 0.6]:
		var vc3Want: Vector3 = vc3You + basTeam * Vector3(ARR_PLACES[intI].x * fltShare, 0.0, ARR_PLACES[intI].y)
		var vc3On: Vector3 = nodNav.nearest(vc3Want)
		if vc3On.distance_to(vc3Want) < 1.5 and _is_beside(vc3You, vc3On):
			return vc3On
	# In a tight spot: straight behind one another.
	var vc3Behind: Vector3 = nodNav.nearest(vc3You + basTeam * Vector3(0.0, 0.0, 1.5 + float(intI) * 1.2))
	return vc3Behind if _is_beside(vc3You, vc3Behind) else nodNav.nearest(vc3You)


## Nothing in between, and a short walk: not up on a terrace or behind a fence.
func _is_beside(vc3You: Vector3, vc3At: Vector3) -> bool:
	return absf(vc3At.y - vc3You.y) < 1.2 and _can_see(vc3You, vc3At) \
			and nodNav.walk(vc3At, vc3You, vc3You.distance_to(vc3At) * 1.6 + 1.0) < INF


## Room to stand, with no car on it.
func _is_free(vc3At: Vector3) -> bool:
	var shpBody: CapsuleShape3D = CapsuleShape3D.new()
	shpBody.radius = 0.3
	shpBody.height = 1.3
	var prmBody: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmBody.shape = shpBody
	prmBody.transform.origin = vc3At + Vector3.UP * 1.15
	prmBody.collision_mask = 1 | TrafficDraw.INT_LAYER
	return get_world_3d().direct_space_state.intersect_shape(prmBody, 1).is_empty()


func _can_see(vc3From: Vector3, vc3To: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From + Vector3.UP * 1.2, vc3To + Vector3.UP * 1.2, 1)).is_empty()


func _is_lost(nodMate: TeamMate, vc3You: Vector3) -> bool:
	var vc3Off: Vector3 = nodMate.global_position - vc3You
	return absf(vc3Off.y) > FLT_LOST_HIGH or vc3Off.length() > FLT_LOST or nodMate.intStuck >= INT_LOST_STUCK or not nodNav.has_tile(nodMate.global_position)


## Puts one down behind your back, somewhere it can walk to you from.
func _fetch(intI: int, vc3You: Vector3) -> void:
	var basLook: Basis = Basis(Vector3.UP, nodPlayer.fltCamYaw)
	for fltFar: float in [14.0, 10.0, 6.0, 3.5]:
		for fltTurn: float in [0.0, 0.5, -0.5, 0.9, -0.9]:
			var vc3Want: Vector3 = vc3You + basLook * (Vector3(0.0, 0.0, fltFar).rotated(Vector3.UP, fltTurn))
			var vc3On: Vector3 = nodNav.nearest(vc3Want)
			if vc3On.distance_to(vc3Want) > 2.0:
				continue
			if not _is_free(vc3On) or nodNav.walk(vc3On, vc3You, fltFar * 2.0 + 4.0) == INF:
				continue
			arrMates[intI].put_at(vc3On, nodPlayer.fltCamYaw)
			arrFetched[intI] = FLT_FETCH_AGAIN
			intFetched += 1
			return
	arrFetched[intI] = 1.0 # Nowhere now; try again soon.
