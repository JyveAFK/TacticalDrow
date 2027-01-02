class_name GuardKit
extends RefCounted
## What tells the tougher guards from ordinary security, from afar too: body armour, dark plates with a yellow line on chest and back, and a veteran's red
## shoulder lights and visor. And the Suppressors: a mage's violet and high collar, and the blue box with aerials of the tech one. On the bones HumanBones knows, so on your own models too. Made to fit the mannequin.

const COL_PLATES: Color = Color(0.1, 0.11, 0.13)
const COL_LINE: Color = Color(1.0, 0.75, 0.1)
const COL_VETERAN: Color = Color(1.0, 0.07, 0.05)
const COL_MAGE: Color = Color(0.62, 0.15, 1.0)
const COL_TECH: Color = Color(0.1, 0.55, 1.0)
const COL_CLOTH: Color = Color(0.09, 0.05, 0.14)
const COL_OUT: Color = Color(0.06, 0.06, 0.07)
## A mage's collar, high and wide, and the cloth in front and behind, rows as the plates'.
const ARR_COWL: Array[Vector3] = [Vector3(0.2, 1.41, 0.17), Vector3(0.21, 1.47, 0.2), Vector3(0.17, 1.55, 0.19), Vector3(0.19, 1.7, 0.21)]
const ARR_CLOTH: Array[Vector3] = [Vector3(0.1, 1.02, 0.16), Vector3(0.15, 1.1, 0.172), Vector3(0.19, 1.25, 0.188), Vector3(0.2, 1.42, 0.17)]
## The plates from under to over: how high, and how far off the middle of the body to the sides and to the front or back, metres.
const ARR_FRONT: Array[Vector3] = [
	Vector3(0.15, 1.05, 0.14), Vector3(0.185, 1.08, 0.165), Vector3(0.212, 1.2, 0.18), Vector3(0.225, 1.33, 0.185), Vector3(0.2, 1.43, 0.16), Vector3(0.15, 1.47, 0.12)]
const ARR_BACK: Array[Vector3] = [
	Vector3(0.15, 1.06, 0.2), Vector3(0.2, 1.1, 0.3), Vector3(0.22, 1.2, 0.29), Vector3(0.23, 1.33, 0.29), Vector3(0.21, 1.45, 0.29), Vector3(0.15, 1.49, 0.17)] # Over the pack.
const ARR_COLLAR: Array[Vector3] = [Vector3(0.15, 1.46, 0.135), Vector3(0.155, 1.5, 0.145), Vector3(0.15, 1.565, 0.15)]
## How far round each goes from straight ahead or behind, radians.
const FLT_ROUND: float = 1.3
const FLT_COLLAR_ROUND: float = 2.3
const INT_ACROSS: int = 10
const FLT_THICK: float = 0.02

static var _dicMeshes: Dictionary[StringName, ArrayMesh] = {}


## Puts body armour on, and returns it. nodPerson: null for the boxes, where it goes on nodPose.
static func plates(nodPerson: PersonAnimator, nodPose: Node3D) -> Node3D:
	return hang(_plates_mesh(&"both"), "Plates", nodPerson, nodPose, false)


static func veteran(nodPerson: PersonAnimator, nodPose: Node3D) -> Node3D:
	if nodPerson != null:
		Mannequin.set_line(nodPerson, COL_VETERAN)
	return hang(_lights_mesh(), "Veteran", nodPerson, nodPose, false)


static func mage(nodPerson: PersonAnimator, nodPose: Node3D) -> Node3D:
	if nodPerson != null:
		Mannequin.set_line(nodPerson, COL_MAGE)
	return hang(_mage_mesh(), "Mage", nodPerson, nodPose, false)


static func tech(nodPerson: PersonAnimator, nodPose: Node3D) -> Node3D:
	if nodPerson != null:
		Mannequin.set_line(nodPerson, COL_TECH)
	return hang(_tech_mesh(), "Tech", nodPerson, nodPose, false)


## The lights of a mage or a tech one go out: the second surface of what they wear.
static func put_out(nodGear: Node3D, nodPerson: PersonAnimator) -> void:
	if nodPerson != null:
		Mannequin.set_line(nodPerson, COL_OUT)
	var nodMesh: MeshInstance3D = nodGear as MeshInstance3D if nodGear is MeshInstance3D else nodGear.get_child(0) as MeshInstance3D
	nodMesh.set_surface_override_material(1, Tower._look(COL_OUT, 0.5))


## What glows in somebody's hand while they cast.
static func hand_glow(colGlow: Color) -> MeshInstance3D:
	var mshBall: SphereMesh = SphereMesh.new()
	mshBall.radius = 0.11
	mshBall.height = 0.22
	mshBall.radial_segments = 12
	mshBall.rings = 6
	var matBall: StandardMaterial3D = StandardMaterial3D.new()
	matBall.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matBall.albedo_color = colGlow
	var nodOut: MeshInstance3D = MeshInstance3D.new()
	nodOut.mesh = mshBall
	nodOut.material_override = matBall
	nodOut.top_level = true
	nodOut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return nodOut


## The plates come off: the front one and the back one fall, each its own way.
static func shed(nodPlates: Node3D, nodCombat: Combat, vc3Way: Vector3, fltFloor: float) -> void:
	var trnAt: Transform3D = (nodPlates.find_child("Plates", true, false) as Node3D if nodPlates is BoneAttachment3D else nodPlates).global_transform
	for strHalf: StringName in [&"front", &"back"] as Array[StringName]:
		var vc3Off: Vector3 = trnAt.basis.z.normalized() * (-1.0 if strHalf == &"front" else 1.0)
		nodCombat.shed(_plates_mesh(strHalf), trnAt, vc3Off * randf_range(1.0, 1.8) + vc3Way * 0.6 + Vector3.UP * randf_range(0.6, 1.4), fltFloor)


## Hangs a mesh, made to fit the mannequin as it stands, on the head or the chest of whoever it is. Returns what to free to take it off.
static func hang(mshWhat: Mesh, strName: String, nodPerson: PersonAnimator, nodPose: Node3D, bolHead: bool) -> Node3D:
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.name = strName
	nodMesh.mesh = mshWhat
	if nodPerson == null:
		nodPose.add_child(nodMesh)
		return nodMesh
	var objBones: HumanBones = nodPerson.objBones
	var intHead: int = objBones.pckAt[HumanBones.Bone.HEAD]
	var intOn: int = intHead if bolHead or objBones.arrSpine.is_empty() else objBones.arrSpine[-1]
	var vc3Head: Vector3 = objBones.trnTo.affine_inverse() * objBones.nodBones.get_bone_global_rest(intHead).origin
	var nodOut: BoneAttachment3D = BoneAttachment3D.new()
	nodOut.name = strName + "On"
	nodOut.bone_name = objBones.nodBones.get_bone_name(intOn)
	objBones.nodBones.add_child(nodOut)
	nodMesh.transform = objBones.nodBones.get_bone_global_rest(intOn).affine_inverse() * objBones.trnTo * Transform3D(Basis.IDENTITY, vc3Head - Vector3(0.0, HumanBones.FLT_USUAL_HEAD, 0.0))
	nodOut.add_child(nodMesh)
	return nodOut


static func _plates_mesh(strWhich: StringName) -> ArrayMesh:
	if _dicMeshes.has(strWhich):
		return _dicMeshes[strWhich]
	var stlPlate: SurfaceTool = SurfaceTool.new()
	var stlLine: SurfaceTool = SurfaceTool.new()
	stlPlate.begin(Mesh.PRIMITIVE_TRIANGLES)
	if strWhich != &"back":
		_shell(stlPlate, ARR_FRONT, -1.0, FLT_ROUND)
		_box(stlLine, Vector3(0.2, 0.014, 0.012), Vector3(0.0, 1.36, -0.19))
	if strWhich != &"front":
		_shell(stlPlate, ARR_BACK, 1.0, FLT_ROUND)
		_shell(stlPlate, ARR_COLLAR, 1.0, FLT_COLLAR_ROUND)
		_box(stlLine, Vector3(0.2, 0.014, 0.012), Vector3(0.0, 1.36, 0.295))
	stlPlate.generate_normals()
	stlPlate.index() # Or the boxes added next would be all there is.
	if strWhich != &"back":
		for fltX: float in [-0.075, 0.075] as Array[float]: # Pouches.
			_box(stlPlate, Vector3(0.11, 0.1, 0.045), Vector3(fltX, 1.13, -0.19))
	stlPlate.set_material(Tower._look(COL_PLATES, 0.5, 0.35))
	stlLine.set_material(Tower._glow(COL_LINE, 2.5))
	_dicMeshes[strWhich] = stlLine.commit(stlPlate.commit())
	return _dicMeshes[strWhich]


static func _lights_mesh() -> ArrayMesh:
	if not _dicMeshes.has(&"veteran"):
		var stlLight: SurfaceTool = SurfaceTool.new()
		for fltSide: float in [-1.0, 1.0] as Array[float]:
			_box(stlLight, Vector3(0.022, 0.014, 0.13), Vector3(fltSide * 0.165, 1.497, 0.01))
		stlLight.set_material(Tower._glow(COL_VETERAN, 3.0))
		_dicMeshes[&"veteran"] = stlLight.commit()
	return _dicMeshes[&"veteran"]


static func _mage_mesh() -> ArrayMesh:
	if _dicMeshes.has(&"mage"):
		return _dicMeshes[&"mage"]
	var stlCloth: SurfaceTool = SurfaceTool.new()
	var stlLight: SurfaceTool = SurfaceTool.new()
	stlCloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell(stlCloth, ARR_COWL, 1.0, FLT_COLLAR_ROUND)
	_shell(stlCloth, ARR_CLOTH, -1.0, 0.7)
	stlCloth.generate_normals()
	stlCloth.index()
	stlCloth.set_material(Tower._look(COL_CLOTH, 0.85))
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		_box(stlLight, Vector3(0.016, 0.3, 0.012), Vector3(fltSide * 0.07, 1.25, -0.196))
		_box(stlLight, Vector3(0.022, 0.014, 0.13), Vector3(fltSide * 0.165, 1.5, 0.01))
	_box(stlLight, Vector3(0.05, 0.05, 0.02), Vector3(0.0, 1.42, -0.185)) # A stone on the chest.
	stlLight.set_material(Tower._glow(COL_MAGE, 3.0))
	_dicMeshes[&"mage"] = stlLight.commit(stlCloth.commit())
	return _dicMeshes[&"mage"]


static func _tech_mesh() -> ArrayMesh:
	if _dicMeshes.has(&"tech"):
		return _dicMeshes[&"tech"]
	var stlBox: SurfaceTool = SurfaceTool.new()
	var stlLight: SurfaceTool = SurfaceTool.new()
	_box(stlBox, Vector3(0.3, 0.34, 0.12), Vector3(0.0, 1.32, 0.35))
	for fltSide: float in [-1.0, 1.0] as Array[float]:
		_box(stlBox, Vector3(0.016, 0.5, 0.016), Vector3(fltSide * 0.11, 1.72, 0.36))
		_box(stlLight, Vector3(0.035, 0.05, 0.035), Vector3(fltSide * 0.11, 1.98, 0.36))
		_box(stlLight, Vector3(0.022, 0.014, 0.13), Vector3(fltSide * 0.165, 1.5, 0.01))
	_box(stlLight, Vector3(0.2, 0.03, 0.012), Vector3(0.0, 1.42, 0.414))
	_box(stlLight, Vector3(0.1, 0.1, 0.012), Vector3(0.0, 1.28, 0.414))
	stlBox.set_material(Tower._look(COL_PLATES, 0.5, 0.35))
	stlLight.set_material(Tower._glow(COL_TECH, 3.0))
	_dicMeshes[&"tech"] = stlLight.commit(stlBox.commit())
	return _dicMeshes[&"tech"]


static func _box(stlTo: SurfaceTool, vc3Size: Vector3, vc3At: Vector3) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	stlTo.append_from(mshBox, 0, Transform3D(Basis.IDENTITY, vc3At))


## A curved plate with an inside and edges. fltWay: -1 in front of the body, 1 behind it.
static func _shell(stlTo: SurfaceTool, arrRows: Array[Vector3], fltWay: float, fltRound: float) -> void:
	for intRow: int in range(arrRows.size() - 1):
		for intI: int in range(INT_ACROSS):
			var arrOut: Array[Vector3] = []
			var arrIn: Array[Vector3] = []
			for vc2iAt: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var fltTurn: float = lerpf(-fltRound, fltRound, float(intI + vc2iAt.x) / INT_ACROSS)
				var vc3Wide: Vector3 = arrRows[intRow + vc2iAt.y]
				var vc3Out: Vector3 = Vector3(sin(fltTurn), 0.0, cos(fltTurn) * fltWay)
				arrOut.append(Vector3(vc3Out.x * vc3Wide.x, vc3Wide.y, vc3Out.z * vc3Wide.z))
				arrIn.append(arrOut[-1] - vc3Out * FLT_THICK)
			_quad(stlTo, arrOut, fltWay > 0.0)
			_quad(stlTo, arrIn, fltWay < 0.0)
			if intRow == 0:
				_quad(stlTo, [arrIn[0], arrIn[1], arrOut[1], arrOut[0]] as Array[Vector3], fltWay > 0.0)
			if intRow == arrRows.size() - 2:
				_quad(stlTo, [arrOut[3], arrOut[2], arrIn[2], arrIn[3]] as Array[Vector3], fltWay > 0.0)
			if intI == 0:
				_quad(stlTo, [arrIn[0], arrOut[0], arrOut[3], arrIn[3]] as Array[Vector3], fltWay > 0.0)
			if intI == INT_ACROSS - 1:
				_quad(stlTo, [arrOut[1], arrIn[1], arrIn[2], arrOut[2]] as Array[Vector3], fltWay > 0.0)


static func _quad(stlTo: SurfaceTool, arrAt: Array[Vector3], bolTurned: bool) -> void:
	for intI: int in ([0, 2, 1, 0, 3, 2] if bolTurned else [0, 1, 2, 0, 2, 3]) as Array[int]:
		stlTo.add_vertex(arrAt[intI])
