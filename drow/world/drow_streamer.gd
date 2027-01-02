class_name DrowStreamer
extends CityStreamer
## BubbleCity's streamer, which first finds a skyscraper to fight in and then builds the city round it. That one building comes out lower than the
## city means it to be, by as much as the Tower on top of it is high, and with an ordinary flat roof.
##
## Nothing is built until it is found (on a worker thread, under a second); then tower_found says where to put the camera.
##
## Making districts takes the processor from the game, and frames came late all the while. So the loading cover waits for more of them than
## BubbleCity's does (FLT_AHEAD), made on more threads; the rest is made gently while you play (_pick_speed).

signal tower_found

## Looked for in the districts this many cells round the start.
const INT_CELLS: int = 2
## Where none is good enough as it is, one is made as high as it should be, a lower building if need be; and in the end these are looked at too.
const INT_CELLS_MORE: int = 4
## Its height with the Tower on it, metres.
const FLT_LOW: float = 190.0
const FLT_HIGH: float = 300.0
## Its roof has to have room for the Tower and this much more on every side, metres.
const FLT_ROOM: float = 0.8
## What hangs on a wall is this near to it, metres.
const FLT_ON_WALL: float = 0.3
## Districts this near are there before you play, metres; but the cover waits no longer for them than this after the city's own first ring, seconds.
const FLT_AHEAD: float = 1400.0
const FLT_AHEAD_WAIT: float = 40.0
## Most districts made at once: behind the cover (one processor thread is left free), and while you play.
const INT_LOADING_BUILDERS: int = 8
const INT_PLAY_BUILDERS: int = 1

## What will do for a building (_find_for).
enum Search { AS_IT_IS, ANY_HEIGHT, LOWER_TOO }


class Site:
	extends RefCounted
	var vc2iCell: Vector2i = Vector2i.ZERO
	var vc2iBlock: Vector2i = Vector2i.ZERO
	var intPiece: int = 0
	var intLot: int = 0
	## The roof's middle, world metres (64-bit), and how it is turned.
	var fltX: float = 0.0
	var fltZ: float = 0.0
	var fltTurn: float = 0.0
	## With the Tower on it. bolMade: the city has it lower or higher than this.
	var fltHeight: float = 0.0
	var bolMade: bool = false
	var strAddress: String = ""


## What is to stand on it: the first of these that fits somewhere, each a plan's length and depth and how high it is. Set before it is found.
var arrStands: Array[Vector3] = []
## Which of them it is, and how much to take off the building for it, metres.
var intWanted: int = 0
var fltTowerHigh: float = 0.0
var objSite: Site
var intFinding: int = -1
var bolFound: bool = false
## Set by DrowWorld: you see the city, so frames count.
var bolPlaying: bool = false
## As many districts are in as should be before you play, or the wait for them was too long. Back to false when all are made again.
var bolAhead: bool = false
var fltAheadWait: float = 0.0
## The number CityStreamer.setup() found for this machine.
var intUsualBuilders: int = 0


func _exit_tree() -> void:
	if intFinding >= 0:
		WorkerThreadPool.wait_for_task_completion(intFinding)
		intFinding = -1
	super()


func _process(fltDelta: float) -> void:
	if not bolFound:
		if intFinding < 0:
			var arrAt: Array[float] = _camera_world_xz()
			intFinding = WorkerThreadPool.add_task(_find.bind(arrAt[0], arrAt[1]), true, "Find a skyscraper")
		if not WorkerThreadPool.is_task_completed(intFinding):
			return
		WorkerThreadPool.wait_for_task_completion(intFinding)
		intFinding = -1
		bolFound = true
		if objSite == null:
			push_error("[DrowStreamer] No skyscraper to land on near the start")
		tower_found.emit()
	_pick_speed(fltDelta)
	super(fltDelta)


## How many districts are made at once. While you play: one, unless one is missing close by, as when you have flown off.
func _pick_speed(fltDelta: float) -> void:
	if intUsualBuilders == 0:
		intUsualBuilders = intMaxTasks
	if not bolAhead:
		var bolNear: bool = _is_built(resSettings.fltFirstRing)
		fltAheadWait += fltDelta if bolNear else 0.0
		bolAhead = bolNear and (_is_built(FLT_AHEAD) or fltAheadWait > FLT_AHEAD_WAIT)
		if bolAhead:
			_sort_wanted()
	if not bolPlaying:
		intMaxTasks = maxi(intUsualBuilders, mini(OS.get_processor_count() - 1, INT_LOADING_BUILDERS)) if resSettings.intWorkers <= 0 else intUsualBuilders
	elif not bolAhead:
		intMaxTasks = intUsualBuilders
	else:
		bolSettled = true # From here on late frames slow it down (CityPacer), without waiting for the last district.
		intMaxTasks = INT_PLAY_BUILDERS if _is_built(resSettings.fltFirstRing) else intUsualBuilders
	intPlayTasks = intMaxTasks


## Until you play, simply the nearest first: which way the camera looks behind the cover says nothing.
func _sort_wanted() -> void:
	super()
	if bolAhead:
		return
	dicPriority.assign(dicWanted)
	arrWanted.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool: return dicWanted[vc2iA] < dicWanted[vc2iB])


## How many districts within fltFar are in the scene (x), of how many (y).
func _count_within(fltFar: float) -> Vector2i:
	var vc2iOut: Vector2i = Vector2i.ZERO
	for vc2iCell: Vector2i in arrWanted:
		if dicWanted[vc2iCell] <= fltFar:
			vc2iOut += Vector2i(int(dicChunks.has(vc2iCell) or dicFailed.has(vc2iCell)), 1)
	return vc2iOut


func _is_built(fltFar: float) -> bool:
	var vc2iCount: Vector2i = _count_within(fltFar)
	return not arrWanted.is_empty() and vc2iCount.x == vc2iCount.y


## For the loading cover: those that should be there before you play.
func first_ring_count() -> Vector2i:
	var vc2iCount: Vector2i = _count_within(maxf(FLT_AHEAD, resSettings.fltFirstRing))
	return Vector2i(vc2iCount.y, vc2iCount.y) if bolAhead else vc2iCount


func clear_all() -> void:
	super()
	bolAhead = false
	fltAheadWait = 0.0


## On a worker thread: the first good one, district by district from the start outwards.
func _find(fltX: float, fltZ: float) -> void:
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intI: int in range(arrStands.size()):
		objSite = _find_for(vc2iHere, Vector2(arrStands[intI].x, arrStands[intI].y))
		if objSite != null:
			intWanted = intI
			fltTowerHigh = arrStands[intI].z
			return


## First a skyscraper that is right as it is; then any skyscraper; then any big building. Those are made the right height.
func _find_for(vc2iHere: Vector2i, vc2Plan: Vector2) -> Site:
	var dicMade: Dictionary[Vector2i, CityCellData] = {}
	for vc2iRings: Vector2i in [Vector2i(0, INT_CELLS), Vector2i(INT_CELLS + 1, INT_CELLS_MORE)] as Array[Vector2i]:
		for enmHow: Search in [Search.AS_IT_IS, Search.ANY_HEIGHT, Search.LOWER_TOO] as Array[Search]:
			var objHere: Site = _find_in(vc2iHere, vc2iRings, vc2Plan, enmHow, dicMade)
			if objHere != null:
				return objHere
	return null


## vc2iRings: from and to which ring of districts round the start. dicMade: the districts looked at before.
func _find_in(vc2iHere: Vector2i, vc2iRings: Vector2i, vc2Plan: Vector2, enmHow: Search, dicMade: Dictionary[Vector2i, CityCellData]) -> Site:
	for intRing: int in range(vc2iRings.x, vc2iRings.y + 1):
		for intDz: int in range(-intRing, intRing + 1):
			for intDx: int in range(-intRing, intRing + 1):
				if maxi(absi(intDx), absi(intDz)) != intRing:
					continue
				var vc2iCell: Vector2i = vc2iHere + Vector2i(intDx, intDz)
				if objLayout.cell_builds(vc2iCell) and not bolStopping:
					if not dicMade.has(vc2iCell):
						dicMade[vc2iCell] = objLayout.make_cell(vc2iCell)
					var objHere: Site = _best(dicMade[vc2iCell], vc2Plan, enmHow)
					if objHere != null:
						return objHere
	return null


## The best one in a district, nearest its middle, or null.
static func _best(objData: CityCellData, vc2Plan: Vector2, enmHow: Search) -> Site:
	var objOut: Site = null
	var fltNearest: float = INF
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			var bolRight: bool = objLot.fltHeight >= FLT_LOW and objLot.fltHeight <= FLT_HIGH
			if objLot.intType != (CityCellData.LotType.MIDRISE if enmHow == Search.LOWER_TOO else CityCellData.LotType.SKYSCRAPER) or (enmHow == Search.AS_IT_IS and not bolRight) or objLot.intLandmark >= 0 \
					or objLot.intPeople != CityPeople.Kind.HUMAN or objLot.bolDragonTower or objLot.bolNightclub or objLot.intWalled >= 0 or objLot.intPart >= 0:
				continue
			var vc2Middle: Vector2 = CityGeom.centroid(objLot.pckPolygon)
			if vc2Middle.distance_to(objData.vc2Site) >= fltNearest:
				continue
			var fltTurn: float = _fit(objLot.pckPolygon, vc2Middle, vc2Plan)
			if is_nan(fltTurn):
				continue
			fltNearest = vc2Middle.distance_to(objData.vc2Site)
			objOut = Site.new()
			objOut.vc2iCell = objData.vc2iCell
			objOut.vc2iBlock = objBlock.vc2iBlock
			objOut.intPiece = objBlock.intPiece
			objOut.intLot = objLot.intIndex
			objOut.fltX = objData.fltOriginX + float(vc2Middle.x)
			objOut.fltZ = objData.fltOriginZ + float(vc2Middle.y)
			objOut.fltTurn = fltTurn
			objOut.fltHeight = clampf(objLot.fltHeight, FLT_LOW, FLT_HIGH)
			objOut.bolMade = not bolRight
			objOut.strAddress = objLot.strAddress
	return objOut


## How to turn the Tower for its foot to stand on a roof, along one of the roof's edges, or NAN if it can't.
static func _fit(pckRoof: PackedVector2Array, vc2Middle: Vector2, vc2Plan: Vector2) -> float:
	for intI: int in range(pckRoof.size()):
		var vc2Edge: Vector2 = pckRoof[(intI + 1) % pckRoof.size()] - pckRoof[intI]
		if vc2Edge.length() < vc2Plan.x * 0.8:
			continue
		var vc2U: Vector2 = vc2Edge.normalized() * (vc2Plan.x * 0.5 + FLT_ROOM)
		var vc2V: Vector2 = vc2Edge.normalized().orthogonal() * (vc2Plan.y * 0.5 + FLT_ROOM)
		var bolFits: bool = true
		for vc2Corner: Vector2 in [vc2U + vc2V, vc2U - vc2V, -vc2U + vc2V, -vc2U - vc2V] as Array[Vector2]:
			bolFits = bolFits and Geometry2D.is_point_in_polygon(vc2Middle + vc2Corner, pckRoof)
		if bolFits:
			return -vc2Edge.angle()
	return NAN


## As CityStreamer's, with the building made lower on the way (without its numbers for the log).
func _work(vc2iCell: Vector2i, intGeneration: int) -> void:
	if objSite == null or vc2iCell != objSite.vc2iCell:
		super(vc2iCell, intGeneration)
		return
	if bolStopping:
		return
	if resSettings.bolTaskTerrainCopy:
		CityGen.use_task_terrain()
	var objData: CityCellData = objLayout.make_cell(vc2iCell)
	var pckWalls: PackedVector2Array = PackedVector2Array()
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.vc2iBlock != objSite.vc2iBlock or objBlock.intPiece != objSite.intPiece:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intIndex == objSite.intLot:
				objLot.fltHeight = objSite.fltHeight - fltTowerHigh
				objLot.intType = CityCellData.LotType.MIDRISE # A skyscraper's roof has masts, which would stick through the Tower.
				pckWalls = objLot.pckPolygon
	var dicMade: Dictionary = CityBlockout.build(objData)
	_take_off_escapes(objData, pckWalls)
	# No craft land in the Tower.
	for intI: int in range(objData.arrRoofPads.size() - 1, -1, -1):
		var objPad: RoofPads.Pad = objData.arrRoofPads[intI]
		if Vector2(objPad.fltX - objSite.fltX, objPad.fltZ - objSite.fltZ).length() < arrStands[intWanted].x * 0.56:
			objData.arrRoofPads.remove_at(intI)
	_raise_sky(objData.objTops)
	if resSettings.bolTaskTerrainCopy:
		CityGen.release_task_terrain()
	CityChunk.make_meshes(dicMade)
	objMutex.lock()
	dicResults[vc2iCell] = [objData, dicMade, intGeneration, "with the Tower"]
	objMutex.unlock()


## Made a mid-rise, the building gets a mid-rise's fire escapes, and the raid's floors are not where they hang. Those on other buildings stay, also across a narrow gap.
static func _take_off_escapes(objData: CityCellData, pckWalls: PackedVector2Array) -> void:
	for vc2iSquare: Vector2i in objData.dicStreet:
		var dicSquare: Dictionary = objData.dicStreet[vc2iSquare]
		if not dicSquare.has(StreetKinds.FIRE_ESCAPE):
			continue
		var pckAll: PackedFloat32Array = dicSquare[StreetKinds.FIRE_ESCAPE]
		var pckKept: PackedFloat32Array = PackedFloat32Array()
		for intI: int in range(0, pckAll.size(), CityInstances.INT_FLOATS):
			if _from_walls(Vector2(pckAll[intI + 3], pckAll[intI + 11]), pckWalls) > FLT_ON_WALL:
				pckKept.append_array(pckAll.slice(intI, intI + CityInstances.INT_FLOATS))
		if pckKept.is_empty():
			dicSquare.erase(StreetKinds.FIRE_ESCAPE)
		else:
			dicSquare[StreetKinds.FIRE_ESCAPE] = pckKept


static func _from_walls(vc2At: Vector2, pckWalls: PackedVector2Array) -> float:
	var fltOut: float = INF
	for intI: int in range(pckWalls.size()):
		fltOut = minf(fltOut, vc2At.distance_to(Geometry2D.get_closest_point_to_segment(vc2At, pckWalls[intI], pckWalls[(intI + 1) % pckWalls.size()])))
	return fltOut


## What flies keeps clear of the Tower too.
func _raise_sky(objTops: SkyTops) -> void:
	for intZ: int in range(objTops.intDeep):
		for intX: int in range(objTops.intWide):
			var vc2At: Vector2 = Vector2(float(objTops.intX0 + intX) + 0.5, float(objTops.intZ0 + intZ) + 0.5) * float(SkyTops.INT_SQUARE)
			if vc2At.distance_to(Vector2(objSite.fltX, objSite.fltZ)) < arrStands[intWanted].x * 0.72:
				objTops.pckTops[intZ * objTops.intWide + intX] += fltTowerHigh + 6.0
