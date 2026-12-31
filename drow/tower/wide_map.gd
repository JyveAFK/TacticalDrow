class_name WideMap
extends RefCounted
## The walkable map of a wide building (WidePlan). Godot mixes up stairs that go round over each other when it makes a map of all of it at once, so each floor
## gets its own, the stairs one drawn by hand, and joins (NavigationLink3D) lead from one to the other. Plain data; Tower puts it up, drow/tools/check_rooms.gd checks it.

## How far a floor's map looks under and over it, metres.
const FLT_UNDER: float = 0.5
const FLT_OVER: float = 3.2
## The stairs' own map: half its width; the landing reaches this far from the middle.
const FLT_HALF: float = 0.75
const FLT_LANDING: float = 4.9
## From one flight to the next you go round the wall between them this far off, metres.
const FLT_ROUND: float = 0.75
## The joins lead from this far before the stairs to their very end: nobody on them has to go back to get off.
const FLT_BEFORE: float = 0.6


## What is solid on one floor; where stairs come down to it or lead down from it is blocked.
static func floor_solid(objPlan: WidePlan, intLevel: int) -> NavigationMeshSourceGeometryData3D:
	var fltY: float = objPlan.height_of(intLevel)
	var pckFaces: PackedVector3Array = PackedVector3Array()
	for objLevel: TowerPlan.Level in objPlan.arrLevels:
		for objPart: TowerPlan.Part in objLevel.arrParts:
			if objPart.bolSolid and objPart.fltLean == 0.0 and absf(objPart.vc3At.y - fltY) < objPart.vc3Size.y * 0.5 + FLT_OVER:
				Tower._add_faces(pckFaces, objPart)
	for aabbFill: AABB in objPlan.arrFills:
		if absf(aabbFill.position.y - fltY) < 0.1:
			Tower.fill_faces(pckFaces, aabbFill.get_center(), aabbFill.size)
	for intLink: int in [intLevel - 1, intLevel]:
		if intLink < 0 or intLink >= objPlan.intFloors or objPlan.arrLinks[intLink].enmWay == TowerPlan.Way.LIFT:
			continue
		var vc2At: Vector2 = objPlan.arrLinks[intLink].middle()
		Tower.fill_faces(pckFaces, Vector3(vc2At.x, fltY, vc2At.y), Vector3(TowerPlan.FLT_STAIR_WIDE + 0.2, 0.0, TowerPlan.FLT_STAIR_HALF * 2.0))
	if intLevel > 0 and intLevel < objPlan.intFloors: # The lift out only passes.
		Tower.fill_faces(pckFaces, Vector3(objPlan.vc2Lift.x, fltY, objPlan.vc2Lift.y), Vector3(TowerPlan.FLT_LIFT_HALF * 2.0 + 0.3, 0.0, TowerPlan.FLT_LIFT_HALF * 2.0 + 0.3))
	var resOut: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	resOut.add_faces(pckFaces, Transform3D.IDENTITY)
	return resOut


## To be filled in from floor_solid().
static func floor_map(objPlan: WidePlan, intLevel: int) -> NavigationMesh:
	var resOut: NavigationMesh = Tower.new_map()
	resOut.filter_baking_aabb = AABB(Vector3(-objPlan.fltLong * 0.5 - 1.0, objPlan.height_of(intLevel) - FLT_UNDER, -objPlan.fltDeep * 0.5 - 1.0),
		Vector3(objPlan.fltLong + 2.0, FLT_UNDER + FLT_OVER, objPlan.fltDeep + 2.0))
	return resOut


## Takes out what nobody gets to from the biggest part: the top of a wide table, a corner behind a cupboard. Looking for a way to such a spot takes long and ends nowhere.
static func keep_biggest(resMap: NavigationMesh) -> void:
	var pckCorners: PackedVector3Array = resMap.get_vertices()
	var arrShapes: Array[PackedInt32Array] = []
	var dicEdges: Dictionary[String, Array] = {}
	for intShape: int in range(resMap.get_polygon_count()):
		var pckShape: PackedInt32Array = resMap.get_polygon(intShape)
		arrShapes.append(pckShape)
		for strEdge: String in _edges(pckCorners, pckShape):
			dicEdges.get_or_add(strEdge, []).append(intShape)
	var dicSeen: Dictionary[int, bool] = {}
	var arrBest: Array[int] = []
	var fltBest: float = 0.0
	for intFirst: int in range(arrShapes.size()):
		if dicSeen.has(intFirst):
			continue
		var arrPart: Array[int] = [intFirst]
		var fltPart: float = 0.0
		dicSeen[intFirst] = true
		var intNext: int = 0
		while intNext < arrPart.size():
			var pckHere: PackedInt32Array = arrShapes[arrPart[intNext]]
			intNext += 1
			for intI: int in range(2, pckHere.size()):
				fltPart += (pckCorners[pckHere[intI - 1]] - pckCorners[pckHere[0]]).cross(pckCorners[pckHere[intI]] - pckCorners[pckHere[0]]).length() * 0.5
			for strEdge: String in _edges(pckCorners, pckHere):
				for intOther: int in dicEdges[strEdge]:
					if not dicSeen.has(intOther):
						dicSeen[intOther] = true
						arrPart.append(intOther)
		if fltPart > fltBest:
			fltBest = fltPart
			arrBest = arrPart
	resMap.clear_polygons()
	for intShape: int in arrBest:
		resMap.add_polygon(arrShapes[intShape])


## The sides of a shape, named by where they are, the same from both sides.
static func _edges(pckCorners: PackedVector3Array, pckShape: PackedInt32Array) -> Array[String]:
	var arrOut: Array[String] = []
	for intI: int in range(pckShape.size()):
		var strA: String = str(Vector3i((pckCorners[pckShape[intI]] * 20.0).round()))
		var strB: String = str(Vector3i((pckCorners[pckShape[(intI + 1) % pckShape.size()]] * 20.0).round()))
		arrOut.append(strA + strB if strA < strB else strB + strA)
	return arrOut


## All the stairs: a strip down each flight, and on the long ones the two landings.
static func stairs_map(objPlan: WidePlan) -> NavigationMesh:
	var pckCorners: PackedVector3Array = PackedVector3Array()
	var arrShapes: Array[PackedInt32Array] = []
	for intLevel: int in range(objPlan.intFloors):
		var objLink: WidePlan.Link = objPlan.arrLinks[intLevel]
		if objLink.enmWay == TowerPlan.Way.LIFT:
			continue
		var vc2At: Vector2 = objLink.middle()
		var fltY: float = objPlan.height_of(intLevel)
		var fltFirst: float = vc2At.x
		var fltSecond: float = objLink.fltEnd * WidePlan.FLT_SECOND_X
		var intTop: int = _across(pckCorners, fltFirst, fltY, vc2At.y - TowerPlan.FLT_STAIR_HALF)
		if objLink.enmWay == TowerPlan.Way.LONG_STAIRS:
			for fltWay: float in [1.0, -1.0] as Array[float]:
				# Down one flight, and over the landing to the next one.
				fltY -= TowerPlan.FLT_STOREY
				var fltEdge: float = vc2At.y + fltWay * TowerPlan.FLT_STAIR_HALF
				var intFoot: int = _across(pckCorners, fltFirst if fltWay > 0.0 else fltSecond, fltY, fltEdge)
				_quad(arrShapes, intTop, intFoot)
				intTop = _across(pckCorners, fltSecond if fltWay > 0.0 else fltFirst, fltY, fltEdge)
				var fltFar: float = vc2At.y + fltWay * FLT_LANDING
				var intFootFar: int = _across(pckCorners, fltFirst if fltWay > 0.0 else fltSecond, fltY, fltFar)
				var intTopFar: int = _across(pckCorners, fltSecond if fltWay > 0.0 else fltFirst, fltY, fltFar)
				var intFootNear: int = _across(pckCorners, fltFirst if fltWay > 0.0 else fltSecond, fltY, fltEdge + fltWay * FLT_ROUND)
				var intTopNear: int = _across(pckCorners, fltSecond if fltWay > 0.0 else fltFirst, fltY, fltEdge + fltWay * FLT_ROUND)
				_quad(arrShapes, intFoot, intFootNear)
				_quad(arrShapes, intFootNear, intFootFar)
				_quad(arrShapes, intTop, intTopNear)
				_quad(arrShapes, intTopNear, intTopFar)
				# Between the two: from the side of the one to the side of the other that face each other.
				var bolUp: bool = pckCorners[intTop].x > pckCorners[intFoot].x
				var intA: int = 1 if bolUp else 0
				var intB: int = 0 if bolUp else 1
				arrShapes.append(PackedInt32Array([intFootNear + intA, intTopNear + intB, intTopFar + intB, intFootFar + intA]))
		_quad(arrShapes, intTop, _across(pckCorners, fltFirst, fltY - TowerPlan.FLT_STOREY, vc2At.y + TowerPlan.FLT_STAIR_HALF))
	var resOut: NavigationMesh = Tower.new_map()
	resOut.vertices = pckCorners
	for pckShape: PackedInt32Array in arrShapes:
		resOut.add_polygon(_facing_up(pckCorners, pckShape))
	return resOut


## Two corners side by side; the number of the first (the one with the lower x).
static func _across(pckCorners: PackedVector3Array, fltX: float, fltY: float, fltZ: float) -> int:
	pckCorners.append(Vector3(fltX - FLT_HALF, fltY, fltZ))
	pckCorners.append(Vector3(fltX + FLT_HALF, fltY, fltZ))
	return pckCorners.size() - 2


static func _quad(arrShapes: Array[PackedInt32Array], intA: int, intB: int) -> void:
	arrShapes.append(PackedInt32Array([intA, intA + 1, intB + 1, intB]))


## All the same way round, clockwise from above, as Godot makes them.
static func _facing_up(pckCorners: PackedVector3Array, pckShape: PackedInt32Array) -> PackedInt32Array:
	var vc3Way: Vector3 = (pckCorners[pckShape[1]] - pckCorners[pckShape[0]]).cross(pckCorners[pckShape[2]] - pckCorners[pckShape[0]])
	if vc3Way.y > 0.0:
		pckShape.reverse()
	return pckShape


## Where the floors' maps and the stairs' are joined: from and to.
static func joins(objPlan: WidePlan) -> Array[PackedVector3Array]:
	var arrOut: Array[PackedVector3Array] = []
	for intLevel: int in range(objPlan.intFloors):
		if objPlan.arrLinks[intLevel].enmWay == TowerPlan.Way.LIFT:
			continue
		var vc2At: Vector2 = objPlan.arrLinks[intLevel].middle()
		var vc3Top: Vector3 = Vector3(vc2At.x, objPlan.height_of(intLevel), vc2At.y - TowerPlan.FLT_STAIR_HALF)
		var vc3Foot: Vector3 = Vector3(vc2At.x, objPlan.height_of(intLevel + 1), vc2At.y + TowerPlan.FLT_STAIR_HALF)
		arrOut.append(PackedVector3Array([vc3Top + Vector3.FORWARD * FLT_BEFORE, vc3Top]))
		arrOut.append(PackedVector3Array([vc3Foot, vc3Foot + Vector3.BACK * FLT_BEFORE]))
	return arrOut
