class_name HeatGoggles
extends RefCounted
## The goggles some guards wear: three green lenses, to be told by from afar. On the head bone of whoever HumanBones knows, so on your own models too. Made to fit the
## mannequin's helmet. What they see with them: CorpGuard.sees_as_far() and sees_heat().

const COL_LENS: Color = Color(0.25, 1.0, 0.4)


## Puts them on, and returns them. nodPerson: null for the boxes, where they go on nodPose.
static func make(nodPerson: PersonAnimator, nodPose: Node3D) -> Node3D:
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.name = "Goggles"
	nodMesh.mesh = _mesh()
	if nodPerson == null:
		nodPose.add_child(nodMesh)
		return nodMesh
	var objBones: HumanBones = nodPerson.objBones
	var intHead: int = objBones.pckAt[HumanBones.Bone.HEAD]
	var trnRest: Transform3D = objBones.nodBones.get_bone_global_rest(intHead)
	var vc3Head: Vector3 = objBones.trnTo.affine_inverse() * trnRest.origin
	var nodOut: BoneAttachment3D = BoneAttachment3D.new()
	nodOut.name = "GogglesOn"
	nodOut.bone_name = objBones.nodBones.get_bone_name(intHead)
	objBones.nodBones.add_child(nodOut)
	nodMesh.transform = trnRest.affine_inverse() * objBones.trnTo * Transform3D(Basis.IDENTITY, vc3Head - Vector3(0.0, HumanBones.FLT_USUAL_HEAD, 0.0))
	nodOut.add_child(nodMesh)
	return nodOut


static func _mesh() -> ArrayMesh:
	var stlCase: SurfaceTool = SurfaceTool.new()
	var stlLens: SurfaceTool = SurfaceTool.new()
	var mshCase: BoxMesh = BoxMesh.new()
	mshCase.size = Vector3(0.25, 0.075, 0.07)
	stlCase.append_from(mshCase, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.7, -0.155)))
	for vc2At: Vector2 in [Vector2(-0.066, -0.008), Vector2(0.066, -0.008), Vector2(0.0, 0.03)] as Array[Vector2]:
		var mshTube: CylinderMesh = CylinderMesh.new()
		mshTube.top_radius = 0.03
		mshTube.bottom_radius = 0.026
		mshTube.height = 0.06
		mshTube.radial_segments = 10
		mshTube.rings = 0
		var basAhead: Basis = Basis(Vector3.RIGHT, -PI * 0.5)
		stlCase.append_from(mshTube, 0, Transform3D(basAhead, Vector3(vc2At.x, 1.7 + vc2At.y, -0.21)))
		mshTube.top_radius = 0.022
		mshTube.bottom_radius = 0.022
		mshTube.height = 0.008
		stlLens.append_from(mshTube, 0, Transform3D(basAhead, Vector3(vc2At.x, 1.7 + vc2At.y, -0.241)))
	stlCase.set_material(Tower._look(Color(0.05, 0.06, 0.06), 0.5, 0.4))
	stlLens.set_material(Tower._glow(COL_LENS, 4.0))
	return stlLens.commit(stlCase.commit())
