class_name CheckDark
extends CheckClasses
## The dark and seeing in it, for check_mission.gd ("dark" for this alone): the fuse box, how near guards must come to see you in the dark, what gives you away there, their torches,
## who mends the lights, lamps shot out, goggles theirs and yours, night sight and what dazzles it, sensing life and electronics, and the sliders. On the first floor, with guards put there.

var nodSight: NightSight
var nodLights: TowerLights
var nodYou: HitBody
var resDark: DarkSettings


func run() -> void:
	if not _expect(await _land(80.0), "Dark: on the roof"):
		return
	await _seconds(3.0)
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	nodSquad = nodWorld.nodSquad
	nodAbilities = nodSquad.nodAbilities
	nodSight = nodWorld.nodSight
	nodLights = nodWorld.nodTower.nodLights
	nodYou = nodWorld.nodPlayer.nodBody
	resDark = DarkSettings.shared()
	MagicSettings.shared().bolTeamCasts = false
	nodRifle.nodDial.objList.reset()
	_expect(not nodWorld.nodTower.is_dark(0), "The roof never goes dark")
	nodWorld.nodTower.cut_lights(2) # A floor that you aren't on.
	_expect(nodWorld.nodTower.is_dark(2) and not nodWorld.nodTower.is_dark(1), "The lights of another floor can be cut")
	nodWorld.nodTower.mend_lights(2)
	await _go_to_floor(1)
	resDark.fltMendsAfter = 1000.0 # Until it is their turn.
	resDark.fltNextAfter = 1000.0
	await _check_box()
	await _check_eyes()
	await _check_torch()
	await _check_lamp()
	await _check_night()
	await _check_goggles()
	await _check_life()
	await _check_electronics()
	await _check_mending()
	await _check_sliders()
	_clear_floor()
	resDark.reset()
	MagicSettings.shared().reset()


func _check_box() -> void:
	await _until(func() -> bool: return nodLights.dicBoxes.has(1), 5.0)
	if not _expect(nodLights.dicBoxes.has(1), "There is a fuse box on the floor"):
		return
	var objBox: TowerLights.Box = nodLights.dicBoxes[1]
	_place_you(nodLights.box_at(1), objBox.nodButton.global_position)
	await _seconds(0.2)
	_expect(nodWorld.nodPlayer.nodWalker.global_position.distance_to(nodLights.box_at(1)) < 0.5, "You can stand at it")
	Input.action_press("move_use")
	await _seconds(1.6)
	Input.action_release("move_use")
	await _seconds(0.5)
	_expect(nodWorld.nodTower.is_dark(1) and not nodWorld.nodTower.dicLamps[1].visible, "Held: the lights are out and the lamps with them")
	await _seconds(0.5)
	_expect(nodWorld.resEnv.ambient_light_energy < nodSight.fltUsual * 0.5, "And it is dark: ambient light %.2f" % nodWorld.resEnv.ambient_light_energy)


## Whether this one comes to know of you within that long.
func _notices(nodGuard: CorpGuard, fltLong: float) -> bool:
	return await _until(func() -> bool: return nodGuard.bolAlert, fltLong) < fltLong


func _check_eyes() -> void:
	nodWorld.nodTower.cut_lights(1)
	resDark.fltTorchFar = 0.01 # Their eyes alone.
	var arrAt: Array[Vector3] = _pair(8.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	_expect(not await _notices(nodGuard, 4.0), "In the dark a guard 8 m off doesn't see you in 4 s")
	_expect(nodSight.seen() == NightSight.Seen.DARK, "The screen says that you are hidden")
	nodYou.fltFlash = 10.0
	_expect(nodSight.seen() == NightSight.Seen.FLASH and await _notices(nodGuard, 4.0), "Your shot gives you away")
	nodYou.fltFlash = 0.0
	_clear_floor()
	arrAt = _pair(3.0)
	nodGuard = _foe(arrAt[0], arrAt[1])
	_expect(await _notices(nodGuard, 4.0), "At 3 m one does see you")
	_clear_floor()
	nodGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	await _crouch(true)
	_expect(nodGuard.sees_as_far(nodYou, 20.0) < 3.0, "Not if you crouch: %.1f m" % nodGuard.sees_as_far(nodYou, 20.0))
	await _crouch(false)
	_clear_floor()
	nodWorld.nodTower.mend_lights(1)
	arrAt = _pair(8.0)
	nodGuard = _foe(arrAt[0], arrAt[1])
	_expect(await _notices(nodGuard, 4.0), "With the lights on a guard 8 m off sees you")
	_clear_floor()
	# A real shot.
	nodWorld.nodTower.cut_lights(1)
	await _pull()
	await _seconds(0.1)
	_expect(nodYou.fltFlash > 0.0, "A loud gun lights you up")
	await _seconds(resDark.fltFlash + 0.1)
	_expect(nodYou.fltFlash <= 0.0, "For a moment")
	resDark.fltTorchFar = 13.0


func _check_torch() -> void:
	var arrAt: Array[Vector3] = _pair(8.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1], false)
	var fltTook: float = await _until(func() -> bool: return nodGuard.nodTorch != null and nodGuard.nodTorch.bolOn, 6.0)
	_expect(fltTook < 6.0 and nodGuard.nodTorch.visible, "In the dark a guard puts a torch on, after %.1f s" % fltTook)
	_expect(not nodLights.is_torchlit(nodYou), "It doesn't shine behind them")
	nodGuard.put_at(arrAt[1], atan2(-(arrAt[0] - arrAt[1]).x, -(arrAt[0] - arrAt[1]).z))
	nodGuard.fltFace = nodGuard.rotation.y
	await _seconds(0.1)
	_expect(nodLights.is_torchlit(nodYou) and nodSight.seen() == NightSight.Seen.TORCH, "It does shine on you once they face you")
	_expect(await _notices(nodGuard, 4.0), "And then they see you 8 m off")
	_clear_floor()
	# Right behind a wall: 0.15 m from its chest, nearer than where the torch hangs.
	nodGuard = _foe(arrAt[0], arrAt[1])
	var nodWall: StaticBody3D = _wall(arrAt[1].lerp(arrAt[0], 0.2 / arrAt[0].distance_to(arrAt[1])), arrAt[1])
	await _until(func() -> bool: return nodGuard.nodTorch != null and nodGuard.nodTorch.bolOn, 6.0)
	await _seconds(0.5)
	var nodTorch: GuardTorch = nodGuard.nodTorch
	_expect(nodWall.to_local(nodTorch.global_position).z * nodWall.to_local(nodGuard.global_position).z > 0.0 and nodTorch.nodBeam.scale.z < 0.1 and nodTorch.nodLight.shadow_enabled and not nodLights.is_torchlit(nodYou), "With a wall before them the torch stays on their side, and its beam ends there")
	nodWall.free()
	nodWorld.nodTower.mend_lights(1)
	fltTook = await _until(func() -> bool: return not nodGuard.nodTorch.bolOn, 6.0)
	_expect(fltTook < 6.0, "With the lights on the torch goes off")
	_clear_floor()


func _check_lamp() -> void:
	var objLevel: TowerPlan.Level = nodWorld.nodTower.objPlan.arrLevels[1]
	var intBroken: int = 0
	var intLamps: int = objLevel.arrLamps.size() + objLevel.arrDim.size()
	var vc3Under: Vector3 = nodWorld.nodTower.to_global(objLevel.arrLamps[0] + Vector3.DOWN * 1.5)
	for objPart: TowerPlan.Part in objLevel.arrParts:
		if objPart.intLook == TowerPlan.Look.LAMP:
			var vc3Lamp: Vector3 = nodWorld.nodTower.to_global(objPart.vc3At)
			nodWorld.nodCombat.flew.emit(vc3Lamp + Vector3.DOWN, vc3Lamp, null, 1.0)
			if intBroken == 0 and nodLights.dicBroken.has(1):
				intBroken = 1
				_expect(nodLights.light_at(nodWorld.nodTower.to_global(nodLights.lamp_at(1, int(nodLights.dicBroken[1][0])) + Vector3.DOWN * 1.5)) < 1.0, "A lamp shot out leaves it darker below")
	await _seconds(0.4)
	_expect(nodLights.dicBroken.has(1) and nodLights.dicBroken[1].size() == intLamps, "Every lamp can be shot out: %d of %d" % [nodLights.dicBroken.get(1, []).size(), intLamps])
	_expect(nodLights.light_at(vc3Under) <= 0.0, "And then it is dark there")
	nodLights.dicBroken.clear()
	nodLights._show_floor(1)
	await _seconds(0.4)


func _sight_key() -> void:
	nodCheck.call("_tap", "drow_sight")
	await _seconds(0.5)


func _check_night() -> void:
	nodWorld.nodTower.cut_lights(1)
	var arrAt: Array[Vector3] = _pair(8.0)
	_foe(arrAt[0], arrAt[1]).set_physics_process(false)
	await _seconds(0.8)
	var fltWas: float = nodWorld.resEnv.ambient_light_energy
	await _sight_key()
	_expect(nodSight.enmMode == NightSight.Mode.NIGHT and nodSight.nodLight.visible and nodWorld.resEnv.ambient_light_energy > fltWas * 2.0, "The key gives night sight: ambient light %.2f to %.2f" % [fltWas, nodWorld.resEnv.ambient_light_energy])
	_expect(nodSight.fltDazzle <= 0.0, "Nothing dazzles it in the dark")
	await _pull()
	await _seconds(0.05)
	_expect(nodSight.fltDazzle > 0.1, "Your shot does: %.2f" % nodSight.fltDazzle)
	nodGrenades.went_off.emit(Grenades.Kind.FLASH, arrAt[1])
	await _seconds(0.05)
	_expect(nodSight.fltDazzle > 0.9, "A flashbang does all the way")
	_clear_floor() # Their torch dazzles too.
	await _seconds(2.5)
	_expect(nodSight.fltDazzle <= 0.0, "It passes")
	nodWorld.nodTower.mend_lights(1)
	await _seconds(1.0)
	_expect(nodSight.fltDazzle > 0.2, "With the lights on it is too bright: %.2f" % nodSight.fltDazzle)
	await _sight_key()
	_expect(nodSight.enmMode == NightSight.Mode.EYES and is_equal_approx(nodWorld.resEnv.ambient_light_energy, nodSight.fltUsual) and is_equal_approx(nodWorld.resEnv.adjustment_saturation, 1.0) and not nodSight.nodLight.visible, "Once more and everything is as it was")
	_clear_floor()


func _check_goggles() -> void:
	nodWorld.nodTower.cut_lights(1)
	var arrAt: Array[Vector3] = _pair(8.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1], false)
	nodGuard.wear_goggles()
	await _seconds(4.0)
	_expect(nodGuard.nodTorch == null, "One with goggles needs no torch")
	_lay(Grenades.Kind.SMOKE, arrAt[0].lerp(arrAt[1], 0.5))
	await _seconds(4.0)
	_expect(not nodWorld.nodFight.can_see(nodGuard.nodBody.eye(), nodYou) and nodWorld.nodFight.can_see(nodGuard.nodBody.eye(), nodYou, true), "Smoke hides you from eyes, not from goggles")
	nodGuard.put_at(arrAt[1], atan2(-(arrAt[0] - arrAt[1]).x, -(arrAt[0] - arrAt[1]).z))
	nodGuard.fltFace = nodGuard.rotation.y
	_expect(await _notices(nodGuard, 4.0), "So they see you through it, in the dark")
	nodCheck.call("_put_down", nodGuard.nodBody)
	_expect(not nodSight.has(NightSight.Mode.HEAT), "You have none yet")
	_place_you(nodGuard.global_position + Vector3(0.5, 0.0, 0.0), arrAt[0])
	await _seconds(0.5)
	_expect(nodSight.has(NightSight.Mode.HEAT) and not nodGuard.bolGoggles, "Beside one who is down you take theirs")
	_clear_floor()
	nodGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	await _sight_key()
	await _sight_key()
	_expect(nodSight.enmMode == NightSight.Mode.HEAT and _is_lit(nodGuard), "Twice the key: heat, and everybody warm stands out")
	_expect(nodGrenades.dicClouds.values().all(func(arrClouds: Array) -> bool: return arrClouds.all(func(nodCloud: GasCloud) -> bool: return nodCloud._nodMesh.layers == 0)), "No gas in the way of them")
	nodGrenades.went_off.emit(Grenades.Kind.FLASH, arrAt[1])
	await _seconds(0.05)
	_expect(nodSight.fltDazzle <= 0.1, "A flash is nothing to them")
	await _sight_key()
	_expect(nodSight.enmMode == NightSight.Mode.EYES and not _is_lit(nodGuard) and nodSight.nodSenses.dicLit.is_empty(), "And off again")
	for nodCloud: GasCloud in nodWorld.find_children("*", "GasCloud", true, false):
		nodCloud.clear_all()
	_clear_floor()


func _is_lit(nodWho: Fighter) -> bool:
	return nodWho.nodPerson.find_children("*", "MeshInstance3D", true, false).any(func(nodPart: Node) -> bool: return (nodPart as MeshInstance3D).material_overlay != null)


func _check_life() -> void:
	var nodSpells: Spells = nodWorld.nodSpells
	nodSpells.arrMana.fill(MagicSettings.FLT_POOL)
	nodSpells.nodDial.objList.reset()
	var arrAt: Array[Vector3] = _pair(8.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	var nodDead: CorpGuard = _guard(nodWorld.nodNav.nearest(arrAt[1] + Vector3(1.0, 0.0, 1.0)), arrAt[0])
	nodDead.set_physics_process(false)
	nodCheck.call("_put_down", nodDead.nodBody)
	await _dial("drow_ability", 3)
	await _seconds(0.6)
	_expect(nodSpells.is_sensing() and absf(nodSpells.arrMana[0] - 80.0) < 4.0, "Hold and scroll to the fourth spell: you sense life, for %.0f mana" % (100.0 - nodSpells.arrMana[0]))
	_expect(_is_lit(nodGuard) and not _is_lit(nodDead), "Who lives shows, who is dead doesn't")
	_expect(nodGuard.sees_as_far(nodYou, 20.0) < 5.0, "It gives nothing of you away")
	await _seconds(MagicSettings.shared().fltLifeLasts)
	_expect(not nodSpells.is_sensing() and not _is_lit(nodGuard), "And then it is over")
	_clear_floor()


func _check_electronics() -> void:
	_expect(not nodSight.has(NightSight.Mode.TECH), "You don't sense electronics in your own body")
	nodSquad.arrMates[1].put_at(nodLights.box_at(1), 0.0)
	await _seconds(0.2)
	if await _be(1):
		_expect(nodSight.has(NightSight.Mode.TECH), "The scout does")
		nodSight.look_with(NightSight.Mode.TECH)
		await _seconds(0.3)
		var arrNames: Array = nodSight.nodSenses.arrThings.map(func(objThing: Senses.Thing) -> String: return objThing.strName)
		var intCameras: int = mission().nodQuiet.arrCameras.filter(func(nodCamera: SecurityCamera) -> bool: return nodCamera.intLevel == 1 and nodCamera.bolOn and nodCamera.global_position.distance_to(nodWorld.nodPlayer.nodCamera.global_position) < resDark.fltTechFar).size()
		_expect(arrNames.count("Camera") == intCameras and arrNames.has("Lights") and not nodSight.nodSenses.dicLit.is_empty(), "And then these show: %s" % ", ".join(arrNames))
	await _be(DreamWalk.HOME)
	_expect(nodSight.enmMode == NightSight.Mode.EYES and nodSight.nodSenses.dicLit.is_empty(), "Home again it is gone")


func _check_mending() -> void:
	nodWorld.nodTower.mend_lights(1)
	resDark.fltMendsAfter = 1.0
	_hide()
	var nodGuard: CorpGuard = _guard(nodWorld.nodTower.random_spot(1, nodLights.box_at(1), 12.0), nodLights.box_at(1))
	nodWorld.nodTower.cut_lights(1)
	var fltTook: float = await _until(func() -> bool: return not nodWorld.nodTower.is_dark(1), 40.0)
	_expect(fltTook < 40.0 and mission().nodBlackout.intMended == 1, "A guard goes and puts the lights on again: after %.0f s" % fltTook)
	_expect(nodGuard.vc3Mends == Vector3.INF and not nodGuard.bolAlert, "And goes back to their round")
	# The same while they know of you.
	_clear_floor()
	nodGuard = _guard(nodWorld.nodTower.random_spot(1, nodLights.box_at(1), 12.0), nodLights.box_at(1))
	nodGuard.alarm()
	nodWorld.nodTower.cut_lights(1)
	fltTook = await _until(func() -> bool: return not nodWorld.nodTower.is_dark(1), 40.0)
	_expect(fltTook < 40.0, "Also one on alert who doesn't see you: after %.0f s" % fltTook)
	_clear_floor()


func _check_sliders() -> void:
	var enmWas: KeysScreen.Page = KeysScreen.enmPage
	KeysScreen.enmPage = KeysScreen.Page.SIGHT
	var nodKeys: KeysScreen = KeysScreen.new()
	nodWorld.add_child(nodKeys)
	nodKeys.open()
	await _seconds(0.1)
	var arrSliders: Array[Node] = nodKeys.nodLists.find_children("*", "HSlider", true, false)
	_expect(arrSliders.size() == DarkSettings.dials().size(), "Tab has a page with %d sliders for it" % arrSliders.size())
	nodKeys._reset()
	_expect(is_equal_approx(resDark.fltMendsAfter, 6.0), "And back as it came")
	nodKeys.queue_free()
	KeysScreen.enmPage = enmWas
