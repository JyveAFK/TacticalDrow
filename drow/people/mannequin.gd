class_name Mannequin
extends RefCounted
## The people the game comes with, made in code: a skeleton with the names of Godot's humanoid bones and one smooth skin over it. A dark elf of your team
## (drow: grey-violet skin, white hair, long ears, dark armour with lines that glow) and a corporate guard (guard: pale armour, closed helmet, orange
## visor). They face -z, 1.8 m tall. PersonAnimator moves them, as it does any model of your own that has the same bones.

## Bone: its parent, and where it is with the arms straight out, metres. The right side mirrors the left one.
const DIC_MIDDLE: Dictionary[String, Array] = {
	"Hips": ["", Vector3(0.0, 0.98, 0.0)], "Spine": ["Hips", Vector3(0.0, 1.08, 0.005)], "Chest": ["Spine", Vector3(0.0, 1.2, 0.012)],
	"UpperChest": ["Chest", Vector3(0.0, 1.32, 0.018)], "Neck": ["UpperChest", Vector3(0.0, 1.485, 0.015)], "Head": ["Neck", Vector3(0.0, 1.56, 0.0)],
}
const DIC_LEFT: Dictionary[String, Array] = {
	"Shoulder": ["UpperChest", Vector3(-0.03, 1.435, 0.01)], "UpperArm": ["Shoulder", Vector3(-0.175, 1.425, 0.015)],
	"LowerArm": ["UpperArm", Vector3(-0.455, 1.425, 0.02)], "Hand": ["LowerArm", Vector3(-0.71, 1.425, 0.015)],
	"IndexProximal": ["Hand", Vector3(-0.8, 1.425, -0.015)], "IndexIntermediate": ["IndexProximal", Vector3(-0.84, 1.425, -0.016)],
	"MiddleProximal": ["Hand", Vector3(-0.803, 1.427, 0.006)], "MiddleIntermediate": ["MiddleProximal", Vector3(-0.846, 1.427, 0.006)],
	"RingProximal": ["Hand", Vector3(-0.8, 1.425, 0.027)], "RingIntermediate": ["RingProximal", Vector3(-0.84, 1.425, 0.028)],
	"LittleProximal": ["Hand", Vector3(-0.792, 1.422, 0.046)], "LittleIntermediate": ["LittleProximal", Vector3(-0.824, 1.422, 0.048)],
	"ThumbProximal": ["Hand", Vector3(-0.74, 1.41, -0.028)], "ThumbDistal": ["ThumbProximal", Vector3(-0.775, 1.4, -0.052)],
	"UpperLeg": ["Hips", Vector3(-0.092, 0.945, 0.0)], "LowerLeg": ["UpperLeg", Vector3(-0.098, 0.52, -0.004)],
	"Foot": ["LowerLeg", Vector3(-0.1, 0.09, 0.012)], "Toes": ["Foot", Vector3(-0.104, 0.028, -0.125)],
}
const INT_ROUND: int = 14
const COL_SKIN: Color = Color(0.3, 0.26, 0.4)
const COL_HAIR: Color = Color(0.85, 0.85, 0.95)
const COL_ARMOUR: Color = Color(0.1, 0.09, 0.14)
const COL_CLOTH: Color = Color(0.17, 0.14, 0.23)
const COL_BOOT: Color = Color(0.05, 0.045, 0.07)
const COL_GUARD: Color = Color(0.5, 0.53, 0.58)
const COL_GUARD_CLOTH: Color = Color(0.12, 0.14, 0.18)
const COL_VISOR: Color = Color(1.0, 0.42, 0.08)


## One ring of a tube: its middle, how wide it is along the tube's two sides, and the bones it goes with.
class Ring:
	var vc3At: Vector3 = Vector3.ZERO
	var vc2Wide: Vector2 = Vector2.ONE
	var strOne: String = "Hips"
	var strTwo: String = ""
	var fltTwo: float = 0.0


## What a mesh is made of, while it is being made.
class Hide:
	var pckAt: PackedVector3Array = PackedVector3Array()
	var pckNormal: PackedVector3Array = PackedVector3Array()
	var pckColour: PackedColorArray = PackedColorArray()
	var pckBones: PackedInt32Array = PackedInt32Array()
	var pckWeights: PackedFloat32Array = PackedFloat32Array()
	var pckOrder: PackedInt32Array = PackedInt32Array()


static var _dicMeshes: Dictionary[bool, ArrayMesh] = {}


## colLine: what glows on their armour.
static func make(bolGuard: bool, colLine: Color) -> Node3D:
	var nodBones: Skeleton3D = _skeleton()
	if not _dicMeshes.has(bolGuard):
		_dicMeshes[bolGuard] = _mesh(nodBones, bolGuard)
	var nodSkin: MeshInstance3D = MeshInstance3D.new()
	nodSkin.name = "Skin"
	nodSkin.mesh = _dicMeshes[bolGuard]
	nodSkin.skin = nodBones.create_skin_from_rest_transforms()
	nodSkin.set_surface_override_material(1, _glow(COL_VISOR if bolGuard else colLine))
	nodBones.add_child(nodSkin)
	nodSkin.skeleton = NodePath("..")
	var nodOut: Node3D = Node3D.new()
	nodOut.name = "Mannequin"
	nodOut.add_child(nodBones)
	return nodOut


## Changes what glows on the armour of a mannequin somewhere under nodIn. Your own models have no such lines, and stay as they are.
static func set_line(nodIn: Node, colLine: Color) -> void:
	var nodSkin: MeshInstance3D = nodIn.find_child("Skin", true, false) as MeshInstance3D
	if nodSkin != null and nodSkin.get_parent().get_parent().name == &"Mannequin":
		nodSkin.set_surface_override_material(1, _glow(colLine))


static func _skeleton() -> Skeleton3D:
	var nodOut: Skeleton3D = Skeleton3D.new()
	nodOut.name = "Skeleton3D"
	for strBone: String in DIC_MIDDLE:
		_bone(nodOut, strBone, DIC_MIDDLE[strBone][0], DIC_MIDDLE[strBone][1])
	for strSide: String in ["Left", "Right"]:
		for strBone: String in DIC_LEFT:
			var strParent: String = DIC_LEFT[strBone][0]
			var vc3At: Vector3 = DIC_LEFT[strBone][1]
			_bone(nodOut, strSide + strBone, strParent if DIC_MIDDLE.has(strParent) else strSide + strParent, vc3At if strSide == "Left" else vc3At * Vector3(-1.0, 1.0, 1.0))
	nodOut.reset_bone_poses()
	return nodOut


static func _bone(nodIn: Skeleton3D, strBone: String, strParent: String, vc3At: Vector3) -> void:
	var intNew: int = nodIn.add_bone(strBone)
	if strParent != "":
		var intParent: int = nodIn.find_bone(strParent)
		nodIn.set_bone_parent(intNew, intParent)
		vc3At -= nodIn.get_bone_global_rest(intParent).origin
	nodIn.set_bone_rest(intNew, Transform3D(Basis.IDENTITY, vc3At))


# ---------------------------------------------------------------- the skin

static func _mesh(nodBones: Skeleton3D, bolGuard: bool) -> ArrayMesh:
	var objSkin: Hide = Hide.new()
	var objGlow: Hide = Hide.new()
	var colArmour: Color = COL_GUARD if bolGuard else COL_ARMOUR
	var colCloth: Color = COL_GUARD_CLOTH if bolGuard else COL_CLOTH
	_trunk(objSkin, objGlow, nodBones, colArmour, colCloth, bolGuard)
	for intSide: int in range(2):
		_limbs(objSkin, objGlow, nodBones, intSide, colArmour, colCloth, COL_GUARD_CLOTH if bolGuard else COL_SKIN)
	if bolGuard:
		_helmet(objSkin, objGlow, nodBones)
	else:
		_elf_head(objSkin, objGlow, nodBones)
	var mshOut: ArrayMesh = ArrayMesh.new()
	_surface(mshOut, objSkin)
	_surface(mshOut, objGlow)
	var matSkin: StandardMaterial3D = StandardMaterial3D.new()
	matSkin.vertex_color_use_as_albedo = true
	matSkin.vertex_color_is_srgb = true
	matSkin.roughness = 0.62
	mshOut.surface_set_material(0, matSkin)
	return mshOut


static func _surface(mshOut: ArrayMesh, objSkin: Hide) -> void:
	var arrAll: Array = []
	arrAll.resize(Mesh.ARRAY_MAX)
	arrAll[Mesh.ARRAY_VERTEX] = objSkin.pckAt
	arrAll[Mesh.ARRAY_NORMAL] = objSkin.pckNormal
	arrAll[Mesh.ARRAY_COLOR] = objSkin.pckColour
	arrAll[Mesh.ARRAY_BONES] = objSkin.pckBones
	arrAll[Mesh.ARRAY_WEIGHTS] = objSkin.pckWeights
	arrAll[Mesh.ARRAY_INDEX] = objSkin.pckOrder
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrAll)


static func _trunk(objSkin: Hide, objGlow: Hide, nodBones: Skeleton3D, colArmour: Color, colCloth: Color, bolGuard: bool) -> void:
	_tube(objSkin, nodBones, colCloth, [
		_ring(Vector3(0.0, 0.86, 0.005), 0.1, 0.085, "Hips"), _ring(Vector3(0.0, 0.93, 0.008), 0.165, 0.115, "Hips"),
		_ring(Vector3(0.0, 1.01, 0.005), 0.16, 0.11, "Hips", "Spine", 0.3), _ring(Vector3(0.0, 1.1, 0.005), 0.142, 0.1, "Spine", "Chest", 0.3),
		_ring(Vector3(0.0, 1.2, 0.01), 0.15, 0.105, "Chest", "UpperChest", 0.3), _ring(Vector3(0.0, 1.32, 0.012), 0.168, 0.115, "UpperChest"),
		_ring(Vector3(0.0, 1.42, 0.015), 0.15, 0.095, "UpperChest"), _ring(Vector3(0.0, 1.465, 0.015), 0.085, 0.07, "UpperChest"),
	])
	# The plate on the chest and back, the belt, and the pack.
	_tube(objSkin, nodBones, colArmour, [
		_ring(Vector3(0.0, 1.15, 0.006), 0.158, 0.122, "Chest"), _ring(Vector3(0.0, 1.17, 0.006), 0.168, 0.132, "Chest"),
		_ring(Vector3(0.0, 1.3, 0.006), 0.186, 0.146, "UpperChest"), _ring(Vector3(0.0, 1.4, 0.01), 0.172, 0.126, "UpperChest"),
		_ring(Vector3(0.0, 1.452, 0.014), 0.12, 0.094, "UpperChest"), _ring(Vector3(0.0, 1.458, 0.014), 0.09, 0.07, "UpperChest"),
	])
	_tube(objSkin, nodBones, COL_BOOT, [_ring(Vector3(0.0, 1.0, 0.005), 0.166, 0.118, "Hips"), _ring(Vector3(0.0, 1.05, 0.005), 0.162, 0.114, "Hips")])
	for fltX: float in [-0.13, -0.07, 0.075, 0.14]:
		_block(objSkin, nodBones, COL_BOOT, Vector3(fltX, 1.0, -0.105 + absf(fltX) * 0.16), Vector3(0.05, 0.085, 0.04), "Hips")
	_block(objSkin, nodBones, colArmour, Vector3(0.0, 1.29, 0.175), Vector3(0.25, 0.27, 0.09), "UpperChest")
	_block(objGlow, nodBones, Color.WHITE, Vector3(0.0, 1.3, 0.2215), Vector3(0.018, 0.2, 0.006), "UpperChest")
	if bolGuard:
		_block(objSkin, nodBones, COL_GUARD_CLOTH, Vector3(0.0, 1.2, -0.125), Vector3(0.2, 0.05, 0.05), "Chest")


static func _limbs(objSkin: Hide, objGlow: Hide, nodBones: Skeleton3D, intSide: int, colArmour: Color, colCloth: Color, colHand: Color) -> void:
	var strSide: String = "Left" if intSide == 0 else "Right"
	var strArm: String = strSide + "UpperArm"
	var strFore: String = strSide + "LowerArm"
	var strHand: String = strSide + "Hand"
	var fltX: float = -1.0 if intSide == 0 else 1.0
	var vc3Arm: Vector3 = _at(nodBones, strArm)
	var vc3Elbow: Vector3 = _at(nodBones, strFore)
	var vc3Wrist: Vector3 = _at(nodBones, strHand)
	_tube(objSkin, nodBones, colCloth, [
		_ring(vc3Arm + Vector3(-0.07 * fltX, 0.0, 0.0), 0.05, 0.05, "UpperChest"), _ring(vc3Arm, 0.062, 0.062, strArm, "UpperChest", 0.35),
		_ring(vc3Arm.lerp(vc3Elbow, 0.3), 0.054, 0.056, strArm), _ring(vc3Arm.lerp(vc3Elbow, 0.75), 0.044, 0.046, strArm),
		_ring(vc3Elbow, 0.041, 0.043, strArm, strFore, 0.5), _ring(vc3Elbow.lerp(vc3Wrist, 0.25), 0.044, 0.044, strFore),
		_ring(vc3Elbow.lerp(vc3Wrist, 0.96), 0.029, 0.033, strFore),
	])
	# Shoulder cap, with its line, and a plate on the forearm.
	_tube(objSkin, nodBones, colArmour, [
		_ring(vc3Arm + Vector3(-0.045 * fltX, 0.035, 0.0), 0.035, 0.05, strArm, "UpperChest", 0.4), _ring(vc3Arm + Vector3(-0.02 * fltX, 0.022, 0.0), 0.062, 0.078, strArm, "UpperChest", 0.3),
		_ring(vc3Arm + Vector3(0.04 * fltX, 0.008, 0.0), 0.073, 0.08, strArm), _ring(vc3Arm + Vector3(0.105 * fltX, 0.004, 0.0), 0.066, 0.07, strArm),
	])
	_tube(objGlow, nodBones, Color.WHITE, [_ring(vc3Arm + Vector3(0.1 * fltX, 0.004, 0.0), 0.069, 0.073, strArm), _ring(vc3Arm + Vector3(0.11 * fltX, 0.004, 0.0), 0.069, 0.073, strArm)], false)
	_tube(objSkin, nodBones, colArmour, [
		_ring(vc3Elbow.lerp(vc3Wrist, 0.2), 0.047, 0.047, strFore), _ring(vc3Elbow.lerp(vc3Wrist, 0.3), 0.053, 0.053, strFore), _ring(vc3Elbow.lerp(vc3Wrist, 0.85), 0.037, 0.041, strFore),
	])
	# The hand, from inside the sleeve, with a cuff over the wrist; and the ball of the thumb.
	_tube(objSkin, nodBones, colHand, [
		_ring(vc3Wrist + Vector3(-0.05 * fltX, 0.0, 0.0), 0.024, 0.028, strFore), _ring(vc3Wrist + Vector3(-0.012 * fltX, 0.0, 0.0), 0.025, 0.03, strFore, strHand, 0.35),
		_ring(vc3Wrist + Vector3(0.012 * fltX, 0.0, 0.0), 0.025, 0.032, strFore, strHand, 0.7), _ring(vc3Wrist + Vector3(0.035 * fltX, 0.0, 0.0), 0.022, 0.037, strHand),
		_ring(vc3Wrist + Vector3(0.07 * fltX, 0.0, 0.0), 0.018, 0.044, strHand), _ring(vc3Wrist + Vector3(0.09 * fltX, 0.0, 0.0), 0.014, 0.043, strHand), _ring(vc3Wrist + Vector3(0.098 * fltX, 0.0, 0.0), 0.007, 0.038, strHand),
	])
	_tube(objSkin, nodBones, COL_BOOT, [
		_ring(vc3Wrist + Vector3(-0.045 * fltX, 0.0, 0.0), 0.034, 0.038, strFore), _ring(vc3Wrist + Vector3(-0.015 * fltX, 0.0, 0.0), 0.033, 0.037, strFore, strHand, 0.3),
		_ring(vc3Wrist + Vector3(0.008 * fltX, 0.0, 0.0), 0.03, 0.036, strFore, strHand, 0.6),
	])
	_tube(objSkin, nodBones, colHand, [
		_ring(vc3Wrist + Vector3(0.012 * fltX, -0.006, -0.012), 0.012, 0.014, strHand), _ring(vc3Wrist + Vector3(0.03 * fltX, -0.012, -0.026), 0.016, 0.016, strHand, strSide + "ThumbProximal", 0.4),
		_ring(vc3Wrist + Vector3(0.05 * fltX, -0.022, -0.04), 0.0125, 0.0125, strSide + "ThumbProximal"),
	])
	for strFinger: String in ["Index", "Middle", "Ring", "Little", "Thumb"]:
		var strFirst: String = strSide + strFinger + "Proximal"
		var strNext: String = strSide + strFinger + ("Distal" if strFinger == "Thumb" else "Intermediate")
		var vc3First: Vector3 = _at(nodBones, strFirst)
		var vc3Next: Vector3 = _at(nodBones, strNext)
		var fltWide: float = 0.0095 if strFinger != "Little" else 0.008
		_tube(objSkin, nodBones, colHand, [
			_ring(vc3First - (vc3Next - vc3First) * 0.25, fltWide, fltWide, strHand if strFinger != "Thumb" else strFirst), _ring(vc3First, fltWide * 1.05, fltWide * 1.05, strFirst, strHand, 0.5),
			_ring(vc3Next, fltWide * 0.95, fltWide * 0.95, strFirst, strNext, 0.5), _ring(vc3Next + (vc3Next - vc3First) * 0.85, fltWide * 0.8, fltWide * 0.8, strNext),
			_ring(vc3Next + (vc3Next - vc3First) * 1.0, fltWide * 0.4, fltWide * 0.4, strNext),
		])
	_leg(objSkin, objGlow, nodBones, strSide, colArmour, colCloth)


static func _leg(objSkin: Hide, objGlow: Hide, nodBones: Skeleton3D, strSide: String, colArmour: Color, colCloth: Color) -> void:
	var strThigh: String = strSide + "UpperLeg"
	var strShin: String = strSide + "LowerLeg"
	var strFoot: String = strSide + "Foot"
	var strToes: String = strSide + "Toes"
	var vc3Hip: Vector3 = _at(nodBones, strThigh)
	var vc3Knee: Vector3 = _at(nodBones, strShin)
	var vc3Ankle: Vector3 = _at(nodBones, strFoot)
	_tube(objSkin, nodBones, colCloth, [
		_ring(vc3Hip + Vector3(0.0, 0.05, 0.0), 0.07, 0.085, "Hips"), _ring(vc3Hip + Vector3(0.0, -0.03, 0.005), 0.087, 0.1, strThigh, "Hips", 0.4),
		_ring(vc3Hip.lerp(vc3Knee, 0.35), 0.079, 0.088, strThigh), _ring(vc3Hip.lerp(vc3Knee, 0.8), 0.058, 0.063, strThigh),
		_ring(vc3Knee, 0.053, 0.058, strThigh, strShin, 0.5), _ring(vc3Knee.lerp(vc3Ankle, 0.25) + Vector3(0.0, 0.0, 0.014), 0.053, 0.06, strShin),
		_ring(vc3Knee.lerp(vc3Ankle, 0.75), 0.04, 0.043, strShin),
	])
	# A plate on the thigh, one on the knee and shin, with its line.
	_tube(objSkin, nodBones, colArmour, [
		_ring(vc3Hip.lerp(vc3Knee, 0.28) + Vector3(0.0, 0.0, -0.004), 0.083, 0.093, strThigh), _ring(vc3Hip.lerp(vc3Knee, 0.34) + Vector3(0.0, 0.0, -0.005), 0.087, 0.097, strThigh),
		_ring(vc3Hip.lerp(vc3Knee, 0.68) + Vector3(0.0, 0.0, -0.006), 0.07, 0.077, strThigh),
	])
	_tube(objSkin, nodBones, colArmour, [
		_ring(vc3Knee + Vector3(0.0, 0.045, -0.026), 0.04, 0.036, strThigh, strShin, 0.7), _ring(vc3Knee + Vector3(0.0, 0.015, -0.03), 0.05, 0.046, strShin),
		_ring(vc3Knee + Vector3(0.0, -0.06, -0.014), 0.053, 0.056, strShin), _ring(vc3Knee.lerp(vc3Ankle, 0.7) + Vector3(0.0, 0.0, -0.006), 0.046, 0.05, strShin),
	])
	_block(objGlow, nodBones, Color.WHITE, vc3Knee + Vector3(0.0, -0.1, -0.069), Vector3(0.012, 0.09, 0.006), strShin)
	# The boot: up the shin, and along the foot.
	_tube(objSkin, nodBones, COL_BOOT, [
		_ring(vc3Knee.lerp(vc3Ankle, 0.6), 0.047, 0.054, strShin), _ring(vc3Knee.lerp(vc3Ankle, 0.92), 0.044, 0.05, strShin),
		_ring(vc3Ankle + Vector3(0.0, -0.01, 0.0), 0.044, 0.056, strFoot, strShin, 0.4), _ring(vc3Ankle + Vector3(0.0, -0.05, 0.0), 0.042, 0.062, strFoot),
	])
	_tube(objSkin, nodBones, COL_BOOT, [
		_ring(vc3Ankle + Vector3(0.0, -0.044, 0.078), 0.032, 0.034, strFoot), _ring(vc3Ankle + Vector3(0.0, -0.04, 0.03), 0.043, 0.046, strFoot),
		_ring(vc3Ankle + Vector3(0.0, -0.042, -0.05), 0.045, 0.044, strFoot), _ring(vc3Ankle + Vector3(0.0, -0.056, -0.13), 0.049, 0.032, strFoot, strToes, 0.5),
		_ring(vc3Ankle + Vector3(0.0, -0.063, -0.19), 0.042, 0.024, strToes), _ring(vc3Ankle + Vector3(0.0, -0.068, -0.215), 0.022, 0.015, strToes),
	])


static func _neck(objSkin: Hide, nodBones: Skeleton3D, colNeck: Color) -> void:
	_tube(objSkin, nodBones, colNeck, [
		_ring(Vector3(0.0, 1.435, 0.02), 0.105, 0.068, "UpperChest"), _ring(Vector3(0.0, 1.47, 0.018), 0.068, 0.06, "UpperChest"), _ring(Vector3(0.0, 1.5, 0.014), 0.055, 0.056, "Neck", "UpperChest", 0.4), _ring(Vector3(0.0, 1.59, 0.004), 0.05, 0.054, "Head", "Neck", 0.5),
	])


static func _elf_head(objSkin: Hide, objGlow: Hide, nodBones: Skeleton3D) -> void:
	_neck(objSkin, nodBones, COL_SKIN)
	_tube(objSkin, nodBones, COL_SKIN, [
		_ring(Vector3(0.0, 1.553, -0.062), 0.018, 0.018, "Head"), _ring(Vector3(0.0, 1.568, -0.05), 0.036, 0.042, "Head"), _ring(Vector3(0.0, 1.605, -0.022), 0.058, 0.078, "Head"),
		_ring(Vector3(0.0, 1.655, -0.008), 0.07, 0.094, "Head"), _ring(Vector3(0.0, 1.71, 0.0), 0.073, 0.095, "Head"), _ring(Vector3(0.0, 1.76, 0.008), 0.062, 0.078, "Head"),
		_ring(Vector3(0.0, 1.79, 0.014), 0.03, 0.04, "Head"),
	])
	_block(objSkin, nodBones, COL_SKIN, Vector3(0.0, 1.648, -0.106), Vector3(0.018, 0.045, 0.026), "Head") # Nose.
	# The hair: over the head, and gathered behind.
	_tube(objSkin, nodBones, COL_HAIR, [
		_ring(Vector3(0.0, 1.6, 0.058), 0.05, 0.034, "Head"), _ring(Vector3(0.0, 1.66, 0.038), 0.077, 0.068, "Head"), _ring(Vector3(0.0, 1.715, 0.02), 0.081, 0.092, "Head"),
		_ring(Vector3(0.0, 1.765, 0.014), 0.07, 0.09, "Head"), _ring(Vector3(0.0, 1.8, 0.016), 0.042, 0.056, "Head"), _ring(Vector3(0.0, 1.81, 0.018), 0.012, 0.018, "Head"),
	])
	_tube(objSkin, nodBones, COL_HAIR, [
		_ring(Vector3(0.0, 1.735, 0.09), 0.022, 0.022, "Head"), _ring(Vector3(0.0, 1.7, 0.135), 0.032, 0.026, "Head"), _ring(Vector3(0.0, 1.6, 0.142), 0.03, 0.022, "Head", "Neck", 0.4),
		_ring(Vector3(0.0, 1.5, 0.136), 0.022, 0.016, "Neck", "UpperChest", 0.5), _ring(Vector3(0.0, 1.43, 0.14), 0.006, 0.006, "UpperChest"),
	])
	for fltSide: float in [-1.0, 1.0]:
		_tube(objSkin, nodBones, COL_SKIN, [
			_ring(Vector3(fltSide * 0.066, 1.66, 0.004), 0.008, 0.024, "Head"), _ring(Vector3(fltSide * 0.092, 1.685, 0.026), 0.008, 0.022, "Head"),
			_ring(Vector3(fltSide * 0.122, 1.728, 0.066), 0.004, 0.009, "Head"), _ring(Vector3(fltSide * 0.132, 1.745, 0.082), 0.001, 0.002, "Head"),
		])
		_block(objGlow, nodBones, Color.WHITE, Vector3(fltSide * 0.031, 1.672, -0.0965), Vector3(0.024, 0.008, 0.006), "Head")


static func _helmet(objSkin: Hide, objGlow: Hide, nodBones: Skeleton3D) -> void:
	_neck(objSkin, nodBones, COL_GUARD_CLOTH)
	_tube(objSkin, nodBones, COL_GUARD, [
		_ring(Vector3(0.0, 1.54, -0.035), 0.05, 0.065, "Head"), _ring(Vector3(0.0, 1.56, -0.024), 0.075, 0.096, "Head"), _ring(Vector3(0.0, 1.62, -0.008), 0.093, 0.118, "Head"),
		_ring(Vector3(0.0, 1.71, 0.0), 0.1, 0.124, "Head"), _ring(Vector3(0.0, 1.77, 0.004), 0.086, 0.106, "Head"), _ring(Vector3(0.0, 1.81, 0.006), 0.052, 0.066, "Head"), _ring(Vector3(0.0, 1.822, 0.006), 0.014, 0.018, "Head"),
	])
	_tube(objSkin, nodBones, COL_GUARD_CLOTH, [
		_ring(Vector3(0.0, 1.645, -0.026), 0.088, 0.104, "Head"), _ring(Vector3(0.0, 1.65, -0.028), 0.093, 0.107, "Head"), _ring(Vector3(0.0, 1.71, -0.03), 0.093, 0.105, "Head"), _ring(Vector3(0.0, 1.715, -0.026), 0.088, 0.1, "Head"),
	])
	_tube(objGlow, nodBones, Color.WHITE, [_ring(Vector3(0.0, 1.674, -0.034), 0.088, 0.107, "Head"), _ring(Vector3(0.0, 1.692, -0.034), 0.088, 0.106, "Head")], false)
	for fltSide: float in [-1.0, 1.0]:
		_block(objSkin, nodBones, COL_GUARD_CLOTH, Vector3(fltSide * 0.04, 1.575, -0.112), Vector3(0.036, 0.036, 0.035), "Head")


# ---------------------------------------------------------------- tubes and blocks

static func _at(nodBones: Skeleton3D, strBone: String) -> Vector3:
	return nodBones.get_bone_global_rest(nodBones.find_bone(strBone)).origin


static func _ring(vc3At: Vector3, fltAcross: float, fltDeep: float, strOne: String, strTwo: String = "", fltTwo: float = 0.0) -> Ring:
	var objOut: Ring = Ring.new()
	objOut.vc3At = vc3At
	objOut.vc2Wide = Vector2(fltAcross, fltDeep)
	objOut.strOne = strOne
	objOut.strTwo = strTwo
	objOut.fltTwo = fltTwo
	return objOut


## A tube through the rings, closed at its ends if bolEnds. Its first width is across: x, or y where the tube itself runs along x. The second is z, or y where it runs along z.
static func _tube(objSkin: Hide, nodBones: Skeleton3D, colAll: Color, arrRings: Array[Ring], bolEnds: bool = true) -> void:
	var vc3Along: Vector3 = (arrRings[-1].vc3At - arrRings[0].vc3At).normalized()
	var vc3Across: Vector3 = Vector3.UP if absf(vc3Along.x) > 0.7 else Vector3.RIGHT
	var vc3Deep: Vector3 = Vector3.UP if absf(vc3Along.z) > 0.7 else Vector3.BACK
	var bolTurned: bool = vc3Across.cross(vc3Deep).dot(vc3Along) > 0.0
	var pckAll: PackedVector3Array = PackedVector3Array()
	for objRing: Ring in arrRings:
		for intI: int in range(INT_ROUND):
			var fltTurn: float = TAU * float(intI) / float(INT_ROUND)
			pckAll.append(objRing.vc3At + vc3Across * cos(fltTurn) * objRing.vc2Wide.x + vc3Deep * sin(fltTurn) * objRing.vc2Wide.y)
	var intFirst: int = objSkin.pckAt.size()
	for intR: int in range(arrRings.size()):
		for intI: int in range(INT_ROUND):
			var vc3Round: Vector3 = pckAll[intR * INT_ROUND + (intI + 1) % INT_ROUND] - pckAll[intR * INT_ROUND + (intI + INT_ROUND - 1) % INT_ROUND]
			var vc3Up: Vector3 = pckAll[mini(intR + 1, arrRings.size() - 1) * INT_ROUND + intI] - pckAll[maxi(intR - 1, 0) * INT_ROUND + intI]
			var vc3Normal: Vector3 = vc3Round.cross(vc3Up).normalized() * (1.0 if bolTurned else -1.0)
			_point(objSkin, nodBones, arrRings[intR], pckAll[intR * INT_ROUND + intI], vc3Normal, colAll)
	for intR: int in range(arrRings.size() - 1):
		for intI: int in range(INT_ROUND):
			var intA: int = intFirst + intR * INT_ROUND + intI
			var intB: int = intFirst + intR * INT_ROUND + (intI + 1) % INT_ROUND
			_square(objSkin, intA, intB, intB + INT_ROUND, intA + INT_ROUND, bolTurned)
	for intEnd: int in range(2 if bolEnds else 0):
		var intRing: int = 0 if intEnd == 0 else arrRings.size() - 1
		var intMiddle: int = objSkin.pckAt.size()
		var vc3Out: Vector3 = vc3Along * (-1.0 if intEnd == 0 else 1.0)
		_point(objSkin, nodBones, arrRings[intRing], arrRings[intRing].vc3At, vc3Out, colAll)
		for intI: int in range(INT_ROUND):
			_point(objSkin, nodBones, arrRings[intRing], pckAll[intRing * INT_ROUND + intI], vc3Out, colAll)
		for intI: int in range(INT_ROUND):
			var intA: int = intMiddle + 1 + intI
			var intB: int = intMiddle + 1 + (intI + 1) % INT_ROUND
			objSkin.pckOrder.append_array(PackedInt32Array([intMiddle, intA, intB] if (intEnd == 0) == bolTurned else [intMiddle, intB, intA]))


static func _block(objSkin: Hide, nodBones: Skeleton3D, colAll: Color, vc3Middle: Vector3, vc3Size: Vector3, strBone: String) -> void:
	var objRing: Ring = _ring(vc3Middle, 0.0, 0.0, strBone)
	for intAxis: int in range(3):
		for fltSide: float in [-1.0, 1.0]:
			var vc3Out: Vector3 = Vector3.ZERO
			vc3Out[intAxis] = fltSide
			var vc3U: Vector3 = Vector3.ZERO
			vc3U[(intAxis + 1) % 3] = 1.0
			var vc3V: Vector3 = vc3Out.cross(vc3U)
			var intFirst: int = objSkin.pckAt.size()
			for vc2At: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
				_point(objSkin, nodBones, objRing, vc3Middle + (vc3Out + vc3U * vc2At.x + vc3V * vc2At.y) * vc3Size * 0.5, vc3Out, colAll)
			_square(objSkin, intFirst, intFirst + 1, intFirst + 2, intFirst + 3, true)


static func _point(objSkin: Hide, nodBones: Skeleton3D, objRing: Ring, vc3At: Vector3, vc3Normal: Vector3, colAll: Color) -> void:
	objSkin.pckAt.append(vc3At)
	objSkin.pckNormal.append(vc3Normal)
	objSkin.pckColour.append(colAll)
	var intTwo: int = nodBones.find_bone(objRing.strTwo) if objRing.strTwo != "" else 0
	objSkin.pckBones.append_array(PackedInt32Array([nodBones.find_bone(objRing.strOne), intTwo, 0, 0]))
	objSkin.pckWeights.append_array(PackedFloat32Array([1.0 - objRing.fltTwo, objRing.fltTwo, 0.0, 0.0]))


## Four corners in a round, seen from outside against the clock if bolFlip (Godot's fronts go with it).
static func _square(objSkin: Hide, intA: int, intB: int, intC: int, intD: int, bolFlip: bool) -> void:
	objSkin.pckOrder.append_array(PackedInt32Array([intA, intC, intB, intA, intD, intC] if bolFlip else [intA, intB, intC, intA, intC, intD]))


static func _glow(colLook: Color) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.albedo_color = colLook
	matOut.emission_enabled = true
	matOut.emission = colLook
	matOut.emission_energy_multiplier = 2.0
	return matOut
