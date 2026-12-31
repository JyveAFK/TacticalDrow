class_name SheetParts
extends RefCounted
## Paints the game's own boxes (the Tower, its lift, the gunship) from the city's texture sheet, all with one material. Which area goes where is in
## sheet_looks.tres. Without a sheet, or with "Building textures" off when the city started, area() is -1 and everything keeps its plain look.

const RES_LOOKS: SheetLooks = preload("res://drow/looks/sheet_looks.tres")
const SHD_PARTS: Shader = preload("res://drow/looks/sheet_parts.gdshader")
## Taken over from the city's material, so both show the same pictures.
const ARR_SHARED: Array[String] = ["area_colour", "area_finish", "area_repeats", "normal_strength"]

static var matParts: ShaderMaterial = null


## Triangles that get the sheet, put together in one surface.
class Builder:
	extends RefCounted
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckNormals: PackedVector3Array = PackedVector3Array()
	var pckTangents: PackedFloat32Array = PackedFloat32Array()
	var pckColours: PackedColorArray = PackedColorArray()
	var pckUvs: PackedVector2Array = PackedVector2Array()
	var pckAreas: PackedVector2Array = PackedVector2Array()

	## Flat triangles, three corners each, clockwise from outside. The sheet lies along each face in metres, upright on walls.
	func add(pckFaces: PackedVector3Array, colOwn: Color, intArea: int) -> void:
		for intI: int in range(0, pckFaces.size(), 3):
			var vc3A: Vector3 = pckFaces[intI]
			var vc3N: Vector3 = (pckFaces[intI + 2] - vc3A).cross(pckFaces[intI + 1] - vc3A).normalized()
			var vc3T: Vector3 = Vector3.UP.cross(vc3N)
			if vc3T.length_squared() < 0.0001:
				vc3T = Vector3.FORWARD.cross(vc3N)
			vc3T = vc3T.normalized()
			var vc3Up: Vector3 = vc3N.cross(vc3T)
			for intK: int in range(3):
				var vc3P: Vector3 = pckFaces[intI + intK]
				pckVerts.append(vc3P)
				pckNormals.append(vc3N)
				pckTangents.append_array([vc3T.x, vc3T.y, vc3T.z, 1.0])
				pckColours.append(colOwn)
				pckUvs.append(Vector2(vc3P.dot(vc3T), -vc3P.dot(vc3Up)))
				pckAreas.append(Vector2(float(intArea), 0.0))

	## Adds them to a mesh as one more surface, if there are any.
	func put(mshTo: ArrayMesh) -> void:
		if pckVerts.is_empty():
			return
		var arrSurface: Array = []
		arrSurface.resize(Mesh.ARRAY_MAX)
		arrSurface[Mesh.ARRAY_VERTEX] = pckVerts
		arrSurface[Mesh.ARRAY_NORMAL] = pckNormals
		arrSurface[Mesh.ARRAY_TANGENT] = pckTangents
		arrSurface[Mesh.ARRAY_COLOR] = pckColours
		arrSurface[Mesh.ARRAY_TEX_UV] = pckUvs
		arrSurface[Mesh.ARRAY_TEX_UV2] = pckAreas
		mshTo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrSurface)
		mshTo.surface_set_material(mshTo.get_surface_count() - 1, SheetParts.material())


## The number of the area with this name, or -1: stay plain.
static func area(strName: String) -> int:
	return SharedSheet.resLayout.area(strName) if SharedSheet.bolOn and strName != "" else -1


static func material() -> ShaderMaterial:
	if matParts == null:
		matParts = ShaderMaterial.new()
		matParts.shader = SHD_PARTS
	follow()
	return matParts


## Takes over the city's pictures: again whenever those change (SharedSheet.follow()).
static func follow() -> void:
	if matParts == null or not SharedSheet.bolOn:
		return
	for strName: String in ARR_SHARED:
		matParts.set_shader_parameter(strName, SharedSheet.matSheet.get_shader_parameter(strName))
	matParts.set_shader_parameter("tint_amount", RES_LOOKS.fltTint)
	matParts.set_shader_parameter("metal_share", RES_LOOKS.fltMetal)


## The gunship, once it is in the scene: its placeholder's boxes, joined to one mesh for each part that moves. The glass stays as it is. A model of your
## own is only touched where its material is named "Shared Sheet".
static func dress_gunship(nodShip: HelicopterController) -> void:
	if not SharedSheet.bolOn:
		return
	if nodShip.scnModel != null:
		SharedSheet.swap_all(nodShip)
	var dicBuilders: Dictionary[Node, Builder] = {}
	for nodEach: Node in nodShip.find_children("*", "MeshInstance3D", true, false):
		var nodBox: MeshInstance3D = nodEach as MeshInstance3D
		var mshBox: BoxMesh = nodBox.mesh as BoxMesh
		var matWas: StandardMaterial3D = mshBox.material as StandardMaterial3D if mshBox != null else null
		if matWas == null or matWas.metallic > 0.0:
			continue
		var strArea: String = RES_LOOKS.strShipGuns
		if matWas.albedo_color.is_equal_approx(nodShip.colTrim):
			strArea = RES_LOOKS.strShipTrim
		elif matWas.albedo_color.is_equal_approx(nodShip.colBody):
			var bolFloor: bool = is_equal_approx(nodBox.position.y + mshBox.size.y * 0.5, HelicopterController.FLT_CABIN_FLOOR)
			strArea = RES_LOOKS.strShipFloor if bolFloor else RES_LOOKS.strShipBody
		var intArea: int = area(strArea)
		if intArea < 0:
			continue
		var nodUnder: Node = nodBox.get_parent()
		if not dicBuilders.has(nodUnder):
			dicBuilders[nodUnder] = Builder.new()
		dicBuilders[nodUnder].add(nodBox.transform * mshBox.get_faces(), matWas.albedo_color, intArea)
		nodUnder.remove_child(nodBox)
		nodBox.queue_free()
	for nodUnder: Node in dicBuilders:
		var mshJoined: ArrayMesh = ArrayMesh.new()
		dicBuilders[nodUnder].put(mshJoined)
		var nodJoined: MeshInstance3D = MeshInstance3D.new()
		nodJoined.name = "Sheet"
		nodJoined.mesh = mshJoined
		nodUnder.add_child(nodJoined)
