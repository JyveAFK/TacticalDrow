class_name PersonModel
extends RefCounted
## The placeholder people, built from boxes, with a rifle in both hands: a dark elf of your team (drow: grey-violet skin, white hair, long ears, dark
## armour with lines that glow in colLine) and a corporate guard (guard: pale armour, closed helmet, orange visor). The feet are at the origin and
## they face -z. WalkController swings LegL and LegR. What bends and falls over is the node "Pose" inside (Fighter).

const COL_SKIN: Color = Color(0.3, 0.26, 0.4)
const COL_HAIR: Color = Color(0.85, 0.85, 0.95)
const COL_ARMOUR: Color = Color(0.1, 0.09, 0.14)
const COL_CLOTH: Color = Color(0.17, 0.14, 0.23)
const COL_GUARD: Color = Color(0.5, 0.53, 0.58)
const COL_GUARD_CLOTH: Color = Color(0.12, 0.14, 0.18)
const COL_VISOR: Color = Color(1.0, 0.42, 0.08)


static func drow(colLine: Color) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	nodOut.name = "Pose"
	var matSkin: StandardMaterial3D = _look(COL_SKIN)
	var matHair: StandardMaterial3D = _look(COL_HAIR)
	var matArmour: StandardMaterial3D = _look(COL_ARMOUR)
	var matCloth: StandardMaterial3D = _look(COL_CLOTH)
	var matLine: StandardMaterial3D = _glow(colLine)
	_body(nodOut, matArmour, matCloth, matLine)
	_box(nodOut, matSkin, Vector3(0.1, 0.08, 0.1), Vector3(0.0, 1.51, 0.0))
	_box(nodOut, matSkin, Vector3(0.19, 0.24, 0.21), Vector3(0.0, 1.66, 0.0))
	_box(nodOut, matHair, Vector3(0.22, 0.1, 0.25), Vector3(0.0, 1.77, 0.02))
	_box(nodOut, matHair, Vector3(0.2, 0.34, 0.06), Vector3(0.0, 1.6, 0.14))
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matSkin, Vector3(0.02, 0.045, 0.17), Vector3(fltSide * 0.13, 1.71, 0.06)).rotation = Vector3(0.45, fltSide * 0.45, 0.0) # Ear.
		_box(nodOut, matLine, Vector3(0.035, 0.018, 0.01), Vector3(fltSide * 0.048, 1.68, -0.108)) # Eye.
	return _whole(nodOut)


static func guard() -> Node3D:
	var nodOut: Node3D = Node3D.new()
	nodOut.name = "Pose"
	var matArmour: StandardMaterial3D = _look(COL_GUARD)
	var matCloth: StandardMaterial3D = _look(COL_GUARD_CLOTH)
	var matLine: StandardMaterial3D = _glow(COL_VISOR)
	_body(nodOut, matArmour, matCloth, matLine)
	_box(nodOut, matCloth, Vector3(0.13, 0.1, 0.13), Vector3(0.0, 1.51, 0.0))
	_box(nodOut, matArmour, Vector3(0.25, 0.28, 0.28), Vector3(0.0, 1.68, 0.0))
	_box(nodOut, matCloth, Vector3(0.2, 0.1, 0.02), Vector3(0.0, 1.61, -0.14))
	_box(nodOut, matLine, Vector3(0.22, 0.045, 0.02), Vector3(0.0, 1.7, -0.142)) # Visor.
	return _whole(nodOut)


## The model with its Pose inside.
static func _whole(nodPose: Node3D) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	nodOut.name = "Person"
	nodOut.add_child(nodPose)
	return nodOut


## All but the head: the same for both.
static func _body(nodOut: Node3D, matArmour: Material, matCloth: Material, matLine: Material) -> void:
	_box(nodOut, matCloth, Vector3(0.34, 0.24, 0.22), Vector3(0.0, 0.95, 0.0))
	_box(nodOut, matArmour, Vector3(0.44, 0.46, 0.28), Vector3(0.0, 1.26, 0.0))
	_box(nodOut, matArmour, Vector3(0.3, 0.34, 0.14), Vector3(0.0, 1.28, 0.2)) # Pack.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matArmour, Vector3(0.16, 0.1, 0.24), Vector3(fltSide * 0.28, 1.46, 0.0)) # Shoulder.
		_box(nodOut, matLine, Vector3(0.162, 0.015, 0.242), Vector3(fltSide * 0.28, 1.43, 0.0))
		var nodLeg: Node3D = Node3D.new()
		nodLeg.name = "LegL" if fltSide < 0.0 else "LegR"
		nodLeg.position = Vector3(fltSide * 0.1, 0.88, 0.0)
		nodOut.add_child(nodLeg)
		_box(nodLeg, matCloth, Vector3(0.15, 0.5, 0.18), Vector3(0.0, -0.25, 0.0))
		_box(nodLeg, matArmour, Vector3(0.16, 0.38, 0.2), Vector3(0.0, -0.69, -0.01))
	_box(nodOut, matLine, Vector3(0.02, 0.3, 0.145), Vector3(0.0, 1.28, 0.201)) # Down the pack: they can be told apart from behind.
	var nodRifle: Node3D = RifleModel.make(1)
	nodRifle.position = Vector3(0.1, 1.3, -0.32)
	nodOut.add_child(nodRifle)
	_arm(nodOut, matCloth, Vector3(0.28, 1.42, 0.0), Vector3(0.12, 1.26, -0.28))
	_arm(nodOut, matCloth, Vector3(-0.28, 1.42, 0.0), Vector3(0.06, 1.25, -0.6))


static func _arm(nodIn: Node3D, matLook: Material, vc3From: Vector3, vc3To: Vector3) -> void:
	var nodArm: MeshInstance3D = _box(nodIn, matLook, Vector3(0.1, 0.1, vc3From.distance_to(vc3To)), (vc3From + vc3To) * 0.5)
	nodArm.basis = Basis.looking_at(vc3To - vc3From)


static func _box(nodIn: Node3D, matLook: Material, vc3Size: Vector3, vc3At: Vector3) -> MeshInstance3D:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodIn.add_child(nodBox)
	return nodBox


static func _glow(colLook: Color) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = _look(colLook)
	matOut.emission_enabled = true
	matOut.emission = colLook
	matOut.emission_energy_multiplier = 2.0
	return matOut


static func _look(colLook: Color) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.albedo_color = colLook
	matOut.roughness = 0.7
	return matOut
