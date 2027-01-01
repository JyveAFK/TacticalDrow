class_name CheckStreets
extends RefCounted
## For check_mission.gd: high up on a building (TowerMissionSettings.bolStreets off) no cars drive, the streets have no walkable map and the mission's own building
## no fire escapes; and road reflections are drawn outside only. Watches all the way; judge() says how it was.

var nodCheck: Node
var nodWorld: DrowWorld
var intTilesMost: int = 0
## Frames since you went in or out, and whether the reflections were ever on inside, or off outside.
var intSame: int = 0
var bolWasIn: bool = false
var bolEverIn: bool = false
var bolWrongIn: bool = false
var bolWrongOut: bool = false


func _init(nodNewCheck: Node, nodNewWorld: DrowWorld) -> void:
	nodCheck = nodNewCheck
	nodWorld = nodNewWorld
	nodWorld.get_tree().physics_frame.connect(_watch)


func _watch() -> void:
	if nodWorld.nodTower == null or not nodWorld.bolDeployed:
		return
	intTilesMost = maxi(intTilesMost, nodWorld.nodNav.dicTiles.size())
	var bolIn: bool = nodWorld.nodTower.level_of(nodWorld.nodCamera.global_position) > 0
	intSame = intSame + 1 if bolIn == bolWasIn else 0
	bolWasIn = bolIn
	if intSame < 5: # The picture follows a frame later.
		return
	bolEverIn = bolEverIn or bolIn
	bolWrongIn = bolWrongIn or (bolIn and nodWorld.resEnv.ssr_enabled)
	bolWrongOut = bolWrongOut or (not bolIn and nodWorld.resEnv.ssr_enabled != (GameSettings.intReflections != GameSettings.Reflections.OFF))


func judge() -> void:
	nodWorld.get_tree().physics_frame.disconnect(_watch)
	_expect(not nodWorld.nodTraffic.can_process() and nodWorld.nodTraffic.arrCars.is_empty(), "No cars in the streets far below")
	_expect(intTilesMost == 0, "No walkable map of the streets: at most %d tiles" % intTilesMost)
	_expect(not bolWrongOut and not bolWrongIn, "Road reflections outside%s" % (", and none inside" if bolEverIn else ""))
	var intLeft: int = _escapes()
	_expect(intLeft == 0, "No fire escape on the mission's own building: %d parts" % intLeft)


func _expect(bolRight: bool, strWhat: String) -> void:
	nodCheck.call("_expect", bolRight, strWhat)


func _escapes() -> int:
	var objSite: DrowStreamer.Site = nodWorld.nodStreamer.objSite
	var nodChunk: CityChunk = nodWorld.nodStreamer.dicChunks.get(objSite.vc2iCell)
	if nodChunk == null:
		return 0
	var intOut: int = 0
	var pckWalls: PackedVector2Array = PackedVector2Array()
	for objBlock: CityCellData.Block in nodChunk.objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objBlock.vc2iBlock == objSite.vc2iBlock and objBlock.intPiece == objSite.intPiece and objLot.intIndex == objSite.intLot:
				pckWalls = objLot.pckPolygon
	for vc2iSquare: Vector2i in nodChunk.objData.dicStreet:
		var pckAll: PackedFloat32Array = nodChunk.objData.dicStreet[vc2iSquare].get(StreetKinds.FIRE_ESCAPE, PackedFloat32Array())
		for intI: int in range(0, pckAll.size(), CityInstances.INT_FLOATS):
			intOut += int(DrowStreamer._from_walls(Vector2(pckAll[intI + 3], pckAll[intI + 11]), pckWalls) < 1.0)
	return intOut
