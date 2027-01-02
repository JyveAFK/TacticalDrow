class_name GunshipRide
extends Node3D
## You and the team in the gunship: in, round and out again. On the way in it circles the roof and you work the gun in the door, or take the pilot's
## seat and fly it yourself. Once the roof is clear it lands by itself (sooner if you say so), and off you hop. Then it lifts off and circles at a safe
## distance until you call it, or until it comes to take you home (fetch).
##
## The flying is HelicopterController's; this picks ways with nothing in them, and moves whoever sits. Everybody else asks bolSeated.

## All are off, on the roof.
signal set_down
## All are in, and it lifts off.
signal picked_up
## You flew it into the ground.
signal lost

## IN: flying with you in it. LEAVING: empty, about to lift off or on its way to AROUND, which is circling far off.
enum Phase { AWAY, IN, OFF, LEAVING, COMING, WAITING, BOARDING, OUT, AROUND }
## What the autopilot is at: on its way to the circle, circling, waiting for a free way to the pad, on its way there, coming down.
enum Step { NONE, TO_RING, RING, WANTS_PAD, TO_PAD, DOWN }

const SCN_SHIP: PackedScene = preload("res://drow/gunship/gunship.tscn")
## How far off it starts, and how high over the circle, metres.
const FLT_FAR: float = 240.0
const ARR_HIGH: Array[float] = [25.0, 60.0, 110.0]
const ARR_OUT_HIGH: Array[float] = [40.0, 70.0, 110.0]
const FLT_FAST: float = 34.0
## How it meets its circle on the way in, best first: PI / 2 is right along it, 0 straight at the middle.
const ARR_ALONG: Array[float] = [1.45, 1.2, 0.9]
## The circles it tries, from the roof's middle, the lowest and nearest first: with you at the gun, and waiting, out of the guards' sight.
const ARR_RING_FAR: Array[float] = [44.0, 58.0, 74.0]
const ARR_RING_HIGH: Array[float] = [14.0, 24.0, 38.0, 55.0, 80.0, 120.0, 180.0]
const FLT_RING_FAST: float = 13.0
const ARR_SAFE_FAR: Array[float] = [130.0, 105.0, 85.0]
const ARR_SAFE_HIGH: Array[float] = [35.0, 55.0, 80.0, 120.0, 180.0, 240.0]
const FLT_SAFE_FAST: float = 22.0
## Over the pad, before it comes down, metres.
const FLT_OVER: float = 14.0
## How long it waits on its circle for a free way to the pad before it goes over the top, seconds.
const FLT_WAITS: float = 35.0
## By hand: no further from the pad than this, metres; the city is only built round you.
const FLT_LEASH: float = 420.0
## Landed this near to the pad's middle counts, metres.
const FLT_ON_PAD: float = 9.0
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
## Nobody goes down in it: this much of their health stays.
const FLT_LEAST: float = 25.0
## The way home, metres: out to the side first, then on and up; how steeply, as a share of how far.
const FLT_OUT_NEAR: float = 90.0
const FLT_OUT_FAR: float = 620.0
const FLT_OUT_CLIMB: float = 0.5
## Its wind: full up to so far from it, and gone at so far, metres. Waiting for your call (ARR_SAFE_FAR) it is further off than that.
const FLT_WASH_FULL: float = 32.0
const FLT_WASH_ENDS: float = 48.0
## Where the team sits: two on your side.
const ARR_MATE_SEATS: Array[int] = [0, 2, 1]
const RES_GUN: RifleSettings = preload("res://drow/gunship/door_gun.tres")
const STR_SHADOWS: StringName = &"gunship_shadows"


class Passenger:
	extends RefCounted
	var nodWho: WalkController
	## Yours is -1: at the gun or the stick.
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
## It throws a shadow (show_shadow()). The parts that did are in this group meanwhile.
var bolShadow: bool = true
var enmPhase: Phase = Phase.AWAY
var arrRiders: Array[Passenger] = []
## It holds still until this is off (while the loading cover is up).
var bolHolds: bool = false
var enmStep: Step = Step.NONE
var fltRing: float = 60.0
var fltRingHigh: float = 24.0
## The roof is clear (TowerMission says so), and it lands when it is.
var bolRoofClear: bool = false
var bolLands: bool = true
## The next time you get in, it takes you home.
var bolHome: bool = false
## Only the autopilot flies.
var bolLocked: bool = false
var bolCrashing: bool = false
## Out of sight for good (go_dark).
var bolGone: bool = false
var fltLook: float = 0.0
var fltWaited: float = 0.0
var vc2LastView: Vector2 = Vector2.ZERO
var fltStill: float = 0.0
## A word to you, for a few seconds.
var strNote: String = ""
var fltNote: float = 0.0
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
	if nodShip != null:
		nodShip.shift(vc3Offset)


## Everybody out of it, and it is gone at once.
func clear() -> void:
	for objRider: Passenger in arrRiders:
		_seat(objRider.nodWho, false)
	arrRiders.clear()
	nodSquad.bolSeated = false
	if nodShip != null:
		nodShip.queue_free()
		nodShip = null
	enmPhase = Phase.AWAY
	enmStep = Step.NONE
	bolHome = false
	bolLands = true
	bolCrashing = false
	bolGone = false
	fltNote = 0.0


func is_landed() -> bool:
	return nodShip != null and nodShip.is_landed()


## How far you stand from it.
func far_from_you() -> float:
	return nodShip.global_position.distance_to(nodPlayer.nodWalker.global_position) if nodShip != null else INF


# ---------------------------------------------------------------- orders

## You and the team in it, far off, on the way in; you are at the gun.
func bring() -> void:
	clear()
	_pick_ring(ARR_RING_FAR, ARR_RING_HIGH)
	_make_ship()
	_add_riders()
	_place_riders(0.0)
	for objRider: Passenger in arrRiders:
		objRider.nodWho.reset_physics_interpolation()
	_look_ahead()
	enmPhase = Phase.IN


## To the pad, to take you home.
func fetch() -> void:
	bolHome = true
	if enmPhase == Phase.WAITING or enmPhase == Phase.COMING:
		return
	if nodShip == null or nodShip.is_down():
		clear()
		bolHome = true
		_pick_ring(ARR_SAFE_FAR, ARR_SAFE_HIGH)
		_make_ship()
	enmPhase = Phase.COMING
	_head_for_pad()


## Your call: to the pad, or away again.
func call_or_send() -> void:
	if bolHome:
		return
	match enmPhase:
		Phase.AROUND, Phase.LEAVING:
			if nodShip.is_landed():
				enmPhase = Phase.WAITING
				return
			enmPhase = Phase.COMING
			_head_for_pad()
			note("The gunship is coming")
		Phase.COMING, Phase.WAITING:
			enmPhase = Phase.LEAVING
			fltSince = 0.0
			enmStep = Step.NONE
			if not nodShip.is_landed():
				_go_round(ARR_SAFE_FAR, ARR_SAFE_HIGH, FLT_SAFE_FAST)
			note("The gunship is waiting out there")


func note(strNew: String, fltLong: float = 3.5) -> void:
	strNote = strNew
	fltNote = fltLong


## You sit in it, and it flies.
func is_flying_you() -> bool:
	return enmPhase == Phase.IN and nodShip != null


func is_pilot() -> bool:
	return is_flying_you() and nodShip.enmSeat == HelicopterController.Seat.PILOT


func is_gunner() -> bool:
	return is_flying_you() and nodShip.enmSeat == HelicopterController.Seat.GUNNER


## You can get in, with a key.
func can_board() -> bool:
	return enmPhase == Phase.WAITING and nodPlayer.can_shoot() and far_from_you() < FLT_BOARD


func _unhandled_input(evInput: InputEvent) -> void:
	if not is_flying_you() or bolHolds or bolCrashing or not nodPlayer.is_afoot():
		if can_board() and not bolHome and evInput.is_action_pressed("move_use"):
			get_viewport().set_input_as_handled()
			_board()
		return
	if evInput.is_action_pressed("helicopter_seat"):
		_swap_seat()
	elif evInput.is_action_pressed("helicopter_land"):
		if not nodShip.is_landed() or not is_on_pad():
			_head_for_pad()
	elif evInput.is_action_pressed("helicopter_view"):
		nodShip.bolChaseView = not nodShip.bolChaseView
	elif evInput.is_action_pressed("helicopter_swap_side") and is_gunner():
		nodShip.swap_side()
		_look_ahead()
	elif not evInput.is_action_pressed("move_use"): # Not for the city either: it is a flying key now.
		return
	get_viewport().set_input_as_handled()


func _swap_seat() -> void:
	if is_pilot():
		nodShip.sit(HelicopterController.Seat.GUNNER)
		# From wherever you left it.
		if enmStep < Step.WANTS_PAD and not (nodShip.is_landed() and is_on_pad()):
			_go_round(ARR_RING_FAR, ARR_RING_HIGH, FLT_RING_FAST)
	elif nodShip.sit(HelicopterController.Seat.PILOT):
		enmStep = Step.NONE
	else:
		note("The pilot keeps the controls on this one")
	_look_ahead()


# ---------------------------------------------------------------- each tick

func _physics_process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)
	if nodShip != null:
		nodShip.process_mode = Node.PROCESS_MODE_DISABLED if bolHolds or bolGone else Node.PROCESS_MODE_INHERIT
	if nodShip == null or bolHolds or bolGone:
		_place_riders(0.0)
		return
	fltSince += fltDelta
	if not bolCrashing:
		_work_seat()
		_steer(fltDelta)
	match enmPhase:
		Phase.IN:
			if nodShip.is_landed() and is_on_pad() and nodShip.vc3Stick.y < 0.15 and not bolCrashing:
				_landed()
		Phase.COMING:
			_shove(fltDelta)
			if nodShip.is_landed():
				enmPhase = Phase.WAITING
		Phase.OFF:
			if arrRiders.is_empty():
				enmPhase = Phase.LEAVING
				fltSince = 0.0
				set_down.emit()
		Phase.LEAVING:
			# Not while you stand under its tail or on its skids.
			if not nodShip.is_landed():
				enmPhase = Phase.AROUND
			elif fltSince > 1.2 and (far_from_you() > 5.0 or fltSince > 8.0):
				_go_round(ARR_SAFE_FAR, ARR_SAFE_HIGH, FLT_SAFE_FAST)
		Phase.WAITING:
			if bolHome and can_board():
				_board()
		Phase.BOARDING:
			var bolAll: bool = true
			for objRider: Passenger in arrRiders:
				bolAll = bolAll and objRider.fltHop >= 1.0
			if bolAll:
				_all_in()
	_place_riders(fltDelta)


func _all_in() -> void:
	if bolHome:
		enmPhase = Phase.OUT
		enmStep = Step.NONE
		_fly_out()
	else:
		# Up again for another round; it lands by itself only if there is somebody left on the roof to clear.
		enmPhase = Phase.IN
		bolLands = not bolRoofClear
		_go_round(ARR_RING_FAR, ARR_RING_HIGH, FLT_RING_FAST)
	_look_ahead()
	picked_up.emit()


## The gun or the stick, from your keys.
func _work_seat() -> void:
	var bolReads: bool = is_flying_you() and nodPlayer.is_afoot()
	nodShip.read_stick(bolReads and is_pilot())
	nodShip.bolTrigger = bolReads and is_gunner() and Input.is_action_pressed("drow_fire")
	nodShip.bolZoom = bolReads and is_gunner() and Input.is_action_pressed("drow_aim")
	if is_gunner():
		nodShip.aim_at(_look_point())
	if nodShip.is_by_hand():
		enmStep = Step.NONE
		if nodShip.global_position.distance_to(nodTower.pad().origin) > FLT_LEASH:
			note("Too far out: the autopilot takes you back")
			_swap_seat()


func _look_point() -> Vector3:
	var vc3From: Vector3 = nodPlayer.nodCamera.global_position
	var vc3To: Vector3 = vc3From - nodPlayer.nodCamera.global_basis.z * RES_GUN.fltRange
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, Combat.INT_SHOT_MASK))
	return vc3To if dicHit.is_empty() else dicHit["position"]


func _on_round_fired(vc3Muzzle: Vector3, vc3Way: Vector3) -> void:
	var nodCombat: Combat = nodPlayer.nodRifle.nodCombat
	nodCombat.bang(vc3Muzzle, RES_GUN.colTracer, 0.72, RES_GUN)
	var objHit: ShotHit = nodCombat.shoot(vc3Muzzle, vc3Way, vc3Muzzle, RES_GUN, [], Combat.INT_SHOT_MASK, nodPlayer.nodBody)
	if objHit != null:
		nodPlayer.nodRifle.landed.emit(objHit)


## Whether the gunship throws a shadow: not while you are indoors, for its many parts are drawn again for it.
func show_shadow(bolOn: bool) -> void:
	if nodShip == null or bolOn == bolShadow:
		return
	bolShadow = bolOn
	for nodPart: Node in nodShip.find_children("*", "GeometryInstance3D", true, false):
		var nodSeen: GeometryInstance3D = nodPart as GeometryInstance3D
		if not bolOn and nodSeen.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			nodSeen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodSeen.add_to_group(STR_SHADOWS)
		elif bolOn and nodSeen.is_in_group(STR_SHADOWS):
			nodSeen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			nodSeen.remove_from_group(STR_SHADOWS)


## You see through the gunner's or the pilot's eyes, and the view turns with the gunship.
func _process(fltDelta: float) -> void:
	if nodShip == null:
		return
	var fltYaw: float = nodShip.get_global_transform_interpolated().basis.get_euler().y
	if nodPlayer.bolSeated:
		nodPlayer.fltCamYaw = wrapf(nodPlayer.fltCamYaw + angle_difference(fltDrawnYaw, fltYaw), -PI, PI)
		vc2LastView.x += angle_difference(fltDrawnYaw, fltYaw)
	fltDrawnYaw = fltYaw
	nodPlayer.vc3EyeAt = Vector3.INF
	if is_gunner():
		nodPlayer.nodRifle.fltMountedView = nodShip.view_fov(nodPlayer.nodRifle.fltUsualView)
		var vc3Arc: Vector3 = nodShip.vc3GunArcDeg * deg_to_rad(1.0)
		var fltDoor: float = _door_yaw(fltYaw)
		nodPlayer.fltCamYaw = wrapf(fltDoor + clampf(angle_difference(fltDoor, nodPlayer.fltCamYaw), -vc3Arc.x, vc3Arc.x), -PI, PI)
		nodPlayer.fltCamPitch = clampf(nodPlayer.fltCamPitch, -vc3Arc.y, vc3Arc.z)
		nodPlayer.vc3EyeAt = nodShip.gunner_eye()
	elif is_pilot():
		# Flying on, your look comes back to straight ahead once the mouse rests.
		var vc2View: Vector2 = Vector2(nodPlayer.fltCamYaw, nodPlayer.fltCamPitch)
		fltStill = fltStill + fltDelta if absf(angle_difference(vc2View.x, vc2LastView.x)) + absf(vc2View.y - vc2LastView.y) < 0.002 else 0.0
		if fltStill > 1.5 and nodShip.vc3Velocity.length() > 5.0:
			nodPlayer.fltCamYaw = lerp_angle(nodPlayer.fltCamYaw, fltYaw, 1.0 - exp(-2.5 * fltDelta))
			nodPlayer.fltCamPitch = lerpf(nodPlayer.fltCamPitch, -0.12, 1.0 - exp(-2.5 * fltDelta))
		vc2LastView = Vector2(nodPlayer.fltCamYaw, nodPlayer.fltCamPitch)
		nodPlayer.vc3EyeAt = nodShip.pilot_eye(Basis(Vector3.UP, nodPlayer.fltCamYaw) * Basis(Vector3.RIGHT, nodPlayer.fltCamPitch))


func _door_yaw(fltYaw: float) -> float:
	return fltYaw - PI * 0.5 if nodShip.strSide == "right" else fltYaw + PI * 0.5


## Your view to where your seat faces: out of the door and down, or ahead.
func _look_ahead() -> void:
	if is_pilot():
		nodPlayer.fltCamYaw = nodShip.fltYaw
		nodPlayer.fltCamPitch = -0.12
	else:
		nodPlayer.fltCamYaw = wrapf(_door_yaw(nodShip.fltYaw), -PI, PI)
		nodPlayer.fltCamPitch = -0.2
	vc2LastView = Vector2(nodPlayer.fltCamYaw, nodPlayer.fltCamPitch)


# ---------------------------------------------------------------- the autopilot

func is_on_pad() -> bool:
	var vc3Off: Vector3 = nodShip.global_position - nodTower.pad().origin
	return absf(vc3Off.y) < 1.0 and Vector2(vc3Off.x, vc3Off.z).length() < FLT_ON_PAD


func _steer(fltDelta: float) -> void:
	if nodShip.is_by_hand():
		return
	match enmStep:
		Step.TO_RING:
			if nodShip.global_position.distance_to(_ring_nearest()) < 10.0 and nodShip._arrNext.is_empty():
				enmStep = Step.RING
				nodShip.circle(_middle(), fltRing, fltRingHigh, FLT_RING_FAST if enmPhase == Phase.IN else FLT_SAFE_FAST)
		Step.WANTS_PAD:
			fltWaited += fltDelta
			fltLook -= fltDelta
			if fltLook <= 0.0:
				fltLook = 0.2
				_try_pad(fltWaited > FLT_WAITS)
		Step.TO_PAD:
			if nodShip.global_position.distance_to(_over_pad()) < 3.0:
				enmStep = Step.DOWN
				nodShip.land_at(nodTower.pad().origin, _pad_yaw())
	if enmPhase == Phase.IN and bolLands and bolRoofClear and (enmStep == Step.TO_RING or enmStep == Step.RING):
		note("Nobody on the roof: going down" if nodTower.objPlan.bolQuiet else "The roof is clear: going down")
		_head_for_pad()


func _head_for_pad() -> void:
	# On its circle it can wait for a free way; from anywhere else it goes now.
	var bolWaits: bool = enmStep == Step.RING
	enmStep = Step.WANTS_PAD
	fltWaited = 0.0
	fltLook = 0.0
	if not bolWaits:
		_try_pad(true)


## Sets off for the pad if nothing is in the way. bolAnyhow: over the top then.
func _try_pad(bolAnyhow: bool) -> void:
	var vc3From: Vector3 = nodShip.global_position
	var vc3Over: Vector3 = _over_pad()
	if is_clear(vc3From, vc3Over):
		enmStep = Step.TO_PAD
		nodShip.fly_to(vc3Over, FLT_FAST * 0.7)
		return
	if not bolAnyhow:
		return
	enmStep = Step.TO_PAD
	var vc3High: Vector3 = vc3Over
	for fltHigh: float in ARR_SAFE_HIGH:
		vc3High = Vector3(vc3Over.x, vc3Over.y + fltHigh, vc3Over.z)
		var vc3Up: Vector3 = Vector3(vc3From.x, maxf(vc3High.y, vc3From.y), vc3From.z)
		if is_clear(vc3Up, vc3High):
			break
	nodShip.fly_along([Vector3(vc3From.x, maxf(vc3High.y, vc3From.y), vc3From.z), vc3High, vc3Over] as Array[Vector3], FLT_FAST * 0.7)


func _over_pad() -> Vector3:
	return nodTower.pad().origin + Vector3.UP * FLT_OVER


func _middle() -> Vector3:
	return nodTower.global_position + Vector3.UP * nodTower.objPlan.top()


func _on_ring(fltAt: float) -> Vector3:
	return _middle() + Vector3.RIGHT.rotated(Vector3.UP, fltAt) * fltRing + Vector3.UP * fltRingHigh


func _ring_nearest() -> Vector3:
	var vc3Out: Vector3 = nodShip.global_position - _middle()
	return _on_ring(atan2(-vc3Out.z, vc3Out.x))


## The lowest, then nearest circle with nothing in it.
func _pick_ring(arrFar: Array[float], arrHigh: Array[float]) -> void:
	for fltHigh: float in arrHigh:
		for fltFar: float in arrFar:
			fltRing = fltFar
			fltRingHigh = fltHigh
			var bolFree: bool = true
			for intWay: int in range(INT_WAYS):
				if not is_clear(_on_ring(TAU * float(intWay) / float(INT_WAYS)), _on_ring(TAU * float(intWay + 1) / float(INT_WAYS))):
					bolFree = false
					break
			if bolFree:
				return
	push_warning("[GunshipRide] No free circle round the tower; taking the highest")


## Off to a circle from wherever it is, by the smoothest free way, or straight up first. From outside, that is the one that meets the circle at its
## side, already going round, and not head-on with a sharp turn.
func _go_round(arrFar: Array[float], arrHigh: Array[float], fltFast: float) -> void:
	_pick_ring(arrFar, arrHigh)
	enmStep = Step.TO_RING
	var vc3From: Vector3 = nodShip.global_position
	var fltHere: float = atan2(-(vc3From - _middle()).z, (vc3From - _middle()).x)
	var fltAway: float = Vector2(vc3From.x - _middle().x, vc3From.z - _middle().z).length()
	if fltAway > fltRing:
		fltHere += acos(fltRing / fltAway) * (-1.0 if nodShip.strSide == "right" else 1.0)
	for fltUp: float in [0.0, 12.0, 30.0, 60.0, 120.0, 200.0]:
		# Off a roof or a street: up first, clear of what stands beside it.
		if fltUp == 0.0 and nodShip.is_landed():
			continue
		var vc3Up: Vector3 = vc3From + Vector3.UP * fltUp
		for intWay: int in range(INT_WAYS):
			var vc3To: Vector3 = _on_ring(fltHere + TAU * float((intWay + 1) >> 1) / float(INT_WAYS) * (1.0 if intWay % 2 == 0 else -1.0))
			if is_clear(vc3Up, vc3To):
				var arrWay: Array[Vector3] = [vc3Up, vc3To]
				nodShip.fly_along(arrWay if fltUp > 0.0 else arrWay.slice(1), maxf(fltFast, 20.0))
				return
	var vc3High: Vector3 = _on_ring(fltHere)
	nodShip.fly_along([Vector3(vc3From.x, vc3High.y + 60.0, vc3From.z), vc3High] as Array[Vector3], 20.0)


## Its nose along the roof, so that both doors look over it; whichever way round is less of a turn.
func _pad_yaw() -> float:
	var fltYaw: float = nodTower.global_rotation.y + PI * 0.5
	return fltYaw if absf(angle_difference(nodShip.fltYaw, fltYaw)) < PI * 0.5 else fltYaw + PI


# ---------------------------------------------------------------- getting on and off

func _landed() -> void:
	enmPhase = Phase.OFF
	enmStep = Step.NONE
	for intI: int in range(arrRiders.size()):
		var objRider: Passenger = arrRiders[intI]
		var vc3Seat: Vector3 = _seat_at(objRider)
		var fltSide: float = signf(vc3Seat.x) if objRider.intSeat >= 0 else (1.0 if nodShip.strSide == "right" else -1.0)
		var vc3To: Vector3 = Vector3(fltSide * (2.7 if intI < 2 else 3.2), 0.05, vc3Seat.z * 1.25)
		_hop(objRider, vc3Seat, vc3To, float(intI) * FLT_HOP_NEXT)
		if objRider.intSeat < 0:
			nodShip.sit(HelicopterController.Seat.GUNNER)
			nodPlayer.fltCamPitch = -0.1


## You at the gun (or the stick), the team in the seats.
func _add_riders() -> void:
	arrRiders.clear()
	var arrAll: Array[WalkController] = [nodPlayer.nodWalker]
	for nodMate: TeamMate in nodSquad.arrMates:
		arrAll.append(nodMate)
	for intI: int in range(mini(arrAll.size(), ARR_MATE_SEATS.size() + 1)):
		var objRider: Passenger = Passenger.new()
		objRider.nodWho = arrAll[intI]
		objRider.intSeat = -1 if intI == 0 else ARR_MATE_SEATS[intI - 1]
		arrRiders.append(objRider)
		_seat(objRider.nodWho, true)


## Where a rider's feet are, as the gunship sees it.
func _seat_at(objRider: Passenger) -> Vector3:
	if objRider.intSeat >= 0:
		return nodShip.arrSeats[objRider.intSeat]
	if nodShip.enmSeat == HelicopterController.Seat.PILOT:
		return Vector3(0.0, 0.8, -2.9)
	return Vector3(1.0 if nodShip.strSide == "right" else -1.0, 0.79, 0.0)


func _hop(objRider: Passenger, vc3From: Vector3, vc3To: Vector3, fltWait: float) -> void:
	objRider.vc3From = vc3From
	objRider.vc3To = vc3To
	objRider.fltWait = fltWait
	objRider.fltHop = 0.0


## You first, at the door you stand at; those who are further off come from beside it.
func _board() -> void:
	enmPhase = Phase.BOARDING
	nodSquad.nodDream.come_home() # Whoever is down is carried aboard, your own body too.
	nodPlayer.nodBody.get_up(0.4)
	nodShip.strSide = "right" if nodShip.to_local(nodPlayer.nodWalker.global_position).x >= 0.0 else "left"
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.nodBody.get_up(0.4)
	_add_riders()
	for intI: int in range(arrRiders.size()):
		var objRider: Passenger = arrRiders[intI]
		var vc3Seat: Vector3 = _seat_at(objRider)
		var vc3From: Vector3 = nodShip.to_local(objRider.nodWho.global_position)
		if vc3From.length() > 7.0 or signf(vc3From.x) != signf(vc3Seat.x):
			vc3From = Vector3(signf(vc3Seat.x) * 3.0, 0.05, vc3Seat.z * 1.6)
		_hop(objRider, vc3From, vc3Seat, float(intI) * FLT_HOP_NEXT)


func _seat(nodWho: WalkController, bolSits: bool) -> void:
	if not is_instance_valid(nodWho):
		return
	nodWho.velocity = Vector3.ZERO
	nodWho.fltSpeed = 0.0
	if nodWho == nodPlayer.nodWalker:
		nodPlayer.bolSeated = bolSits
		nodPlayer.vc3EyeAt = Vector3.INF
		nodPlayer.nodBody.fltHarder = FLT_HARDER if bolSits else 0.0
		nodPlayer.nodBody.fltLeast = FLT_LEAST if bolSits else 0.0
		nodWho.set_physics_process(not bolSits)
	else:
		var nodMate: TeamMate = nodWho as TeamMate
		nodMate.bolSeated = bolSits
		nodMate.nodBody.fltHarder = FLT_HARDER if bolSits else 0.0
		nodMate.nodBody.fltLeast = FLT_LEAST if bolSits else 0.0
		nodMate.forget_way()
		nodMate.drop_cover()
	nodSquad.bolSeated = bolSits


func _place_riders(fltDelta: float) -> void:
	nodPlayer.bolMans = is_flying_you()
	nodPlayer.nodRifle.bolMounted = is_gunner()
	nodPlayer.nodRifle.fltMountedSpread = nodShip.spread_deg() if nodShip != null else 0.0
	for intI: int in range(arrRiders.size() - 1, -1, -1):
		var objRider: Passenger = arrRiders[intI]
		var vc3Seat: Vector3 = _seat_at(objRider)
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
	fltSince = 0.0
	var arrWay: Array[Vector3] = _find_way()
	var vc3Start: Vector3 = arrWay[0]
	nodShip = SCN_SHIP.instantiate() as HelicopterController
	bolShadow = true
	nodShip.name = "Gunship"
	nodShip.bolStartFlying = true
	nodShip.bolPlayerControlled = false
	nodShip.bolAutopilotOnly = bolLocked
	nodShip.fltApproachHeight = 9.0
	nodShip.position = vc3Start
	var vc3To: Vector3 = arrWay[1] - vc3Start
	nodShip.rotation.y = atan2(-vc3To.x, -vc3To.z)
	add_child(nodShip)
	SheetParts.dress_gunship(nodShip)
	nodShip.reset_physics_interpolation()
	nodShip.set_landmark(_middle(), fltRing, fltRingHigh)
	nodShip.round_fired.connect(_on_round_fired)
	nodShip.destroyed.connect(_on_destroyed)
	nodShip.crashed.connect(func() -> void: lost.emit())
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
	enmStep = Step.TO_RING
	nodShip.fly_to(arrWay[1], FLT_FAST)


func _on_destroyed(_nodSource: Node) -> void:
	bolCrashing = true
	enmStep = Step.NONE
	note("You are going down")


## Where it starts, and where it meets its circle from there with nothing in between.
func _find_way() -> Array[Vector3]:
	var fltFirst: float = randf() * TAU
	for fltHigh: float in ARR_HIGH:
		for fltAlong: float in ARR_ALONG:
			for intWay: int in range(INT_WAYS):
				var fltAt: float = fltFirst + TAU * float(intWay) / float(INT_WAYS)
				# In from outside, already along it or nearly, the middle on the right.
				var vc3Meet: Vector3 = _on_ring(fltAt)
				var vc3Start: Vector3 = vc3Meet + Vector3.RIGHT.rotated(Vector3.UP, fltAt + fltAlong) * FLT_FAR + Vector3.UP * fltHigh
				if is_clear(vc3Start, vc3Meet):
					return [vc3Start, vc3Meet]
	var vc3Anyhow: Vector3 = _on_ring(fltFirst)
	return [vc3Anyhow + Vector3.UP * 160.0, vc3Anyhow]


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


## Up, and away over whatever is lowest, climbing all the way: further than you get to see (go_dark).
func _fly_out() -> void:
	var vc3Up: Vector3 = nodShip.global_position + Vector3.UP * 16.0
	for fltHigh: float in ARR_OUT_HIGH:
		for intWay: int in range(INT_WAYS):
			# As it stands first, then more and more to either side.
			var fltTurn: float = TAU * float((intWay + 1) >> 1) / float(INT_WAYS) * (1.0 if intWay % 2 == 0 else -1.0)
			var vc3Away: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, nodShip.fltYaw + fltTurn)
			var vc3To: Vector3 = vc3Up + vc3Away * FLT_OUT_NEAR + Vector3.UP * fltHigh
			var vc3Far: Vector3 = vc3To + vc3Away * FLT_OUT_FAR + Vector3.UP * maxf(FLT_OUT_FAR * FLT_OUT_CLIMB, fltHigh)
			if is_clear(vc3Up, vc3To) and is_clear(vc3To, vc3Far):
				nodShip.fly_along([vc3Up, vc3To, vc3Far] as Array[Vector3], FLT_FAST)
				return
	nodShip.fly_to(vc3Up + Vector3.UP * 600.0, FLT_FAST)


## Won, and the picture fades: 0 as it was, 1 all black. It flies on and its rotor dies away; in the dark it stops, or the city would be built on and on after it.
func go_dark(fltDark: float) -> void:
	if nodShip == null:
		return
	nodRotor.volume_db = linear_to_db(maxf(1.0 - fltDark, 0.0001))
	bolGone = fltDark >= 1.0


# ---------------------------------------------------------------- its wind

## How hard its blades blow on a spot: 0 not at all, 1 so that no smoke or gas stays there. Not under a roof, and not once it is off.
func wash_at(vc3At: Vector3) -> float:
	if nodShip == null or nodShip.is_down() or nodShip.fltRotor < 0.2:
		return 0.0
	var fltShare: float = clampf(inverse_lerp(FLT_WASH_ENDS, FLT_WASH_FULL, nodShip.global_position.distance_to(vc3At)), 0.0, 1.0)
	if fltShare <= 0.0:
		return 0.0
	var vc3From: Vector3 = vc3At + Vector3.UP * 0.3
	var dicOver: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3From + Vector3.UP * 30.0, 1 | Tower.INT_GLASS_LAYER))
	return fltShare if dicOver.is_empty() or nodShip.is_ancestor_of(dicOver["collider"] as Node) else 0.0
