class_name CheckFinds
extends RefCounted
## What there is to find in the raid's side rooms, for check_raid.gd, on the quiet way in: each does what it should, what you hold a button for says it has been used, and nothing of
## it is left the next time, but for the journal.

var nodCheck: Node
var nodWorld: DrowWorld
var nodExplore: RaidExplore
var arrSeen: Array[TowerPlan.FindKind] = []


func _init(nodNewCheck: Node, nodNewWorld: DrowWorld) -> void:
	nodCheck = nodNewCheck
	nodWorld = nodNewWorld
	nodExplore = nodWorld.nodMission.nodExplore


func _expect(bolRight: bool, strWhat: String) -> bool:
	return nodCheck.call("_expect", bolRight, strWhat)


func _seconds(fltLong: float) -> void:
	for intI: int in range(ceili(fltLong * 60.0)):
		await nodWorld.get_tree().physics_frame


func check(intLevel: int, objFind: TowerPlan.Find) -> void:
	var objPlan: DungeonPlan = nodExplore.objPlan
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	var nodRifle: Rifle = nodPlayer.nodRifle
	var nodSpells: Spells = nodWorld.nodSquad.nodSpells
	var arrGrenades: Array[int] = nodWorld.nodGrenades.arrLeft.duplicate()
	var fltMost: float = nodPlayer.nodBody.fltMost
	var fltPool: float = nodSpells.pool()
	var intFiles: int = _count(objPlan.resClan.arrFiles, objPlan.resClan)
	var intFound: int = _count(objPlan.resClan.arrFound, objPlan.resClan)
	var intStory: int = Journal.count(ClanLore.story())
	arrSeen.append(objFind.enmWhat)
	nodPlayer.nodWalker.teleport(Transform3D(Basis.IDENTITY, nodWorld.nodTower.to_global(objFind.vc3At) + Vector3.UP * 0.1))
	await _seconds(0.5)
	if objFind.is_standing():
		var nodLook: FindLook = nodExplore.dicStanding[objFind]
		nodCheck.call("look_at", nodLook.nodButton.global_position)
		await _seconds(0.1)
		_expect(nodWorld.nodMission.nodButton == nodLook.nodButton and not nodExplore.arrTaken.has(objFind), "The %s stands there, its button in reach" % FindLook.DIC_NAMES[objFind.enmWhat])
		Input.action_press("move_use")
		await _seconds(nodLook.nodButton.fltSeconds * 0.5)
		_expect(nodLook.nodScreen.enmLook == UseScreen.Look.BUSY, "Its screen shows how far you are")
		await _seconds(nodLook.nodButton.fltSeconds * 0.5 + 0.2)
		Input.action_release("move_use")
		_expect(nodLook.nodScreen.is_done() and not nodLook.nodButton.is_usable(), "Used, it says so, and can't be used again")
	_expect(nodExplore.arrTaken.has(objFind) and nodExplore.fltNote > 0.0, "%s: %s" % [TowerPlan.FindKind.keys()[objFind.enmWhat], nodExplore.strNote])
	match objFind.enmWhat:
		TowerPlan.FindKind.ARMOUR:
			_expect(is_equal_approx(nodPlayer.nodBody.fltMost, fltMost + nodWorld.nodMission.resSettings.fltArmour), "Armour: %.0f health instead of %.0f" % [nodPlayer.nodBody.fltMost, fltMost])
		TowerPlan.FindKind.INTEL:
			_expect(nodExplore.objKnown.share(intLevel) == 1.0 and nodExplore.objKnown.share(mini(intLevel + 1, objPlan.intFloors)) == 1.0, "Plans: all of this floor and the next is on the map")
		TowerPlan.FindKind.RADIO:
			await _check_radio(intLevel)
		TowerPlan.FindKind.PANEL:
			if nodWorld.nodTower.has_method("is_dark"):
				_expect(nodWorld.nodTower.call("is_dark", intLevel + 1) as bool and not nodWorld.nodTower.call("is_dark", intLevel) as bool, "The floor below is dark, this one isn't")
		TowerPlan.FindKind.ARMOURY:
			var bolMore: bool = true
			for intI: int in range(arrGrenades.size()):
				bolMore = bolMore and nodWorld.nodGrenades.arrLeft[intI] == arrGrenades[intI] + 1
			_expect(bolMore, "One more of each grenade")
			if _expect(nodRifle.arrGuns.size() == Rifle.INT_CARRIES + 1, "A third gun on the key"):
				var strGun: String = nodRifle.arrGuns[-1].strKey
				nodRifle.take(strGun)
				await _seconds(1.5)
				_expect(nodRifle.objGun.strKey == strGun and nodRifle.intRounds > 0, "You can take it in your hands: %s" % nodRifle.resSettings.strName)
				nodRifle.take(nodRifle.arrGuns[0].strKey)
				await _seconds(1.5)
		TowerPlan.FindKind.TRINKET:
			_expect(is_equal_approx(nodSpells.pool(), fltPool + nodWorld.nodMission.resSettings.fltTrinket) and nodSpells.mana() > fltPool, "A trinket: %.0f mana instead of %.0f" % [nodSpells.mana(), fltPool])
		TowerPlan.FindKind.FILES:
			_expect(_count(objPlan.resClan.arrFiles, objPlan.resClan) == intFiles + 1, "In the journal, of %s; true name: %s" % [objPlan.resClan.strName, Journal.true_name(objPlan.resClan)])
		TowerPlan.FindKind.LORE:
			_expect(_count(objPlan.resClan.arrFound, objPlan.resClan) == intFound + 1, "In the journal, of %s" % objPlan.resClan.strName)
		TowerPlan.FindKind.DIARY:
			_expect(Journal.count(ClanLore.story()) == intStory + 1, "In the journal, of %s" % ClanLore.story().strName)


static func _count(arrTexts: Array[LoreText], resClan: ClanLore) -> int:
	return arrTexts.filter(func(resText: LoreText) -> bool: return Journal.has(resClan, resText)).size()


## Somebody is sent a long way: you hear it, and see it on the map.
func _check_radio(intLevel: int) -> void:
	var nodRadio: GuardRadio = nodExplore.nodRadio
	for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[intLevel]:
		if nodGuard.nodBody.bolDown:
			continue
		nodGuard.go_to(nodWorld.nodTower.stairs_foot(intLevel - 1) if nodGuard.global_position.distance_to(nodWorld.nodTower.stairs_foot(intLevel - 1)) > 12.0 else nodWorld.nodPlayer.nodWalker.global_position)
		nodRadio.arrLines.clear()
		nodRadio.fltTalk = 1000.0
		nodRadio.fltWait = 0.0
		await _seconds(0.5)
		_expect(nodRadio.movers().has(nodGuard) and nodRadio.fltSays > 0.0 and not nodRadio.bolTalk, "The radio: %s" % nodRadio.strSays)
		nodGuard.forget_goal()
		break
	await _check_talk(intLevel)


## They gossip, which is in the journal once you have heard it out; stop when somebody here knows of you; call whoever fell, and get more nervous with each who doesn't answer.
func _check_talk(intLevel: int) -> void:
	var nodRadio: GuardRadio = nodExplore.nodRadio
	var resClan: ClanLore = nodExplore.objPlan.resClan
	var arrHere: Array[CorpGuard] = _guards_up(intLevel)
	_expect(nodRadio.nerves() == GuardRadio.Nerves.CALM and not nodRadio.is_fight(), "Nobody has fallen: they are calm")
	nodRadio.fltTalk = 0.0
	nodRadio.fltWait = 0.0
	await _seconds(0.1)
	var resFirst: LoreText = nodRadio.resTold
	if not _expect(resFirst != null and resClan.arrGossip.has(resFirst) and not Journal.has(resClan, resFirst), "They gossip about their bosses"):
		return
	arrHere[0].bolAlert = true
	await _seconds(0.1)
	_expect(nodRadio.arrLines.is_empty() and not Journal.has(resClan, resFirst), "With somebody here who knows of you they stop in the middle")
	arrHere[0].bolAlert = false
	await _hear_out()
	_expect(Journal.has(resClan, resFirst), "Heard out, it is in the journal: %s" % resFirst.strTitle)
	# On the floor above, where nobody finds them.
	var arrAbove: Array[CorpGuard] = _guards_up(intLevel - 1)
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = QuietWay.FLT_BLOW
	arrAbove[0].nodBody.take_hit(objHit)
	await _seconds(nodRadio.resTalk.fltMissed * 0.5)
	_expect(nodRadio.intSilent == 0, "Nobody misses them at once")
	await _seconds(nodRadio.resTalk.fltMissed * 0.5 + 1.0)
	nodRadio.fltWait = 0.0
	await _seconds(0.1)
	_expect(nodRadio.intSilent == 1 and nodRadio.nerves() == GuardRadio.Nerves.UNEASY and nodRadio.strSays.contains(nodRadio.post(intLevel - 1, 0)), "Then they are called: %s" % nodRadio.strSays)
	nodRadio.intSilent = nodRadio.intLeft
	await _hear_out()
	_expect(nodRadio.nerves() == GuardRadio.Nerves.SCARED and nodRadio.arrSaid.any(func(strTalk: String) -> bool: return resClan.arrFears.any(func(resText: LoreText) -> bool: return resText.strText == strTalk) or nodRadio.resTalk.arrScared.has(strTalk)), "With many silent they are scared: %s" % nodRadio.strSays)
	nodRadio.intSilent = 1


func _guards_up(intLevel: int) -> Array[CorpGuard]:
	var arrOut: Array[CorpGuard] = []
	for nodGuard: CorpGuard in nodWorld.nodMission.dicGuards[intLevel]:
		if not nodGuard.nodBody.bolDown:
			arrOut.append(nodGuard)
	return arrOut


## All of what they are saying, or else of the next thing they say.
func _hear_out() -> void:
	var nodRadio: GuardRadio = nodExplore.nodRadio
	for intI: int in range(2):
		nodRadio.fltTalk = 0.0
		for intTick: int in range(20):
			nodRadio.fltWait = 0.0
			await nodWorld.get_tree().physics_frame
			if nodRadio.arrLines.is_empty():
				break


## What they can say: one screen wide, each with a key of its own, and nobody gives the true name away.
func _check_words() -> void:
	for resClan: ClanLore in ClanLore.clans():
		var arrKeys: Array[String] = []
		for resText: LoreText in resClan.all():
			if arrKeys.has(resText.strKey):
				_expect(false, "%s: two texts with the key %s" % [resClan.strName, resText.strKey])
			arrKeys.append(resText.strKey)
		var bolFits: bool = not resClan.arrGossip.is_empty() and not resClan.arrFears.is_empty()
		for resText: LoreText in resClan.arrGossip + resClan.arrFears:
			for strLine: String in resText.strText.split("\n"):
				bolFits = bolFits and strLine.length() <= 90
			for strWord: String in resClan.arrTrueName:
				bolFits = bolFits and (strWord.length() < 4 or resClan.strName.contains(strWord) or not resText.strText.contains(strWord))
		_expect(bolFits, "%s: what the guards say fits and tells no true name" % resClan.strName)


## The rest, once you have been on every floor: an archive that has nothing new, and the page on the setup screen.
func finish() -> void:
	print("[Check] To find in this raid besides cards: %s" % [arrSeen.map(func(enmWhat: TowerPlan.FindKind) -> String: return FindLook.DIC_NAMES[enmWhat])])
	_check_words()
	_expect(arrSeen.size() >= 7, "%d things to find" % arrSeen.size())
	var resClan: ClanLore = nodExplore.objPlan.resClan
	nodExplore._read("All of it", resClan, resClan.arrFound, 1)
	_expect(nodWorld.nodKeys.enmPage == KeysScreen.Page.JOURNAL, "After a find the setup screen opens on the journal")
	while Journal.add_next(resClan, resClan.all()) != null:
		pass
	_expect(Journal.true_name(resClan) == "  ".join(resClan.arrTrueName), "With all files you know their true name: %s" % Journal.true_name(resClan))
	nodExplore._read("Nothing", resClan, resClan.arrFound, 1)
	_expect(nodExplore.objKnown.share(2) == 1.0, "With nothing new to read you get a plan: %s" % nodExplore.strNote)
	nodWorld.nodKeys.open()
	await nodWorld.get_tree().process_frame
	_expect(nodWorld.nodKeys.nodLists.get_child(0) is JournalView and not Journal.is_new(resClan, resClan.arrFound[0]), "The journal shows it, and then it isn't new any more")
	nodWorld.nodKeys.hide()
	Journal.bolLoaded = false
	_expect(Journal.count(resClan) == resClan.all().size(), "The journal is kept")


## For another go.
func check_cleared() -> void:
	var nodRifle: Rifle = nodWorld.nodPlayer.nodRifle
	_expect(nodRifle.arrGuns.size() == Rifle.INT_CARRIES and nodWorld.nodSquad.nodSpells.pool() == MagicSettings.FLT_POOL and not nodWorld.nodMission.nodExplore.nodRadio.bolOn, "The gun, the trinket and the radio were for one mission")
