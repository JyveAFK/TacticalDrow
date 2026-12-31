class_name GunshipRide
extends Node3D
## Brings you and the team in on the gunship, and takes you out again. In: seated at the open doors, from far off, along the edge of the roof with
## your side towards it, down onto the pad, and off you hop. Out: it comes to the pad, and once you stand at a door everybody gets in and it goes.
##
## The flying is HelicopterController's; this picks a way with nothing in it, and moves whoever sits. Everybody else asks bolSeated.

## All are off, on the roof.
signal set_down
## All are in, and it lifts off.
signal picked_up

enum Phase { AWAY, IN, OFF, LEAVING, COMING, WAITING, BOARDING, OUT }

const SCN_SHIP: PackedScene = preload("res://drow/gunship/gunship.tscn")
## How far off it starts, and how high over the roof the run in may be, metres.
const FLT_FAR: float = 240.0
const ARR_HIGH: Array[float] = [25.0, 60.0, 110.0]
const FLT_FAST: float = 34.0
## Along the roof: how far from its middle, how high over it, how fast, and how far round, in steps, radians.
const FLT_RING: float = 34.0
const FLT_RING_HIGH: float = 9.0
const FLT_RING_FAST: float = 13.0
const FLT_RING_STEP: float = 0.4
const ARR_RING_STEPS: Array[int] = [6, 3, 0]
## It needs this much room to either side.
const FLT_ROOM: float = 7.5
const INT_WAYS: int = 24
const COL_CABIN: Color = Color(0.75, 0.45, 1.0)
const FLT_HOP: float = 0.55
const FLT_HOP_NEXT: float = 0.3
## You get in from this near, metres from its middle.
const FLT_BOARD: float = 3.6
## Shots at somebody in it while it flies go this much wider, degrees.
const FLT_HARDER: float = 2.5


class Rider:
	extends RefCounted
	var nodWho: WalkController
	var intSeat: int = 0
	## In a seat, or on the way: from 0 (where it set off from) to 1, after waiting fltWait. Both ends as the gunship sees them.
	var fltHop: float = 1.0
	var fltWait: float = 0.0
	var vc3From: Vector3 = Vector3.ZERO
	var vc3To: Vector3 = Vector3.ZERO


var nodTower: Tower
var nodPlayer: DrowPlayer
var nodSquad: Squad
var nodShip: HelicopterController
var enmPhase: Phase = Phase.AWAY
var arrRiders: Array[Rider] = []
## It holds still until this is off (while the loading cover is up).
var bolHolds: bool = false
var arrRing: Array[Vector3] = []
var bolRing: bool = false
var fltSince: float = 0.0
var fltDrawnYaw: float = 0.0
var nodRotor: AudioStreamPlayer3D


func _ready() -> void:
	# After the gunship has moved.
	process_physics_priority = 1
	process_priority = -1


func setup(nodNewTower: Tower, nodNewPlayer: DrowPlayer, nodNewSquad: Squad) -> void:
	nodTower = nodNewTower
	nodPlayer = nodNewPlayer
	nodSquad = nodNewSquad


func shift(vc3Offset: Vector3) -> void:
	for intI: int in range(arrRing.size()):
		arrRing[intI] -= vc3Offset
	if nodShip != null:
		nodShip.shift(vc3Offset)


## Everybody out of it, and it is gone at once.
func clear() -> void:
	for objRider: Rider in arrRiders:
		_seat(objRider.nodWho, false)
	arrRiders.clear()
	if nodShip != null:
		nodShip.queue_free()
		nodShip = null
	enmPhase = Phase.AWAY


func is_landed() -> bool:
	return nodShip != null and nodShip.is_landed()


## How far you stand from it.
func far_from_you() -> float:
	return nodShip.global_position.distance_to(nodPlayer.nodWalker.global_position) if nodShip != null else INF


# ---------------------------------------------------------------- orders

## You and the team in the seats, far off, on the way in.
func bring() -> void:
	clear()
	_make_ship()
	var arrAll: Array[WalkController] = [nodPlayer.nodWalker]
	for nodMate: TeamMate in nodSquad.arrMates:
		arrAll.append(nodMate)
	for intI: int in range(mini(arrAll.size(), nodShip.seat_count())):
		var objRider: Rider = Rider.new()
		objRider.nodWho = arrAll[intI]
		objRider.intSeat = intI
		arrRiders.append(objRider)
		_seat(objRider.nodWho, true)
	_place_riders(0.0)
	for objRider: Rider in arrRiders:
		objRider.nodWho.reset_physics_interpolation()
	# Out of the right door, a little forward.
	nodPlayer.fltCamYaw = wrapf(nodShip.fltYaw - PI * 0.5 + 0.45, -PI, PI)
	nodPlayer.fltCamPitch = -0.1
	enmPhase = Phase.IN


## To the pad, to take you out.
func fetch() -> void:
	clear()
	_make_ship()
	enmPhase = Phase.COMING


# ---------------------------------------------------------------- each tick

func _physics_process(fltDelta: float) -> void:
	if nodShip == null or bolHolds:
		_place_riders(0.0)
		return
	fltSince += fltDelta
	match enmPhase:
		Phase.IN, Phase.COMING:
			_fly_in()
			_shove(fltDelta)
			if nodShip.is_landed():
				_landed()
		Phase.OFF:
			if arrRiders.is_empty():
				enmPhase = Phase.LEAVING
				fltSince = 0.0
				set_down.emit()
		Phase.LEAVING:
			# Not while you stand under its tail or on its skids.
			if nodShip.is_landed():
				if fltSince > 1.2 and (far_from_you() > 5.0 or fltSince > 8.0):
					_fly_out()
			elif nodShip.global_position.distance_to(nodTower.pad().origin) > FLT_FAR * 0.8:
				clear()
				return
		Phase.WAITING:
			if nodPlayer.can_shoot() and far_from_you() < FLT_BOARD:
				_board()
		Phase.BOARDING:
			var bolAll: bool = true
			for objRider: Rider in arrRiders:
				bolAll = bolAll and objRider.fltHop >= 1.0
			if bolAll:
				enmPhase = Phase.OUT
				_fly_out()
				picked_up.emit()
	_place_riders(fltDelta)


## The view turns with the gunship.
func _process(_fltDelta: float) -> void:
	if nodShip == null:
		return
	var fltYaw: float = nodShip.get_global_transform_interpolated().basis.get_euler().y
	if nodPlayer.bolSeated:
		nodPlayer.fltCamYaw = wrapf(nodPlayer.fltCamYaw + angle_difference(fltDrawnYaw, fltYaw), -PI, PI)
	fltDrawnYaw = fltYaw


func _fly_in() -> void:
	if arrRing.is_empty():
		return
	if not bolRing and nodShip.global_position.distance_to(arrRing[0]) < 50.0:
		bolRing = true
		if arrRing.size() > 1:
			nodShip.fly_along(arrRing, FLT_RING_FAST)
	if bolRing and (arrRing.size() < 2 or nodShip.global_position.distance_to(arrRing[-1]) < 12.0):
		arrRing.clear()
		nodShip.land_at(nodTower.pad().origin, _pad_yaw())


## Its nose along the roof, so that both doors look over it; whichever way round is less of a turn.
func _pad_yaw() -> float:
	var fltYaw: float = nodTower.global_rotation.y + PI * 0.5
	return fltYaw if absf(angle_difference(nodShip.fltYaw, fltYaw)) < PI * 0.5 else fltYaw + PI


func _landed() -> void:
	if enmPhase == Phase.COMING:
		enmPhase = Phase.WAITING
		return
	enmPhase = Phase.OFF
	for intI: int in range(arrRiders.size()):
		var objRider: Rider = arrRiders[intI]
		var vc3Seat: Vector3 = nodShip.arrSeats[objRider.intSeat]
		_hop(objRider, vc3Seat, Vector3(signf(vc3Seat.x) * (2.7 if intI < 2 else 3.2), 0.05, vc3Seat.z * 1.25), float(intI) * FLT_HOP_NEXT)


func _hop(objRider: Rider, vc3From: Vector3, vc3To: Vector3, fltWait: float) -> void:
	objRider.vc3From = vc3From
	objRider.vc3To = vc3To
	objRider.fltWait = fltWait
	objRider.fltHop = 0.0


## You first, at the door you stand at; the others take what is left, from beside it if they are further off.
func _board() -> void:
	enmPhase = Phase.BOARDING
	var fltSide: float = 1.0 if nodShip.to_local(nodPlayer.nodWalker.global_position).x >= 0.0 else -1.0
	var arrLeft: Array[int] = [0, 1, 2, 3]
	if fltSide < 0.0:
		arrLeft = [1, 0, 3, 2]
	var arrAll: Array[WalkController] = [nodPlayer.nodWalker]
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.nodBody.get_up(0.4)
		arrAll.append(nodMate)
	for intI: int in range(mini(arrAll.size(), arrLeft.size())):
		var objRider: Rider = Rider.new()
		objRider.nodWho = arrAll[intI]
		objRider.intSeat = arrLeft[intI]
		var vc3Seat: Vector3 = nodShip.arrSeats[objRider.intSeat]
		var vc3From: Vector3 = nodShip.to_local(arrAll[intI].global_position)
		if vc3From.length() > 7.0 or signf(vc3From.x) != signf(vc3Seat.x):
			vc3From = Vector3(signf(vc3Seat.x) * 3.0, 0.05, vc3Seat.z * 1.6)
		_hop(objRider, vc3From, vc3Seat, float(intI) * FLT_HOP_NEXT)
		arrRiders.append(objRider)
		_seat(objRider.nodWho, true)


func _seat(nodWho: WalkController, bolSits: bool) -> void:
	if not is_instance_valid(nodWho):
		return
	nodWho.velocity = Vector3.ZERO
	nodWho.fltSpeed = 0.0
	if nodWho == nodPlayer.nodWalker:
		nodPlayer.bolSeated = bolSits
		nodPlayer.nodBody.fltHarder = FLT_HARDER if bolSits else 0.0
		nodWho.set_physics_process(not bolSits)
	else:
		var nodMate: TeamMate = nodWho as TeamMate
		nodMate.bolSeated = bolSits
		nodMate.nodBody.fltHarder = FLT_HARDER if bolSits else 0.0
		nodMate.forget_way()
		nodMate.drop_cover()
	nodSquad.bolSeated = bolSits


func _place_riders(fltDelta: float) -> void:
	for intI: int in range(arrRiders.size() - 1, -1, -1):
		var objRider: Rider = arrRiders[intI]
		var vc3Seat: Vector3 = nodShip.arrSeats[objRider.intSeat]
		var fltSeatYaw: float = nodShip.fltYaw - signf(vc3Seat.x) * PI * 0.5
		var vc3At: Vector3 = vc3Seat
		var bolOff: bool = false
		if objRider.fltHop < 1.0:
			objRider.fltWait -= fltDelta
			if objRider.fltWait <= 0.0:
				objRider.fltHop = minf(objRider.fltHop + fltDelta / FLT_HOP, 1.0)
			vc3At = objRider.vc3From.lerp(objRider.vc3To, objRider.fltHop) + Vector3.UP * sin(objRider.fltHop * PI) * 0.35
			bolOff = objRider.fltHop >= 1.0 and enmPhase == Phase.OFF
		var vc3World: Vector3 = nodShip.global_transform * vc3At
		objRider.nodWho.global_position = vc3World
		if objRider.nodWho is TeamMate:
			(objRider.nodWho as TeamMate).fltSeatYaw = fltSeatYaw
		if bolOff:
			arrRiders.remove_at(intI)
			_seat(objRider.nodWho, false)
	nodSquad.bolSeated = not arrRiders.is_empty()


## Nobody stays under it as it comes down: out to the nearer side.
func _shove(fltDelta: float) -> void:
	if arrRiders.size() > 0 or nodShip.global_position.y - nodTower.pad().origin.y > 6.0:
		return
	var arrAll: Array[WalkController] = [nodPlayer.nodWalker]
	for nodBot: Fighter in nodSquad.nodFight.arrBots:
		arrAll.append(nodBot)
	for nodWho: WalkController in arrAll:
		var vc3Here: Vector3 = nodShip.to_local(nodWho.global_position)
		if absf(vc3Here.x) < 2.0 and vc3Here.z > -5.0 and vc3Here.z < 9.5 and vc3Here.y < 1.0 and vc3Here.y > -7.0:
			nodWho.global_position += nodShip.global_basis.x * (signf(vc3Here.x) if vc3Here.x != 0.0 else 1.0) * 3.5 * fltDelta


# ---------------------------------------------------------------- the way

func _make_ship() -> void:
	arrRing.clear()
	bolRing = false
	fltSince = 0.0
	var vc3Start: Vector3 = _find_way()
	nodShip = SCN_SHIP.instantiate() as HelicopterController
	nodShip.name = "Gunship"
	nodShip.bolStartFlying = true
	nodShip.bolPlayerControlled = false
	nodShip.fltApproachHeight = 9.0
	nodShip.position = vc3Start
	var vc3To: Vector3 = arrRing[0] - vc3Start
	nodShip.rotation.y = atan2(-vc3To.x, -vc3To.z)
	add_child(nodShip)
	nodShip.reset_physics_interpolation()
	fltDrawnYaw = nodShip.rotation.y
	var nodLamp: OmniLight3D = OmniLight3D.new()
	nodLamp.position = Vector3(0.0, 2.2, 0.0)
	nodLamp.omni_range = 4.0
	nodLamp.light_energy = 1.4
	nodLamp.light_color = COL_CABIN
	nodShip.add_child(nodLamp)
	nodRotor = AudioStreamPlayer3D.new()
	var resLoop: AudioStreamWAV = (load("res://drow/sound/rotor.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	resLoop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	resLoop.loop_end = floori(resLoop.get_length() * float(resLoop.mix_rate))
	nodRotor.stream = resLoop
	nodRotor.bus = &"Effects"
	nodRotor.unit_size = 14.0
	nodRotor.max_db = -7.0
	nodRotor.position = Vector3(0.0, 3.0, 0.0)
	nodShip.add_child(nodRotor)
	nodRotor.play()
	nodShip.fly_along([arrRing[0], arrRing[-1]] as Array[Vector3] if arrRing.size() > 1 else arrRing.duplicate() as Array[Vector3], FLT_FAST)


## Where it starts; arrRing becomes where it goes from there, along the roof's edge with the right door inwards. The longest way round that has
## nothing in it, from a direction that has nothing in it either; straight over the roof from high up if there is none.
func _find_way() -> Vector3:
	var vc3Middle: Vector3 = nodTower.global_position + Vector3.UP * (nodTower.objPlan.top() + FLT_RING_HIGH)
	var vc3Over: Vector3 = nodTower.pad().origin + Vector3.UP * 14.0
	var fltFirst: float = randf() * TAU
	for intSteps: int in ARR_RING_STEPS:
		for intWay: int in range(INT_WAYS):
			var fltAt: float = fltFirst + TAU * float(intWay) / float(INT_WAYS)
			var arrTry: Array[Vector3] = []
			for intI: int in range(intSteps + 1):
				# Clockwise from above, so the middle is on the right.
				arrTry.append(vc3Middle + Vector3.RIGHT.rotated(Vector3.UP, fltAt - float(intI) * FLT_RING_STEP) * FLT_RING)
			if intSteps == 0:
				arrTry[0].y = vc3Over.y + 4.0
			var bolFree: bool = is_clear(arrTry[-1], vc3Over)
			for intI: int in range(intSteps):
				bolFree = bolFree and is_clear(arrTry[intI], arrTry[intI + 1])
			if not bolFree:
				continue
			# In from outside, already more or less along the edge.
			var vc3Out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, fltAt + 0.9)
			for fltHigh: float in ARR_HIGH:
				var vc3Start: Vector3 = arrTry[0] + vc3Out * FLT_FAR + Vector3.UP * fltHigh
				if is_clear(vc3Start, arrTry[0]):
					arrRing = arrTry
					return vc3Start
	arrRing = [vc3Over + Vector3.UP * 6.0]
	return vc3Over + Vector3.RIGHT.rotated(Vector3.UP, fltFirst) * 60.0 + Vector3.UP * 160.0


func is_clear(vc3From: Vector3, vc3To: Vector3) -> bool:
	var shpRoom: SphereShape3D = SphereShape3D.new()
	shpRoom.radius = FLT_ROOM
	var prmWay: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmWay.shape = shpRoom
	prmWay.transform.origin = vc3From
	prmWay.motion = vc3To - vc3From
	prmWay.collision_mask = 1
	var objSpace: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	return objSpace.intersect_shape(prmWay, 1).is_empty() and objSpace.cast_motion(prmWay)[0] >= 1.0


## Up, and away over whatever is lowest.
func _fly_out() -> void:
	var vc3Up: Vector3 = nodShip.global_position + Vector3.UP * 16.0
	for fltHigh: float in ARR_HIGH:
		for intWay: int in range(INT_WAYS):
			# As it stands first, then more and more to either side.
			var fltTurn: float = TAU * float((intWay + 1) >> 1) / float(INT_WAYS) * (1.0 if intWay % 2 == 0 else -1.0)
			var vc3To: Vector3 = vc3Up + Vector3.FORWARD.rotated(Vector3.UP, nodShip.fltYaw + fltTurn) * FLT_FAR * 1.2 + Vector3.UP * fltHigh
			if is_clear(vc3Up, vc3To):
				nodShip.fly_along([vc3Up, vc3To] as Array[Vector3], FLT_FAST)
				return
	nodShip.fly_to(vc3Up + Vector3.UP * 300.0, FLT_FAST)
