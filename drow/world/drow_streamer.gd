class_name DrowStreamer
extends CityStreamer
## BubbleCity's streamer, which first finds a skyscraper to fight in and then builds the city round it. That one building comes out lower than the
## city means it to be, by as much as the Tower on top of it is high, and with an ordinary flat roof.
##
## Nothing is built until it is found (on a worker thread, under a second); then tower_found says where to put the camera.

signal tower_found

## Looked for in the districts this many cells round the start.
const INT_CELLS: int = 2
## Its height with the Tower on it, metres.
const FLT_LOW: float = 190.0
const FLT_HIGH: float = 300.0
## Its roof has to have room for the Tower and this much more on every side, metres.
const FLT_ROOM: float = 0.8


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
	var fltHeight: float = 0.0
	var strAddress: String = ""


## What is to stand on it: the first of these that fits somewhere, each a plan's length and depth and how high it is. Set before it is found.
var arrStands: Array[Vector3] = []
## Which of them it is, and how much to take off the building for it, metres.
var intWanted: int = 0
var fltTowerHigh: float = 0.0
var objSite: Site
var intFinding: int = -1
var bolFound: bool = false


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
	super(fltDelta)


## On a worker thread: the first good one, district by district from the start outwards.
func _find(fltX: float, fltZ: float) -> void:
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intI: int in range(arrStands.size()):
		objSite = _find_for(vc2iHere, Vector2(arrStands[intI].x, arrStands[intI].y))
		if objSite != null:
			intWanted = intI
			fltTowerHigh = arrStands[intI].z
			return


func _find_for(vc2iHere: Vector2i, vc2Plan: Vector2) -> Site:
	for intRing: int in range(INT_CELLS + 1):
		for intDz: int in range(-intRing, intRing + 1):
			for intDx: int in range(-intRing, intRing + 1):
				if maxi(absi(intDx), absi(intDz)) != intRing:
					continue
				var vc2iCell: Vector2i = vc2iHere + Vector2i(intDx, intDz)
				if objLayout.cell_builds(vc2iCell):
					var objHere: Site = _best(objLayout.make_cell(vc2iCell), vc2Plan)
					if objHere != null:
						return objHere
	return null


## The best one in a district, nearest its middle, or null.
static func _best(objData: CityCellData, vc2Plan: Vector2) -> Site:
	var objOut: Site = null
	var fltNearest: float = INF
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intType != CityCellData.LotType.SKYSCRAPER or objLot.fltHeight < FLT_LOW or objLot.fltHeight > FLT_HIGH or objLot.intLandmark >= 0 \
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
			objOut.fltHeight = objLot.fltHeight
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
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.vc2iBlock != objSite.vc2iBlock or objBlock.intPiece != objSite.intPiece:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intIndex == objSite.intLot:
				objLot.fltHeight -= fltTowerHigh
				objLot.intType = CityCellData.LotType.MIDRISE # A skyscraper's roof has masts, which would stick through the Tower.
	var dicMade: Dictionary = CityBlockout.build(objData)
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


## What flies keeps clear of the Tower too.
func _raise_sky(objTops: SkyTops) -> void:
	for intZ: int in range(objTops.intDeep):
		for intX: int in range(objTops.intWide):
			var vc2At: Vector2 = Vector2(float(objTops.intX0 + intX) + 0.5, float(objTops.intZ0 + intZ) + 0.5) * float(SkyTops.INT_SQUARE)
			if vc2At.distance_to(Vector2(objSite.fltX, objSite.fltZ)) < arrStands[intWanted].x * 0.72:
				objTops.pckTops[intZ * objTops.intWide + intX] += fltTowerHigh + 6.0
