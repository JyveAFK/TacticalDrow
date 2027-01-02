extends SceneTree
## Checks the hand-made rooms (TowerRooms) and the buildings made of them, the wide one (WidePlan) and the raid (DungeonPlan): the drawings are the right size and use only known letters, every
## door and the ends of the middle rows are free, and in each of a few buildings you can walk from where you come in to every door, the way down, the
## cameras' switch, the big fans, the data and the lift out. Nobody can fall out of any of them, or of the first tower. In the raid also: to the key card before the locked door, and not past that without it.
##   godot --headless --path . -s drow/tools/check_rooms.gd   It must end in "ALL GOOD". Half a minute. -- seeds=30 for more buildings, -- show=5 draws the floors of a wide one, -- raid=5 those of a raid, -- campaign looks at the campaign's only.

const STR_LETTERS: String = ".^-|+#=Hdtbrkl" + "TcCpPsBaSOe"
const INT_SEEDS: int = 10
const INT_FLOORS: int = 5
const INT_RAID_TOP: int = 2
const INT_RAID_FLOORS: int = 6
## A walk across a floor is never longer than this, metres.
const FLT_LONGEST: float = 150.0

## For _check_shut(): the size of a step, metres.
const FLT_AIR: float = 0.5

var intWrong: int = 0
var intAirSeen: int = 0
var fltShortest: float = INF
var fltLongest: float = 0.0
var intMostParts: int = 0
var intMostTime: int = 0
var intFloorsSeen: int = 0
var intGates: int = 0
var intBars: int = 0
var intFinds: int = 0
var intFans: int = 0


func _initialize() -> void:
	_check_all.call_deferred()


func _wrong(strWhat: String) -> void:
	intWrong += 1
	print("WRONG: ", strWhat)


func _check_all() -> void:
	for objRoom: TowerRooms.Room in TowerRooms.all():
		_check_room(objRoom)
	for arrRows: Array in TowerRooms.ARR_LOBBIES:
		if arrRows.size() != TowerRooms.INT_DEEP or arrRows.any(func(strRow: String) -> bool: return strRow.length() != 5):
			_wrong("A lobby isn't 5 by 10")
	_check_looks()
	Growth.strPath = "user://drow_growth_tool.cfg" # Nobody has anything yet.
	Growth.start_afresh()
	print("%d rooms looked at" % TowerRooms.all().size())
	var intFirst: int = 1
	var intSeeds: int = INT_SEEDS
	var bolCampaign: bool = false
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("seeds="):
			intSeeds = int(strArg.trim_prefix("seeds="))
		elif strArg.begins_with("from="):
			intFirst = int(strArg.trim_prefix("from="))
		elif strArg == "campaign":
			bolCampaign = true
		elif strArg.begins_with("show="):
			_show(WidePlan.build(int(strArg.trim_prefix("show=")), INT_FLOORS, true))
			quit()
			return
		elif strArg.begins_with("raid="):
			_show(DungeonPlan.raid(int(strArg.trim_prefix("raid=")), INT_RAID_TOP, INT_RAID_FLOORS, true))
			quit()
			return
	for intSeed: int in range(intFirst, intFirst + intSeeds):
		if bolCampaign:
			await _check_campaign(intSeed)
			continue
		await _check_building(WidePlan.build(intSeed, INT_FLOORS, true), "Building %d" % intSeed)
		await _check_building(DungeonPlan.raid(intSeed, INT_RAID_TOP, INT_RAID_FLOORS, true), "Raid %d" % intSeed)
		await _check_building(_with_boss(intSeed), "Boss %d" % intSeed)
		await _check_campaign(intSeed)
		_check_shut(TowerPlan.make(intSeed, INT_FLOORS, true), "Tower %d" % intSeed)
		_check_shut(WidePlan.build(intSeed, INT_FLOORS, true), "Building %d" % intSeed)
		_check_shut(DungeonPlan.raid(intSeed, INT_RAID_TOP, INT_RAID_FLOORS, true), "Raid %d" % intSeed)
		_check_shut(_with_boss(intSeed), "Boss %d" % intSeed)
	print("%d fans" % intFans)
	print("%d raids: %d wide floors, %d with a locked door, %d with a barred one, %d with something to find" % [intSeeds, intFloorsSeen, intGates, intBars, intFinds])
	print("%d buildings and as many raids: a floor is %.0f to %.0f m to cross, at most %d parts, map made in at most %d ms" % [intSeeds, fltShortest, fltLongest, intMostParts, intMostTime])
	print("%d buildings looked at for a way to fall out" % intAirSeen)
	print("ALL GOOD" if intWrong == 0 else "%d THINGS WRONG" % intWrong)
	quit(0 if intWrong == 0 else 1)


## The campaign's building: the same for every job and either way in, but for the screens and what lies about; and in each you get to what you are sent for, and out.
func _check_campaign(intSeed: int) -> void:
	var resWas: TowerMissionSettings = Campaign.resHeld
	var arrPlans: Array[DungeonPlan] = []
	for intJob: int in range(Campaign.shared().arrJobs.size()):
		var resJob: TowerMissionSettings = Campaign.shared().resSettings.duplicate() as TowerMissionSettings
		resJob.resJob = Campaign.shared().arrJobs[intJob]
		resJob.intSeed = intSeed
		var arrBoth: Array[DungeonPlan] = []
		for enmWay: TowerMissionSettings.Way in [TowerMissionSettings.Way.QUIET, TowerMissionSettings.Way.LOUD] as Array[TowerMissionSettings.Way]:
			TowerMissionSettings.enmAsked = enmWay
			arrBoth.append(Campaign.plan(resJob))
		var strWho: String = "Campaign %d, job %d" % [intSeed, intJob + 1]
		if _marks(arrBoth[0], [], true) != _marks(arrBoth[1], [], true):
			_wrong("%s: another building when you storm it" % strWho)
		var arrEnds: Array[int] = [arrBoth[0].last()] # There one of them has a shutter for a door.
		if not arrPlans.is_empty():
			arrEnds.append(arrPlans[-1].last())
		if not arrPlans.is_empty() and _marks(arrPlans[-1], arrEnds, false) != _marks(arrBoth[0], arrEnds, false):
			_wrong("%s: another building than the job before" % strWho)
		arrPlans.append(arrBoth[0])
		if intJob < Campaign.shared().arrJobs.size() - 1: # The last is as any raid.
			await _check_building(arrBoth[0], strWho)
			continue
		resJob.resBoss = load("res://drow/boss/boss_settings.tres") as BossSettings # With a boss at the end.
		var objHall: DungeonPlan = Campaign.plan(resJob)
		var objLowest: TowerPlan.Level = objHall.arrLevels.pop_back() # Which is the hall.
		arrPlans[-1].arrLevels.pop_back()
		var bolSame: bool = _marks(objHall, arrEnds, false) == _marks(arrPlans[-1], arrEnds, false)
		objHall.arrLevels.append(objLowest)
		if objHall.arrSockets.size() != 4 or not bolSame:
			_wrong("%s: with a boss's hall it is another building" % strWho)
		await _check_building(objHall, strWho + " with a boss")
	Campaign.resHeld = resWas
	if intSeed % 2 == 1: # The side missions are raids too, only smaller: one of them for every other number.
		var arrSides: Array[SideMission] = GrowthBook.shared().arrSides
		@warning_ignore("integer_division") # One after the other.
		var resOne: SideMission = arrSides[intSeed / 2 % arrSides.size()]
		var resSide: TowerMissionSettings = resOne.resSettings.duplicate() as TowerMissionSettings
		resSide.resSide = resOne
		resSide.intSeed = intSeed
		TowerMissionSettings.enmAsked = TowerMissionSettings.Way.QUIET
		await _check_building(Growth.plan(resSide), "Side mission %d" % intSeed)


## Where everything is, to compare two buildings; without the doors of some floors, and without what lies about, which may differ, if not bolAll.
func _marks(objPlan: DungeonPlan, arrNoDoors: Array[int], bolAll: bool) -> Array[String]:
	var arrOut: Array[String] = []
	for intLevel: int in range(objPlan.arrLevels.size()):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		for objArea: TowerPlan.Area in objLevel.arrAreas:
			arrOut.append("area %s %s %d" % [objArea.rctAt, objArea.strName, objArea.enmWhat])
		for objDoor: TowerPlan.Door in objLevel.arrDoors:
			if not arrNoDoors.has(intLevel) or objDoor.enmLock != TowerPlan.Lock.NONE:
				arrOut.append("door %s %d" % [DungeonPlan.door_key(intLevel, objDoor), objDoor.enmLock])
		for vc3Lamp: Vector3 in objLevel.arrLamps + objLevel.arrDim:
			arrOut.append("lamp %s" % vc3Lamp)
		for objFan: TowerPlan.Fan in objLevel.arrFans:
			arrOut.append("fan %s" % objFan.vc3At)
		for objFind: TowerPlan.Find in objLevel.arrFinds:
			if bolAll or objFind.enmWhat == TowerPlan.FindKind.CARD:
				arrOut.append("find %s" % objFind.vc3At)
		if bolAll:
			for objPart: TowerPlan.Part in objLevel.arrParts:
				arrOut.append("part %s %s" % [objPart.vc3At, objPart.vc3Size])
	return arrOut


## Every kind of room has a floor, walls and a ceiling (drow/looks/room_looks.tres), and the areas they name are on the sheet.
func _check_looks() -> void:
	var resLayout: SheetLayout = SheetLayout.load_shared()
	for intKind: int in range(-1, TowerRooms.Kind.size()):
		var resRoom: RoomLook = TowerMesh.RES_ROOMS.resCorridor if intKind < 0 else TowerMesh.RES_ROOMS.dicRooms.get(intKind)
		var strWho: String = "Corridors" if intKind < 0 else str(TowerRooms.Kind.keys()[intKind])
		if resRoom == null or resRoom.arrFloors.is_empty() or resRoom.arrWalls.is_empty() or resRoom.arrCeilings.is_empty():
			_wrong("%s: no looks for the floor, the walls or the ceiling" % strWho)
			continue
		for resLook: SurfaceLook in resRoom.arrFloors + resRoom.arrWalls + resRoom.arrCeilings:
			if resLook.strArea != "" and resLayout.area(resLook.strArea) < 0:
				_wrong("%s: the sheet has no area called %s" % [strWho, resLook.strArea])


func _check_room(objRoom: TowerRooms.Room) -> void:
	var strWho: String = "%s, %s" % [TowerRooms.Kind.keys()[objRoom.enmKind], objRoom.strName]
	if objRoom.arrRows.size() != TowerRooms.INT_DEEP:
		_wrong("%s: %d rows" % [strWho, objRoom.arrRows.size()])
		return
	if not objRoom.wide() in [TowerRooms.INT_WIDE, TowerRooms.INT_WIDER]:
		_wrong("%s: %d wide" % [strWho, objRoom.wide()])
	for intRow: int in range(TowerRooms.INT_DEEP):
		var strRow: String = objRoom.arrRows[intRow]
		if strRow.length() != objRoom.wide():
			_wrong("%s: row %d is %d long" % [strWho, intRow + 1, strRow.length()])
			return
		for intI: int in range(strRow.length()):
			if not strRow[intI] in STR_LETTERS:
				_wrong("%s: what is %s?" % [strWho, strRow[intI]])
			if strRow[intI] == "^":
				var intIn: int = intRow - 1 if intRow > 0 else 1
				if intRow != TowerRooms.INT_DEEP - 1 and not (intRow == 0 and objRoom.enmKind == TowerRooms.Kind.CORE):
					_wrong("%s: a door in row %d" % [strWho, intRow + 1])
				elif objRoom.arrRows[intIn][intI] != ".":
					_wrong("%s: something in front of the door" % strWho)
		if intRow in [4, 5] and (strRow.left(2) != ".." or strRow.right(2) != ".."):
			_wrong("%s: the ends of row %d are not free" % [strWho, intRow + 1])
	var strDoors: String = objRoom.arrRows[TowerRooms.INT_DEEP - 1] + (objRoom.arrRows[0] if objRoom.enmKind == TowerRooms.Kind.CORE else "^")
	if not objRoom.bolOpen and (not objRoom.arrRows[TowerRooms.INT_DEEP - 1].contains("^") or not strDoors.contains("^")):
		_wrong("%s: no door" % strWho)
	_check_through(objRoom, strWho)


## In the raid a room can be the only way through: from each door, and from either side where a door may be, you get to all the others in the room itself.
func _check_through(objRoom: TowerRooms.Room, strWho: String) -> void:
	const FLT_STEP: float = 0.25
	var objPlan: WidePlan = WidePlan.new()
	objPlan.objNow = TowerPlan.Level.new()
	var vc2Half: Vector2 = Vector2(float(objRoom.wide()) * 0.5 + 0.4, float(TowerRooms.INT_DEEP) * 0.5 + 0.3)
	objPlan._letters(objRoom.arrRows, Vector2.ZERO, 1.0, 1.0, Rect2(-vc2Half, vc2Half * 2.0))
	var arrSolid: Array[Rect2] = []
	for objPart: TowerPlan.Part in objPlan.objNow.arrParts:
		if objPart.bolSolid and objPart.vc3At.y - objPart.vc3Size.y * 0.5 < NavTiles.FLT_HEIGHT and objPart.vc3Size.y > NavTiles.FLT_CLIMB:
			arrSolid.append(Rect2(objPart.vc3At.x - objPart.vc3Size.x * 0.5, objPart.vc3At.z - objPart.vc3Size.z * 0.5, objPart.vc3Size.x, objPart.vc3Size.z).grow(NavTiles.FLT_RADIUS + 0.2))
	var arrFrom: Array[Vector2] = [Vector2(-vc2Half.x + 0.75, 0.0), Vector2(vc2Half.x - 0.75, 0.0)]
	for intRow: int in [0, TowerRooms.INT_DEEP - 1] as Array[int]:
		for fltX: float in objPlan._doors_of(objRoom, intRow, 0.0, 1.0):
			arrFrom.append(Vector2(fltX, (vc2Half.y - 0.8) * (-1.0 if intRow == 0 else 1.0)))
	var objRaid: DungeonPlan = DungeonPlan.new()
	var vc2Spot: Vector2 = objRaid._free_spot(objRaid._slot(objRoom, DungeonPlan.INT_CORE, DungeonPlan.INT_CORE), DungeonPlan.INT_MIDDLE)
	if vc2Spot != Vector2.INF: # Where something to find would lie.
		arrFrom.append(vc2Spot)
	var dicSeen: Dictionary[Vector2i, bool] = {}
	var arrTodo: Array[Vector2i] = [Vector2i((arrFrom[0] / FLT_STEP).round())]
	dicSeen[arrTodo[0]] = true
	while not arrTodo.is_empty():
		var vc2iHere: Vector2i = arrTodo.pop_back()
		for vc2iWay: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN] as Array[Vector2i]:
			var vc2iNext: Vector2i = vc2iHere + vc2iWay
			var vc2At: Vector2 = Vector2(vc2iNext) * FLT_STEP
			if dicSeen.has(vc2iNext) or absf(vc2At.x) > vc2Half.x - 0.5 or absf(vc2At.y) > vc2Half.y - 0.5:
				continue
			if not arrSolid.any(func(rctOne: Rect2) -> bool: return rctOne.has_point(vc2At)):
				dicSeen[vc2iNext] = true
				arrTodo.append(vc2iNext)
	for vc2From: Vector2 in arrFrom:
		if not dicSeen.has(Vector2i((vc2From / FLT_STEP).round())):
			_wrong("%s: no way inside it to %s" % [strWho, vc2From])
	if objRoom.bolOpen and not dicSeen.keys().any(func(vc2iAt: Vector2i) -> bool: return float(vc2iAt.y) * FLT_STEP > vc2Half.y - 0.8):
		_wrong("%s: no way in from the corridor" % strWho)


func _check_building(objPlan: WidePlan, strWhich: String) -> void:
	var intFloors: int = objPlan.last()
	var ridMap: RID = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(ridMap, NavTiles.FLT_CELL)
	NavigationServer3D.map_set_cell_height(ridMap, NavTiles.FLT_CELL_HIGH)
	NavigationServer3D.map_set_active(ridMap, true)
	var arrMade: Array[RID] = []
	var arrMeshes: Array[NavigationMesh] = [WideMap.stairs_map(objPlan)]
	var intFrom: int = Time.get_ticks_msec()
	for intLevel: int in range(intFloors + 1):
		arrMeshes.append(WideMap.bake_floor(objPlan, intLevel))
	intMostTime = maxi(intMostTime, Time.get_ticks_msec() - intFrom)
	for resMesh: NavigationMesh in arrMeshes:
		var ridRegion: RID = NavigationServer3D.region_create()
		NavigationServer3D.region_set_map(ridRegion, ridMap)
		NavigationServer3D.region_set_navigation_mesh(ridRegion, resMesh)
		arrMade.append(ridRegion)
	for pckJoin: PackedVector3Array in WideMap.joins(objPlan):
		var ridJoin: RID = NavigationServer3D.link_create()
		NavigationServer3D.link_set_map(ridJoin, ridMap)
		NavigationServer3D.link_set_start_position(ridJoin, pckJoin[0])
		NavigationServer3D.link_set_end_position(ridJoin, pckJoin[1])
		arrMade.append(ridJoin)
	for intLevel: int in range(intFloors + 1):
		for objDoor: TowerPlan.Door in WideMap.locked_doors(objPlan, intLevel):
			var ridGate: RID = NavigationServer3D.link_create()
			NavigationServer3D.link_set_map(ridGate, ridMap)
			NavigationServer3D.link_set_navigation_layers(ridGate, Tower.INT_LOCKED_WAY)
			NavigationServer3D.link_set_start_position(ridGate, WideMap.gate(objDoor)[0])
			NavigationServer3D.link_set_end_position(ridGate, WideMap.gate(objDoor)[1])
			arrMade.append(ridGate)
	for intI: int in range(100):
		await physics_frame
		if NavigationServer3D.map_get_iteration_id(ridMap) == 0:
			continue
		var bolAll: bool = true # Godot takes them in one by one.
		for intLevel: int in range(intFloors):
			bolAll = bolAll and NavigationServer3D.map_get_closest_point_owner(ridMap, objPlan.stairs_foot(intLevel)) == arrMade[intLevel + 2]
		if bolAll and NavigationServer3D.map_get_closest_point_owner(ridMap, objPlan.stairs_top(0)) == arrMade[1]:
			break
	for intLevel: int in range(intFloors + 1):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		intMostParts = maxi(intMostParts, objLevel.arrParts.size())
		var vc3From: Vector3 = objPlan.stairs_foot(intLevel - 1) if intLevel > 0 else Vector3(objPlan.vc2Pad.x, objPlan.top(), objPlan.vc2Pad.y)
		var strFloor: String = "%s, floor %d (%s)" % [strWhich, intLevel, objLevel.strName]
		var dicTo: Dictionary[String, Vector3] = {}
		if intLevel < intFloors:
			dicTo["the way down"] = objPlan.stairs_top(intLevel)
			if objLevel.enmDown != TowerPlan.Way.LIFT: # And all the way down it.
				dicTo["the foot of the stairs"] = objPlan.stairs_foot(intLevel)
		else:
			dicTo["the data"] = objPlan.vc3Goal
			dicTo["the lift out"] = Vector3(objPlan.shaft_of(intLevel).x, objLevel.fltY, objPlan.shaft_of(intLevel).y - 2.6)
		if objLevel.vc3Switch != Vector3.INF:
			dicTo["the switch"] = objLevel.vc3Switch
		elif not objLevel.arrEyes.is_empty():
			_wrong("%s: cameras without a switch" % strFloor)
		for objFan: TowerPlan.Fan in objLevel.arrFans:
			var vc3Before: Vector3 = objFan.vc3At + Vector3.BACK.rotated(Vector3.UP, objFan.fltYaw) * 0.9
			dicTo["the fan at %s" % objFan.vc3At.snappedf(0.1)] = Vector3(vc3Before.x, objLevel.fltY, vc3Before.z)
			intFans += 1
		for objDoor: TowerPlan.Door in objLevel.arrDoors:
			dicTo["the door at %s" % objDoor.vc3At.snappedf(0.1)] = objDoor.vc3At
		var bolSmall: bool = objPlan is DungeonPlan and (objPlan as DungeonPlan).is_top(intLevel)
		var arrLocked: Array[TowerPlan.Door] = WideMap.locked_doors(objPlan, intLevel)
		for objFind: TowerPlan.Find in objLevel.arrFinds:
			dicTo["the find (%s)" % TowerPlan.FindKind.keys()[objFind.enmWhat]] = objFind.vc3At
		if objPlan is DungeonPlan and not bolSmall:
			_check_locks(objLevel, arrLocked, ridMap, vc3From, dicTo.get("the way down", objPlan.vc3Goal) as Vector3, strFloor)
		for strTo: String in dicTo:
			if dicTo[strTo] in arrLocked.map(func(objDoor: TowerPlan.Door) -> Vector3: return objDoor.vc3At): # Its map ends before it.
				continue
			var pckWay: PackedVector3Array = NavigationServer3D.map_get_path(ridMap, vc3From, dicTo[strTo], true, 1 | Tower.INT_LOCKED_WAY)
			var bolThere: bool = not pckWay.is_empty() and pckWay[-1].distance_to(dicTo[strTo]) < 0.7 and pckWay[0].distance_to(vc3From) < 0.7
			var fltFar: float = NavTiles.length_of(pckWay)
			if not bolThere:
				_wrong("%s: no way to %s; it ends at %s" % [strFloor, strTo, pckWay[-1].snappedf(0.1) if not pckWay.is_empty() else Vector3.INF])
			elif fltFar > FLT_LONGEST:
				_wrong("%s: %.0f m to %s" % [strFloor, fltFar, strTo])
			if strTo == "the way down" and intLevel > 0 and not bolSmall:
				if bolThere and fltFar < 40.0:
					_wrong("%s: only %.0f m across" % [strFloor, fltFar])
				fltShortest = minf(fltShortest, fltFar)
				fltLongest = maxf(fltLongest, fltFar)
		for objEye: TowerPlan.Eye in objLevel.arrEyes:
			if objPlan.level_at(objEye.vc3At.y - 2.0) != intLevel:
				_wrong("%s: a camera that belongs to another floor" % strFloor)
	for ridMade: RID in arrMade:
		NavigationServer3D.free_rid(ridMade)
	NavigationServer3D.free_rid(ridMap)


## The Chairman's building, as drow/mission/boss.tres has it.
static func _with_boss(intSeed: int) -> DungeonPlan:
	var resBuilding: TowerMissionSettings = load(TowerMissionSettings.STR_BOSS) as TowerMissionSettings
	return DungeonPlan.raid(intSeed, resBuilding.intTopFloors, resBuilding.intFloors, false, resBuilding.resBoss)


## Nobody gets out of the building, by any window, staircase or gap as wide as a person: from every floor and stair, all the air there is to get through, half a metre
## at a time, stays inside the outer walls. Sliding doors count as open.
func _check_shut(objPlan: TowerPlan, strWhich: String) -> void:
	var vc2Most: Vector2 = Vector2.ZERO
	for intLevel: int in range(objPlan.intFloors + 1):
		vc2Most = vc2Most.max(objPlan.size_of(intLevel))
	var vc3Low: Vector3 = Vector3(-vc2Most.x * 0.5 - 1.25, objPlan.bottom() - 1.0, -vc2Most.y * 0.5 - 1.25)
	var vc3Size: Vector3 = Vector3(vc2Most.x + 2.5, objPlan.top() + 4.0 - vc3Low.y, vc2Most.y + 2.5)
	var vc3iMany: Vector3i = Vector3i((vc3Size / FLT_AIR).ceil())
	var vc3iStep: Vector3i = Vector3i(1, vc3iMany.x, vc3iMany.x * vc3iMany.y)
	var pckAir: PackedByteArray = PackedByteArray() # 0 free, 1 solid, 2 been there
	pckAir.resize(vc3iMany.x * vc3iMany.y * vc3iMany.z)
	var vc3Body: Vector3 = Vector3.ONE * FLT_AIR * 0.51 # So that even a pane of glass fills a layer.
	for objLevel: TowerPlan.Level in objPlan.arrLevels:
		for objPart: TowerPlan.Part in objLevel.arrParts:
			if not objPart.bolSolid:
				continue
			var trnPart: Transform3D = Transform3D(Basis(Vector3.RIGHT, objPart.fltLean), objPart.vc3At - vc3Low)
			var boxIn: AABB = AABB(-objPart.vc3Size * 0.5 - vc3Body, objPart.vc3Size + vc3Body * 2.0)
			var boxOut: AABB = trnPart * boxIn
			var vc3iFrom: Vector3i = Vector3i((boxOut.position / FLT_AIR - Vector3.ONE * 0.5).ceil()).clamp(Vector3i.ZERO, vc3iMany)
			var vc3iTo: Vector3i = Vector3i((boxOut.end / FLT_AIR - Vector3.ONE * 0.5).floor()).clamp(-Vector3i.ONE, vc3iMany - Vector3i.ONE)
			var trnBack: Transform3D = trnPart.affine_inverse()
			for intZ: int in range(vc3iFrom.z, vc3iTo.z + 1):
				for intY: int in range(vc3iFrom.y, vc3iTo.y + 1):
					for intX: int in range(vc3iFrom.x, vc3iTo.x + 1):
						if objPart.fltLean == 0.0 or boxIn.has_point(trnBack * ((Vector3(intX, intY, intZ) + Vector3.ONE * 0.5) * FLT_AIR)):
							pckAir[intX + intY * vc3iStep.y + intZ * vc3iStep.z] = 1
	var arrTodo: PackedInt32Array = PackedInt32Array()
	for intLevel: int in range(objPlan.intFloors):
		for vc3At: Vector3 in [objPlan.stairs_top(intLevel), objPlan.stairs_foot(intLevel)] as Array[Vector3]:
			var vc3iAt: Vector3i = Vector3i(((vc3At + Vector3.UP * 1.2 - vc3Low) / FLT_AIR).floor())
			var intAt: int = vc3iAt.x + vc3iAt.y * vc3iStep.y + vc3iAt.z * vc3iStep.z
			if pckAir[intAt] == 1:
				_wrong("%s: no room to stand at %s" % [strWhich, vc3At.snappedf(0.1)])
			elif pckAir[intAt] == 0:
				pckAir[intAt] = 2
				arrTodo.append(intAt)
	intAirSeen += 1
	while not arrTodo.is_empty():
		var intHere: int = arrTodo[-1]
		arrTodo.resize(arrTodo.size() - 1)
		var intX: int = intHere % vc3iMany.x
		@warning_ignore("integer_division") # Which row: whole ones.
		var intY: int = (intHere / vc3iStep.y) % vc3iMany.y
		@warning_ignore("integer_division") # Which slice: whole ones.
		var intZ: int = intHere / vc3iStep.z
		var vc3At: Vector3 = vc3Low + (Vector3(intX, intY, intZ) + Vector3.ONE * 0.5) * FLT_AIR
		var vc2Half: Vector2 = objPlan.size_of(objPlan.level_at(vc3At.y)).max(objPlan.size_of(objPlan.level_at(vc3At.y - 1.5))) * 0.5 # Under a ceiling it still is that floor.
		if absf(vc3At.x) > vc2Half.x + 0.3 or absf(vc3At.z) > vc2Half.y + 0.3:
			_wrong("%s: a way out of the building at %s, floor %d" % [strWhich, vc3At.snappedf(0.1), objPlan.level_at(vc3At.y)])
			return
		for intI: int in range(6):
			var intAxis: int = intI >> 1
			var intTo: int = (intX if intAxis == 0 else (intY if intAxis == 1 else intZ)) + (1 if intI & 1 else -1)
			if intTo < 0 or intTo >= vc3iMany[intAxis]:
				continue
			var intNext: int = intHere + (vc3iStep[intAxis] if intI & 1 else -vc3iStep[intAxis])
			if pckAir[intNext] == 0:
				pckAir[intNext] = 2
				arrTodo.append(intNext)


## The way on is shut without the card, and the card and the switch are on this side.
func _check_locks(objLevel: TowerPlan.Level, arrLocked: Array[TowerPlan.Door], ridMap: RID, vc3From: Vector3, vc3Goal: Vector3, strFloor: String) -> void:
	intFloorsSeen += 1
	var bolCard: bool = false
	for objDoor: TowerPlan.Door in arrLocked:
		bolCard = bolCard or objDoor.enmLock == TowerPlan.Lock.CARD
		intGates += int(objDoor.enmLock == TowerPlan.Lock.CARD)
		intBars += int(objDoor.enmLock == TowerPlan.Lock.BAR)
	var arrNeeds: Array[Vector3] = []
	if objLevel.vc3Switch != Vector3.INF:
		arrNeeds.append(objLevel.vc3Switch)
	for objFind: TowerPlan.Find in objLevel.arrFinds:
		if objFind.enmWhat == TowerPlan.FindKind.CARD:
			arrNeeds.append(objFind.vc3At)
		else:
			intFinds += 1
	if not bolCard:
		arrNeeds.append(vc3Goal)
	elif _reaches(ridMap, vc3From, vc3Goal):
		_wrong("%s: the locked door can be walked round" % strFloor)
	for vc3Need: Vector3 in arrNeeds:
		if not _reaches(ridMap, vc3From, vc3Need):
			_wrong("%s: no way to %s without the card" % [strFloor, vc3Need.snappedf(0.1)])


func _reaches(ridMap: RID, vc3From: Vector3, vc3To: Vector3) -> bool:
	var pckWay: PackedVector3Array = NavigationServer3D.map_get_path(ridMap, vc3From, vc3To, true, 1)
	return not pckWay.is_empty() and pckWay[-1].distance_to(vc3To) < 0.7


## Each floor from above, half a metre a letter: # high and solid, o low, : glass, D sliding door, K locked, B barred, ! key card, $ something else to find, * camera.
func _show(objPlan: WidePlan) -> void:
	for intLevel: int in range(1, objPlan.intFloors + 1):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		print("\n%s, %d floors under the roof, down by %s" % [objLevel.strName, objPlan.storey_of(intLevel), (TowerPlan.Way.keys()[objLevel.enmDown] as String).to_lower()])
		if objPlan is DungeonPlan and (objPlan as DungeonPlan).is_top(intLevel):
			continue
		for intZ: int in range(80):
			var strRow: String = ""
			for intX: int in range(120):
				var vc3At: Vector3 = Vector3(-29.75 + float(intX) * 0.5, objLevel.fltY, -19.75 + float(intZ) * 0.5)
				var strOne: String = " "
				for objPart: TowerPlan.Part in objLevel.arrParts:
					if not objPart.bolSolid or objPart.fltLean != 0.0:
						continue
					var aabbPart: AABB = AABB(objPart.vc3At - objPart.vc3Size * 0.5, objPart.vc3Size).grow(0.16)
					if aabbPart.has_point(vc3At + Vector3.UP * 1.8):
						strOne = ":" if objPart.intLook == TowerPlan.Look.GLASS and strOne != "#" else "#"
					elif aabbPart.has_point(vc3At + Vector3.UP * 0.7) and strOne == " ":
						strOne = "o"
				for objDoor: TowerPlan.Door in objLevel.arrDoors:
					if objDoor.vc3At.distance_to(vc3At) < 0.6:
						strOne = "DKB"[objDoor.enmLock]
				for objFind: TowerPlan.Find in objLevel.arrFinds:
					if objFind.vc3At.distance_to(vc3At) < 0.36:
						strOne = "$" if objFind.enmWhat != TowerPlan.FindKind.CARD else "!"
				for objEye: TowerPlan.Eye in objLevel.arrEyes:
					if Vector2(objEye.vc3At.x - vc3At.x, objEye.vc3At.z - vc3At.z).length() < 0.36:
						strOne = "*"
				strRow += strOne
			print(strRow)
