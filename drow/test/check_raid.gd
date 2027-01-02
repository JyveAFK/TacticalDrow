class_name CheckRaid
extends RefCounted
## The raid, for check_mission.gd: its floors come and go as you do, guards wait where they were, locked doors open with their card, barred ones from their side, and what you find
## does what it should; then all of it played, from the roof to the data and out; and the quiet way in once down to the first wide floor.

var nodCheck: Node
var nodWorld: DrowWorld
## The most floors there at once, and whether the floor you were on was ever missing.
var intMost: int = 0
var bolMissing: bool = false


func _init(nodNewCheck: Node, nodNewWorld: DrowWorld) -> void:
	nodCheck = nodNewCheck
	nodWorld = nodNewWorld


func _expect(bolRight: bool, strWhat: String) -> bool:
	return nodCheck.call("_expect", bolRight, strWhat)


func _seconds(fltLong: float) -> void:
	for intI: int in range(ceili(fltLong * 60.0)):
		await nodWorld.get_tree().physics_frame


func _wait_for(enmStage: TowerMission.Stage, fltMost: float) -> bool:
	return await nodCheck.call("_wait_for", enmStage, fltMost)


func mission() -> TowerMission:
	return nodWorld.nodMission


func floors() -> TowerFloors:
	return nodWorld.nodTower.nodFloors


func there() -> Array[int]:
	var arrOut: Array[int] = []
	for intLevel: int in range(floors().arrStoreys.size()):
		if floors().is_ready(intLevel):
			arrOut.append(intLevel)
	return arrOut


func run(bolQuick: bool) -> void:
	if not _expect(nodWorld.nodTower.objPlan is DungeonPlan, "It is the raid"):
		return
	_expect(there() == ([0, 1] as Array[int]), "Only the roof and the floor under it are there: %s" % [there()])
	nodWorld.get_tree().physics_frame.connect(_watch)
	await nodCheck.call("_play")
	nodWorld.get_tree().physics_frame.disconnect(_watch)
	_expect(not bolMissing, "The floor you were on was always there")
	_expect(intMost <= 5, "Never more than %d of the %d floors at once" % [intMost, floors().arrStoreys.size()])
	print("[Check] A floor took at most %.0f ms to think out on the other thread, and %.1f ms in any one frame" % [floors().fltThought, floors().fltPlaced])
	var nodExplore: RaidExplore = mission().nodExplore
	_expect(not nodExplore.arrTaken.is_empty(), "Found on the way: %s" % [nodExplore.arrTaken.map(func(objFind: TowerPlan.Find) -> String: return TowerPlan.FindKind.keys()[objFind.enmWhat])])
	if bolQuick or mission().enmStage != TowerMission.Stage.WON:
		return
	await _check_floors()


func _watch() -> void:
	if mission() == null or floors() == null:
		return
	intMost = maxi(intMost, there().size())
	var intNow: int = nodWorld.nodTower.level_of(nodWorld.nodPlayer.nodWalker.global_position)
	bolMissing = bolMissing or (intNow >= 0 and not floors().is_solid(intNow))


func _place_you(vc3Local: Vector3) -> void:
	nodWorld.nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, nodWorld.nodTower.to_global(vc3Local) + Vector3.UP * 0.1))


## Puts you on a floor as if you had come by the stairs or the lift.
func _go_to(intLevel: int) -> void:
	var intFrom: int = mission().intHere
	for intI: int in range(intFrom + 1, intLevel + 1):
		await _until(func() -> bool: return floors().is_ready(intI))
		_place_you(nodWorld.nodTower.objPlan.stairs_foot(intI - 1))
		await _seconds(0.5)


## Away from the stairs: TowerMission._show_guards().
func _only_yours_drawn() -> bool:
	var intSeen: int = 0
	var intHidden: int = 0
	for intLevel: int in mission().dicGuards:
		for nodGuard: CorpGuard in mission().dicGuards[intLevel]:
			var bolYours: bool = nodWorld.nodTower.level_of(nodGuard.global_position) == mission().intHere
			if bolYours and not nodGuard.nodPerson.visible:
				return false
			intSeen += int(nodGuard.nodPerson.visible)
			intHidden += int(not nodGuard.nodPerson.visible)
	return intSeen > 0 and intHidden > 0


func _until(cbTrue: Callable) -> bool:
	for intI: int in range(600):
		if cbTrue.call():
			return true
		await nodWorld.get_tree().physics_frame
	return false


## The quiet way in, so that nobody shoots: down floor by floor, and each thing by itself.
func _check_floors() -> void:
	TowerMissionSettings.enmAsked = TowerMissionSettings.Way.QUIET
	nodWorld._to_start()
	if not _expect(await _wait_for(TowerMission.Stage.ARRIVING, 20.0) and await _wait_for(TowerMission.Stage.DOWN, 90.0), "Quiet: the gunship sets you down by itself"):
		return
	var nodTower: Tower = nodWorld.nodTower
	var objPlan: DungeonPlan = nodTower.objPlan as DungeonPlan
	var nodExplore: RaidExplore = mission().nodExplore
	var intGate: int = -1
	var intBar: int = -1
	for intLevel: int in range(objPlan.intTop + 1, objPlan.intFloors + 1):
		for objDoor: TowerPlan.Door in WideMap.locked_doors(objPlan, intLevel):
			intGate = intLevel if intGate < 0 and objDoor.enmLock == TowerPlan.Lock.CARD else intGate
			intBar = intLevel if intBar < 0 and objDoor.enmLock == TowerPlan.Lock.BAR else intBar
	for intLevel: int in range(1, objPlan.intFloors + 1):
		if nodTower.dicLifts.has(intLevel - 1): # With the whole team; from there on they wait, and so does the floor.
			await CheckLift.new(nodCheck, nodWorld).run(nodTower.dicLifts[intLevel - 1], intLevel, true)
			for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
				nodMate.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			await _go_to(intLevel)
		await _until(func() -> bool: return floors().is_ready(mini(intLevel + 1, objPlan.intFloors)))
		_expect(mission().intHere == intLevel and mission().left_on(intLevel) > 0, "On floor %d, with its guards; there: %s" % [intLevel, there()])
		for nodGuard: CorpGuard in mission().dicGuards.get(intLevel, []):
			nodGuard.resQuiet = nodGuard.resQuiet.duplicate() as QuietSettings
			nodGuard.resQuiet.fltSees = 0.0
			nodGuard.resQuiet.fltSeesLow = 0.0
			nodGuard.resQuiet.fltHearsRun = 0.0
			nodGuard.resQuiet.fltHearsWalk = 0.0
		if intLevel == intGate:
			await _check_card(intLevel)
		if intLevel == intBar:
			await _check_bar(intLevel)
		for objFind: TowerPlan.Find in objPlan.arrLevels[intLevel].arrFinds.duplicate():
			if objFind.enmWhat != TowerPlan.FindKind.CARD:
				await _check_find(intLevel, objFind)
	_expect(intGate > 0 and intBar > 0, "A locked door and a barred one were there to try")
	var vc3Was: Vector3 = nodTower.to_local(nodWorld.nodPlayer.nodWalker.global_position)
	await _check_falls()
	_place_you(vc3Was) # Away from the stairs: near them the floor two up stays (TowerFloors._is_kept()).
	# Back up two floors: they are made again, and all there are as they were.
	var intBack: int = objPlan.intFloors - 2
	await _seconds(2.0)
	if not _expect(not floors().is_ready(intBack), "Floor %d is gone again" % intBack):
		return
	_expect(_only_yours_drawn(), "Only the guards on your floor are drawn, and those by the stairs")
	var arrWere: Array[Vector3] = []
	for nodGuard: CorpGuard in mission().dicGuards[intBack]:
		arrWere.append(nodTower.to_local(nodGuard.global_position))
		_expect(nodGuard.nodBody.bolAbsent and not nodGuard.visible, "A guard there sleeps")
	_place_you(objPlan.stairs_top(objPlan.intFloors - 1))
	await _until(func() -> bool: return floors().is_ready(intBack))
	var bolAll: bool = floors().is_ready(intBack)
	for intI: int in range(arrWere.size()):
		var nodGuard: CorpGuard = mission().dicGuards[intBack][intI]
		bolAll = bolAll and nodGuard.visible and not nodGuard.nodBody.bolAbsent and nodTower.to_local(nodGuard.global_position).distance_to(arrWere[intI]) < 1.5
	_expect(bolAll, "Back up, floor %d is there again, its guards where they were" % intBack)
	var fltMost: float = nodWorld.nodPlayer.nodBody.fltMost
	nodWorld._to_start()
	await _wait_for(TowerMission.Stage.ARRIVING, 20.0)
	_expect(is_equal_approx(nodWorld.nodPlayer.nodBody.fltMost, 100.0), "Armour is for one mission: %.0f, then %.0f" % [fltMost, nodWorld.nodPlayer.nodBody.fltMost])
	_expect(nodExplore != mission().nodExplore and mission().nodExplore.arrTaken.is_empty(), "All there is to find lies there again")


## Out of the building, or falling through it, you are put back where you stood. That there is no way out is for check_rooms.gd.
func _check_falls() -> void:
	var nodTower: Tower = nodWorld.nodTower
	var objPlan: DungeonPlan = nodTower.objPlan as DungeonPlan
	var intLevel: int = mission().intHere
	var vc3Stood: Vector3 = objPlan.stairs_foot(intLevel - 1)
	for intI: int in range(2):
		_place_you(vc3Stood)
		await _seconds(0.5)
		_place_you(Vector3(objPlan.size_of(intLevel).x * 0.5 + 1.5, vc3Stood.y, 0.0) if intI == 0 else Vector3(vc3Stood.x, vc3Stood.y - 12.0, vc3Stood.z))
		await _seconds(1.5)
		var fltOff: float = nodTower.to_local(nodWorld.nodPlayer.nodWalker.global_position).distance_to(vc3Stood)
		_expect(fltOff < 0.5 and mission().fltNote > 0.0, "%s, you are back where you stood (%.1f m off)" % ["Outside the building" if intI == 0 else "Falling through it", fltOff])


func _walks(vc3From: Vector3, vc3To: Vector3) -> bool:
	return nodWorld.nodNav.walk(nodWorld.nodTower.to_global(vc3From), nodWorld.nodTower.to_global(vc3To), 300.0) < INF


func _check_card(intLevel: int) -> void:
	var nodExplore: RaidExplore = mission().nodExplore
	var objDoor: TowerPlan.Door = nodExplore.objKnown.shut_door(intLevel)
	var vc3In: Vector3 = nodExplore.objPlan.stairs_foot(intLevel - 1)
	var vc3On: Vector3 = nodExplore.objKnown.way_on(intLevel)
	_expect(not _walks(vc3In, vc3On), "The locked door bars the way on floor %d" % intLevel)
	var pckGate: PackedVector3Array = WideMap.gate(objDoor)
	_place_you(pckGate[0] if _walks(vc3In, pckGate[0]) else pckGate[1])
	await _seconds(1.0)
	var arrPairs: Array[TowerDoors.Pair] = []
	arrPairs.assign(nodWorld.nodTower.nodDoors.dicFloors[intLevel].filter(func(objOne: TowerDoors.Pair) -> bool: return objOne.objDoor == objDoor))
	_expect(arrPairs.size() == 1 and arrPairs[0].fltOpen == 0.0 and nodExplore.arrTried.has(objDoor), "It stays shut for you, and says why: %s" % nodExplore.strNote)
	for objFind: TowerPlan.Find in nodExplore.objPlan.arrLevels[intLevel].arrFinds:
		if objFind.enmWhat == TowerPlan.FindKind.CARD:
			_place_you(objFind.vc3At)
	await _seconds(0.5)
	_expect(objDoor.enmLock == TowerPlan.Lock.NONE, "With the key card it is open")
	_expect(await _until(func() -> bool: return _walks(vc3In, vc3On)), "And the team finds its way through")
	_place_you(pckGate[0])
	await _seconds(1.0)
	_expect(arrPairs[0].fltOpen == 1.0, "And slides aside for you")


func _check_bar(intLevel: int) -> void:
	var nodExplore: RaidExplore = mission().nodExplore
	for objDoor: TowerPlan.Door in WideMap.locked_doors(nodExplore.objPlan, intLevel):
		if objDoor.enmLock != TowerPlan.Lock.BAR:
			continue
		var pckGate: PackedVector3Array = WideMap.gate(objDoor)
		var intSide: int = 1 if objDoor.fltOpensFrom > 0.0 else 0
		_place_you(pckGate[1 - intSide])
		await _seconds(0.5)
		_expect(objDoor.enmLock == TowerPlan.Lock.BAR, "A barred door doesn't open from the wrong side")
		_place_you(pckGate[intSide])
		await _seconds(0.5)
		_expect(objDoor.enmLock == TowerPlan.Lock.NONE, "It does from the other")
		return


func _check_find(intLevel: int, objFind: TowerPlan.Find) -> void:
	var nodExplore: RaidExplore = mission().nodExplore
	var fltMost: float = nodWorld.nodPlayer.nodBody.fltMost
	_place_you(objFind.vc3At)
	await _seconds(0.5)
	if objFind.enmWhat == TowerPlan.FindKind.ARMOUR:
		_expect(is_equal_approx(nodWorld.nodPlayer.nodBody.fltMost, fltMost + mission().resSettings.fltArmour), "Armour: %.0f health instead of %.0f" % [nodWorld.nodPlayer.nodBody.fltMost, fltMost])
	else:
		_expect(nodExplore.objKnown.share(intLevel) == 1.0 and nodExplore.objKnown.share(mini(intLevel + 1, nodExplore.objPlan.intFloors)) == 1.0, "Plans: all of this floor and the next is on the map")
