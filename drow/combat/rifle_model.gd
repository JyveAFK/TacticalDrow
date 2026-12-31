class_name RifleModel
extends RefCounted
## The placeholder rifle, built from boxes: dark steel with violet lines, as the dark elves' buildings. Its grip is at the origin and it points
## along -z; the line of sight is 0.108 m over the origin, through the two sights.

const COL_STEEL: Color = Color(0.13, 0.12, 0.16)
const COL_DARK: Color = Color(0.05, 0.045, 0.065)
const COL_LINE: Color = Color(0.55, 0.15, 1.0)
## The render layer it is on, for the muzzle flash to leave it out.
const INT_RENDER_LAYER: int = 1 << 2


## intLayers: the render layers it is on.
static func make(intLayers: int = INT_RENDER_LAYER) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	nodOut.name = "Model"
	var matSteel: StandardMaterial3D = _metal(COL_STEEL, 0.35)
	var matDark: StandardMaterial3D = _metal(COL_DARK, 0.6)
	var matLine: StandardMaterial3D = _metal(COL_LINE, 0.4)
	matLine.emission_enabled = true
	matLine.emission = COL_LINE
	matLine.emission_energy_multiplier = 2.0
	_box(nodOut, matSteel, Vector3(0.05, 0.075, 0.34), Vector3(0.0, 0.025, -0.08)) # Receiver.
	_box(nodOut, matDark, Vector3(0.044, 0.05, 0.22), Vector3(0.0, 0.028, -0.35)) # Fore-end.
	_box(nodOut, matSteel, Vector3(0.02, 0.02, 0.16), Vector3(0.0, 0.028, -0.53)) # Barrel.
	_box(nodOut, matDark, Vector3(0.03, 0.03, 0.05), Vector3(0.0, 0.028, -0.59)) # Muzzle.
	_box(nodOut, matDark, Vector3(0.036, 0.1, 0.045), Vector3(0.0, -0.05, 0.03), 0.3) # Grip.
	_box(nodOut, matDark, Vector3(0.032, 0.14, 0.06), Vector3(0.0, -0.075, -0.12), -0.18, "Magazine")
	_box(nodOut, matSteel, Vector3(0.04, 0.07, 0.17), Vector3(0.0, 0.01, 0.17)) # Stock.
	_box(nodOut, matDark, Vector3(0.018, 0.012, 0.3), Vector3(0.0, 0.069, -0.12)) # Rail.
	for fltSide: float in [-1.0, 1.0]:
		_box(nodOut, matLine, Vector3(0.002, 0.005, 0.26), Vector3(fltSide * 0.0255, 0.04, -0.08))
		_box(nodOut, matLine, Vector3(0.002, 0.004, 0.18), Vector3(fltSide * 0.0225, 0.036, -0.35))
		_box(nodOut, matDark, Vector3(0.004, 0.03, 0.008), Vector3(fltSide * 0.012, 0.1, 0.0)) # Rear sight.
	_box(nodOut, matDark, Vector3(0.028, 0.012, 0.008), Vector3(0.0, 0.081, 0.0))
	_box(nodOut, matDark, Vector3(0.003, 0.05, 0.006), Vector3(0.0, 0.079, -0.44)) # Front sight, and its bright tip.
	_box(nodOut, matLine, Vector3(0.004, 0.004, 0.006), Vector3(0.0, 0.106, -0.44))
	for nodBox: Node in nodOut.get_children():
		(nodBox as MeshInstance3D).layers = intLayers
	return nodOut


static func _box(nodIn: Node3D, matLook: Material, vc3Size: Vector3, vc3At: Vector3, fltLean: float = 0.0, strPart: String = "") -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	if strPart != "":
		nodBox.name = strPart # PersonAnimator takes it out to reload.
	nodBox.position = vc3At
	nodBox.rotation.x = fltLean
	nodBox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodIn.add_child(nodBox)


static func _metal(colLook: Color, fltRough: float) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.albedo_color = colLook
	matOut.metallic = 0.5
	matOut.roughness = fltRough
	return matOut
