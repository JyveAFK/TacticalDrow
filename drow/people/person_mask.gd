class_name PersonMask
extends RefCounted
## The mask your own body wears, for others to see while you are out of it (DreamWalk): a smooth pale face with two slits that glow. It goes on the head
## bone of whoever HumanBones knows, so on your own models too. Made to fit the mannequin's head.

const COL_FACE: Color = Color(0.78, 0.76, 0.84)
const COL_LINE: Color = Color(0.68, 0.35, 1.0)
## From the chin up: how high and how far back its middle is, how wide and how deep it is there, metres. In front of the mannequin's face and nose.
const ARR_ROWS: Array[Vector4] = [
	Vector4(1.545, -0.05, 0.016, 0.036), Vector4(1.565, -0.04, 0.045, 0.066), Vector4(1.605, -0.02, 0.068, 0.098), Vector4(1.655, -0.008, 0.08, 0.116),
	Vector4(1.71, 0.0, 0.083, 0.114), Vector4(1.755, 0.006, 0.074, 0.1), Vector4(1.78, 0.01, 0.05, 0.074),
]
## Round to either side, radians, in so many steps.
const FLT_ROUND: float = 1.35
const INT_ROUND: int = 16


## Puts one on, and returns it.
static func make(objBones: HumanBones) -> Node3D:
	var intHead: int = objBones.pckAt[HumanBones.Bone.HEAD]
	var trnRest: Transform3D = objBones.nodBones.get_bone_global_rest(intHead)
	var vc3Head: Vector3 = objBones.trnTo.affine_inverse() * trnRest.origin
	var nodOut: BoneAttachment3D = BoneAttachment3D.new()
	nodOut.name = "Mask"
	nodOut.bone_name = objBones.nodBones.get_bone_name(intHead)
	objBones.nodBones.add_child(nodOut)
	var nodFace: MeshInstance3D = MeshInstance3D.new()
	nodFace.mesh = _face()
	# From the person's space, where the mask is made, to the bone's.
	nodFace.transform = trnRest.affine_inverse() * objBones.trnTo * Transform3D(Basis.IDENTITY, vc3Head - Vector3(0.0, HumanBones.FLT_USUAL_HEAD, 0.0))
	nodOut.add_child(nodFace)
	return nodOut


static func _face() -> ArrayMesh:
	var stlFace: SurfaceTool = SurfaceTool.new()
	stlFace.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vc4Row: Vector4 in ARR_ROWS:
		for intI: int in range(INT_ROUND + 1):
			var fltTurn: float = lerpf(-FLT_ROUND, FLT_ROUND, float(intI) / float(INT_ROUND))
			stlFace.add_vertex(Vector3(sin(fltTurn) * vc4Row.z, vc4Row.x, vc4Row.y - cos(fltTurn) * vc4Row.w))
	for intRow: int in range(ARR_ROWS.size() - 1):
		for intI: int in range(INT_ROUND):
			var intAt: int = intRow * (INT_ROUND + 1) + intI
			for intCorner: int in [0, 1, INT_ROUND + 1, 1, INT_ROUND + 2, INT_ROUND + 1] as Array[int]:
				stlFace.add_index(intAt + intCorner)
	stlFace.generate_normals()
	var matFace: StandardMaterial3D = StandardMaterial3D.new()
	matFace.albedo_color = COL_FACE
	matFace.roughness = 0.28
	matFace.metallic = 0.2
	matFace.cull_mode = BaseMaterial3D.CULL_DISABLED
	stlFace.set_material(matFace)
	var mshOut: ArrayMesh = stlFace.commit()
	# The eyes: on the face at that height, a little in front.
	var stlEyes: SurfaceTool = SurfaceTool.new()
	stlEyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fltSide: float in [-1.0, 1.0]:
		for vc2At: Vector2 in [Vector2(0.18, -0.003), Vector2(0.62, 0.007), Vector2(0.18, 0.003), Vector2(0.18, -0.003), Vector2(0.62, 0.001), Vector2(0.62, 0.007)] as Array[Vector2]:
			stlEyes.add_vertex(Vector3(sin(vc2At.x) * 0.0835 * fltSide, 1.672 + vc2At.y, -0.0055 - cos(vc2At.x) * 0.119))
	stlEyes.generate_normals()
	var matEyes: StandardMaterial3D = StandardMaterial3D.new()
	matEyes.albedo_color = COL_LINE
	matEyes.emission_enabled = true
	matEyes.emission = COL_LINE
	matEyes.emission_energy_multiplier = 3.0
	matEyes.cull_mode = BaseMaterial3D.CULL_DISABLED
	stlEyes.set_material(matEyes)
	stlEyes.commit(mshOut)
	return mshOut
