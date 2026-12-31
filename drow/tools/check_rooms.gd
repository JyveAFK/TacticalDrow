extends SceneTree
## Checks the hand-made rooms (TowerRooms) and the wide buildings made of them (WidePlan): the drawings are the right size and use only known letters, every
## door and the ends of the middle rows are free, and in each of a few buildings you can walk from where you come in to every door, the way down, the
## cameras' switch, the data and the lift out.
##   godot --headless --path . -s drow/tools/check_rooms.gd   It must end in "ALL GOOD". Half a minute. -- seeds=30 for more buildings, -- show=5 draws the floors of one.

const STR_LETTERS: String = ".^-|+#=Hdtbrkl" + "TcCpPsBaSOe"
const INT_SEEDS: int = 10
const INT_FLOORS: int = 5
## A walk across a floor is never longer than this, metres.
const FLT_LONGEST: float = 150.0

var intWrong: int = 0
var fltShortest: float = INF
var fltLongest: float = 0.0
var intMostParts: int = 0
var intMostTime: int = 0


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
	print("%d rooms looked at" % TowerRooms.all().size())
	var intSeeds: int = INT_SEEDS
	for strArg: String in OS.get_cmdline_user_args():
		if strArg.begins_with("seeds="):
			intSeeds = int(strArg.trim_prefix("seeds="))
		elif strArg.begins_with("show="):
			_show(WidePlan.build(int(strArg.trim_prefix("show=")), INT_FLOORS, true))
			quit()
			return
	for intSeed: int in range(1, intSeeds + 1):
		await _check_building(intSeed)
	print("%d buildings: a floor is %.0f to %.0f m to cross, at most %d parts, map made in at most %d ms" % [intSeeds, fltShortest, fltLongest, intMostParts, intMostTime])
	print("ALL GOOD" if intWrong == 0 else "%d THINGS WRONG" % intWrong)
	quit(0 if intWrong == 0 else 1)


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


func _check_building(intSeed: int) -> void:
	var objPlan: WidePlan = WidePlan.build(intSeed, INT_FLOORS, true)
	var ridMap: RID = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(ridMap, NavTiles.FLT_CELL)
	NavigationServer3D.map_set_cell_height(ridMap, NavTiles.FLT_CELL_HIGH)
	NavigationServer3D.map_set_active(ridMap, true)
	var arrMade: Array[RID] = []
	var arrMeshes: Array[NavigationMesh] = [WideMap.stairs_map(objPlan)]
	var intFrom: int = Time.get_ticks_msec()
	for intLevel: int in range(INT_FLOORS + 1):
		var resFloor: NavigationMesh = WideMap.floor_map(objPlan, intLevel)
		NavigationServer3D.bake_from_source_geometry_data(resFloor, WideMap.floor_solid(objPlan, intLevel))
		WideMap.keep_biggest(resFloor)
		arrMeshes.append(resFloor)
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
	for intI: int in range(100):
		await physics_frame
		if NavigationServer3D.map_get_iteration_id(ridMap) == 0:
			continue
		var bolAll: bool = true # Godot takes them in one by one.
		for intLevel: int in range(INT_FLOORS):
			bolAll = bolAll and NavigationServer3D.map_get_closest_point_owner(ridMap, objPlan.stairs_foot(intLevel)) == arrMade[intLevel + 2]
		if bolAll and NavigationServer3D.map_get_closest_point_owner(ridMap, objPlan.stairs_top(0)) == arrMade[1]:
			break
	for intLevel: int in range(INT_FLOORS + 1):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		intMostParts = maxi(intMostParts, objLevel.arrParts.size())
		var vc3From: Vector3 = objPlan.stairs_foot(intLevel - 1) if intLevel > 0 else Vector3(objPlan.vc2Pad.x, objPlan.top(), objPlan.vc2Pad.y)
		var strFloor: String = "Building %d, floor %d (%s)" % [intSeed, intLevel, objLevel.strName]
		var dicTo: Dictionary[String, Vector3] = {}
		if intLevel < INT_FLOORS:
			dicTo["the way down"] = objPlan.stairs_top(intLevel)
			if objLevel.enmDown != TowerPlan.Way.LIFT: # And all the way down it.
				dicTo["the foot of the stairs"] = objPlan.stairs_foot(intLevel)
		else:
			dicTo["the data"] = objPlan.vc3Goal
			dicTo["the lift out"] = Vector3(objPlan.vc2Lift.x, objLevel.fltY, objPlan.vc2Lift.y - 2.6)
		if objLevel.vc3Switch != Vector3.INF:
			dicTo["the switch"] = objLevel.vc3Switch
		elif not objLevel.arrEyes.is_empty():
			_wrong("%s: cameras without a switch" % strFloor)
		for objDoor: TowerPlan.Door in objLevel.arrDoors:
			dicTo["the door at %s" % objDoor.vc3At.snappedf(0.1)] = objDoor.vc3At
		for strTo: String in dicTo:
			var pckWay: PackedVector3Array = NavigationServer3D.map_get_path(ridMap, vc3From, dicTo[strTo], true)
			var bolThere: bool = not pckWay.is_empty() and pckWay[-1].distance_to(dicTo[strTo]) < 0.7 and pckWay[0].distance_to(vc3From) < 0.7
			var fltFar: float = NavTiles.length_of(pckWay)
			if not bolThere:
				_wrong("%s: no way to %s; it ends at %s" % [strFloor, strTo, pckWay[-1].snappedf(0.1) if not pckWay.is_empty() else Vector3.INF])
			elif fltFar > FLT_LONGEST:
				_wrong("%s: %.0f m to %s" % [strFloor, fltFar, strTo])
			if strTo == "the way down" and intLevel > 0:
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


## Each floor from above, half a metre a letter: # high and solid, o low, : glass, D sliding door, * camera.
func _show(objPlan: WidePlan) -> void:
	for intLevel: int in range(1, INT_FLOORS + 1):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		print("\n%s, %d floors under the roof, down by %s" % [objLevel.strName, objPlan.storey_of(intLevel), (TowerPlan.Way.keys()[objLevel.enmDown] as String).to_lower()])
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
						strOne = "D"
				for objEye: TowerPlan.Eye in objLevel.arrEyes:
					if Vector2(objEye.vc3At.x - vc3At.x, objEye.vc3At.z - vc3At.z).length() < 0.36:
						strOne = "*"
				strRow += strOne
			print(strRow)
