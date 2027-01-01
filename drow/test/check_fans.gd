class_name CheckFans
extends CheckWeapons
## The big fans in the wide building's walls (TowerFan), for check_mission.gd ("fans" for this alone): gas spreads down their wind and not against it, and stays out of the air in
## front of them; the button stops one and starts it again; bullets break it.


func run() -> void:
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	# Another building until there is one with two or more.
	for intTry: int in range(8):
		if not _expect(await _land(90.0), "Fans: on the roof"):
			return
		if _floors().size() > 1:
			break
		mission().resSettings.intSeed += 1
	var bolBlown: bool = false
	for intLevel: int in _floors():
		await _go_to_floor(intLevel)
		for nodFan: TowerFan in _fans_on(intLevel):
			bolBlown = await _check_fan(nodFan) or bolBlown
	_expect(bolBlown, "One of them had gas enough in its wind to tell")


func _floors() -> Array[int]:
	var arrOut: Array[int] = []
	for intLevel: int in range(1, nodWorld.nodTower.objPlan.arrLevels.size()):
		if not nodWorld.nodTower.objPlan.arrLevels[intLevel].arrFans.is_empty():
			arrOut.append(intLevel)
	return arrOut


func _fans_on(intLevel: int) -> Array[TowerFan]:
	var arrOut: Array[TowerFan] = []
	for nodOne: Node in nodWorld.get_tree().get_nodes_in_group(TowerFan.STR_GROUP):
		if nodWorld.nodTower.objPlan.arrLevels[intLevel].arrFans.has((nodOne as TowerFan).objFan):
			arrOut.append(nodOne as TowerFan)
	return arrOut


## On the floor before it, so many metres off.
func _ahead(nodFan: TowerFan, fltFar: float, fltHigh: float = 0.1) -> Vector3:
	return nodFan.to_global(Vector3(0.0, fltHigh - WidePlan.FLT_FAN_HIGH, fltFar))


## Of the spots before it from so far to so far that are open, the share that is in tear gas.
func _gassed(nodFan: TowerFan, fltFrom: float, fltTo: float) -> float:
	var intAll: int = 0
	var intIn: int = 0
	var fltFar: float = fltFrom
	while fltFar <= fltTo:
		intAll += 1
		intIn += int(nodGrenades.is_in_tear_gas(_ahead(nodFan, fltFar, WidePlan.FLT_FAN_HIGH)))
		fltFar += 0.25
	return float(intIn) / float(intAll)


## Until it has spread for a while: working that out on another thread takes longer the quicker the check runs.
func _let_out() -> void:
	await _until(func() -> bool: return nodGrenades.dicClouds[Grenades.Kind.TEAR].any(func(nodCloud: GasCloud) -> bool:
		return nodCloud._objReleaseArray.any(func(objRelease: WebGasField.Release) -> bool: return objRelease.bolSpreadDone)), 20.0)
	await _seconds(3.5)


## True: there was room to see which way it blows the gas.
func _check_fan(nodFan: TowerFan) -> bool:
	var strWhere: String = "Floor %d, z %.0f" % [mission().intHere, nodFan.objFan.vc3At.z]
	_place_you(_ahead(nodFan, 1.1), nodFan.global_position)
	await _seconds(0.3)
	_expect(nodFan.nodButton.in_reach(nodWorld.nodPlayer) and nodWorld.nodNav.nearest(_ahead(nodFan, 1.0)).distance_to(_ahead(nodFan, 1.0)) < 0.7, "%s: you can get to the fan's button" % strWhere)
	_expect(nodFan.is_running() and TowerFan.wind_at(nodFan, _ahead(nodFan, 2.5)) != Vector3.ZERO, "It blows")
	var bolRoom: bool = nodFan.blows_on(_ahead(nodFan, 9.0))
	if bolRoom:
		_lay(Grenades.Kind.TEAR, _ahead(nodFan, 5.5))
		await _let_out()
		var fltWith: float = _gassed(nodFan, 7.0, 9.0)
		var fltAgainst: float = _gassed(nodFan, 0.5, 4.0)
		_expect(fltWith > 0.7 and fltAgainst < 0.1, "Gas from 5.5 m before it: %.0f%% of the air down the wind, %.0f%% of that before the fan" % [fltWith * 100.0, fltAgainst * 100.0])
	# The button, as held by you.
	Input.action_press("move_use")
	await _seconds(1.3)
	Input.action_release("move_use")
	await _seconds(TowerFan.FLT_RUNS_UP)
	_expect(not nodFan.is_running() and nodFan.fltSpeed <= 0.0 and TowerFan.wind_at(nodFan, _ahead(nodFan, 2.5)) == Vector3.ZERO, "Held, the button stops it")
	nodGrenades.refill()
	_lay(Grenades.Kind.TEAR, _ahead(nodFan, 2.5))
	await _let_out()
	_expect(_gassed(nodFan, 0.5, 2.5) > 0.9, "Now gas stays before it")
	Input.action_press("move_use")
	await _seconds(1.3)
	Input.action_release("move_use")
	await _seconds(TowerFan.FLT_RUNS_UP)
	_expect(nodFan.is_running() and _gassed(nodFan, 0.5, 2.5) < 0.1, "Started again, it clears the air before it")
	var intShots: int = 0
	while not nodFan.objFan.bolBroken and intShots < 10:
		intShots += 1
		var vc3From: Vector3 = _ahead(nodFan, 2.5, 1.6)
		nodWorld.nodCombat.shoot(vc3From, vc3From.direction_to(nodFan.global_position), vc3From, nodRifle.resSettings, [], Combat.INT_SHOT_MASK, nodRifle.nodBody)
		await _seconds(0.1)
	await _seconds(1.0)
	_expect(nodFan.objFan.bolBroken and not nodFan.nodButton.is_usable() and nodFan.fltSpeed <= 0.0, "%d rifle rounds break it, for good" % intShots)
	nodGrenades.refill()
	_clear_floor()
	return bolRoom
