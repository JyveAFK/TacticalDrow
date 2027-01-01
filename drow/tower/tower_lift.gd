class_name TowerLift
extends Node3D
## A lift, from one floor to another, one way: the one from the lowest floor straight to the roof, or one part of the way down. Two cabins that look the same,
## one at either end: once its doors are shut you can't tell, so at the end of the ride everybody in it is simply put in the other one. Shut until
## unlock(); then the doors where it starts open, and it goes by itself once you are inside.

signal left
signal arrived
## You got out again before it went.
signal stayed

const FLT_DOOR_SECONDS: float = 0.7
const FLT_RIDE_SECONDS: float = 4.5
## You have to be in it this long before the doors shut.
const FLT_BOARD_SECONDS: float = 0.9
const COL_INSIDE: Color = Color(0.85, 0.9, 1.0)

enum Phase { LOCKED, OPEN, SHUTTING, RIDING, THERE }


class Cabin:
	extends RefCounted
	var nodAt: Node3D
	var arrDoors: Array[AnimatableBody3D] = []
	## Shut (0) to open (1).
	var fltOpen: float = 0.0
	var bolOpen: bool = false
	var arrRunning: Array[MeshInstance3D] = []


var nodTower: Tower
var objFrom: Cabin
var objTo: Cabin
var enmPhase: Phase = Phase.LOCKED
var fltTime: float = 0.0
## Whoever rides along: func() -> Array[Node3D] of WalkControllers, you first. func(nodWho) is asked nothing: they are teleported.
var cbRiders: Callable = Callable()
## func() -> bool: whether the floor you go to is there yet; the ride lasts until it is. Not set: it always is.
var cbReady: Callable = Callable()
var nodHum: AudioStreamPlayer3D


## From one spot to another, in the Tower: the middles of the cabins' floors.
func setup(nodNewTower: Tower, vc3From: Vector3, vc3To: Vector3) -> void:
	nodTower = nodNewTower
	objFrom = _make_cabin(vc3From)
	objTo = _make_cabin(vc3To)
	nodHum = AudioStreamPlayer3D.new()
	nodHum.stream = load("res://drow/sound/lift.wav") as AudioStream
	nodHum.bus = &"Effects"
	nodHum.unit_size = 5.0
	add_child(nodHum)


func unlock() -> void:
	if enmPhase == Phase.LOCKED:
		enmPhase = Phase.OPEN
		objFrom.bolOpen = true
		fltTime = 0.0


## The middle of the floor of the cabin you get in at, and of the one you get out of, in the world.
func entrance() -> Vector3:
	return objFrom.nodAt.global_position


func way_out() -> Vector3:
	return objTo.nodAt.global_position


## In either cabin or its doorway: nowhere to stand about or hide.
func is_in(vc3At: Vector3) -> bool:
	for objCabin: Cabin in [objFrom, objTo] as Array[Cabin]:
		var vc3Here: Vector3 = objCabin.nodAt.to_local(vc3At)
		if absf(vc3Here.x) < TowerPlan.FLT_LIFT_HALF + 0.2 and absf(vc3Here.z) < TowerPlan.FLT_LIFT_HALF + 0.3 and absf(vc3Here.y) < 2.0:
			return true
	return false


func is_inside(vc3At: Vector3) -> bool:
	var vc3Here: Vector3 = objFrom.nodAt.to_local(vc3At)
	return absf(vc3Here.x) < TowerPlan.FLT_LIFT_HALF and absf(vc3Here.z) < TowerPlan.FLT_LIFT_HALF - 0.25 and vc3Here.y > -0.5 and vc3Here.y < 2.5


func _physics_process(fltDelta: float) -> void:
	for objCabin: Cabin in [objFrom, objTo] as Array[Cabin]:
		_move_doors(objCabin, fltDelta)
	if enmPhase == Phase.LOCKED or enmPhase == Phase.THERE or not cbRiders.is_valid():
		return
	var arrRiders: Array[WalkController] = cbRiders.call()
	if arrRiders.is_empty():
		return
	match enmPhase:
		Phase.OPEN:
			fltTime = fltTime + fltDelta if is_inside(arrRiders[0].global_position) else 0.0
			if fltTime > FLT_BOARD_SECONDS:
				enmPhase = Phase.SHUTTING
				objFrom.bolOpen = false
				fltTime = 0.0
				left.emit()
		Phase.SHUTTING:
			fltTime += fltDelta
			if fltTime > FLT_DOOR_SECONDS + 0.1:
				if not is_inside(arrRiders[0].global_position): # Slipped out again.
					enmPhase = Phase.OPEN
					objFrom.bolOpen = true
					fltTime = 0.0
					stayed.emit()
					return
				enmPhase = Phase.RIDING
				fltTime = 0.0
				_gather(arrRiders)
				nodHum.position = objFrom.nodAt.position + Vector3.UP * 2.0
				nodHum.play()
		Phase.RIDING:
			fltTime += fltDelta
			if fltTime > FLT_RIDE_SECONDS and (not cbReady.is_valid() or cbReady.call()):
				_lift(arrRiders)
				enmPhase = Phase.THERE
				objTo.bolOpen = true
				arrived.emit()


func _process(fltDelta: float) -> void:
	if enmPhase != Phase.RIDING:
		return
	# The lights of the floors going by.
	var fltWay: float = signf(objTo.nodAt.position.y - objFrom.nodAt.position.y)
	var fltSpeed: float = sin(PI * clampf(fltTime / FLT_RIDE_SECONDS, 0.0, 1.0)) * 9.0 + 0.5
	for nodRunning: MeshInstance3D in objFrom.arrRunning:
		nodRunning.position.y = 0.1 + fposmod(nodRunning.position.y - 0.1 - fltSpeed * fltDelta * fltWay, 2.4)


## The others are put in the corners behind you, wherever they were.
func _gather(arrRiders: Array[WalkController]) -> void:
	const ARR_CORNERS: Array[Vector2] = [Vector2(-1.0, 0.9), Vector2(1.0, 0.9), Vector2(-1.0, -0.6), Vector2(1.0, -0.6)]
	for intI: int in range(1, arrRiders.size()):
		var vc2At: Vector2 = ARR_CORNERS[(intI - 1) % ARR_CORNERS.size()]
		if not is_inside(arrRiders[intI].global_position):
			arrRiders[intI].teleport(objFrom.nodAt.global_transform * Transform3D(Basis.IDENTITY, Vector3(vc2At.x, 0.05, vc2At.y)))


func _lift(arrRiders: Array[WalkController]) -> void:
	var vc3Up: Vector3 = objTo.nodAt.global_position - objFrom.nodAt.global_position
	for nodRider: WalkController in arrRiders:
		nodRider.global_position += vc3Up
		nodRider.reset_physics_interpolation()


func _move_doors(objCabin: Cabin, fltDelta: float) -> void:
	var fltWant: float = 1.0 if objCabin.bolOpen else 0.0
	if objCabin.fltOpen == fltWant:
		return
	objCabin.fltOpen = move_toward(objCabin.fltOpen, fltWant, fltDelta / FLT_DOOR_SECONDS)
	var fltWide: float = TowerPlan.FLT_LIFT_DOOR * 0.5
	for intI: int in range(2):
		var fltSide: float = -1.0 if intI == 0 else 1.0
		# A little less than all the way, to be seen in the doorway's side.
		objCabin.arrDoors[intI].position.x = fltSide * (fltWide * 0.5 + (fltWide - 0.25) * smoothstep(0.0, 1.0, objCabin.fltOpen))


func _make_cabin(vc3At: Vector3) -> Cabin:
	var objOut: Cabin = Cabin.new()
	objOut.nodAt = Node3D.new()
	objOut.nodAt.position = vc3At
	add_child(objOut.nodAt)
	const FLT_IN: float = TowerPlan.FLT_LIFT_HALF
	var matMetal: StandardMaterial3D = Tower._look(Color(0.3, 0.32, 0.37), 0.35, 0.6)
	var matGlow: StandardMaterial3D = Tower._glow(COL_INSIDE, 1.6)
	_box(objOut.nodAt, Vector3(FLT_IN * 2.0, 0.08, FLT_IN * 2.0), Vector3(0.0, 2.66, 0.0), matMetal)
	_box(objOut.nodAt, Vector3(1.6, 0.03, 1.6), Vector3(0.0, 2.6, 0.0), matGlow)
	for intI: int in range(4):
		var nodRunning: MeshInstance3D = _box(objOut.nodAt, Vector3(FLT_IN * 2.0, 0.04, 0.02), Vector3(0.0, 0.3 + float(intI) * 0.6, FLT_IN - 0.18), matGlow)
		objOut.arrRunning.append(nodRunning)
	var nodLamp: OmniLight3D = OmniLight3D.new()
	nodLamp.position = Vector3(0.0, 2.2, 0.0)
	nodLamp.omni_range = 3.5
	nodLamp.light_energy = 0.8
	nodLamp.light_color = COL_INSIDE
	objOut.nodAt.add_child(nodLamp)
	for fltSide: float in [-1.0, 1.0]:
		var nodDoor: AnimatableBody3D = AnimatableBody3D.new()
		nodDoor.collision_layer = 1
		nodDoor.collision_mask = 0
		nodDoor.sync_to_physics = false
		nodDoor.position = Vector3(fltSide * TowerPlan.FLT_LIFT_DOOR * 0.25, TowerPlan.FLT_DOOR_HIGH * 0.5, -FLT_IN - 0.1)
		var vc3Size: Vector3 = Vector3(TowerPlan.FLT_LIFT_DOOR * 0.5, TowerPlan.FLT_DOOR_HIGH, 0.08)
		var shpDoor: BoxShape3D = BoxShape3D.new()
		shpDoor.size = vc3Size
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.shape = shpDoor
		nodDoor.add_child(nodShape)
		_box(nodDoor, vc3Size, Vector3.ZERO, matMetal)
		_box(nodDoor, Vector3(0.04, TowerPlan.FLT_DOOR_HIGH, 0.09), Vector3(-fltSide * (vc3Size.x * 0.5 - 0.03), 0.0, 0.0), matGlow)
		objOut.nodAt.add_child(nodDoor)
		objOut.arrDoors.append(nodDoor)
	return objOut


static func _box(nodIn: Node3D, vc3Size: Vector3, vc3At: Vector3, matLook: Material) -> MeshInstance3D:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	# Its metal is on the city's texture sheet, if there is one; what glows isn't.
	var matPlain: StandardMaterial3D = matLook as StandardMaterial3D
	var intArea: int = SheetParts.area(SheetParts.RES_LOOKS.strLift)
	if intArea >= 0 and matPlain != null and not matPlain.emission_enabled:
		var objSheet: SheetParts.Builder = SheetParts.Builder.new()
		objSheet.add(mshBox.get_faces(), matPlain.albedo_color, intArea)
		var mshSheet: ArrayMesh = ArrayMesh.new()
		objSheet.put(mshSheet)
		nodBox.mesh = mshSheet
	nodBox.position = vc3At
	nodIn.add_child(nodBox)
	return nodBox
