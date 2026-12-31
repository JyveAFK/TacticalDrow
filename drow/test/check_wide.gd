class_name CheckWide
extends RefCounted
## The wide building, for check_mission.gd: guards only where they can be reached, the sliding doors, storming it from the roof to the data and out again; then
## the quiet way in: each camera has a switch you can walk to, the one on the long stairs sees you there, and all the way down and out with nobody the wiser.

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


func mission() -> TowerMission:
	return nodWorld.nodMission


func run(bolQuick: bool) -> void:
	_expect(nodWorld.nodTower.objPlan is WidePlan, "It is the wide building")
	nodCheck.call("_check_spots")
	await nodCheck.call("_play")
	if bolQuick or mission().enmStage != TowerMission.Stage.WON:
		return
	await _check_quiet()


func _place_you(vc3At: Vector3, vc3Look: Vector3) -> void:
	var vc3Way: Vector3 = vc3Look - vc3At
	nodWorld.nodPlayer.fltCamYaw = atan2(-vc3Way.x, -vc3Way.z)
	nodWorld.nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3At))


func _wait_for(enmStage: TowerMission.Stage, fltMost: float) -> bool:
	return await nodCheck.call("_wait_for", enmStage, fltMost)


func _check_quiet() -> void:
	TowerMissionSettings.enmAsked = TowerMissionSettings.Way.QUIET
	nodWorld._to_start()
	if not _expect(await _wait_for(TowerMission.Stage.ARRIVING, 20.0) and await _wait_for(TowerMission.Stage.DOWN, 90.0), "Quiet: the gunship sets you down by itself"):
		return
	var nodTower: Tower = nodWorld.nodTower
	var nodQuiet: QuietWay = mission().nodQuiet
	nodWorld.nodSquad.order(Squad.Order.CLOSE)
	var bolDoors: bool = false
	for intLevel: int in range(1, mission().resSettings.intFloors + 1):
		if nodTower.dicLifts.has(intLevel - 1):
			await _check_lift(nodTower.dicLifts[intLevel - 1], intLevel)
		else:
			_place_you(nodTower.stairs_foot(intLevel - 1), nodTower.global_position)
		await _seconds(0.4)
		_expect(mission().intHere == intLevel and mission().left_on(intLevel) == mission().resSettings.guards_on(intLevel), "On floor %d, %s, with its %d guards" % [nodTower.storey_of(intLevel), nodTower.name_of(intLevel), mission().left_on(intLevel)])
		for nodGuard: CorpGuard in mission().dicGuards.get(intLevel, []):
			nodGuard.queue_free()
		mission().dicGuards[intLevel] = []
		if not bolDoors:
			bolDoors = true
			await _check_doors(intLevel)
		if nodQuiet.is_watched():
			if intLevel < mission().resSettings.intFloors and nodTower.kind_down(intLevel) == TowerPlan.Way.LONG_STAIRS:
				await _check_stair_camera(intLevel)
			_expect(nodWorld.nodNav.walk(nodTower.stairs_foot(intLevel - 1), nodQuiet.switch_now(), 150.0) < INF, "You can walk to the switch")
			_place_you(nodQuiet.switch_now(), nodTower.global_position)
			await _seconds(0.2)
			Input.action_press("move_use")
			await _seconds(nodQuiet.resQuiet.fltShuts + 0.3)
			Input.action_release("move_use")
		_expect(not nodQuiet.is_watched(), "No camera on")
	_place_you(nodTower.goal(), nodTower.goal() + nodTower.global_basis.z)
	await _seconds(0.3)
	Input.action_press("move_use")
	await _seconds(mission().resSettings.fltTakes + 0.5)
	Input.action_release("move_use")
	_expect(mission().enmStage == TowerMission.Stage.LIFT, "You have the data")
	nodCheck.set("bolQuietHome", true)
	await nodCheck.call("_play")
	_expect(nodQuiet.intAlarms == 0 and mission().intKilled == 0, "Nobody ever knew you were there")


## Down with the whole team in it.
func _check_lift(nodLift: TowerLift, intTo: int) -> void:
	_place_you(nodLift.entrance(), nodLift.entrance() - nodWorld.nodTower.global_basis.z)
	var fltTook: float = 0.0
	while mission().intHere != intTo and fltTook < 15.0:
		await nodWorld.get_tree().physics_frame
		fltTook += 1.0 / 60.0
	await _seconds(0.5)
	var intWith: int = 0
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		intWith += int(nodWorld.nodTower.level_of(nodMate.global_position) == intTo)
	_expect(mission().intHere == intTo and intWith == Squad.INT_MATES and not nodWorld.nodSquad.nodDream.bolBarred, "The lift takes you and %d mates down, in %.1f s" % [intWith, fltTook])


## Shut they hide what is behind; they open for you, and shut again.
func _check_doors(intLevel: int) -> void:
	var nodTower: Tower = nodWorld.nodTower
	nodWorld.nodSquad.order(Squad.Order.HOLD, nodWorld.nodPlayer.nodWalker.global_position)
	var arrPairs: Array[TowerDoors.Pair] = nodTower.nodDoors.dicFloors[intLevel]
	var objPair: TowerDoors.Pair = arrPairs[arrPairs.size() - 1]
	for objOne: TowerDoors.Pair in arrPairs: # The furthest from you and the team.
		if objOne.nodAt.global_position.distance_to(nodTower.stairs_foot(intLevel - 1)) > objPair.nodAt.global_position.distance_to(nodTower.stairs_foot(intLevel - 1)):
			objPair = objOne
	await _seconds(1.5)
	var vc3Door: Vector3 = objPair.nodAt.global_position
	var vc3Through: Vector3 = objPair.nodAt.global_basis.z * 0.8
	var vc3Up: Vector3 = Vector3.UP * 1.5 + objPair.nodAt.global_basis.x * 0.3 # Not where the two leaves meet.
	_expect(objPair.fltOpen <= 0.0 and not nodWorld.nodFight.is_clear(vc3Door + vc3Up - vc3Through, vc3Door + vc3Up + vc3Through), "%d sliding doors on this floor; shut, nobody sees through" % arrPairs.size())
	_place_you(vc3Door - vc3Through * 1.6, vc3Door)
	await _seconds(0.6)
	_expect(objPair.fltOpen >= 1.0 and nodWorld.nodFight.is_clear(vc3Door + vc3Up - vc3Through, vc3Door + vc3Up + vc3Through), "They open for you")
	_place_you(nodTower.stairs_foot(intLevel - 1), nodTower.global_position)
	await _seconds(1.5)
	_expect(objPair.fltOpen <= 0.0, "And shut behind you")
	nodWorld.nodSquad.order(Squad.Order.CLOSE)


## On the landing after the first flight, for a moment.
func _check_stair_camera(intLevel: int) -> void:
	var nodCamera: SecurityCamera = null
	for nodOne: SecurityCamera in mission().nodQuiet.arrCameras:
		if nodOne.intLevel == intLevel and nodOne.global_position.y < nodWorld.nodTower.stairs_top(intLevel).y:
			nodCamera = nodOne
	if not _expect(nodCamera != null, "The long stairs have a camera"):
		return
	var bolSeen: bool = false
	var vc3Down: Vector3 = nodCamera.to_global(Vector3(0.0, -3.0, -2.3))
	nodCamera.fltClock = 0.0
	nodCamera.fltTurn = 0.0
	_place_you(vc3Down, nodCamera.global_position)
	for intI: int in range(80):
		await nodWorld.get_tree().physics_frame
		bolSeen = bolSeen or nodCamera.bolSees
	_expect(bolSeen and mission().intHere == intLevel, "It sees you on the stairs")
	_place_you(nodWorld.nodTower.stairs_top(intLevel), nodWorld.nodTower.global_position)
	await _seconds(0.3)
