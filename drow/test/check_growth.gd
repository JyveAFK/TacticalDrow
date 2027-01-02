class_name CheckGrowth
extends CheckCampaign
## What the team gains between missions, for check_mission.gd ("growth" for this alone): a team that has gained a lot is stronger in every body, also when you jump about in them; half of an old thing out of a side
## room comes home with the first job; then the screen to gear up, the side mission it leads to, and back to the campaign. The sums are in drow/tools/check_growth.gd.

const STR_TREE: String = "heavy"


## Before the world is there.
static func prepare() -> void:
	Growth.start_afresh()
	Growth.intPoints = 6
	for intWho: int in range(Growth.people()):
		for resBranch: SkillBranch in SkillTree.of(Growth.class_of(intWho)).arrBranches:
			for intI: int in range(3):
				Growth.add(intWho, resBranch, resBranch.arrSkills[0])
	for strKey: String in ["bandolier", "gloves"] as Array[String]:
		Growth.dicGear[strKey] = 0
	Growth.dicGear["capacitor"] = 1
	Growth.arrSpells = ["snare"]


func run(_bolAll: bool) -> void:
	if not _expect(await _wait_for(TowerMission.Stage.DOWN, 90.0), "On the roof"):
		return
	await _check_bodies()
	await _check_first()
	if not await _to_briefing():
		return
	await _check_screen()
	await _check_side()


func _check_bodies() -> void:
	var nodSquad: Squad = nodWorld.nodSquad
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var nodHeavy: TeamMate = nodSquad.arrMates[0]
	var fltMost: float = nodHeavy.resClass.resFighter.fltHealth * 1.15
	_expect(is_equal_approx(nodHeavy.nodBody.fltMost, fltMost) and is_equal_approx(nodHeavy.nodBody.fltHealth, fltMost), "The heavy has %.0f health" % nodHeavy.nodBody.fltMost)
	_expect(nodWorld.nodGrenades.arrLeft.all(func(intLeft: int) -> bool: return intLeft == nodWorld.nodGrenades.resSettings.intEach + 1), "One more of each grenade")
	_expect(is_equal_approx(nodSquad.nodSpells.pool(0), 118.0) and absf(nodSquad.nodSpells.arrMana[0] - 118.0) < 0.1 and is_equal_approx(nodSquad.nodSpells.pool(3), 118.0), "118 mana for you and for the healer")
	_expect(nodSquad.nodSpells.nodDial.objList.arrChoices.any(func(objChoice: DialList.Choice) -> bool: return objChoice.strKey == "snare"), "The snare is on your dial")
	_expect(is_equal_approx(nodSquad.arrMates[1].nodBody.fltHides, nodSquad.arrMates[1].resClass.fltHides * 1.18), "The scout is harder to notice")
	_expect(is_equal_approx(nodYou.objBoosts.more(&"hands"), 1.08), "You have the gloves on")
	var nodRifle: Rifle = nodWorld.nodPlayer.nodRifle
	nodRifle.intRounds = 1
	nodRifle.reload()
	var intTicks: int = 0
	while nodRifle.is_reloading() and intTicks < 600:
		await nodWorld.get_tree().physics_frame
		intTicks += 1
	_expect(absf(float(intTicks) / 60.0 - nodRifle.resSettings.fltReloadSeconds / 1.08) < 0.1, "Loaded in %.2f s instead of %.2f" % [float(intTicks) / 60.0, nodRifle.resSettings.fltReloadSeconds])
	nodSquad.nodDream.arrRest.fill(1.0)
	nodSquad.nodDream.go(0)
	await _seconds(0.5)
	_expect(nodSquad.nodDream.intIn == 0 and is_equal_approx(nodYou.fltMost, fltMost) and is_equal_approx(nodYou.objBoosts.of(&"health"), 0.15) and nodHeavy.nodBody.objBoosts.of(&"hands") > 0.0, "In the heavy you have what is theirs, and your own body keeps yours")
	nodSquad.nodAbilities.use()
	_expect(absf(nodSquad.nodAbilities.arrWait[0] - nodHeavy.resClass.fltCools / 1.1) < 0.1, "Their skill is back in %.1f s instead of %.0f" % [nodSquad.nodAbilities.arrWait[0], nodHeavy.resClass.fltCools])
	nodSquad.nodDream.arrRest.fill(1.0)
	nodSquad.nodDream.come_home()
	await _seconds(0.5)
	_expect(not nodSquad.nodDream.is_out() and is_equal_approx(nodYou.fltMost, nodWorld.nodPlayer.fltHealth) and is_equal_approx(nodYou.objBoosts.of(&"mana"), 0.18), "Home again, you are as you were")
	TeamClass.pick(0, "suppressor")
	nodSquad.apply_classes()
	_expect(is_equal_approx(nodHeavy.nodBody.fltMost, nodHeavy.resClass.resFighter.fltHealth) and nodHeavy.nodBody.objBoosts.of(&"cools") > 0.0, "Another class has its own skills, and the same gear")
	TeamClass.pick(0, STR_TREE)
	nodSquad.apply_classes()
	_expect(is_equal_approx(nodHeavy.nodBody.fltMost, fltMost), "And back")


## The first job, with a look into the side rooms.
func _check_first() -> void:
	var resMission: TowerMissionSettings = mission().resSettings
	_expect(resMission.fltVeterans == 0.0 and Growth.tougher(resMission, 0.0) > 0.1, "The team is %.1f for a mission of %d: %.0f%% of the guards are veterans" % [Growth.team_power(), resMission.level(), Growth.tougher(resMission, 0.0) * 100.0])
	var arrHalves: Array[String] = []
	for intLevel: int in range(plan().arrLevels.size()):
		for objFind: TowerPlan.Find in plan().arrLevels[intLevel].arrFinds:
			if objFind.enmWhat == TowerPlan.FindKind.HALF:
				arrHalves.append(objFind.strWhich)
				var nodLook: FindLook = FindLook.new()
				nodLook.setup(objFind, false, false, 1)
				_expect(nodLook.get_child_count() > 3, "It looks like something")
				nodLook.free()
				mission().nodExplore._take(intLevel, objFind)
				_expect(not Growth.has_half(Growth.side(objFind.strWhich)), "On floor %d: %s" % [intLevel, mission().nodExplore.strNote])
	_expect(arrHalves.size() == 2, "Two halves in the side rooms")
	await _sneak()
	if not _expect(mission().enmStage == TowerMission.Stage.WON, "The first job is won"):
		return
	_expect(Growth.arrHalves == arrHalves and Growth.intPoints == 7 and mission().strGains != "" and Growth.arrOffers.size() == 1, mission().strGains)


func _to_briefing() -> bool:
	await _seconds(2.0)
	_press_fire(true)
	for intI: int in range(4):
		await nodWorld.get_tree().process_frame
	_press_fire(false)
	return _expect(nodWorld.nodBriefing.visible and nodWorld.get_tree().paused, "Fire opens the next briefing")


func _button(nodIn: Node, strText: String) -> Button:
	for nodOne: Node in nodIn.find_children("*", "Button", true, false):
		if (nodOne as Button).text.begins_with(strText) and (nodOne as Button).is_visible_in_tree() and not (nodOne as Button).disabled and not nodOne.is_queued_for_deletion():
			return nodOne as Button
	return null


func _press(nodIn: Node, strText: String) -> bool:
	var nodButton: Button = _button(nodIn, strText)
	if not _expect(nodButton != null, "There is a button: %s" % strText):
		return false
	nodButton.pressed.emit()
	for intI: int in range(2):
		await nodWorld.get_tree().process_frame
	return true


func _check_screen() -> void:
	var nodBriefing: Briefing = nodWorld.nodBriefing
	if not await _press(nodBriefing, "Gear up"):
		return
	var nodScreen: GearScreen = nodBriefing.nodGearUp
	_expect(nodScreen.visible and nodScreen.intPage == Growth.people(), "It opens on what there is to choose")
	var intOwned: int = Growth.owned().size()
	await _press(nodScreen, "Keep this")
	_expect(Growth.owned().size() == intOwned + 1 and Growth.arrOffers.is_empty(), "One piece of gear more")
	nodScreen.turn_to(1)
	var intSpent: int = Growth.spent(1)
	await _press(nodScreen, "+")
	_expect(Growth.spent(1) == intSpent + 1 and Growth.left(1) == 0, "The point is spent, and \"%s\"" % nodScreen.nodPower.text)
	await _press(nodScreen, "Put on")
	_expect(Growth.worn(1).size() == 2, "The heavy has it on")
	nodScreen.turn_to(Growth.people() + 1)
	await _press(nodScreen, "Go there")
	_expect(not nodScreen.visible and Growth.resSide == Growth.open_sides()[0] and TowerMissionSettings.chosen().resSide == Growth.resSide, "The briefing is for %s now" % Growth.resSide.strTitle)
	await _press(nodBriefing, "To the next job")
	_expect(Growth.resSide == null and TowerMissionSettings.chosen().resJob == Campaign.shared().arrJobs[1], "And for the next job again")
	Growth.to_side(Growth.open_sides()[0])
	nodBriefing.open()


func _check_side() -> void:
	var resSide: SideMission = Growth.resSide
	nodWorld.nodBriefing._go_in(TowerMissionSettings.Way.QUIET)
	if not _expect(await _wait_for(TowerMission.Stage.ARRIVING, 20.0) and mission().resSettings.resSide == resSide and plan().resClan == resSide.resClan, "On the side mission, in a building of %s" % resSide.resClan.strName):
		return
	mission()._end(false)
	nodWorld._go_on()
	_expect(await _wait_for(TowerMission.Stage.ARRIVING, 20.0) and Growth.resSide == resSide and not Growth.has_whole(resSide), "Lost, it starts again")
	await _sneak()
	if not _expect(mission().enmStage == TowerMission.Stage.WON, "It is won"):
		return
	_expect(Growth.has_whole(resSide) and Growth.intPoints == 8 and Campaign.intDone == 1, "%s. The campaign is where it was" % mission().strGains)
	if await _to_briefing():
		_expect(Growth.resSide == null and TowerMissionSettings.chosen().resJob == Campaign.shared().arrJobs[1], "From there on with the next job")
