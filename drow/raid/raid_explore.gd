class_name RaidExplore
extends Node
## Finding your way in the raid, a part of TowerMission (only with a DungeonPlan): key cards and the doors they open, barred doors that open from one side, what there is in
## the side rooms (never needed, always worth it: _take() says what each does), and the map that fills in as you go (RaidKnown). Tells the screen what to look for next, and no more than you know.

## This near, you take what lies there, or open a barred door, or see that a door is locked. Metres.
const FLT_TAKES: float = 1.5
const FLT_DOOR_NEAR: float = 2.2
const FLT_EVERY: float = 0.1
const FLT_NOTE: float = 5.0

var nodMission: TowerMission
var nodTower: Tower
var objPlan: DungeonPlan
var objKnown: RaidKnown
## What has been taken or used, what lies in the scene now, and what stands there, used or not.
var arrTaken: Array[TowerPlan.Find] = []
var dicLying: Dictionary[TowerPlan.Find, FindLook] = {}
var dicStanding: Dictionary[TowerPlan.Find, FindLook] = {}
var nodRadio: GuardRadio = GuardRadio.new()
## Locked doors you have been at: said once.
var arrTried: Array[TowerPlan.Door] = []
var fltArmour: float = 0.0
var intBarsLifted: int = 0
## The doors that were locked or barred until you came (DungeonPlan.door_key()).
var arrOpened: Array[String] = []
var strNote: String = ""
var fltNote: float = 0.0
var fltWait: float = 0.0
var nodTake: AudioStreamPlayer
var nodOpen: AudioStreamPlayer


func setup(nodNewMission: TowerMission) -> void:
	name = "RaidExplore"
	nodMission = nodNewMission
	nodTower = nodMission.nodTower
	objPlan = nodTower.objPlan as DungeonPlan
	objKnown = nodMission.resSettings.known(objPlan)
	nodTake = nodMission._sound("res://drow/sound/done.wav", -10.0)
	nodOpen = nodMission._sound("res://drow/sound/reload.wav", -4.0)
	add_child(nodRadio)
	nodRadio.setup(nodMission, objPlan)
	nodTower.nodFloors.made.connect(_lay_out)
	nodTower.nodFloors.dropped.connect(_put_away)


## What you wear stays yours no longer than the mission.
func clear() -> void:
	if fltArmour > 0.0:
		var nodBody: HitBody = nodMission.nodPlayer.nodBody
		nodBody.fltMost -= fltArmour
		nodBody.fltHealth = minf(nodBody.fltHealth, nodBody.fltMost)
		for nodMate: TeamMate in nodMission.nodSquad.arrMates:
			nodMate.nodBody.fltMost -= fltArmour
			nodMate.nodBody.fltHealth = minf(nodMate.nodBody.fltHealth, nodMate.nodBody.fltMost)
		fltArmour = 0.0


func note(strNew: String) -> void:
	strNote = strNew
	fltNote = FLT_NOTE


# ---------------------------------------------------------------- what lies about

func _lay_out(intLevel: int) -> void:
	for objFind: TowerPlan.Find in objPlan.arrLevels[intLevel].arrFinds:
		var bolStands: bool = objFind.is_standing()
		if dicLying.has(objFind) or dicStanding.has(objFind) or (arrTaken.has(objFind) and not bolStands):
			continue
		var nodNew: FindLook = FindLook.new()
		nodNew.setup(objFind, objPlan.resClan.bolShrine, arrTaken.has(objFind), Tower.ARR_RENDER_LAYERS[intLevel % 2])
		nodTower.add_child(nodNew) # So it moves with the floating origin.
		if bolStands:
			nodNew.used.connect(_take.bind(intLevel, objFind))
			dicStanding[objFind] = nodNew
		else:
			dicLying[objFind] = nodNew


func _put_away(intLevel: int) -> void:
	for objFind: TowerPlan.Find in objPlan.arrLevels[intLevel].arrFinds:
		for dicWhere: Dictionary[TowerPlan.Find, FindLook] in [dicLying, dicStanding] as Array[Dictionary]:
			if dicWhere.has(objFind):
				dicWhere[objFind].queue_free()
				dicWhere.erase(objFind)


func _process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)


# ---------------------------------------------------------------- each tick, from TowerMission

func tick(fltDelta: float) -> void:
	nodRadio.tick(fltDelta)
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = FLT_EVERY
	var intLevel: int = nodMission.intHere
	var vc3Here: Vector3 = nodTower.to_local(nodMission.nodPlayer.nodWalker.global_position)
	if absf(vc3Here.y - objPlan.height_of(intLevel)) > 1.5: # On the stairs.
		return
	objKnown.see(intLevel, vc3Here)
	for objFind: TowerPlan.Find in objPlan.arrLevels[intLevel].arrFinds:
		if dicLying.has(objFind) and _flat(objFind.vc3At, vc3Here) < FLT_TAKES:
			_take(intLevel, objFind)
	for objDoor: TowerPlan.Door in objPlan.arrLevels[intLevel].arrDoors:
		if objDoor.enmLock != TowerPlan.Lock.NONE and _flat(objDoor.vc3At, vc3Here) < FLT_DOOR_NEAR:
			_try_door(intLevel, objDoor, vc3Here)


static func _flat(vc3A: Vector3, vc3B: Vector3) -> float:
	return Vector2(vc3A.x - vc3B.x, vc3A.z - vc3B.z).length()


func _take(intLevel: int, objFind: TowerPlan.Find) -> void:
	arrTaken.append(objFind)
	objKnown.arrFinds[intLevel][objPlan.arrLevels[intLevel].arrFinds.find(objFind)] = RaidKnown.State.UNKNOWN # It isn't there any more.
	if dicLying.has(objFind):
		dicLying[objFind].queue_free()
		dicLying.erase(objFind)
	nodTake.play()
	match objFind.enmWhat:
		TowerPlan.FindKind.CARD:
			var objDoor: TowerPlan.Door = objKnown.shut_door(intLevel)
			if objDoor != null:
				nodTower.unlock(intLevel, objDoor)
				arrOpened.append(DungeonPlan.door_key(intLevel, objDoor))
				note("Key card: the locked door on this floor is open")
		TowerPlan.FindKind.ARMOUR:
			_wear(nodMission.resSettings.fltArmour)
			note("Armour for everybody: %d more health until you are out" % roundi(nodMission.resSettings.fltArmour))
		TowerPlan.FindKind.INTEL:
			objKnown.tell(intLevel)
			objKnown.tell(intLevel + 1)
			note("Security's plans: this floor%s on your map (%s)" % [" and the next are" if intLevel < objPlan.intFloors else " is", GameSettings.prompt_text("city_map")])
		TowerPlan.FindKind.RADIO:
			nodRadio.switch_on()
			note("A guard's radio: you hear them talk, and see who is on the move on your map (%s)" % GameSettings.prompt_text("city_map"))
		TowerPlan.FindKind.PANEL:
			if nodTower.has_method("cut_lights"):
				nodTower.call("cut_lights", intLevel + 1)
			note("The lights on the floor below are out")
		TowerPlan.FindKind.ARMOURY:
			_arm()
		TowerPlan.FindKind.TRINKET:
			_wear_trinket()
		TowerPlan.FindKind.FILES:
			_read("Private files", objPlan.resClan, objPlan.resClan.arrFiles, intLevel)
		TowerPlan.FindKind.LORE:
			_read("The mirror shows" if objPlan.resClan.bolShrine else "Their archive", objPlan.resClan, objPlan.resClan.arrFound, intLevel)
		TowerPlan.FindKind.DIARY:
			_read("A diary", ClanLore.story(), ClanLore.story().arrFound, intLevel)
		TowerPlan.FindKind.HALF:
			note(Growth.find_half(objFind.strWhich))


## Some more of each grenade, and a gun that nobody of yours has.
func _arm() -> void:
	var nodGrenades: Grenades = nodMission.nodFight.nodGrenades
	nodGrenades.find(nodMission.resSettings.intMoreGrenades)
	var arrGuns: Array[String] = Rifle.DIC_CLASS_GUNS.keys()
	for intI: int in range(Squad.INT_MATES):
		for strTheirs: String in TeamClass.picked(intI).arrGuns:
			arrGuns.erase(strTheirs)
	if arrGuns.is_empty(): # They have them all.
		arrGuns = Rifle.DIC_CLASS_GUNS.keys()
	var strKey: String = arrGuns.pick_random()
	nodMission.nodPlayer.nodRifle.find_gun(strKey)
	note("More grenades, and a gun: %s (hold %s and scroll)" % [Rifle.settings_of(strKey).strName.to_lower(), GameSettings.prompt_text("drow_weapons").get_slice(",", 0)])


## With magic switched off it is armour, a little.
func _wear_trinket() -> void:
	var nodSpells: Spells = nodMission.nodSquad.nodSpells
	var fltMore: float = nodMission.resSettings.fltTrinket
	if nodSpells.resMagic.bolOn:
		nodSpells.wear_trinket(fltMore)
		note("A strange trinket: %d more mana until you are out" % roundi(fltMore))
		return
	_wear(fltMore * 0.5)
	note("A strange trinket: %d more health for everybody until you are out" % roundi(fltMore * 0.5))


## Into the journal. Once you have read all there is of a kind, there is a plan of the next floor with it instead.
func _read(strWhere: String, resClan: ClanLore, arrFrom: Array[LoreText], intLevel: int) -> void:
	var resText: LoreText = Journal.add_next(resClan, arrFrom)
	if resText == null:
		objKnown.tell(mini(intLevel + 1, objPlan.intFloors))
		note("Nothing new to read, but a plan of the %s: it is on your map (%s)" % ["next floor" if intLevel < objPlan.intFloors else "floor", GameSettings.prompt_text("city_map")])
		return
	KeysScreen.enmPage = KeysScreen.Page.JOURNAL # There it opens.
	note("%s: \"%s\". It is in your journal (%s)" % [strWhere, resText.strTitle, GameSettings.prompt_text("drow_setup")])


func _wear(fltMore: float) -> void:
	fltArmour += fltMore
	var arrAll: Array[HitBody] = [nodMission.nodPlayer.nodBody]
	for nodMate: TeamMate in nodMission.nodSquad.arrMates:
		arrAll.append(nodMate.nodBody)
	for nodBody: HitBody in arrAll:
		nodBody.fltMost += fltMore
		if not nodBody.bolDown:
			nodBody.fltHealth += fltMore


func _try_door(intLevel: int, objDoor: TowerPlan.Door, vc3Here: Vector3) -> void:
	var fltSide: float = signf(vc3Here.x - objDoor.vc3At.x if objDoor.bolAcross else vc3Here.z - objDoor.vc3At.z)
	if objDoor.enmLock == TowerPlan.Lock.BAR and fltSide == signf(objDoor.fltOpensFrom):
		nodTower.unlock(intLevel, objDoor)
		arrOpened.append(DungeonPlan.door_key(intLevel, objDoor))
		intBarsLifted += 1
		nodOpen.play()
		note("You lift the bar: a short way back")
		return
	if arrTried.has(objDoor):
		return
	arrTried.append(objDoor)
	note("Barred from the other side" if objDoor.enmLock == TowerPlan.Lock.BAR else "Locked. Somewhere on this floor is a key card")


# ---------------------------------------------------------------- what to do next

## What to look for on your floor.
func quest() -> String:
	var intLevel: int = nodMission.intHere
	var objDoor: TowerPlan.Door = objKnown.shut_door(intLevel)
	if objDoor != null and objKnown.card_at(intLevel) != Vector3.INF:
		return "get the key card"
	if objDoor != null and (arrTried.has(objDoor) or objKnown.knows_door(intLevel, objDoor)):
		return "find the key card"
	if objKnown.knows_way_on(intLevel):
		return nodMission.resSettings.strTake if intLevel == objPlan.last() else nodMission._way_name()
	return "find the %s" % objKnown.strGoal if intLevel == objPlan.last() else "find the way down"


## Where that is, or Vector3.INF if you don't know.
func target() -> Vector3:
	var intLevel: int = nodMission.intHere
	if objKnown.shut_door(intLevel) != null:
		var vc3Card: Vector3 = objKnown.card_at(intLevel)
		if vc3Card != Vector3.INF:
			return nodTower.to_global(vc3Card)
		return Vector3.INF if objKnown.knows_door(intLevel, objKnown.shut_door(intLevel)) or not objKnown.knows_way_on(intLevel) else nodTower.to_global(objKnown.way_on(intLevel))
	return nodTower.to_global(objKnown.way_on(intLevel)) if objKnown.knows_way_on(intLevel) else Vector3.INF
