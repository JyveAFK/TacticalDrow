class_name RaidKnown
extends RefCounted
## What you know of the raid's building (DungeonPlan): what the briefing told, and what you have seen since. The maps draw it, and the screen says no more than it.
##
## How much the briefing tells is TowerMissionSettings.fltIntel; later the team's hackers and seers can tell more with tell().

enum State { UNKNOWN, TOLD, SEEN }

var objPlan: DungeonPlan
var fltIntel: float = 0.0
## What you are here for, in a word.
var strGoal: String = "data"
## By floor, then by the numbers of its areas and of what is to find there.
var arrAreas: Array[Array] = []
var arrFinds: Array[Array] = []


## dicBefore: what you knew of each floor when you were last here, as in arrAreas.
func _init(objNewPlan: DungeonPlan, fltNewIntel: float, strNewGoal: String = "data", dicBefore: Dictionary[int, Array] = {}) -> void:
	objPlan = objNewPlan
	fltIntel = fltNewIntel
	strGoal = strNewGoal
	for intLevel: int in range(objPlan.arrLevels.size()):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		var arrStates: Array[State] = []
		var arrBefore: Array = dicBefore.get(intLevel, [])
		for objArea: TowerPlan.Area in objLevel.arrAreas:
			if arrStates.size() < arrBefore.size() and arrBefore[arrStates.size()] != State.UNKNOWN:
				arrStates.append(State.TOLD)
				continue
			# Of the floors under the one you are sent to nobody tells you anything.
			var bolTold: bool = fltIntel > 0.0 and intLevel <= objPlan.last() and (objPlan.is_top(intLevel) or objArea.fltSecret <= fltIntel)
			arrStates.append(State.TOLD if bolTold or intLevel == 0 else State.UNKNOWN)
		arrAreas.append(arrStates)
		var arrLying: Array[State] = []
		for objFind: TowerPlan.Find in objLevel.arrFinds:
			arrLying.append(State.TOLD if fltIntel >= 1.0 and objFind.enmWhat != TowerPlan.FindKind.CARD else State.UNKNOWN)
		arrFinds.append(arrLying)


## Somebody tells you all about a floor.
func tell(intLevel: int) -> void:
	if intLevel >= arrAreas.size():
		return
	for intI: int in range(arrAreas[intLevel].size()):
		arrAreas[intLevel][intI] = maxi(arrAreas[intLevel][intI] as int, State.TOLD) as State
	for intI: int in range(arrFinds[intLevel].size()):
		arrFinds[intLevel][intI] = maxi(arrFinds[intLevel][intI] as int, State.TOLD) as State


## You are at this spot (in the plan): you see the room you are in, or the corridor as far as nothing is across it. True: that was new.
func see(intLevel: int, vc3At: Vector3) -> bool:
	var intArea: int = objPlan.area_at(intLevel, vc3At)
	if intArea < 0 or arrAreas[intLevel][intArea] == State.SEEN:
		return false
	arrAreas[intLevel][intArea] = State.SEEN
	var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
	for intBeside: int in objLevel.arrAreas[intArea].arrBeside: # Not walked through, but seen from here.
		arrAreas[intLevel][intBeside] = maxi(arrAreas[intLevel][intBeside] as int, State.TOLD) as State
	for intI: int in range(objLevel.arrFinds.size()):
		if objPlan.area_at(intLevel, objLevel.arrFinds[intI].vc3At) == intArea:
			arrFinds[intLevel][intI] = State.SEEN
	return true


func is_known(intLevel: int, vc3At: Vector3) -> bool:
	var intArea: int = objPlan.area_at(intLevel, vc3At)
	return intArea >= 0 and arrAreas[intLevel][intArea] != State.UNKNOWN


## Whether you know anything of a floor at all, such as what it is.
func knows_floor(intLevel: int) -> bool:
	return arrAreas[intLevel].any(func(enmOne: State) -> bool: return enmOne != State.UNKNOWN)


## How much of a floor you have been in or been told of, 0 to 1.
func share(intLevel: int) -> float:
	return 1.0 - float(arrAreas[intLevel].count(State.UNKNOWN)) / float(maxi(arrAreas[intLevel].size(), 1))


## Where a floor leads: the way down, or what you came for on the last.
func way_on(intLevel: int) -> Vector3:
	if intLevel == objPlan.last():
		return objPlan.vc3Goal
	if objPlan.arrLevels[intLevel].enmDown == TowerPlan.Way.LIFT:
		var vc2At: Vector2 = objPlan.cabin_of(intLevel, false)
		return Vector3(vc2At.x, objPlan.height_of(intLevel), vc2At.y)
	return objPlan.stairs_top(intLevel)


func knows_way_on(intLevel: int) -> bool:
	return is_known(intLevel, way_on(intLevel))


## The door on a floor that wants the key card and hasn't had it, or null.
func shut_door(intLevel: int) -> TowerPlan.Door:
	for objDoor: TowerPlan.Door in objPlan.arrLevels[intLevel].arrDoors:
		if objDoor.enmLock == TowerPlan.Lock.CARD:
			return objDoor
	return null


## Whether you know of a door: of the place on either side of it.
func knows_door(intLevel: int, objDoor: TowerPlan.Door) -> bool:
	var vc3Off: Vector3 = Vector3.RIGHT if objDoor.bolAcross else Vector3.BACK
	return is_known(intLevel, objDoor.vc3At + vc3Off) or is_known(intLevel, objDoor.vc3At - vc3Off)


## Where the key card of a floor lies, if you know, or Vector3.INF.
func card_at(intLevel: int) -> Vector3:
	var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
	for intI: int in range(objLevel.arrFinds.size()):
		if objLevel.arrFinds[intI].enmWhat == TowerPlan.FindKind.CARD and arrFinds[intLevel][intI] != State.UNKNOWN:
			return objLevel.arrFinds[intI].vc3At
	return Vector3.INF


# ---------------------------------------------------------------- the briefing's words

## The way down in a few lines, as far as it is known. bolFirst: with what somebody who has never been on a raid should know.
func route(bolFirst: bool = true) -> Array[String]:
	var arrOut: Array[String] = []
	if fltIntel <= 0.0:
		arrOut.append("Nobody has been inside. All we have is the roof to land on.")
		return arrOut
	arrOut.append("Land on the roof. %d small floors lead down to a lift." % objPlan.intTop)
	for intLevel: int in range(objPlan.intTop, objPlan.last() + 1):
		var strLine: String = _line(intLevel)
		if strLine != "":
			arrOut.append(strLine)
	if bolFirst:
		arrOut.append("A locked door opens with the key card that lies on its floor.")
		arrOut.append("Side rooms are off the way, and always worth a look.")
	arrOut.append("Then a lift down there takes you straight back to the roof.")
	return arrOut


func _line(intLevel: int) -> String:
	if intLevel == objPlan.intTop:
		return "The lift goes %d floors down, into the skyscraper itself, and no further." % (objPlan.storey_of(intLevel + 1) - objPlan.storey_of(intLevel))
	var strFloor: String = "Floor %d" % objPlan.storey_of(intLevel)
	if not knows_floor(intLevel):
		return strFloor + ": nothing known."
	strFloor += ", %s: " % objPlan.arrLevels[intLevel].strName.to_lower()
	var arrBits: Array[String] = []
	if intLevel == objPlan.last():
		arrBits.append("the %s is here" % strGoal)
	elif not knows_way_on(intLevel):
		arrBits.append("way down not known")
	else:
		arrBits.append("%s at the %s end" % ["long stairs" if objPlan.arrLevels[intLevel].enmDown == TowerPlan.Way.LONG_STAIRS else "stairs", side_name(way_on(intLevel).x)])
	var objDoor: TowerPlan.Door = shut_door(intLevel)
	if objDoor != null and knows_door(intLevel, objDoor):
		arrBits.append("a locked door on the way")
	return strFloor + ", ".join(arrBits) + "."


## As the maps are drawn.
static func side_name(fltX: float) -> String:
	return "left" if fltX < 0.0 else "right"
