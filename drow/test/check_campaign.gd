class_name CheckCampaign
extends RefCounted
## The campaign, for check_mission.gd: the first job stormed and played to the end; what it changed, also after reading the file again; its next briefing; a lost try, which changes nothing;
## then the other jobs by the quiet way in, straight from floor to floor, until all is done. With "all" every job is played.

var nodCheck: Node
var nodWorld: DrowWorld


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


func plan() -> DungeonPlan:
	return nodWorld.nodTower.objPlan as DungeonPlan


func run(bolAll: bool) -> void:
	var resPlan: CampaignPlan = Campaign.shared()
	for intJob: int in range(resPlan.arrJobs.size()):
		var resJob: CampaignJob = resPlan.arrJobs[intJob]
		if not _expect(mission().resSettings.resJob == resJob and plan().last() == resJob.intFloor and plan().resClan == resPlan.resClan, "Job %d of %d: %s, on floor %d" % [intJob + 1, resPlan.arrJobs.size(), resJob.strTitle, resJob.intFloor]):
			return
		_check_start(intJob)
		if intJob == 1:
			await _check_lost()
		if intJob == 0 or bolAll:
			nodCheck.set("bolQuietHome", false)
			await nodCheck.call("_play")
		else:
			await _sneak()
		if not _expect(mission().enmStage == TowerMission.Stage.WON, "Job %d is won" % (intJob + 1)):
			return
		_check_won(intJob)
		if intJob == resPlan.arrJobs.size() - 1:
			return
		await _seconds(2.0)
		_press_fire(true)
		for intI: int in range(4):
			await nodWorld.get_tree().process_frame
		_press_fire(false)
		if not _expect(nodWorld.nodBriefing.visible and nodWorld.get_tree().paused, "Fire opens the next job's briefing, and the game waits"):
			return
		nodWorld.nodBriefing._go_in(TowerMissionSettings.Way.LOUD if bolAll else TowerMissionSettings.Way.QUIET)
		if not _expect(not nodWorld.get_tree().paused and await _wait_for(TowerMission.Stage.ARRIVING, 20.0), "From there straight into the gunship"):
			return


func _press_fire(bolDown: bool) -> void:
	if bolDown:
		Input.action_press("drow_fire")
	else:
		Input.action_release("drow_fire")


## What the jobs before this one did to the building.
func _check_start(intJob: int) -> void:
	var nodTower: Tower = nodWorld.nodTower
	var bolShut: bool = true
	var bolFree: bool = true
	for intLevel: int in range(plan().arrLevels.size()):
		for objDoor: TowerPlan.Door in plan().arrLevels[intLevel].arrDoors:
			if Campaign.arrDoors.has(DungeonPlan.door_key(intLevel, objDoor)):
				bolShut = bolShut and objDoor.enmLock == TowerPlan.Lock.NONE
			if objDoor.enmLock == TowerPlan.Lock.CARD:
				bolFree = bolFree and plan().arrLevels[intLevel].arrFinds.any(func(objFind: TowerPlan.Find) -> bool: return objFind.enmWhat == TowerPlan.FindKind.CARD)
	_expect(bolShut and bolFree, "The %d doors opened so far are open, and the others have their key cards" % Campaign.arrDoors.size())
	var intLamps: int = 0
	var intDead: int = 0
	for intLevel: int in range(1, plan().arrLevels.size()):
		intLamps += plan().arrLevels[intLevel].arrLamps.size() + plan().arrLevels[intLevel].arrDim.size()
		intDead += (nodTower.nodLights.dicBroken.get(intLevel, []) as Array).size()
	var fltDead: float = float(intDead) / float(intLamps)
	_expect(intDead == 0 if intJob == 0 else fltDead > 0.45 and fltDead < 0.85, "%.0f%% of the lamps are dead" % (fltDead * 100.0))
	if mission().nodQuiet != null:
		_expect(intJob == 0 or not mission().nodQuiet.arrCameras.any(func(nodCamera: SecurityCamera) -> bool: return nodCamera.bolOn), "None of the %d cameras works" % mission().nodQuiet.arrCameras.size())
	var objKnown: RaidKnown = mission().nodExplore.objKnown
	var bolKept: bool = true
	for intLevel: int in Campaign.dicSeen:
		for intI: int in range(Campaign.dicSeen[intLevel].size()):
			bolKept = bolKept and (Campaign.dicSeen[intLevel][intI] == RaidKnown.State.UNKNOWN or objKnown.arrAreas[intLevel][intI] != RaidKnown.State.UNKNOWN)
	_expect(bolKept, "What you saw before is on the map; of the last floor you know %.0f%%" % (objKnown.share(plan().last()) * 100.0))
	if mission().resSettings.fltIntel >= 1.0:
		_expect(objKnown.share(plan().last()) == 1.0 and objKnown.knows_way_on(plan().last()), "With the plans, all of the last floor")


func _check_won(intJob: int) -> void:
	_expect(Campaign.intDone == intJob + 1 and mission().strAfter != "", "It counts, and the screen says what comes of it: %s" % mission().strAfter)
	_expect(mission().nodExplore.arrOpened.all(func(strDoor: String) -> bool: return Campaign.arrDoors.has(strDoor)), "%d doors stay open" % Campaign.arrDoors.size())
	var arrWas: Array = [Campaign.intSeed, Campaign.intDone, Campaign.arrDoors.duplicate(), Campaign.dicSeen.duplicate(true)]
	Campaign.read_again()
	_expect(arrWas == [Campaign.intSeed, Campaign.intDone, Campaign.arrDoors, Campaign.dicSeen] and Campaign.dicSeen.size() == plan().arrLevels.size(), "The file says the same")
	Campaign.win(mission())
	if intJob < Campaign.shared().arrJobs.size() - 1:
		_expect(Campaign.intDone == intJob + 1, "And it counts only once")
	else:
		_expect(Campaign.is_finished(), "All jobs are done")


func _check_lost() -> void:
	mission()._end(false)
	_expect(Campaign.intDone == 1, "A lost try changes nothing")
	nodWorld._go_on()
	_expect(await _wait_for(TowerMission.Stage.ARRIVING, 20.0) and mission().resSettings.resJob == Campaign.shared().arrJobs[1], "And the same job starts again")


## The quiet way in, with nobody to see you, until what you came for is done; then home as ever.
func _sneak() -> void:
	if not _expect(await _wait_for(TowerMission.Stage.DOWN, 90.0), "The gunship sets you down"):
		return
	var nodTower: Tower = nodWorld.nodTower
	nodWorld.nodSquad.order(Squad.Order.CLOSE)
	for intLevel: int in range(1, plan().last() + 1):
		for intI: int in range(600):
			if nodTower.is_floor_ready(intLevel):
				break
			await nodWorld.get_tree().physics_frame
		_place_you(nodTower.stairs_foot(intLevel - 1))
		for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
			nodMate.put_at(nodWorld.nodPlayer.nodWalker.global_position, 0.0)
		await _seconds(0.5)
		_expect(mission().intHere == intLevel and mission().left_on(intLevel) > 0, "On floor %d, %s, with its %d guards" % [intLevel, nodTower.name_of(intLevel), mission().left_on(intLevel)])
		for nodGuard: CorpGuard in mission().dicGuards.get(intLevel, []):
			nodGuard.queue_free()
		mission().dicGuards[intLevel] = []
	_expect(mission().nodVault.enmLook == UseScreen.Look.READY, "What you came for is ready: %s" % mission().nodVault.strReady.replace("\n", " "))
	_expect(nodWorld.nodNav.walk(nodTower.stairs_foot(plan().last() - 1), nodTower.goal(), 300.0, 1 | Tower.INT_LOCKED_WAY) < INF, "You can walk there")
	_place_you(nodTower.goal())
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		nodMate.put_at(nodTower.nodLift.entrance(), 0.0)
	await _seconds(0.3)
	Input.action_press("move_use")
	await _seconds(mission().resSettings.fltTakes + 0.5)
	Input.action_release("move_use")
	_expect(mission().enmStage == TowerMission.Stage.LIFT, "Done: %s" % mission().task())
	var pckGates: Array[TowerPlan.Door] = WideMap.locked_doors(plan(), plan().last())
	for objDoor: TowerPlan.Door in pckGates: # It was no part of this way.
		nodTower.unlock(plan().last(), objDoor)
		mission().nodExplore.arrOpened.append(DungeonPlan.door_key(plan().last(), objDoor))
	nodCheck.set("bolQuietHome", true)
	await nodCheck.call("_play")


func _place_you(vc3At: Vector3) -> void:
	nodWorld.nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3At + Vector3.UP * 0.1))
