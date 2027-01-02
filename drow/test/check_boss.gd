class_name CheckBoss
extends RefCounted
## The Chairman, for check_mission.gd ("boss" for this alone): you start on the floor above, it sleeps until you are in its hall, and each of its three steps works as it should: what hurts it
## and what doesn't, the sockets, whom it runs at, and a heavy standing fast. Then the gear, the way out, the choice, and starting again near it after losing. With "fight" a whole one is played instead.

var nodCheck: Node
var nodWorld: DrowWorld
var resBoss: BossSettings
var nodChairman: Chairman
## Played: for how long each step took, seconds.
var arrTook: Array[float] = [0.0, 0.0, 0.0]


func _init(nodNewCheck: Node, nodNewWorld: DrowWorld) -> void:
	nodCheck = nodNewCheck
	nodWorld = nodNewWorld


func _expect(bolRight: bool, strWhat: String) -> bool:
	return nodCheck.call("_expect", bolRight, strWhat)


func _seconds(fltLong: float) -> void:
	for intI: int in range(ceili(fltLong * 60.0)):
		await nodWorld.get_tree().physics_frame


## How long it took, seconds, or INF.
func _until(cbTrue: Callable, fltMost: float) -> float:
	for intI: int in range(ceili(fltMost * 60.0)):
		if cbTrue.call():
			return float(intI) / 60.0
		await nodWorld.get_tree().physics_frame
	return INF


func mission() -> TowerMission:
	return nodWorld.nodMission


func boss() -> BossFight:
	return mission().nodBoss


func you() -> HitBody:
	return nodWorld.nodPlayer.nodBody


func _place_you(vc3At: Vector3) -> void:
	nodWorld.nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, vc3At + Vector3.UP * 0.1))


func _hit(fltDamage: float, intShape: int, bolBehind: bool, bolBlast: bool = false, nodBy: HitBody = null) -> ShotHit:
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = fltDamage
	objHit.fltHeadTimes = 1.0
	objHit.intShape = intShape
	objHit.bolBlast = bolBlast
	objHit.nodBy = nodBy if nodBy != null else you()
	objHit.objStruck = nodChairman.nodBody
	objHit.vc3Way = nodChairman.global_basis.z * (-1.0 if bolBehind else 1.0)
	objHit.vc3At = nodChairman.to_global(nodChairman.vent_at(0) if bolBehind else Vector3(0.0, 1.5, -0.3))
	nodChairman.nodBody.take_hit(objHit)
	return objHit


func _still_team(bolStill: bool) -> void:
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		nodMate.set_physics_process(not bolStill)


## Down to the hall, and its guards gone.
func _go_in() -> bool:
	var intLevel: int = boss().level()
	if not _expect(await _until(func() -> bool: return boss().nodChairman != null, 20.0) < INF, "The Chairman is on the lowest floor"):
		return false
	nodChairman = boss().nodChairman
	_place_you(nodWorld.nodTower.stairs_foot(intLevel - 1))
	for intI: int in range(nodWorld.nodSquad.arrMates.size()):
		nodWorld.nodSquad.arrMates[intI].put_at(nodWorld.nodTower.stairs_foot(intLevel - 1) + Vector3(float(intI) * 0.8 - 0.8, 0.0, 0.0), 0.0)
	await _seconds(0.5)
	return true


func run() -> void:
	resBoss = mission().resSettings.resBoss
	var intLevel: int = boss().level()
	_expect(mission().intHere == intLevel - 1 and nodWorld.nodTower.level_of(you().global_position) == intLevel - 1, "You start on the floor above the hall")
	_expect(mission().left_on(intLevel - 1) == 0 and mission().nodRide.nodShip == null, "Nobody is there, and no gunship")
	_expect(nodWorld.nodNav.walk(you().global_position, nodWorld.nodTower.stairs_foot(intLevel - 1), 100.0) < INF, "The way down is open")
	if not await _go_in():
		return
	_expect(nodChairman.bolSleeps and mission().left_on(intLevel) == resBoss.intGuards + 1, "It sleeps, with %d guards about" % resBoss.intGuards)
	for nodGuard: CorpGuard in mission().dicGuards[intLevel]:
		if nodGuard != nodChairman:
			nodGuard.queue_free()
	mission().dicGuards[intLevel] = [nodChairman]
	_still_team(true)
	_place_you(nodWorld.nodTower.to_global(Vector3(signf((nodWorld.nodTower.objPlan as DungeonPlan).vc3Boss.x) * 8.0, nodWorld.nodTower.objPlan.height_of(intLevel), 3.0)))
	_expect(await _until(func() -> bool: return boss().is_on(), 2.0) < INF, "In the hall, you wake it: %s" % boss().strSays)
	if await _armoured():
		if await _open():
			if await _desperate():
				await _take_gear()
	nodCheck.call("_let_go")


func _armoured() -> bool:
	var nodBody: HitBody = nodChairman.nodBody
	var objHit: ShotHit = _hit(200.0, 0, false)
	_expect(nodBody.share() == 1.0 and objHit.enmResult == ShotHit.Result.PLATES, "Armoured, a shot does nothing")
	_hit(200.0, Chairman.INT_VENTS, true)
	_hit(200.0, 0, false, true)
	_expect(nodChairman.vent_share(0) == 1.0, "Nor does one on a shut vent, or an explosion")
	nodChairman.stun(5.0)
	_expect(nodChairman.fltStun == 0.0 and not nodBody.objHinders.put(Hindrance.Kind.SNARE, 0.6, 5.0) and not nodBody.objHinders.put(Hindrance.Kind.SLOW, 0.5, 5.0), "Foam, slow and stun do nothing")
	var fltWinds: float = await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.WINDS_UP, 30.0)
	_expect(fltWinds < INF and nodChairman.nodSight.visible, "It winds up, and a line shows where it points")
	_expect(await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.FIRES, 3.0) > 0.8, "You have a second before it fires")
	var fltLost: float = nodCheck.get("fltHurt")
	await _seconds(1.5)
	_expect(float(nodCheck.get("fltHurt")) > fltLost, "Standing there, you lose %.0f health in 1.5 s" % (float(nodCheck.get("fltHurt")) - fltLost))
	# Behind a pillar it can't touch you.
	var vc3Hides: Vector3 = _behind_something()
	if _expect(vc3Hides != Vector3.INF, "There is something to hide behind"):
		_place_you(vc3Hides)
		await _seconds(0.3)
		fltLost = nodCheck.get("fltHurt")
		await _seconds(1.0)
		_expect(nodChairman.enmDoes == Chairman.Does.FIRES and is_equal_approx(float(nodCheck.get("fltHurt")), fltLost), "And behind it nothing reaches you")
	if not _expect(await _until(nodChairman.are_vents_open, 6.0) < INF, "Then it has to cool: the vents are open"):
		return false
	await _seconds(0.5)
	_hit(100.0, Chairman.INT_VENTS, false)
	_expect(nodChairman.vent_share(0) == 1.0, "From in front you don't hit them")
	_hit(100.0, Chairman.INT_VENTS, true)
	_expect(is_equal_approx(nodChairman.vent_share(0), 1.0 - 100.0 / resBoss.fltVent), "From behind you do")
	_hit(100.0, 0, false, true)
	_expect(nodChairman.vent_share(1) < 1.0, "Fire gets in from any side")
	# A real shot, from behind.
	var vc3Vent: Vector3 = nodChairman.to_global(nodChairman.vent_at(1))
	var vc3From: Vector3 = vc3Vent + nodChairman.global_basis.z * 2.0
	var fltWas: float = nodChairman.vent_share(1)
	var arrSkip: Array[RID] = []
	nodWorld.nodCombat.shoot(vc3From, (vc3Vent - vc3From).normalized(), vc3From, nodWorld.nodPlayer.nodRifle.resSettings, arrSkip, Combat.INT_SHOT_MASK, you())
	_expect(nodChairman.vent_share(1) < fltWas, "A bullet finds the vent")
	_hit(resBoss.fltVent, Chairman.INT_VENTS, true)
	await _seconds(0.1)
	_expect(nodChairman.enmStep == Chairman.Step.ARMOURED, "One vent broken is not enough")
	_hit(resBoss.fltVent, Chairman.INT_VENTS + 1, true)
	await _seconds(0.1)
	return _expect(nodChairman.enmStep == Chairman.Step.OPEN and nodChairman.nodBody.share() == 1.0, "Both broken, it is open")


## A spot where it can't see you from where it stands, not far from you.
func _behind_something() -> Vector3:
	for intI: int in range(200):
		var vc3At: Vector3 = nodWorld.nodTower.random_spot(boss().level(), you().global_position, 12.0)
		var bolHid: bool = vc3At != Vector3.INF
		for fltX: float in [-0.5, 0.0, 0.5] as Array[float]:
			for fltY: float in [0.4, 1.7] as Array[float]:
				bolHid = bolHid and not nodWorld.nodFight.is_clear(nodChairman._gun_at(), vc3At + Vector3(fltX, fltY, fltX))
		if bolHid and nodChairman.global_position.distance_to(vc3At) > 5.0:
			return vc3At
	return Vector3.INF


func _open() -> bool:
	var nodBody: HitBody = nodChairman.nodBody
	await _until(func() -> bool: return nodChairman.enmDoes != Chairman.Does.STAGGERS, 5.0)
	nodChairman.fltSinceStun = 100.0
	nodChairman.stun(4.0)
	_expect(is_equal_approx(nodChairman.fltStun, 4.0 * (1.0 - resBoss.fltResists)), "Open, a stun holds it for %.1f s of 4" % nodChairman.fltStun)
	_expect(nodBody.objHinders.put(Hindrance.Kind.SNARE, 0.6, 1.0) and nodBody.objHinders.legs() > 0.6, "Foam slows it, half as much: %.2f" % nodBody.objHinders.legs())
	_expect(not nodBody.objHinders.jam(0.5, 1.0), "The brain jammer never does anything")
	var fltWas: float = nodBody.fltHealth
	_hit(nodBody.fltMost * 0.3, 0, false)
	_expect(nodBody.fltHealth < fltWas, "And it can be hurt")
	for intI: int in range(2):
		nodChairman.fltSinceSocket = 100.0
		if not _expect(await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.CHARGES, 30.0) < INF, "It goes to a socket"):
			return false
		var nodSocket: WallSocket = nodChairman.nodSocket
		fltWas = nodBody.fltHealth
		await _seconds(1.0)
		_expect(nodBody.fltHealth > fltWas + resBoss.fltChargeHeals * 0.8, "There it mends: %.0f more in a second" % (nodBody.fltHealth - fltWas))
		if intI == 0:
			nodChairman.fltSinceStun = 100.0
			nodChairman.stun(2.0)
		else:
			var objShot: ShotHit = ShotHit.new()
			objShot.fltDamage = resBoss.fltSocketHealth + 1.0
			nodSocket.take_hit(objShot)
			await _seconds(0.1)
		_expect(nodChairman.enmDoes != Chairman.Does.CHARGES and not nodSocket.bolLive, "A stun breaks it off" if intI == 0 else "So does shooting the socket")
	_hit(nodBody.fltMost * 2.0, 0, false)
	await _seconds(0.1)
	return _expect(not nodBody.bolDown and nodChairman.enmStep == Chairman.Step.DESPERATE and not nodChairman.nodPerson.nodRifle.visible, "However hard you hit it, it has its last step: without the gun")


func _desperate() -> bool:
	var nodMate: TeamMate = nodWorld.nodSquad.arrMates[0]
	var nodHeavy: TeamMate = nodWorld.nodSquad.arrMates[1]
	var vc3Side: Vector3 = nodChairman.global_basis.x
	for intI: int in range(2):
		var nodOne: TeamMate = [nodMate, nodHeavy][intI]
		nodOne.nodBody.fltLeast = 1.0
		nodOne.put_at(nodWorld.nodTower.random_spot(boss().level(), nodChairman.global_position + vc3Side * (6.0 if intI == 0 else -6.0), 5.0), 0.0)
	nodChairman.nodBody.fltHealth = nodChairman.nodBody.fltMost * 0.35
	nodChairman.dicHurt[nodMate.nodBody] = 9999.0
	var fltMate: float = nodMate.nodBody.fltHealth
	_expect(await _until(func() -> bool: return nodChairman.enmDoes == Chairman.Does.RAISES, 15.0) < INF and nodChairman.nodPrey == nodMate.nodBody, "It runs at whoever hurt it most")
	var fltTook: float = await _until(func() -> bool: return nodMate.nodBody.fltHealth < fltMate, 3.0)
	_expect(fltTook > resBoss.fltRaises * 0.8 and fltTook < INF, "And strikes, %.1f s after the arm goes up: %.0f" % [fltTook, fltMate - nodMate.nodBody.fltHealth])
	nodHeavy.nodBody.fltFeels = 0.35
	nodWorld.nodSquad.nodAbilities.set_physics_process(false)
	nodWorld.nodSquad.nodAbilities.set_process(false)
	nodHeavy.put_at(nodChairman.global_position - nodChairman.global_basis.z * 4.0, 0.0)
	nodHeavy.nodBody.fltFeels = 0.35
	fltMate = nodHeavy.nodBody.fltHealth
	_expect(await _until(func() -> bool: return nodHeavy.nodBody.fltHealth < fltMate, 12.0) < INF, "A heavy standing fast draws it, and loses only %.0f" % (fltMate - nodHeavy.nodBody.fltHealth))
	await _seconds(0.2)
	_expect(nodChairman.enmDoes == Chairman.Does.RESTS and await _until(func() -> bool: return nodChairman.enmDoes != Chairman.Does.RESTS, 5.0) > resBoss.fltRestsHeld * 0.7, "And gives you time")
	nodHeavy.nodBody.fltFeels = 1.0
	nodWorld.nodSquad.nodAbilities.set_physics_process(true)
	nodWorld.nodSquad.nodAbilities.set_process(true)
	for nodOne: TeamMate in [nodMate, nodHeavy] as Array[TeamMate]:
		nodOne.nodBody.fltLeast = 0.0
	_expect(not mission().is_at_goal(), "Its gear isn't yours yet")
	_hit(nodChairman.nodBody.fltMost, 0, false)
	await _seconds(0.1)
	return _expect(boss().is_beaten() and mission().left_on(boss().level()) == 0, "Then it is down: %s" % boss().strSays)


## The gear, the lift, the gunship, the choice.
func _take_gear() -> void:
	BossSpoils.choose(BossSpoils.Choice.NONE)
	await _seconds(1.5)
	_still_team(false)
	_place_you(nodChairman.global_position + Vector3.RIGHT * 0.9)
	await _seconds(0.3)
	Input.action_press("move_use")
	var bolTook: bool = await _until(func() -> bool: return mission().enmStage == TowerMission.Stage.LIFT, 8.0) < INF
	Input.action_release("move_use")
	if not _expect(bolTook, "You take its gear, and the lift is unlocked"):
		return
	_expect(BossFight.bolReached, "Until you are out, you would start again near it")
	await _ride_home()


func _ride_home() -> void:
	var intFrom: int = nodCheck.get("intTicks")
	nodCheck.set("fltStuck", 0.0)
	while not mission().is_over() and not boss().bolChoosing and int(nodCheck.get("intTicks")) - intFrom < 60 * 240 and float(nodCheck.get("fltStuck")) < 25.0:
		await nodWorld.get_tree().physics_frame
		nodCheck.call("_play_tick", mission())
	nodCheck.call("_let_go")
	if not _expect(boss().bolChoosing, "On the way out you are asked what becomes of it"):
		return
	await _seconds(mission().resSettings.fltLeaves + 1.0)
	_expect(not mission().is_over(), "And it waits for you")
	(nodWorld.nodView.get_node("Boss") as BossView)._pick(BossSpoils.Choice.KEPT)
	_expect(await _until(func() -> bool: return mission().enmStage == TowerMission.Stage.WON, 3.0) < INF and not BossFight.bolReached, "Then you have won")
	await _again()


func _again() -> void:
	nodWorld._to_start()
	if not _expect(await _until(func() -> bool: return mission() != null and mission().enmStage == TowerMission.Stage.DOWN, 20.0) < INF, "Another go"):
		return
	await _seconds(0.5)
	_expect(nodWorld.nodPlayer.nodRifle.arrGuns.any(func(objGun: Rifle.Gun) -> bool: return objGun.strKey == BossSpoils.STR_GUN), "You carry its gun now")
	BossSpoils.choose(BossSpoils.Choice.GIVEN)
	nodWorld._to_start()
	await _until(func() -> bool: return mission() != null and mission().enmStage == TowerMission.Stage.DOWN, 20.0)
	await _seconds(0.5)
	_expect(nodWorld.nodPlayer.nodRifle.arrGuns.size() == Rifle.INT_CARRIES, "Given away, you don't")
	# From the roof it is the usual way in; once you have been in the hall, no longer.
	var resSettings: TowerMissionSettings = mission().resSettings
	resSettings.bolNearBoss = false
	BossFight.bolReached = false
	nodWorld._to_start()
	_expect(await _until(func() -> bool: return mission() != null and mission().enmStage == TowerMission.Stage.ARRIVING, 30.0) < INF, "As the end of a raid, you come in on the gunship")
	BossFight.bolReached = true
	mission()._end(false)
	_expect(BossFight.bolReached, "Lost")
	nodWorld._to_start()
	_expect(await _until(func() -> bool: return mission() != null and mission().enmStage == TowerMission.Stage.DOWN, 20.0) < INF and mission().intHere == boss().level() - 1, "And you start on the floor above the Chairman")
	resSettings.bolNearBoss = true
	BossFight.bolReached = false


# ---------------------------------------------------------------- a fight, played

## You go round it, and hit the vents when they are open; the team does what it does. You can't go down here: it says what you would have lost.
func play() -> void:
	resBoss = mission().resSettings.resBoss
	if not await _go_in():
		return
	_still_team(false)
	arrTook = [0.0, 0.0, 0.0]
	nodCheck.set("fltHurt", 0.0)
	var arrDown: Array[bool] = [false, false, false]
	var intDowns: int = 0
	var intSockets: int = 0
	var bolWasThere: bool = false
	var intLost: int = 0
	var intSpent: int = 0
	while not boss().is_beaten() and intSpent < 60 * 300 and not mission().is_over():
		await nodWorld.get_tree().physics_frame
		intSpent += 1
		if not nodChairman.bolSleeps:
			arrTook[nodChairman.enmStep] += 1.0 / 60.0
		if intSpent % 900 == 0:
			print("[Check]   %d s: %s, %s, %.0f%%, vents %.0f%% %.0f%%, at %s" % [floori(float(intSpent) / 60.0), Chairman.Step.keys()[nodChairman.enmStep], Chairman.Does.keys()[nodChairman.enmDoes], nodChairman.nodBody.share() * 100.0,
				nodChairman.vent_share(0) * 100.0, nodChairman.vent_share(1) * 100.0, nodWorld.nodTower.to_local(nodChairman.global_position).snappedf(0.1)])
		for intI: int in range(3):
			var bolDown: bool = nodWorld.nodSquad.arrMates[intI].nodBody.bolDown
			intDowns += int(bolDown and not arrDown[intI])
			arrDown[intI] = bolDown
		var bolThere: bool = nodChairman.enmDoes == Chairman.Does.CHARGES
		intSockets += int(bolThere and not bolWasThere)
		bolWasThere = bolThere
		intLost += int(nodChairman.enmDoes == Chairman.Does.TO_SOCKET)
		_play_tick()
	nodCheck.call("_let_go")
	_expect(boss().is_beaten(), "A whole fight, played: %.0f s armoured, %.0f s open, %.0f s desperate; a mate down %d times, you lost %.0f health, %d times at a socket" % [arrTook[0], arrTook[1], arrTook[2], intDowns, float(nodCheck.get("fltHurt")), intSockets])


func _play_tick() -> void:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	var vc3Here: Vector3 = nodPlayer.nodWalker.global_position
	if nodPlayer.nodBody.bolDown:
		return
	if nodChairman.bolSleeps or nodChairman.enmStep != Chairman.Step.ARMOURED:
		if not nodCheck.call("_shoot", nodPlayer):
			Input.action_release("drow_fire")
			nodCheck.call("_walk", nodPlayer, nodChairman.global_position, false)
		return
	var vc3Back: Vector3 = nodChairman.global_basis.z
	var bolBehind: bool = (vc3Here - nodChairman.global_position).normalized().dot(vc3Back) > 0.45
	if nodChairman.are_vents_open() and bolBehind and nodWorld.nodFight.can_see(nodPlayer.nodCamera.global_position, nodChairman.nodBody):
		nodCheck.call("_let_go_of_walking")
		nodCheck.call("look_at", nodChairman.to_global(nodChairman.vent_at(0 if nodChairman.vent_share(0) > 0.0 else 1)))
		Input.action_press("drow_fire")
		return
	Input.action_release("drow_fire")
	# Round to its back, wide of its gun.
	var fltFar: float = 7.0
	var fltSide: float = signf((vc3Here - nodChairman.global_position).dot(nodChairman.global_basis.x) + 0.01)
	var vc3To: Vector3 = nodChairman.global_position + (vc3Back * (0.8 if bolBehind or nodChairman.are_vents_open() else 0.1) + nodChairman.global_basis.x * fltSide * 0.6).normalized() * fltFar
	vc3To = NavigationServer3D.map_get_closest_point(nodWorld.get_world_3d().navigation_map, vc3To)
	Input.action_press("move_fast")
	nodCheck.call("_walk", nodPlayer, vc3To, false)
