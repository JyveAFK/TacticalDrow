class_name TowerMesh
extends RefCounted
## What you see of a floor of a Tower, from its plan, in one mesh: one surface for everything that doesn't glow (SheetParts), and one for each look that does,
## and for glass. Floors, walls and ceilings are cut where one room ends and the next begins (TowerPlan.Zone), so each room has its own (RoomLooks).
## Runs on another thread for the raid.

## A box's faces: the way out, then the two ways along it.
const ARR_FACES: Array[Array] = [
	[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
	[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
	[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]
const RES_ROOMS: RoomLooks = preload("res://drow/looks/room_looks.tres")
## A face belongs to the room this far in front of it, metres.
const FLT_BEFORE: float = 0.15
## Nothing narrower than this is cut off.
const FLT_LEAST: float = 0.02


## The faces of one look with a material of its own.
class Lit:
	extends RefCounted
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckNormals: PackedVector3Array = PackedVector3Array()


static func make(objPlan: TowerPlan, intLevel: int, arrLooks: Array[Material]) -> ArrayMesh:
	var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
	var objBuilder: SheetParts.Builder = SheetParts.Builder.new()
	var dicLit: Dictionary[int, Lit] = {}
	# The slab over a floor is that floor's ceiling and is drawn with it: then its lamps light it, and it goes with its rooms.
	var fltCeiling: float = objLevel.fltY + TowerPlan.FLT_STOREY - TowerPlan.FLT_SLAB
	var fltNextCeiling: float = -INF
	if intLevel + 1 < objPlan.arrLevels.size():
		fltNextCeiling = objPlan.arrLevels[intLevel + 1].fltY + TowerPlan.FLT_STOREY - TowerPlan.FLT_SLAB
	for objPart: TowerPlan.Part in objLevel.arrParts:
		if objPart.intLook < 0:
			continue
		var matLook: StandardMaterial3D = arrLooks[objPart.intLook] as StandardMaterial3D
		if matLook.emission_enabled or matLook.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			if not dicLit.has(objPart.intLook):
				dicLit[objPart.intLook] = Lit.new()
			_add_lit(dicLit[objPart.intLook], objPart)
			continue
		var bolRoom: bool = objPart.intLook == TowerPlan.Look.FLOOR or objPart.intLook == TowerPlan.Look.WALL
		for intFace: int in range(ARR_FACES.size()):
			if intFace == 1 and _is_slab_at(objPart, fltNextCeiling):
				continue
			if bolRoom:
				_add_cut(objBuilder, objLevel, objPart, intFace)
			else:
				var pckFace: PackedVector3Array = PackedVector3Array()
				add_face(pckFace, objPart, intFace)
				objBuilder.add(pckFace, matLook.albedo_color, SheetParts.area(SheetParts.RES_LOOKS.dicTower.get(objPart.intLook, "")), SheetParts.finish_of(matLook))
	if intLevel > 0:
		for objPart: TowerPlan.Part in objPlan.arrLevels[intLevel - 1].arrParts:
			if _is_slab_at(objPart, fltCeiling):
				_add_cut(objBuilder, objLevel, objPart, 1)
	var mshAll: ArrayMesh = ArrayMesh.new()
	for intLook: int in dicLit:
		var arrSurface: Array = []
		arrSurface.resize(Mesh.ARRAY_MAX)
		arrSurface[Mesh.ARRAY_VERTEX] = dicLit[intLook].pckVerts
		arrSurface[Mesh.ARRAY_NORMAL] = dicLit[intLook].pckNormals
		mshAll.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrSurface)
		mshAll.surface_set_material(mshAll.get_surface_count() - 1, arrLooks[intLook])
	objBuilder.put(mshAll)
	return mshAll


## Whether a part is a slab with its underside at this height.
static func _is_slab_at(objPart: TowerPlan.Part, fltY: float) -> bool:
	return (objPart.intLook == TowerPlan.Look.FLOOR or objPart.intLook == TowerPlan.Look.DARK) and is_equal_approx(objPart.vc3Size.y, TowerPlan.FLT_SLAB) \
		and absf(objPart.vc3At.y - objPart.vc3Size.y * 0.5 - fltY) < 0.01


static func place_of(objPart: TowerPlan.Part) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, objPart.fltLean), objPart.vc3At)


static func add_face(pckTo: PackedVector3Array, objPart: TowerPlan.Part, intFace: int) -> void:
	_add_quad(pckTo, place_of(objPart), objPart.vc3Size * 0.5, intFace)


static func _add_quad(pckTo: PackedVector3Array, trnAt: Transform3D, vc3Half: Vector3, intFace: int) -> void:
	var vc3Out: Vector3 = (ARR_FACES[intFace][0] as Vector3) * vc3Half
	var vc3U: Vector3 = (ARR_FACES[intFace][1] as Vector3) * vc3Half
	var vc3V: Vector3 = (ARR_FACES[intFace][2] as Vector3) * vc3Half
	# Clockwise from outside, as Godot has it.
	for vc3P: Vector3 in [vc3Out - vc3U - vc3V, vc3Out + vc3U - vc3V, vc3Out + vc3U + vc3V, vc3Out - vc3U - vc3V, vc3Out + vc3U + vc3V, vc3Out - vc3U + vc3V] as Array[Vector3]:
		pckTo.append(trnAt * vc3P)


static func _add_lit(objLit: Lit, objPart: TowerPlan.Part) -> void:
	var basPart: Basis = Basis(Vector3.RIGHT, objPart.fltLean)
	for intFace: int in range(ARR_FACES.size()):
		add_face(objLit.pckVerts, objPart, intFace)
		for intI: int in range(6):
			objLit.pckNormals.append(basPart * (ARR_FACES[intFace][0] as Vector3))


## A face of a floor, a wall or a ceiling, in pieces: each as the room it is in has it.
static func _add_cut(objBuilder: SheetParts.Builder, objLevel: TowerPlan.Level, objPart: TowerPlan.Part, intFace: int) -> void:
	var vc3Out: Vector3 = ARR_FACES[intFace][0]
	var enmWhere: RoomLooks.Where = RoomLooks.Where.FLOOR if intFace == 0 else (RoomLooks.Where.CEILING if intFace == 1 else RoomLooks.Where.WALL)
	if objPart.intLook == TowerPlan.Look.WALL:
		enmWhere = RoomLooks.Where.WALL
	var vc3Low: Vector3 = objPart.vc3At - objPart.vc3Size * 0.5
	var vc3High: Vector3 = objPart.vc3At + objPart.vc3Size * 0.5
	var pckX: PackedFloat32Array = PackedFloat32Array([vc3Low.x, vc3High.x])
	var pckZ: PackedFloat32Array = PackedFloat32Array([vc3Low.z, vc3High.z])
	if objPart.fltLean == 0.0:
		var rctFace: Rect2 = Rect2(vc3Low.x, vc3Low.z, objPart.vc3Size.x, objPart.vc3Size.z).grow(FLT_BEFORE)
		for objZone: TowerPlan.Zone in objLevel.arrZones:
			if not objZone.rctAt.intersects(rctFace):
				continue
			if vc3Out.x == 0.0:
				_cut(pckX, objZone.rctAt.position.x)
				_cut(pckX, objZone.rctAt.end.x)
			if vc3Out.z == 0.0:
				_cut(pckZ, objZone.rctAt.position.y)
				_cut(pckZ, objZone.rctAt.end.y)
		pckX.sort()
		pckZ.sort()
	for intX: int in range(pckX.size() - 1):
		for intZ: int in range(pckZ.size() - 1):
			var vc3At: Vector3 = Vector3((pckX[intX] + pckX[intX + 1]) * 0.5, objPart.vc3At.y, (pckZ[intZ] + pckZ[intZ + 1]) * 0.5)
			var vc3Half: Vector3 = Vector3(pckX[intX + 1] - pckX[intX], objPart.vc3Size.y, pckZ[intZ + 1] - pckZ[intZ]) * 0.5
			var resLook: SurfaceLook = _look_at(objLevel, vc3At + vc3Out * (vc3Half + Vector3.ONE * FLT_BEFORE), enmWhere)
			var pckQuad: PackedVector3Array = PackedVector3Array()
			_add_quad(pckQuad, Transform3D(Basis(Vector3.RIGHT, objPart.fltLean), vc3At), vc3Half, intFace)
			objBuilder.add(pckQuad, resLook.colOwn, SheetParts.area(resLook.strArea), resLook.finish())


static func _cut(pckAt: PackedFloat32Array, fltAt: float) -> void:
	if fltAt < pckAt[0] + FLT_LEAST or fltAt > pckAt[1] - FLT_LEAST:
		return # The two ends stay first until they are sorted.
	for fltOther: float in pckAt:
		if absf(fltOther - fltAt) < FLT_LEAST:
			return
	pckAt.append(fltAt)


static func _look_at(objLevel: TowerPlan.Level, vc3At: Vector3, enmWhere: RoomLooks.Where) -> SurfaceLook:
	for objZone: TowerPlan.Zone in objLevel.arrZones:
		if objZone.rctAt.has_point(Vector2(vc3At.x, vc3At.z)):
			return RES_ROOMS.surface(objZone.intKind, objZone.intPick, enmWhere)
	return RES_ROOMS.surface(objLevel.intKind, objLevel.intPick, enmWhere)
