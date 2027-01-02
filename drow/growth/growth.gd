class_name Growth
extends RefCounted
## What the four of you have gained over the campaign: skill points and where they went, gear and who has it on, halves and wholes of old things (SideMission), the spells you learned, and what you still have to
## choose. Kept in user://drow_growth.cfg, apart from how far the campaign is (Campaign): it stays yours when a new one starts, and only start_afresh() ends it. All there is to gain, and every number: GrowthBook.
##
## People have numbers here: 0 is you, then the mates. It counts only while the campaign is on (Campaign.bolOn), its side missions included: dress() gives each body its Boosts before a mission. Nothing is
## saved in the middle of one: what you found in it is yours once it is won.
##
## It also says how strong the team is (team_power()) and how far the guards follow (tougher(), for TowerMissionSettings).

enum Chance { EASY, EVEN, HARD }

const STR_GROUP: String = "team"
const STR_YOU: String = "you"
const STR_NAME_YOU: String = "You"
## Nobody has it on.
const INT_NOBODY: int = -1
## What makes way for a half, first to last: never a key card, nor what stands there.
const ARR_GIVES_WAY: Array[TowerPlan.FindKind] = [TowerPlan.FindKind.DIARY, TowerPlan.FindKind.RADIO, TowerPlan.FindKind.INTEL, TowerPlan.FindKind.TRINKET, TowerPlan.FindKind.ARMOUR]


## One of a few things you can have, once.
class Offer:
	extends RefCounted
	## Spells to learn, not gear.
	var bolSpells: bool = false
	var arrKeys: Array[String] = []


## The checks use another file, not to touch yours.
static var strPath: String = "user://drow_growth.cfg"
static var bolLoaded: bool = false
## Points each of you has had so far. Every class someone can be has as many: each keeps its own skills.
static var intPoints: int = 0
## The missions that have brought something, each once: by campaign and job, or side mission.
static var arrDone: Array[String] = []
static var arrOffers: Array[Offer] = []
## What you own, and who has it on.
static var dicGear: Dictionary[String, int] = {}
## Ranks, by skill_key().
static var dicRanks: Dictionary[String, int] = {}
## By SideMission.strKey.
static var arrHalves: Array[String] = []
static var arrWholes: Array[String] = []
static var arrSpells: Array[String] = []
## Found in the mission that is on: not yours yet.
static var arrPending: Array[String] = []
## The side mission that is next, chosen on GearScreen, or null: the campaign's next job. And its settings, kept so that all who ask get the same.
static var resSide: SideMission
static var resHeld: TowerMissionSettings


static func book() -> GrowthBook:
	return GrowthBook.shared()


static func is_on() -> bool:
	return Campaign.bolOn


# ---------------------------------------------------------------- the file

static func _load() -> void:
	if bolLoaded:
		return
	bolLoaded = true
	_forget()
	var objFile: ConfigFile = ConfigFile.new()
	if objFile.load(strPath) != OK:
		return
	intPoints = int(objFile.get_value(STR_GROUP, "points", 0))
	arrDone = _list(objFile.get_value(STR_GROUP, "done", null))
	arrHalves = _list(objFile.get_value(STR_GROUP, "halves", null))
	arrWholes = _list(objFile.get_value(STR_GROUP, "wholes", null))
	arrSpells = _list(objFile.get_value(STR_GROUP, "spells", null))
	_numbers(objFile, "gear", dicGear)
	_numbers(objFile, "skills", dicRanks)
	for strKey: String in objFile.get_section_keys("choices") if objFile.has_section("choices") else PackedStringArray():
		var objOffer: Offer = Offer.new()
		objOffer.arrKeys = _list(objFile.get_value("choices", strKey))
		objOffer.bolSpells = strKey.begins_with("spells")
		arrOffers.append(objOffer)


static func _list(varFrom: Variant) -> Array[String]:
	var arrOut: Array[String] = []
	if varFrom is PackedStringArray:
		arrOut.assign(Array(varFrom as PackedStringArray))
	return arrOut


static func _numbers(objFile: ConfigFile, strGroup: String, dicTo: Dictionary[String, int]) -> void:
	if objFile.has_section(strGroup):
		for strKey: String in objFile.get_section_keys(strGroup):
			dicTo[strKey] = int(objFile.get_value(strGroup, strKey))


static func _save() -> void:
	var objFile: ConfigFile = ConfigFile.new()
	objFile.set_value(STR_GROUP, "points", intPoints)
	objFile.set_value(STR_GROUP, "done", PackedStringArray(arrDone))
	objFile.set_value(STR_GROUP, "halves", PackedStringArray(arrHalves))
	objFile.set_value(STR_GROUP, "wholes", PackedStringArray(arrWholes))
	objFile.set_value(STR_GROUP, "spells", PackedStringArray(arrSpells))
	for strKey: String in dicGear:
		objFile.set_value("gear", strKey, dicGear[strKey])
	for strKey: String in dicRanks:
		objFile.set_value("skills", strKey, dicRanks[strKey])
	for intI: int in range(arrOffers.size()):
		objFile.set_value("choices", "%s_%02d" % ["spells" if arrOffers[intI].bolSpells else "gear", intI], PackedStringArray(arrOffers[intI].arrKeys))
	if objFile.save(strPath) != OK:
		push_warning("[Growth] Couldn't save to %s" % strPath)


static func _forget() -> void:
	intPoints = 0
	arrDone = []
	arrOffers = []
	dicGear = {}
	dicRanks = {}
	arrHalves = []
	arrWholes = []
	arrSpells = []
	arrPending = []
	to_job()


## Reads the file again, for the checks.
static func read_again() -> void:
	bolLoaded = false
	_load()


## Everything gained is gone, and can be gained again.
static func start_afresh() -> void:
	bolLoaded = true
	_forget()
	_save()


# ---------------------------------------------------------------- people

static func people() -> int:
	return 1 + Squad.INT_MATES


static func name_of(intWho: int) -> String:
	return STR_NAME_YOU if intWho == 0 else Squad.ARR_NAMES[intWho - 1]


## The name of their skills' file: their class's, or you.
static func class_of(intWho: int) -> String:
	return STR_YOU if intWho == 0 else TeamClass.key_of(intWho - 1)


## "heavy", or "your own body": for whom a find is.
static func who_for(strFor: String) -> String:
	return "your own body" if strFor == STR_YOU else "the %s" % TeamClass.of(strFor).strName.to_lower()


static func skill_key(intWho: int, resSkill: Skill) -> String:
	return "%d_%s_%s" % [intWho, class_of(intWho), resSkill.strKey]


static func rank(intWho: int, resSkill: Skill) -> int:
	_load()
	return clampi(dicRanks.get(skill_key(intWho, resSkill), 0), 0, resSkill.intMost)


static func in_branch(intWho: int, resBranch: SkillBranch) -> int:
	var intOut: int = 0
	for resSkill: Skill in resBranch.arrSkills:
		intOut += rank(intWho, resSkill)
	return intOut


## In the class they have now.
static func spent(intWho: int) -> int:
	var intOut: int = 0
	var resTree: SkillTree = SkillTree.of(class_of(intWho))
	if resTree != null:
		for resBranch: SkillBranch in resTree.arrBranches:
			intOut += in_branch(intWho, resBranch)
	return intOut


## Points left, as far as there is still something to put them in.
static func left(intWho: int) -> int:
	_load()
	var resTree: SkillTree = SkillTree.of(class_of(intWho))
	var intRoom: int = 0
	if resTree != null:
		for resBranch: SkillBranch in resTree.arrBranches:
			for resSkill: Skill in resBranch.arrSkills:
				intRoom += resSkill.intMost - rank(intWho, resSkill)
	return clampi(intPoints - spent(intWho), 0, intRoom)


## Points in this branch before this skill opens.
static func opens_at(resBranch: SkillBranch, resSkill: Skill) -> int:
	var arrOpens: Array[int] = book().arrOpens
	return arrOpens[clampi(resBranch.arrSkills.find(resSkill), 0, arrOpens.size() - 1)]


static func is_open(intWho: int, resBranch: SkillBranch, resSkill: Skill) -> bool:
	return _before(intWho, resBranch, resSkill) >= opens_at(resBranch, resSkill)


## Points in the skills before this one.
static func _before(intWho: int, resBranch: SkillBranch, resSkill: Skill) -> int:
	var intOut: int = 0
	for resOther: Skill in resBranch.arrSkills.slice(0, resBranch.arrSkills.find(resSkill)):
		intOut += rank(intWho, resOther)
	return intOut


static func can_add(intWho: int, resBranch: SkillBranch, resSkill: Skill) -> bool:
	return left(intWho) > 0 and rank(intWho, resSkill) < resSkill.intMost and is_open(intWho, resBranch, resSkill)


static func add(intWho: int, resBranch: SkillBranch, resSkill: Skill) -> void:
	if can_add(intWho, resBranch, resSkill):
		dicRanks[skill_key(intWho, resSkill)] = rank(intWho, resSkill) + 1
		_save()


## A point can always be taken back, unless a later skill of the branch stands on it.
static func can_take(intWho: int, resBranch: SkillBranch, resSkill: Skill) -> bool:
	if rank(intWho, resSkill) <= 0:
		return false
	for resLater: Skill in resBranch.arrSkills.slice(resBranch.arrSkills.find(resSkill) + 1):
		if rank(intWho, resLater) > 0 and _before(intWho, resBranch, resLater) - 1 < opens_at(resBranch, resLater):
			return false
	return true


static func take(intWho: int, resBranch: SkillBranch, resSkill: Skill) -> void:
	if can_take(intWho, resBranch, resSkill):
		dicRanks[skill_key(intWho, resSkill)] = rank(intWho, resSkill) - 1
		_save()


# ---------------------------------------------------------------- gear, and what there is to choose

static func gear(strKey: String) -> GearPiece:
	for resPiece: GearPiece in book().arrGear:
		if resPiece.strKey == strKey:
			return resPiece
	return null


## What you own, in the book's order.
static func owned() -> Array[GearPiece]:
	_load()
	return book().arrGear.filter(func(resPiece: GearPiece) -> bool: return dicGear.has(resPiece.strKey))


static func worn(intWho: int) -> Array[GearPiece]:
	return owned().filter(func(resPiece: GearPiece) -> bool: return dicGear[resPiece.strKey] == intWho)


## From whoever had it, if somebody did. False: they have as much as they can carry.
static func wear(intWho: int, strKey: String) -> bool:
	if not dicGear.has(strKey) or worn(intWho).size() >= book().intSlots:
		return false
	dicGear[strKey] = intWho
	_save()
	return true


static func put_off(strKey: String) -> void:
	if dicGear.has(strKey):
		dicGear[strKey] = INT_NOBODY
		_save()


## One of an offer's is yours now, and the others are gone.
static func choose(objOffer: Offer, strKey: String) -> void:
	if not arrOffers.has(objOffer) or not objOffer.arrKeys.has(strKey):
		return
	arrOffers.erase(objOffer)
	if objOffer.bolSpells:
		arrSpells.append(strKey)
	else:
		dicGear[strKey] = INT_NOBODY
	_save()


## Three that you neither have nor can still choose, or fewer if there are not so many; the same ones whenever you look.
static func _offer(bolSpells: bool, strFrom: String) -> void:
	var arrPool: Array[String] = []
	if bolSpells:
		arrPool.assign(book().arrSpells.filter(func(strKey: String) -> bool: return not arrSpells.has(strKey)))
	else:
		for resPiece: GearPiece in book().arrGear:
			if not dicGear.has(resPiece.strKey):
				arrPool.append(resPiece.strKey)
	for objOther: Offer in arrOffers:
		if objOther.bolSpells == bolSpells:
			for strKey: String in objOther.arrKeys:
				arrPool.erase(strKey)
	if arrPool.is_empty():
		return
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = hash("%s %d" % [strFrom, Campaign.intSeed])
	var objNew: Offer = Offer.new()
	objNew.bolSpells = bolSpells
	while objNew.arrKeys.size() < book().intChoices and not arrPool.is_empty():
		objNew.arrKeys.append(arrPool.pop_at(objRandom.randi_range(0, arrPool.size() - 1)))
	arrOffers.append(objNew)


## Choices and points that wait for you: for the button that leads there.
static func waiting() -> int:
	_load()
	var intOut: int = arrOffers.size()
	for intWho: int in range(people()):
		intOut += left(intWho)
	return intOut


# ---------------------------------------------------------------- finds and side missions

static func side(strKey: String) -> SideMission:
	for resOne: SideMission in book().arrSides:
		if resOne.strKey == strKey:
			return resOne
	return null


static func has_half(resOne: SideMission) -> bool:
	_load()
	return arrHalves.has(resOne.strKey)


static func has_whole(resOne: SideMission) -> bool:
	_load()
	return arrWholes.has(resOne.strKey)


## You know where the rest is, and haven't fetched it.
static func open_sides() -> Array[SideMission]:
	return book().arrSides.filter(func(resOne: SideMission) -> bool: return has_half(resOne) and not has_whole(resOne))


## Still to be found, those for the classes of your team and for you first.
static func _hidden() -> Array[SideMission]:
	var arrTeam: Array[String] = []
	for intWho: int in range(people()):
		arrTeam.append(class_of(intWho))
	var arrOurs: Array[SideMission] = []
	var arrOthers: Array[SideMission] = []
	for resOne: SideMission in book().arrSides:
		if not has_half(resOne):
			(arrOurs if arrTeam.has(resOne.strFor) else arrOthers).append(resOne)
	return arrOurs + arrOthers


## Into the side rooms of a mission that is planned already: a half in place of something that lies there, on a floor each. So nothing else stands anywhere else for it.
static func hide_halves(objPlan: DungeonPlan, intSeed: int) -> void:
	var arrToHide: Array[SideMission] = _hidden().slice(0, book().intHalves)
	var arrFloors: Array[int] = []
	for intLevel: int in range(objPlan.intTop + 1, objPlan.last() + 1):
		if _makes_way(objPlan.arrLevels[intLevel]) != null:
			arrFloors.append(intLevel)
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = hash("halves %d %d" % [intSeed, objPlan.last()])
	for resOne: SideMission in arrToHide:
		if arrFloors.is_empty():
			return
		var objFind: TowerPlan.Find = _makes_way(objPlan.arrLevels[arrFloors.pop_at(objRandom.randi_range(0, arrFloors.size() - 1))])
		objFind.enmWhat = TowerPlan.FindKind.HALF
		objFind.strWhich = resOne.strKey


static func _makes_way(objLevel: TowerPlan.Level) -> TowerPlan.Find:
	for enmKind: TowerPlan.FindKind in ARR_GIVES_WAY:
		for objFind: TowerPlan.Find in objLevel.arrFinds:
			if objFind.enmWhat == enmKind:
				return objFind
	return null


## What is said when you pick it up. It is yours once you are home with it.
static func find_half(strKey: String) -> String:
	arrPending.append(strKey)
	var resOne: SideMission = side(strKey)
	return "%s, for %s. Bring it home, and see what it leads to" % [resOne.strHalf, who_for(resOne.strFor)]


static func to_side(resOne: SideMission) -> void:
	resSide = resOne
	resHeld = null


static func to_job() -> void:
	to_side(null)


static func settings() -> TowerMissionSettings:
	if resHeld == null:
		resHeld = resSide.resSettings.duplicate() as TowerMissionSettings
		resHeld.resSide = resSide
		resHeld.intSeed = absi(hash("%s %d" % [resSide.strKey, Campaign.intSeed])) % 999999 + 1
		Campaign.change(resHeld, resSide.dicSettings)
	return resHeld


## A smaller raid of theirs, with the rest of it in the vault.
static func plan(resFor: TowerMissionSettings) -> DungeonPlan:
	var arrNone: Array[DungeonPlan.Goal] = []
	var objOut: DungeonPlan = DungeonPlan.site(resFor.intSeed, resFor.intTopFloors, resFor.intFloors, resFor.is_quiet(), arrNone, resFor.intFloors, resFor.resSide.resClan)
	hide_halves(objOut, resFor.intSeed)
	return objOut


# ---------------------------------------------------------------- before and after a mission

## What they have gained, in the class they have now.
static func boosts_of(intWho: int) -> Boosts:
	var objOut: Boosts = Boosts.new()
	if not is_on():
		return objOut
	_load()
	var resTree: SkillTree = SkillTree.of(class_of(intWho))
	if resTree != null:
		for resBranch: SkillBranch in resTree.arrBranches:
			for resSkill: Skill in resBranch.arrSkills:
				if rank(intWho, resSkill) > 0:
					objOut.add(resSkill.dicGives, float(rank(intWho, resSkill)))
	for resPiece: GearPiece in worn(intWho):
		objOut.add(resPiece.dicGives)
	for resOne: SideMission in book().arrSides:
		if resOne.strFor == class_of(intWho) and has_half(resOne):
			objOut.add(resOne.dicWhole if has_whole(resOne) else resOne.dicHalf)
	return objOut


## Everybody has what is theirs on, for the mission that begins. All of you are in your own bodies.
static func dress(nodSquad: Squad, nodGrenades: Grenades) -> void:
	arrPending.clear()
	nodSquad.nodPlayer.nodBody.wear_boosts(boosts_of(0), nodSquad.nodPlayer.fltHealth)
	var fltGrenades: float = nodSquad.nodPlayer.nodBody.objBoosts.of(&"grenades")
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.wear_boosts()
		fltGrenades += nodMate.nodBody.objBoosts.of(&"grenades")
	nodGrenades.find(roundi(fltGrenades))
	nodSquad.nodSpells.take_boosts()


## A mission of the campaign is won, for its settings. What it brings, in a few words; empty for one that has brought something before. Call it after Campaign.win().
static func win(resWon: TowerMissionSettings) -> String:
	_load()
	var arrWords: Array[String] = []
	for strKey: String in arrPending:
		if not arrHalves.has(strKey):
			arrHalves.append(strKey)
			arrWords.append(side(strKey).strHalf)
	arrPending.clear()
	var strFrom: String = "%s/%s" % [Campaign.shared().strKey, resWon.resJob.strKey] if resWon.resJob != null else "side/%s" % resWon.resSide.strKey
	if resWon.resSide != null:
		if not arrWholes.has(resWon.resSide.strKey):
			arrWholes.append(resWon.resSide.strKey)
			arrWords.append(resWon.resSide.strWhole)
		to_job()
	if not arrDone.has(strFrom):
		arrDone.append(strFrom)
		intPoints += book().intPoints
		arrWords.append("a skill point each")
		var intWas: int = arrOffers.size()
		_offer(false, strFrom)
		if arrOffers.size() > intWas:
			arrWords.append("gear to choose")
		intWas = arrOffers.size()
		if resWon.resJob != null and resWon.resJob.bolTeaches:
			_offer(true, strFrom)
		if arrOffers.size() > intWas:
			arrWords.append("a spell to learn")
	_save()
	return "" if arrWords.is_empty() else "You bring home: %s" % ", ".join(arrWords)


# ---------------------------------------------------------------- how strong you are, and how strong they are

static func power(intWho: int) -> float:
	_load()
	var resBook: GrowthBook = book()
	var fltOut: float = resBook.fltPlain + resBook.fltPoint * float(spent(intWho)) + (resBook.fltSpell * float(arrSpells.size()) if intWho == 0 else 0.0)
	for resPiece: GearPiece in worn(intWho):
		fltOut += resPiece.fltPower
	for resOne: SideMission in resBook.arrSides:
		if resOne.strFor == class_of(intWho) and has_half(resOne):
			fltOut += resOne.fltWholePower if has_whole(resOne) else resOne.fltHalfPower
	return fltOut


## One number for the four of you, to hold against a mission's level.
static func team_power() -> float:
	var fltOut: float = 0.0
	for intWho: int in range(people()):
		fltOut += power(intWho)
	return fltOut / float(people())


## How many levels the enemies go along with you: 2 for a team of 16 in a mission of 10, -1 for one of 7.
static func follows(intLevel: int, fltPower: float) -> float:
	return clampf((fltPower - float(intLevel)) * book().fltFollows, -book().fltMostLevels, book().fltMostLevels)


## The share of guards who are veterans, or who wear armour, for a team as strong as yours is. fltShare: as the mission has it at its own level.
static func tougher(resFor: TowerMissionSettings, fltShare: float) -> float:
	var intLevel: int = resFor.level()
	if intLevel <= 0 or not is_on():
		return fltShare
	return clampf(fltShare + follows(intLevel, team_power()) * book().fltTougher, 0.0, maxf(1.0 - book().fltOrdinary, fltShare))


static func chance(intLevel: int) -> Chance:
	var fltLead: float = team_power() - float(intLevel)
	if fltLead >= book().fltEasy:
		return Chance.EASY
	return Chance.HARD if fltLead <= -book().fltHard else Chance.EVEN


## For the briefing. The numbers only while testing.
static func chance_words(intLevel: int) -> String:
	var strOut: String = (["Easy, for the four of you as you are", "An even fight, for the four of you as you are", "Hard, for the four of you as you are"] as Array[String])[chance(intLevel)]
	if GameSettings.bolDebug:
		strOut += " (team %.1f, mission %d, enemies %.1f)" % [team_power(), intLevel, float(intLevel) + follows(intLevel, team_power())]
	return strOut
