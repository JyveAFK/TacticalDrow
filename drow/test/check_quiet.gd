class_name CheckQuiet
extends RefCounted
## The quiet way in, for check_mission.gd: an empty roof, how guards notice you, wonder and calm down, taking them down from behind, cameras, their switch,
## the alarm and its end; then the whole way down and out with nobody the wiser, and once more in and out with an alarm.
## measure() instead tells how often somebody crossing a floor straight to the stairs is noticed, running, walking and crouched: to set quiet.tres by.

## The longest a floor may take when measuring, seconds.
const FLT_CROSSES: float = 90.0
## From the foot of the stairs, a few steps up them: out of sight of the floor.
const VC3_UP_STAIRS: Vector3 = Vector3(0.0, 1.6, -3.4)
const FLT_EYE: float = 1.46 ## A guard's eyes above a spot; spots are 0.2 m above the floor.
const FLT_LIES: float = 0.2 ## A body lying there, the same way.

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


func quiet() -> QuietWay:
	return nodWorld.nodMission.nodQuiet


## Starts the quiet mission over and rides it down to the roof.
func _land(fltMost: float) -> bool:
	TowerMissionSettings.enmAsked = TowerMissionSettings.Way.QUIET
	nodWorld._to_start()
	if not await _wait_for(TowerMission.Stage.ARRIVING, 15.0):
		return false
	return await _wait_for(TowerMission.Stage.DOWN, fltMost)


func _wait_for(enmStage: TowerMission.Stage, fltMost: float) -> bool:
	for intI: int in range(ceili(fltMost * 60.0)):
		if nodWorld.nodMission != null and nodWorld.nodMission.enmStage == enmStage:
			return true
		await nodWorld.get_tree().physics_frame
	return false


func run() -> void:
	var intShots: Array[int] = [0]
	var cbShot: Callable = func(_vc3From: Vector3, _vc3To: Vector3, _nodBy: HitBody, _fltLoud: float) -> void: intShots[0] += 1
	if not _expect(await _land(80.0), "Quiet: the gunship sets you down by itself"):
		return
	nodWorld.nodCombat.flew.connect(cbShot)
	await _seconds(6.0)
	_expect(quiet() != null and mission().left_on(0) == 0 and mission().left_on(1) == mission().resSettings.arrQuietGuards[1], "Nobody on the roof, nobody comes up; %d on the first floor" % mission().left_on(1))
	await _go_to_floor(1)
	await _check_eyes()
	await _check_ears()
	_expect(intShots[0] == 0, "Not a shot until now")
	await _check_behind()
	nodWorld.nodCombat.flew.disconnect(cbShot)
	await _check_team()
	await _go_to_floor(2)
	await _check_camera()
	await _go_to_floor(3)
	await _check_radio()
	await _check_ghost()


# ---------------------------------------------------------------- setting up

func _place_you(vc3At: Vector3, vc3Look: Vector3) -> void:
	var vc3Way: Vector3 = vc3Look - vc3At
	nodWorld.nodPlayer.fltCamYaw = atan2(-vc3Way.x, -vc3Way.z)
	nodWorld.nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3At))


## A few steps up the stairs you came by: on this floor still, but out of the guards' sight.
func _hide() -> void:
	_place_you(_up_stairs(mission().intHere), nodWorld.nodTower.global_position)


func _up_stairs(intLevel: int) -> Vector3:
	return nodWorld.nodTower.to_global(nodWorld.nodTower.to_local(nodWorld.nodTower.stairs_foot(intLevel - 1)) + VC3_UP_STAIRS)


## You at the foot of the stairs to a floor, its own guards gone; the team waits up there.
func _go_to_floor(intLevel: int) -> void:
	nodWorld.nodSquad.order(Squad.Order.HOLD, nodWorld.nodPlayer.nodWalker.global_position)
	for intI: int in range(maxi(mission().intHere + 1, 1), intLevel + 1):
		_place_you(nodWorld.nodTower.stairs_foot(intI - 1), nodWorld.nodTower.global_position)
		await _seconds(0.4)
	_clear_floor()
	await _seconds(0.3)


func _clear_floor() -> void:
	for nodGuard: CorpGuard in mission().dicGuards.get(mission().intHere, []):
		nodGuard.queue_free()
	mission().dicGuards[mission().intHere] = []


## One guard, standing still, looking at a spot. Your team is left out of it.
func _guard(vc3At: Vector3, vc3Look: Vector3) -> CorpGuard:
	var nodGuard: CorpGuard = CorpGuard.new()
	nodGuard.setup_guard(nodWorld.nodTower, mission().intHere, nodWorld.nodFight, nodWorld.nodNav)
	mission().add_child(nodGuard)
	var vc3Way: Vector3 = vc3Look - vc3At
	nodGuard.put_at(vc3At, atan2(-vc3Way.x, -vc3Way.z))
	quiet().mind(nodGuard)
	nodGuard.arrRound = [vc3At]
	nodGuard.fltIdle = 1000.0
	mission().dicGuards[mission().intHere].append(nodGuard)
	return nodGuard


## Two free spots so far from each other with nothing between, both to be walked to. bolBlind: neither with a view of where _hide() puts you.
func _pair(fltFar: float, bolBlind: bool = false) -> Array[Vector3]:
	for intI: int in range(4000):
		var vc3A: Vector3 = nodWorld.nodTower.random_spot(mission().intHere)
		if vc3A == Vector3.INF:
			continue
		var vc3B: Vector3 = nodWorld.nodNav.nearest(vc3A + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * fltFar)
		if absf(vc3A.distance_to(vc3B) - fltFar) > 0.3 or absf(vc3A.y - vc3B.y) > 0.2:
			continue
		if bolBlind and (_sees_stairs(vc3A) or _sees_stairs(vc3B)):
			continue
		if not nodWorld.nodFight.is_clear(vc3A + Vector3.UP * FLT_EYE, vc3B + Vector3.UP * FLT_LIES): # Something low, that would hide a body.
			continue
		if nodWorld.nodFight.is_clear(vc3A + Vector3.UP * 0.7, vc3B + Vector3.UP * 0.7) and nodWorld.nodFight.is_clear(vc3A + Vector3.UP * 1.6, vc3B + Vector3.UP * 1.6):
			return [vc3A, vc3B]
	_expect(false, "Two spots %.0f m apart" % fltFar)
	return [nodWorld.nodTower.stairs_foot(0), nodWorld.nodTower.stairs_foot(0) + Vector3.RIGHT]


func _sees_stairs(vc3At: Vector3) -> bool:
	for fltHigh: float in [0.6, 1.2, 1.7] as Array[float]:
		if nodWorld.nodFight.is_clear(vc3At + Vector3.UP * FLT_EYE, _up_stairs(mission().intHere) + Vector3.UP * fltHigh):
			return true
	return false


func _until(cbTrue: Callable, fltMost: float) -> float:
	var fltTook: float = 0.0
	while not bool(cbTrue.call()) and fltTook < fltMost:
		await nodWorld.get_tree().physics_frame
		fltTook += 1.0 / 60.0
	return fltTook


func _crouch(bolLow: bool) -> void:
	if bolLow:
		Input.action_press("drow_duck")
	else:
		Input.action_release("drow_duck")
	await _seconds(0.3)


# ---------------------------------------------------------------- the parts

func _check_eyes() -> void:
	var arrTook: Array[float] = []
	for bolLow: bool in [false, true] as Array[bool]:
		var arrAt: Array[Vector3] = _pair(7.0)
		await _crouch(bolLow)
		_place_you(arrAt[0], arrAt[1])
		var nodGuard: CorpGuard = _guard(arrAt[1], arrAt[0])
		var arrWondered: Array[bool] = [false]
		nodGuard.wondered.connect(func() -> void: arrWondered[0] = nodGuard.bolSaw)
		arrTook.append(await _until(func() -> bool: return nodGuard.bolAlert, 15.0))
		_expect(nodGuard.bolAlert and arrWondered[0], "Seen at 7 m%s: it saw something, and knows after %.1f s" % [", crouched" if bolLow else "", arrTook[-1]])
		_clear_floor()
	_expect(arrTook[1] > arrTook[0] * 1.3, "Crouched it takes longer")
	await _crouch(false)
	var arrBehind: Array[Vector3] = _pair(9.0)
	_place_you(arrBehind[0], arrBehind[1])
	var nodAway: CorpGuard = _guard(arrBehind[1], arrBehind[1] * 2.0 - arrBehind[0])
	await _seconds(6.0)
	_expect(nodAway.is_unaware() and nodAway.fltNotice <= 0.0, "Behind its back, standing still, it notices nothing")
	_clear_floor()


func _check_ears() -> void:
	var arrAt: Array[Vector3] = _pair(7.0, true)
	_place_you(arrAt[0], arrAt[1])
	var nodGuard: CorpGuard = _guard(arrAt[1], arrAt[1] * 2.0 - arrAt[0])
	var nodYou: WalkController = nodWorld.nodPlayer.nodWalker
	# What it hears, at each speed: as if you moved, from where you stand.
	nodYou.set_physics_process(false)
	var arrHeard: Array[bool] = []
	for fltSpeed: float in [nodWorld.nodPlayer.objPace.run_speed(), nodWorld.nodPlayer.objPace.walk_speed()] as Array[float]:
		nodYou.fltSpeed = fltSpeed
		arrHeard.append(nodGuard.is_heard())
	_expect(arrHeard[0] and not arrHeard[1], "At 7 m it hears you run, not walk")
	_check_walls(nodGuard, arrAt)
	nodYou.fltSpeed = nodWorld.nodPlayer.objPace.run_speed()
	await _until(func() -> bool: return nodGuard.vc3Odd != Vector3.INF, 3.0)
	nodYou.fltSpeed = 0.0
	_expect(nodGuard.is_unaware() and nodGuard.vc3Odd.distance_to(arrAt[0]) < 0.5, "It wonders about the noise")
	_expect(quiet().mood() == QuietWay.Mood.WONDERS and not quiet().is_glimpsed(), "The screen says that it heard you")
	_hide() # Off before it comes.
	nodYou.set_physics_process(true)
	await _until(func() -> bool: return nodGuard.global_position.distance_to(arrAt[0]) < 2.0, 12.0)
	_expect(nodGuard.global_position.distance_to(arrAt[0]) < 2.0, "It goes to see")
	await _until(func() -> bool: return nodGuard.vc3Odd == Vector3.INF, 10.0)
	_expect(nodGuard.vc3Odd == Vector3.INF and nodGuard.is_unaware(), "And lets it be")
	_clear_floor()


## Steps through a wall, and round one. nodGuard at arrAt[1], 7 m from you at arrAt[0] with nothing between.
func _check_walls(nodGuard: CorpGuard, arrAt: Array[Vector3]) -> void:
	var nodFight: Fight = nodWorld.nodFight
	var fltRun: float = quiet().resQuiet.fltHearsRun
	var nodWall: StaticBody3D = _wall(arrAt[0].lerp(arrAt[1], 0.8), arrAt[1])
	_expect(not nodFight.hears_steps(arrAt[1], arrAt[0], fltRun) and not nodGuard.is_heard(), "Not with a wall between, or a shut door")
	var vc3Near: Vector3 = arrAt[1].lerp(arrAt[0], 3.0 / arrAt[0].distance_to(arrAt[1]))
	_expect(nodFight.hears_steps(arrAt[1], vc3Near, fltRun) and not nodFight.hears_steps(arrAt[1], vc3Near, quiet().resQuiet.fltHearsWalk), "From 3 m it hears you run through it, not walk")
	nodWall.free()
	for intI: int in range(4000):
		var vc3A: Vector3 = nodWorld.nodTower.random_spot(mission().intHere)
		var vc3B: Vector3 = nodWorld.nodTower.random_spot(mission().intHere, vc3A, 8.0) if vc3A != Vector3.INF else Vector3.INF
		if vc3B != Vector3.INF and vc3A.distance_to(vc3B) > fltRun * 0.5 and nodWorld.nodNav.walk(vc3A, vc3B, fltRun) < INF and not nodFight.is_clear(vc3A + Vector3.UP * Fight.FLT_EARS, vc3B + Vector3.UP * Fight.FLT_EARS):
			_expect(nodFight.hears_steps(vc3A, vc3B, fltRun), "Round a corner, %.1f m off, it hears you as ever" % vc3A.distance_to(vc3B))
			return
	_expect(false, "There is a corner to be heard round")


## Something solid across the whole floor there, for whoever looks at vc3Look. Free it again.
func _wall(vc3At: Vector3, vc3Look: Vector3) -> StaticBody3D:
	var shpWall: BoxShape3D = BoxShape3D.new()
	shpWall.size = Vector3(60.0, 6.0, 0.1)
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpWall
	var nodWall: StaticBody3D = StaticBody3D.new()
	nodWall.add_child(nodShape)
	mission().add_child(nodWall)
	nodWall.look_at_from_position(vc3At, Vector3(vc3Look.x, vc3At.y, vc3Look.z))
	nodWall.force_update_transform()
	return nodWall


func _check_behind() -> void:
	var arrAt: Array[Vector3] = _pair(1.3)
	var nodGuard: CorpGuard = _guard(arrAt[1], arrAt[0])
	_place_you(arrAt[0], arrAt[1])
	_expect(quiet().in_reach() == null, "Nobody is taken down from the front")
	_clear_floor()
	nodGuard = _guard(arrAt[1], arrAt[1] * 2.0 - arrAt[0])
	var arrOther: Array[Vector3] = _pair(6.0, true)
	var nodOther: CorpGuard = _guard(arrOther[0], arrOther[0] * 2.0 - arrAt[1]) # Its back to them: it would see the other fall.
	_place_you(arrAt[0], arrAt[1])
	await _seconds(0.1)
	_expect(quiet().in_reach() == nodGuard, "From behind you can")
	Input.action_press("move_use")
	await _seconds(0.1)
	Input.action_release("move_use")
	await _seconds(1.5)
	_expect(nodGuard.nodBody.bolDown and not nodOther.bolAlert and quiet().intTaken == 1 and not quiet().bolAlarm, "It goes down and nobody hears")
	_expect(not nodWorld.nodSquad.bolLoose, "Nor does your team shoot")
	# Found by another.
	nodOther.put_at(arrOther[0], 0.0)
	nodGuard.global_position = arrOther[1]
	var vc3Way: Vector3 = arrOther[1] - arrOther[0]
	nodOther.put_at(arrOther[0], atan2(-vc3Way.x, -vc3Way.z))
	_hide()
	await _seconds(1.0)
	_expect(nodOther.bolAlert and nodOther.bolFoundBody, "Another finds it")
	_clear_floor()
	await _seconds(Squad.FLT_CALM + 3.0)


## Your team in plain sight doesn't give you away, and doesn't shoot first; told to attack, it does.
func _check_team() -> void:
	var arrAt: Array[Vector3] = _pair(8.0, true)
	var nodSquad: Squad = nodWorld.nodSquad
	_hide()
	nodSquad.order(Squad.Order.HOLD, arrAt[0])
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.put_at(arrAt[0], 0.0)
	var nodGuard: CorpGuard = _guard(arrAt[1], arrAt[0])
	await _seconds(5.0)
	_expect(not nodSquad.bolLoose and nodGuard.is_unaware() and not nodGuard.nodBody.bolDown, "Your team is not noticed, and holds its fire")
	nodGuard.nodBody.fltHealth = 30.0
	nodSquad.order(Squad.Order.ATTACK, arrAt[1])
	await _until(func() -> bool: return nodGuard.nodBody.bolDown, 45.0)
	_expect(nodGuard.nodBody.bolDown, "Told to attack, it does")
	_clear_floor()
	nodSquad.order(Squad.Order.HOLD, arrAt[0])
	await _seconds(Squad.FLT_CALM + 3.0)
	await _until(func() -> bool: return not quiet().bolAlarm, 8.0)
	_expect(not nodSquad.bolLoose, "Afterwards it holds its fire again")


## Where a camera sees you, in the middle of its sweep.
func _before(nodCamera: SecurityCamera) -> Vector3:
	for fltFar: float in [6.0, 5.0, 7.0, 4.0, 8.0] as Array[float]:
		for fltSide: float in [0.0, 1.5, -1.5, 3.0, -3.0] as Array[float]:
			var vc3Want: Vector3 = nodCamera.to_global(Vector3(fltSide, 0.0, -fltFar))
			vc3Want.y = nodWorld.nodTower.stairs_foot(mission().intHere - 1).y
			var vc3On: Vector3 = nodWorld.nodNav.nearest(vc3Want)
			if vc3On.distance_to(vc3Want) < 0.4 and nodWorld.nodFight.is_clear(nodCamera.global_position - nodCamera.global_basis.z * 0.5, vc3On + Vector3.UP * 1.2):
				return vc3On
	return Vector3.INF


func _check_camera() -> void:
	var nodCamera: SecurityCamera = null
	for nodOne: SecurityCamera in quiet().arrCameras:
		if nodOne.intLevel == mission().intHere:
			nodCamera = nodOne
	if not _expect(nodCamera != null and quiet().is_watched(), "This floor has a camera"):
		return
	var vc3Seen: Vector3 = _before(nodCamera)
	if not _expect(vc3Seen != Vector3.INF, "It has something to look at"):
		return
	nodCamera.fltClock = 0.0
	nodCamera.fltTurn = 0.0
	_place_you(vc3Seen, nodCamera.global_position)
	var fltTook: float = await _until(func() -> bool: return quiet().bolAlarm, 12.0)
	_expect(quiet().bolAlarm and fltTook > 1.0, "It sees you, and the alarm goes after %.1f s" % fltTook)
	_expect(mission().left_on(2) == quiet().resQuiet.intComes, "%d come up" % mission().left_on(2))
	await _seconds(0.3)
	_expect(mission().nodAlarm.playing, "It can be heard")
	for nodGuard: CorpGuard in mission().dicGuards[2]:
		nodCheck.call("_put_down", nodGuard.nodBody)
	# The switch.
	var vc3Switch: Vector3 = quiet().switch_now()
	_expect(nodWorld.nodNav.walk(nodWorld.nodTower.stairs_foot(1), vc3Switch, 90.0) < INF, "You can walk to the switch")
	_place_you(vc3Switch, nodWorld.nodTower.to_global(nodWorld.nodTower.to_local(vc3Switch) + Vector3(0.0, 0.0, 2.0)))
	await _seconds(0.2)
	var nodScreen: UseScreen = mission().dicSwitches[2]
	_expect(nodScreen.enmLook == UseScreen.Look.READY, "Its screen says the cameras are on")
	Input.action_press("move_use")
	await _seconds(quiet().resQuiet.fltShuts * 0.5)
	_expect(nodScreen.enmLook == UseScreen.Look.BUSY and nodScreen.fltShare > 0.2, "And how far you are: %s" % nodScreen.nodWords.text.replace("\n", " "))
	await _seconds(quiet().resQuiet.fltShuts * 0.5 + 0.3)
	Input.action_release("move_use")
	_expect(not nodCamera.bolOn and not quiet().is_watched(), "The switch turns it off")
	await _seconds(0.6)
	_expect(nodScreen.nodWords.text == "CAMERAS OFF" and mission().strNote == "Cameras off" and nodCamera.nodHead.rotation.x < -1.0, "The screen says so, so does yours, and the camera's head drops")
	await _seconds(3.5)
	_expect(nodScreen.enmLook == UseScreen.Look.SPENT and nodScreen.nodWords.text == "", "Then the screen is dark")
	await _until(func() -> bool: return not quiet().bolAlarm, 12.0)
	_expect(not quiet().bolAlarm and not mission().nodAlarm.playing, "With nobody left who knows, the alarm stops")
	_place_you(vc3Seen, nodCamera.global_position)
	await _seconds(4.0)
	_expect(not quiet().bolAlarm and not nodWorld.nodPlayer.bolRooted, "Off, it sees nothing")


## A guard who knows raises the alarm, if you leave it the time; lost, they calm down.
func _check_radio() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	_place_you(arrAt[0], arrAt[1])
	var nodGuard: CorpGuard = _guard(arrAt[1], arrAt[0])
	nodGuard.nodBody.fltLeast = 1.0
	await _until(func() -> bool: return nodGuard.bolAlert, 10.0)
	_expect(quiet().mood() == QuietWay.Mood.KNOWN, "It knows, but the alarm is not on yet")
	nodCheck.call("_put_down", nodGuard.nodBody)
	await _seconds(quiet().resQuiet.fltRadio + 2.0)
	_expect(not quiet().bolAlarm, "Taken out in time, it tells nobody")
	_clear_floor()
	arrAt = _pair(9.0)
	_place_you(arrAt[0], arrAt[1])
	nodGuard = _guard(arrAt[1], arrAt[0])
	await _until(func() -> bool: return nodGuard.bolAlert, 10.0)
	var fltTook: float = await _until(func() -> bool: return quiet().bolAlarm, 20.0)
	_expect(quiet().bolAlarm and fltTook > quiet().resQuiet.fltRadio - 1.0, "Left alone, it raises the alarm after %.1f s" % fltTook)
	# Out of their sight, on the floor above: in the end they let it go.
	_place_you(nodWorld.nodTower.stairs_top(1), nodWorld.nodTower.global_position)
	var arrThree: Array = mission().dicGuards[3].duplicate()
	fltTook = await _until(func() -> bool: return arrThree.all(func(nodOne: CorpGuard) -> bool: return nodOne.is_unaware() or nodOne.nodBody.bolDown), 90.0) # One may come after you, and be shot.
	_expect(fltTook < 89.0 and arrThree.any(func(nodOne: CorpGuard) -> bool: return nodOne.is_unaware()) and not quiet().bolAlarm, "They lost you: calm again after %.0f s" % fltTook)
	await _seconds(0.5)


## All the way, with nobody ever knowing: past the guards (who are put out of the way), the cameras switched off, the data, the lift, and home.
func _check_ghost() -> void:
	if not _expect(await _land(80.0), "Quiet, once more: on the roof"):
		return
	var nodTower: Tower = nodWorld.nodTower
	for intLevel: int in range(1, mission().resSettings.intFloors + 1):
		_place_you(nodTower.stairs_foot(intLevel - 1), nodTower.global_position)
		await _seconds(0.3)
		_clear_floor()
		if quiet().is_watched():
			_place_you(quiet().switch_now(), nodTower.global_position)
			await _seconds(0.2)
			Input.action_press("move_use")
			await _seconds(quiet().resQuiet.fltShuts + 0.3)
			Input.action_release("move_use")
		_expect(mission().intHere == intLevel and not quiet().is_watched(), "On floor %d, no camera on" % intLevel)
	_place_you(nodTower.goal(), nodTower.goal() + Vector3.FORWARD)
	await _seconds(0.3)
	Input.action_press("move_use")
	await _seconds(mission().resSettings.fltTakes + 0.5)
	Input.action_release("move_use")
	_expect(mission().enmStage == TowerMission.Stage.LIFT, "You have the data")
	await _seconds(TowerMission.FLT_CHASE_AFTER + 1.0)
	_expect(not mission().bolChased and mission().left_on(mission().intHere) == 0 and not mission().nodAlarm.playing, "Nobody comes, no alarm")
	nodWorld.nodSquad.order(Squad.Order.CLOSE)
	nodCheck.set("bolQuietHome", true)
	await nodCheck.call("_play")
	_expect(quiet().intAlarms == 0 and not quiet().bolKnown and mission().intKilled == 0, "Nobody ever knew you were there")


# ---------------------------------------------------------------- how hard it is

## From stairs to stairs on each floor, with its own guards: how often they know, or the camera gives the alarm. Three ways: straight on, walking and
## crouched; and carefully: crouched, switching the camera off, waiting or going back while somebody would see you, taking down whoever is in reach.
func measure(intCareful: int) -> void:
	if not await _land(80.0):
		return
	var nodTower: Tower = nodWorld.nodTower
	nodWorld.nodSquad.order(Squad.Order.HOLD, nodWorld.nodPlayer.nodWalker.global_position)
	quiet().resQuiet.fltRadio = 1000.0
	for intLevel: int in range(1, mission().resSettings.intFloors):
		for strHow: String in ["walk", "crouch", "careful"] as Array[String]:
			var intTimes: int = intCareful if strHow == "careful" else 1
			var intKnew: int = 0
			var intCamera: int = 0
			var intSlow: int = 0
			var fltTook: float = 0.0
			quiet().intTaken = 0
			for intI: int in range(intTimes):
				_place_you(nodTower.stairs_foot(intLevel - 1), nodTower.global_position)
				await _seconds(0.2)
				_clear_floor()
				quiet().bolAlarm = false
				quiet().arrCame.assign([1, 2, 3, 4, 5])
				for nodCamera: SecurityCamera in quiet().arrCameras:
					nodCamera.fltNotice = 0.0
					nodCamera.bolOn = true
				mission()._fill(intLevel)
				await _crouch(strHow != "walk")
				var fltOne: float = await _cross(intLevel, strHow == "careful")
				intKnew += int(_is_known(intLevel) and not quiet().bolAlarm)
				intCamera += int(quiet().bolAlarm)
				intSlow += int(fltOne >= FLT_CROSSES)
				fltTook += fltOne
			print("[Measure] %-8s %-8s knew %d, camera %d, too slow %d of %d; %.0f s on average, %d taken down" % [nodTower.name_of(intLevel), strHow, intKnew, intCamera, intSlow, intTimes, fltTook / float(intTimes), quiet().intTaken])
	Input.action_release("drow_duck")


func _is_known(intLevel: int) -> bool:
	return mission().dicGuards[intLevel].any(func(nodOne: CorpGuard) -> bool: return nodOne.bolAlert and not nodOne.nodBody.bolDown)


## Seconds until you are at the stairs down, or known of.
func _cross(intLevel: int, bolCareful: bool) -> float:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	var fltTook: float = 0.0
	while fltTook < FLT_CROSSES and not _is_known(intLevel):
		await nodWorld.get_tree().physics_frame
		fltTook += 1.0 / 60.0
		var vc3Here: Vector3 = nodPlayer.nodWalker.global_position
		var bolSwitch: bool = bolCareful and quiet().is_watched()
		var vc3To: Vector3 = quiet().switch_now() if bolSwitch else nodWorld.nodTower.stairs_top(intLevel)
		if bolSwitch and quiet().is_at_switch():
			nodCheck.call("_let_go")
			Input.action_press("move_use")
			continue
		if vc3Here.distance_to(vc3To) < 1.5 and not bolSwitch:
			break
		Input.action_release("move_use")
		if bolCareful and quiet().in_reach() != null:
			Input.action_press("move_use")
			continue
		if bolCareful:
			var pckWay: PackedVector3Array = nodWorld.nodNav.path(vc3Here, vc3To)
			var vc3Next: Vector3 = vc3Here + (vc3Here.direction_to(pckWay[1]) * 1.2 if pckWay.size() > 1 else Vector3.ZERO)
			if _would_be_seen(intLevel, vc3Here):
				vc3To = _up_stairs(intLevel) # Back the way you came.
			elif _would_be_seen(intLevel, vc3Next):
				nodCheck.call("_let_go")
				continue
		nodCheck.call("_walk", nodPlayer, vc3To, false)
	nodCheck.call("_let_go")
	return fltTook


func _would_be_seen(intLevel: int, vc3At: Vector3) -> bool:
	for nodGuard: CorpGuard in mission().dicGuards[intLevel]:
		var vc3Off: Vector3 = vc3At + Vector3.UP * 0.8 - nodGuard.nodBody.eye()
		if nodGuard.is_unaware() and vc3Off.length() < quiet().resQuiet.fltSeesLow and nodWorld.nodFight.is_clear(nodGuard.nodBody.eye(), vc3At + Vector3.UP * 0.9) \
				and (-nodGuard.global_basis.z).angle_to(Vector3(vc3Off.x, 0.0, vc3Off.z)) < deg_to_rad(quiet().resQuiet.fltAside):
			return true
	return false
