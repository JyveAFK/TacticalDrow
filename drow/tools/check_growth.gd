extends SceneTree
## Checks what the team gains between missions (drow/growth) without playing: the files of skills, gear and side missions, spending points and taking them back, choosing, the file, the power level and how
## far guards follow it, and where halves lie. The playing part is check_mission.tscn -- growth.
##   godot --headless --path . -s drow/tools/check_growth.gd   It must end in "ALL GOOD". A few seconds.

const INT_SEEDS: int = 12

var intWrong: int = 0


func _initialize() -> void:
	_check_all.call_deferred()


func _expect(bolRight: bool, strWhat: String) -> void:
	intWrong += int(not bolRight)
	print("ok     " if bolRight else "WRONG: ", strWhat)


func _check_all() -> void:
	Campaign.strPath = "user://drow_campaign_tool.cfg"
	TeamClass.strPath = "user://drow_team_tool.cfg"
	Growth.strPath = "user://drow_growth_tool.cfg"
	DirAccess.remove_absolute(TeamClass.strPath)
	Growth.start_afresh()
	Campaign.start_over(7)
	Campaign.bolOn = true
	_check_files()
	_check_points()
	_check_gear()
	_check_power()
	_check_halves()
	_check_file()
	for strFile: String in [Campaign.strPath, TeamClass.strPath, Growth.strPath] as Array[String]:
		DirAccess.remove_absolute(strFile)
	print("ALL GOOD" if intWrong == 0 else "%d THINGS WRONG" % intWrong)
	quit(0 if intWrong == 0 else 1)


func _are_known(dicGives: Dictionary[StringName, float]) -> bool:
	return not dicGives.is_empty() and dicGives.keys().all(func(strWhat: StringName) -> bool: return Boosts.DIC_WORDS.has(strWhat) or Boosts.DIC_WHOLE.has(strWhat))


func _check_files() -> void:
	var arrTrees: Array[String] = [Growth.STR_YOU]
	arrTrees.append_array(TeamClass.DIC_ALL.keys())
	for strKey: String in arrTrees:
		var resTree: SkillTree = SkillTree.of(strKey)
		var dicSeen: Dictionary[String, bool] = {}
		var bolGood: bool = resTree != null and resTree.arrBranches.size() >= 2
		for resBranch: SkillBranch in resTree.arrBranches if resTree != null else [] as Array[SkillBranch]:
			for resSkill: Skill in resBranch.arrSkills:
				bolGood = bolGood and _are_known(resSkill.dicGives) and not dicSeen.has(resSkill.strKey)
				dicSeen[resSkill.strKey] = true
		_expect(bolGood, "%s: %d skills" % [strKey, dicSeen.size()])
	var dicKeys: Dictionary[String, bool] = {}
	for resPiece: GearPiece in Growth.book().arrGear:
		_expect(_are_known(resPiece.dicGives) and not dicKeys.has(resPiece.strKey), "%s: %s" % [resPiece.strName, Boosts.words(resPiece.dicGives)])
		dicKeys[resPiece.strKey] = true
	for resOne: SideMission in Growth.book().arrSides:
		Growth.to_side(resOne)
		var resMission: TowerMissionSettings = TowerMissionSettings.chosen()
		var objPlan: DungeonPlan = resMission.plan() as DungeonPlan
		_expect(arrTrees.has(resOne.strFor) and _are_known(resOne.dicHalf) and _are_known(resOne.dicWhole) and resMission.resSide == resOne and objPlan.resClan == resOne.resClan and objPlan.last() == 4,
				"%s: %s, for %s, in a building of %s" % [resOne.strTitle, resOne.strWhole, Growth.who_for(resOne.strFor), resOne.resClan.strName])
	Growth.to_job()
	for strKey: String in Growth.book().arrSpells:
		_expect(Spells._holding_up().any(func(objChoice: DialList.Choice) -> bool: return objChoice.strKey == strKey), "A spell to learn: %s" % strKey)


func _check_points() -> void:
	Growth.intPoints = 4
	var resBranch: SkillBranch = SkillTree.of("heavy").arrBranches[0]
	var arrSkills: Array[Skill] = resBranch.arrSkills
	_expect(Growth.left(1) == 4 and not Growth.is_open(1, resBranch, arrSkills[1]), "Four points, and only the first skill of a branch is open")
	Growth.add(1, resBranch, arrSkills[1])
	_expect(Growth.spent(1) == 0, "A shut one takes none")
	Growth.add(1, resBranch, arrSkills[0])
	Growth.add(1, resBranch, arrSkills[1])
	_expect(Growth.rank(1, arrSkills[1]) == 1 and not Growth.can_take(1, resBranch, arrSkills[0]), "The second opens, and the first has to stay under it")
	Growth.take(1, resBranch, arrSkills[1])
	Growth.take(1, resBranch, arrSkills[0])
	_expect(Growth.spent(1) == 0 and Growth.left(1) == 4, "Both points are back")
	for intI: int in range(3):
		Growth.add(1, resBranch, arrSkills[0])
	Growth.add(1, resBranch, arrSkills[2])
	_expect(Growth.left(1) == 0 and Growth.rank(1, arrSkills[2]) == 1 and Growth.left(0) == 4, "Three points open the third; yours are your own")
	_expect(is_equal_approx(Growth.boosts_of(1).of(&"health"), 0.15) and is_equal_approx(Growth.boosts_of(1).of(&"hardy"), 0.05), "They have %s" % Boosts.words(Growth.boosts_of(1).dicGives))
	TeamClass.pick(0, "scout")
	_expect(Growth.left(1) == 4 and Growth.boosts_of(1).dicGives.is_empty(), "As a scout they have four points again")
	TeamClass.pick(0, "heavy")
	_expect(Growth.spent(1) == 4, "And as a heavy what they had")
	Campaign.bolOn = false
	_expect(Growth.boosts_of(1).dicGives.is_empty(), "Outside the campaign nobody has any of it")
	Campaign.bolOn = true


func _check_gear() -> void:
	var resJob: TowerMissionSettings = Campaign.settings()
	var strSays: String = Growth.win(resJob)
	_expect(Growth.intPoints == 5 and Growth.arrOffers.size() == 1 and Growth.arrOffers[0].arrKeys.size() == 3, "A job won. %s" % strSays)
	_expect(Growth.win(resJob) == "" and Growth.intPoints == 5 and Growth.arrOffers.size() == 1, "The same one again brings nothing")
	var strOne: String = Growth.arrOffers[0].arrKeys[0]
	Growth.choose(Growth.arrOffers[0], strOne)
	_expect(Growth.arrOffers.is_empty() and Growth.owned().size() == 1, "You keep: %s" % Growth.gear(strOne).strName)
	_expect(Growth.wear(0, strOne) and Growth.worn(0).size() == 1 and not Growth.boosts_of(0).dicGives.is_empty(), "You put it on")
	_expect(Growth.wear(2, strOne) and Growth.worn(0).is_empty() and Growth.worn(2).size() == 1, "Somebody else does: you don't have it any more")
	var intBefore: int = Growth.owned().size()
	for resPiece: GearPiece in Growth.book().arrGear:
		Growth.dicGear[resPiece.strKey] = Growth.INT_NOBODY
	var intWorn: int = 0
	for resPiece: GearPiece in Growth.owned():
		intWorn += int(Growth.wear(3, resPiece.strKey))
	_expect(intWorn == Growth.book().intSlots, "With all there is, one of you still has on only %d" % intWorn)
	_expect(Growth.worn(2).is_empty() and intBefore == 1, "Nobody else has any")


func _check_power() -> void:
	for arrCase: Array in [[10, 10.0, 0.0], [10, 16.0, 2.0], [10, 7.0, -1.0], [10, 60.0, 3.0]] as Array[Array]:
		_expect(absf(Growth.follows(arrCase[0] as int, arrCase[1] as float) - float(arrCase[2])) < 0.01, "Mission %d, team %.0f: enemies of %.0f" % [arrCase[0], arrCase[1], float(arrCase[0] as int) + float(arrCase[2])])
	Growth.start_afresh()
	_expect(is_equal_approx(Growth.team_power(), 10.0) and Growth.chance(10) == Growth.Chance.EVEN and Growth.chance(12) == Growth.Chance.HARD, "With nothing gained the team is 10: %s" % Growth.chance_words(10))
	var resMission: TowerMissionSettings = Campaign.settings()
	_expect(is_equal_approx(Growth.tougher(resMission, 0.35), 0.35), "And the guards are as the mission has them")
	_gain_all(8)
	_expect(Growth.team_power() > 18.0 and Growth.chance(12) == Growth.Chance.EASY, "With a lot gained it is %.1f: %s" % [Growth.team_power(), Growth.chance_words(12)])
	_expect(is_equal_approx(Growth.tougher(resMission, 0.0), 0.24 if Growth.team_power() >= 19.0 else (Growth.team_power() - 10.0) * Growth.book().fltFollows * 0.08) and Growth.tougher(resMission, 0.6) <= 0.7 + 0.001, "%.0f%% of the guards are veterans then, and never more than 70%%" % (Growth.tougher(resMission, 0.0) * 100.0))
	seed(3)
	var intMany: int = 0
	var intOrdinary: int = 0
	for intI: int in range(200):
		var arrKinds: Array[CorpGuard.Kind] = resMission.kinds_for(8)
		intMany += arrKinds.size()
		intOrdinary += arrKinds.count(CorpGuard.Kind.SECURITY)
	_expect(intMany == 1600 and absf(float(intOrdinary) / 1600.0 - 0.76) < 0.05, "As many guards as ever, %.0f%% of them ordinary" % (float(intOrdinary) / 16.0))
	Campaign.bolOn = false
	_expect(Growth.tougher(resMission, 0.1) == 0.1, "Outside the campaign nobody follows")
	Campaign.bolOn = true


## Everybody has so many points and spends them, has gear on, and all halves and wholes are found.
static func _gain_all(intPoints: int) -> void:
	Growth.intPoints = intPoints
	for intWho: int in range(Growth.people()):
		for resBranch: SkillBranch in SkillTree.of(Growth.class_of(intWho)).arrBranches:
			for resSkill: Skill in resBranch.arrSkills:
				for intI: int in range(resSkill.intMost):
					Growth.add(intWho, resBranch, resSkill)
	for resPiece: GearPiece in Growth.book().arrGear.slice(0, 8):
		Growth.dicGear[resPiece.strKey] = Growth.INT_NOBODY
		for intWho: int in range(Growth.people()):
			if Growth.wear(intWho, resPiece.strKey):
				break
	for resOne: SideMission in Growth.book().arrSides:
		Growth.arrHalves.append(resOne.strKey)
		Growth.arrWholes.append(resOne.strKey)


func _check_halves() -> void:
	Growth.start_afresh()
	var intLeast: int = 99
	var bolOurs: bool = true
	var bolReached: bool = true
	for intSeed: int in range(1, INT_SEEDS + 1):
		Campaign.start_over(intSeed)
		var objPlan: DungeonPlan = TowerMissionSettings.chosen().plan() as DungeonPlan
		var arrHere: Array[String] = _halves_in(objPlan)
		intLeast = mini(intLeast, arrHere.size())
		bolOurs = bolOurs and arrHere.all(func(strKey: String) -> bool: return Growth.side(strKey).strFor in ["heavy", "scout", "healer", "you"])
		bolReached = bolReached and _halves_in(TowerMissionSettings.chosen().plan() as DungeonPlan) == arrHere
	_expect(intLeast >= 1 and bolOurs, "The first job of %d campaigns: at least %d, all for somebody in the team" % [INT_SEEDS, intLeast])
	_expect(bolReached, "The same each time you look at the building")
	Campaign.start_over(3)
	var dicAll: Dictionary[String, bool] = {}
	for resJob: CampaignJob in Campaign.shared().arrJobs:
		var resMission: TowerMissionSettings = Campaign.settings()
		for strKey: String in _halves_in(resMission.plan() as DungeonPlan):
			Growth.find_half(strKey)
			dicAll[strKey] = true
		print("       ", resJob.strTitle, ": ", Growth.win(resMission))
		Campaign.intDone += 1
	_expect(dicAll.size() >= 4 and Growth.arrHalves.size() == dicAll.size() and Growth.open_sides().size() == dicAll.size(), "Whoever looks everywhere finds %d of them in one campaign" % dicAll.size())
	_expect(Growth.arrOffers.any(func(objOffer: Growth.Offer) -> bool: return objOffer.bolSpells and objOffer.arrKeys.size() == 3), "And has learned how to cast another spell")
	var resSide: SideMission = Growth.open_sides()[0]
	Growth.to_side(resSide)
	var strSays: String = Growth.win(TowerMissionSettings.chosen())
	_expect(Growth.has_whole(resSide) and Growth.resSide == null and strSays.contains(resSide.strWhole), strSays)


func _halves_in(objPlan: DungeonPlan) -> Array[String]:
	var arrOut: Array[String] = []
	for objLevel: TowerPlan.Level in objPlan.arrLevels:
		for objFind: TowerPlan.Find in objLevel.arrFinds:
			if objFind.enmWhat == TowerPlan.FindKind.HALF:
				arrOut.append(objFind.strWhich)
	return arrOut


func _check_file() -> void:
	Growth.choose(Growth.arrOffers[0], Growth.arrOffers[0].arrKeys[1])
	Growth.add(0, SkillTree.of("you").arrBranches[1], SkillTree.of("you").arrBranches[1].arrSkills[0])
	var arrWas: Array = _all()
	Growth.read_again()
	_expect(arrWas == _all() and not Growth.arrOffers.is_empty(), "The file says the same")
	Campaign.start_over(9)
	_expect(arrWas == _all(), "All of it stays when the campaign starts over")
	Growth.start_afresh()
	Growth.read_again()
	_expect(Growth.intPoints == 0 and Growth.owned().is_empty() and Growth.waiting() == 0 and Growth.arrHalves.is_empty(), "Until the team starts afresh")


static func _all() -> Array:
	return [Growth.intPoints, Growth.arrDone.duplicate(), Growth.dicGear.duplicate(), Growth.dicRanks.duplicate(), Growth.arrHalves.duplicate(), Growth.arrWholes.duplicate(), Growth.arrSpells.duplicate(),
			Growth.arrOffers.map(func(objOffer: Growth.Offer) -> Array: return [objOffer.bolSpells, objOffer.arrKeys])]
