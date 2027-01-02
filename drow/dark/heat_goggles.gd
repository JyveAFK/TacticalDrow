class_name HeatGoggles
extends RefCounted
## The goggles some guards wear: three green lenses, to be told by from afar. On the head bone of whoever HumanBones knows, so on your own models too. Made to fit the
## mannequin's helmet. What they see with them: CorpGuard.sees_as_far() and sees_heat().

const COL_LENS: Color = Color(0.25, 1.0, 0.4)


## Puts them on, and returns them. nodPerson: null for the boxes, where they go on nodPose.
static func make(nodPerson: PersonAnimator, nodPose: Node3D) -> Node3D:
	return GuardKit.hang(_mesh(), "Goggles", nodPerson, nodPose, true)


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
