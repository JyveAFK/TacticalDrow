class_name RaidExplore
extends Node
## Finding your way in the raid, a part of TowerMission (only with a DungeonPlan): key cards and the doors they open, barred doors that open from one side, what lies about in
## the side rooms, and the map that fills in as you go (RaidKnown). Tells the screen what to look for next, and no more than you know.

## This near, you take what lies there, or open a barred door, or see that a door is locked. Metres.
const FLT_TAKES: float = 1.5
const FLT_DOOR_NEAR: float = 2.2
const FLT_EVERY: float = 0.1
const FLT_NOTE: float = 5.0

var nodMission: TowerMission
var nodTower: Tower
var objPlan: DungeonPlan
var objKnown: RaidKnown
## What has been taken, and what lies in the scene now.
var arrTaken: Array[TowerPlan.Find] = []
var dicLying: Dictionary[TowerPlan.Find, Node3D] = {}
## Locked doors you have been at: said once.
var arrTried: Array[TowerPlan.Door] = []
var fltArmour: float = 0.0
var intBarsLifted: int = 0
var strNote: String = ""
var fltNote: float = 0.0
var fltWait: float = 0.0
var nodTake: AudioStreamPlayer
var nodOpen: AudioStreamPlayer


func setup(nodNewMission: TowerMission) -> void:
	name = "RaidExplore"
	nodMission = nodNewMission
	nodTower = nodMission.nodTower
	objPlan = nodTower.objPlan as DungeonPlan
	objKnown = RaidKnown.new(objPlan, nodMission.resSettings.fltIntel)
	nodTake = nodMission._sound("res://drow/sound/done.wav", -10.0)
	nodOpen = nodMission._sound("res://drow/sound/reload.wav", -4.0)
	nodTower.nodFloors.made.connect(_lay_out)
	nodTower.nodFloors.dropped.connect(_put_away)


## What you wear stays yours no longer than the mission.
func clear() -> void:
	if fltArmour > 0.0:
		var nodBody: HitBody = nodMission.nodPlayer.nodBody
		nodBody.fltMost -= fltArmour
		nodBody.fltHealth = minf(nodBody.fltHealth, nodBody.fltMost)
		for nodMate: TeamMate in nodMission.nodSquad.arrMates:
			nodMate.nodBody.fltMost -= fltArmour
			nodMate.nodBody.fltHealth = minf(nodMate.nodBody.fltHealth, nodMate.nodBody.fltMost)
		fltArmour = 0.0


func note(strNew: String) -> void:
	strNote = strNew
	fltNote = FLT_NOTE


# ---------------------------------------------------------------- what lies about

func _lay_out(intLevel: int) -> void:
	for objFind: TowerPlan.Find in objPlan.arrLevels[intLevel].arrFinds:
		if not arrTaken.has(objFind) and not dicLying.has(objFind):
			var nodNew: Node3D = _make(objFind.enmWhat)
			nodNew.position = objFind.vc3At + Vector3.UP * 1.0
			nodTower.add_child(nodNew) # So it moves with the floating origin.
			dicLying[objFind] = nodNew


func _put_away(intLevel: int) -> void:
	for objFind: TowerPlan.Find in objPlan.arrLevels[intLevel].arrFinds:
		if dicLying.has(objFind):
			dicLying[objFind].queue_free()
			dicLying.erase(objFind)


func _make(enmWhat: TowerPlan.FindKind) -> Node3D:
	var vc3Size: Vector3 = Vector3(0.34, 0.22, 0.02)
	var colLook: Color = RaidMap.COL_WAY
	match enmWhat:
		TowerPlan.FindKind.ARMOUR:
			vc3Size = Vector3(0.42, 0.5, 0.16)
			colLook = RaidMap.COL_GOAL
		TowerPlan.FindKind.INTEL:
			vc3Size = Vector3(0.3, 0.4, 0.03)
			colLook = Ui.COL_ACCENT
	var nodOut: Node3D = Node3D.new()
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = Tower._glow(colLook, 1.4)
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	nodOut.add_child(nodBox)
	var nodLamp: OmniLight3D = OmniLight3D.new()
	nodLamp.omni_range = 3.0
	nodLamp.light_color = colLook
	nodLamp.light_energy = 1.2
	nodOut.add_child(nodLamp)
	return nodOut


func _process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)
	for objFind: TowerPlan.Find in dicLying:
		dicLying[objFind].rotation.y += fltDelta * 1.5


# ---------------------------------------------------------------- each tick, from TowerMission

func tick(fltDelta: float) -> void:
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = FLT_EVERY
	var intLevel: int = nodMission.intHere
	var vc3Here: Vector3 = nodTower.to_local(nodMission.nodPlayer.nodWalker.global_position)
	if absf(vc3Here.y - objPlan.height_of(intLevel)) > 1.5: # On the stairs.
		return
	objKnown.see(intLevel, vc3Here)
	for objFind: TowerPlan.Find in objPlan.arrLevels[intLevel].arrFinds:
		if dicLying.has(objFind) and _flat(objFind.vc3At, vc3Here) < FLT_TAKES:
			_take(intLevel, objFind)
	for objDoor: TowerPlan.Door in objPlan.arrLevels[intLevel].arrDoors:
		if objDoor.enmLock != TowerPlan.Lock.NONE and _flat(objDoor.vc3At, vc3Here) < FLT_DOOR_NEAR:
			_try_door(intLevel, objDoor, vc3Here)


static func _flat(vc3A: Vector3, vc3B: Vector3) -> float:
	return Vector2(vc3A.x - vc3B.x, vc3A.z - vc3B.z).length()


func _take(intLevel: int, objFind: TowerPlan.Find) -> void:
	arrTaken.append(objFind)
	objKnown.arrFinds[intLevel][objPlan.arrLevels[intLevel].arrFinds.find(objFind)] = RaidKnown.State.UNKNOWN # It isn't there any more.
	dicLying[objFind].queue_free()
	dicLying.erase(objFind)
	nodTake.play()
	match objFind.enmWhat:
		TowerPlan.FindKind.CARD:
			var objDoor: TowerPlan.Door = objKnown.shut_door(intLevel)
			if objDoor != null:
				nodTower.unlock(intLevel, objDoor)
				note("Key card: the locked door on this floor is open")
		TowerPlan.FindKind.ARMOUR:
			_wear(nodMission.resSettings.fltArmour)
			note("Armour for everybody: %d more health until you are out" % roundi(nodMission.resSettings.fltArmour))
		TowerPlan.FindKind.INTEL:
			objKnown.tell(intLevel)
			objKnown.tell(intLevel + 1)
			note("Security's plans: this floor%s on your map (%s)" % [" and the next are" if intLevel < objPlan.intFloors else " is", GameSettings.prompt_text("city_map")])


func _wear(fltMore: float) -> void:
	fltArmour += fltMore
	var arrAll: Array[HitBody] = [nodMission.nodPlayer.nodBody]
	for nodMate: TeamMate in nodMission.nodSquad.arrMates:
		arrAll.append(nodMate.nodBody)
	for nodBody: HitBody in arrAll:
		nodBody.fltMost += fltMore
		if not nodBody.bolDown:
			nodBody.fltHealth += fltMore


func _try_door(intLevel: int, objDoor: TowerPlan.Door, vc3Here: Vector3) -> void:
	var fltSide: float = signf(vc3Here.x - objDoor.vc3At.x if objDoor.bolAcross else vc3Here.z - objDoor.vc3At.z)
	if objDoor.enmLock == TowerPlan.Lock.BAR and fltSide == signf(objDoor.fltOpensFrom):
		nodTower.unlock(intLevel, objDoor)
		intBarsLifted += 1
		nodOpen.play()
		note("You lift the bar: a short way back")
		return
	if arrTried.has(objDoor):
		return
	arrTried.append(objDoor)
	note("Barred from the other side" if objDoor.enmLock == TowerPlan.Lock.BAR else "Locked. Somewhere on this floor is a key card")


# ---------------------------------------------------------------- what to do next

## What to look for on your floor.
func quest() -> String:
	var intLevel: int = nodMission.intHere
	var objDoor: TowerPlan.Door = objKnown.shut_door(intLevel)
	if objDoor != null and objKnown.card_at(intLevel) != Vector3.INF:
		return "get the key card"
	if objDoor != null and (arrTried.has(objDoor) or objKnown.knows_door(intLevel, objDoor)):
		return "find the key card"
	if objKnown.knows_way_on(intLevel):
		return "take the data" if intLevel == objPlan.intFloors else nodMission._way_name()
	return "find the data" if intLevel == objPlan.intFloors else "find the way down"


## Where that is, or Vector3.INF if you don't know.
func target() -> Vector3:
	var intLevel: int = nodMission.intHere
	if objKnown.shut_door(intLevel) != null:
		var vc3Card: Vector3 = objKnown.card_at(intLevel)
		if vc3Card != Vector3.INF:
			return nodTower.to_global(vc3Card)
		return Vector3.INF if objKnown.knows_door(intLevel, objKnown.shut_door(intLevel)) or not objKnown.knows_way_on(intLevel) else nodTower.to_global(objKnown.way_on(intLevel))
	return nodTower.to_global(objKnown.way_on(intLevel)) if objKnown.knows_way_on(intLevel) else Vector3.INF
