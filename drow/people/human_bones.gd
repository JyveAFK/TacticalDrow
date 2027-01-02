class_name HumanBones
extends RefCounted
## The bones of a character with a humanoid skeleton, whoever made it: found by name (Godot's humanoid, Mixamo, Unreal and Blender rigs), measured at
## rest, and turned from code. It may face any way, be any size and rest in a T or an A pose. PersonAnimator uses it; the bone maths comes from
## RiggedRider in JyveAFK/downhillsurf.
##
## Everything handed in is in the space of the node that make() was given: metres, feet at the origin, facing -z. Turn parents before children.

enum Bone { HIPS, NECK, HEAD, L_ARM, L_FOREARM, L_HAND, L_THIGH, L_SHIN, L_FOOT, L_TOES, R_ARM, R_FOREARM, R_HAND, R_THIGH, R_SHIN, R_FOOT, R_TOES }

## From the left one of a pair to the right one.
const INT_RIGHT: int = 7
## The names each may have, without what differs between rigs (_plain).
const DIC_MIDDLE: Dictionary[Bone, Array] = {Bone.HIPS: ["hips", "pelvis"], Bone.HEAD: ["head"]}
const DIC_SIDES: Dictionary[Bone, Array] = {
	Bone.L_ARM: ["upperarm", "arm", "shoulder"], Bone.L_FOREARM: ["lowerarm", "forearm", "elbow"], Bone.L_HAND: ["hand", "wrist"],
	Bone.L_THIGH: ["upperleg", "upleg", "thigh"], Bone.L_SHIN: ["lowerleg", "leg", "shin", "calf", "knee"], Bone.L_FOOT: ["foot", "ankle"],
}
## A skeleton with this says itself which bone is which, by Godot's names: a character saved in the Characters tab (CharacterModel). What it leaves out is looked for by name.
const META_BONES: StringName = &"humanoid_bones"
const DIC_PROFILE: Dictionary[Bone, String] = {
	Bone.HIPS: "Hips", Bone.HEAD: "Head", Bone.L_ARM: "LeftUpperArm", Bone.L_FOREARM: "LeftLowerArm", Bone.L_HAND: "LeftHand", Bone.L_THIGH: "LeftUpperLeg", Bone.L_SHIN: "LeftLowerLeg",
	Bone.L_FOOT: "LeftFoot", Bone.R_ARM: "RightUpperArm", Bone.R_FOREARM: "RightLowerArm", Bone.R_HAND: "RightHand", Bone.R_THIGH: "RightUpperLeg", Bone.R_SHIN: "RightLowerLeg", Bone.R_FOOT: "RightFoot",
}
## How far a finger's joints bend for a closed fist, radians.
const FLT_FIST: float = 1.45
## The same for fingers of only two joints.
const FLT_FIST_TWO: float = 1.68
## The same for the thumb, all its joints together: over the fingers.
const FLT_THUMB: float = 1.5
## How high the head bone of somebody 1.8 m tall is, metres.
const FLT_USUAL_HEAD: float = 1.56
## From the wrist to where the fingers begin; to the middle of the palm; and from the bones to the palm's skin, metres, for a hand of the usual size.
const FLT_USUAL_HAND: float = 0.088
const FLT_TO_PALM: float = 0.062
const FLT_PALM_THICK: float = 0.021


## How a hand holds something: the spot the middle of the palm touches, which way the fingers point and the palm faces, and how far they close.
class Grasp:
	extends RefCounted
	var vc3Touch: Vector3 = Vector3.ZERO
	var vc3Along: Vector3 = Vector3.FORWARD
	var vc3Faces: Vector3 = Vector3.RIGHT
	var vc2Curl: Vector2 = Vector2(0.5, 0.6)


	func _init(vc3NewTouch: Vector3, vc3NewAlong: Vector3, vc3NewFaces: Vector3, vc2NewCurl: Vector2) -> void:
		vc3Touch = vc3NewTouch
		vc3Along = vc3NewAlong.normalized()
		vc3Faces = vc3NewFaces.slide(vc3Along).normalized()
		vc2Curl = vc2NewCurl


## One joint of a finger.
class Finger:
	var intBone: int = 0
	var bolIndex: bool = false
	var fltFist: float = FLT_FIST
	var vc3Axis: Vector3 = Vector3.RIGHT
	var basUnder: Basis = Basis.IDENTITY


var nodBones: Skeleton3D
## Bone -> its number in the skeleton, or -1.
var pckAt: PackedInt32Array = PackedInt32Array()
## Above the hips, up to where the arms begin.
var arrSpine: Array[int] = []
## To their right, up, and behind them, at rest, in the skeleton.
var basRest: Basis = Basis.IDENTITY
## From make()'s node into the skeleton, and only the turn of it.
var trnTo: Transform3D = Transform3D.IDENTITY
var basTo: Basis = Basis.IDENTITY
## From the wrist to where the fingers begin, metres.
var fltHand: float = FLT_USUAL_HAND
## Metres: hip to ankle, shoulder to wrist, the ankle above the sole, and from the ankle to the ball of the foot.
var fltLeg: float = 0.89
var fltArm: float = 0.55
var fltAnkle: float = 0.09
var fltBall: float = 0.13
## The head bone above the ground, metres.
var fltHeadHigh: float = 1.56
var _arrRest: Array[Transform3D] = []
var _arrNow: Array[Transform3D] = []
## Bones that were moved from their place (hang()).
var _dicHung: Dictionary[int, Vector3] = {}
var _pckAbove: PackedInt32Array = PackedInt32Array()
var _arrBetween: Array[Transform3D] = []
var _arrFingers: Array[Array] = [[], []]
var _pckCurls: PackedVector2Array = PackedVector2Array([Vector2(-1.0, -1.0), Vector2(-1.0, -1.0)])


## For the character inside nodModel, or null if it has no skeleton, or not the bones.
static func make(nodModel: Node3D) -> HumanBones:
	for nodFound: Node in nodModel.find_children("*", "Skeleton3D", true, false):
		var objNew: HumanBones = HumanBones.new()
		objNew.nodBones = nodFound as Skeleton3D
		if objNew._find():
			objNew._measure(nodModel)
			return objNew
	return null


## Puts nodModel under nodIn, as tall as everybody else if it is far from that (not in metres, or a giant), with its own clips off. Null, and not put
## there, if it has no such bones.
static func fit(nodIn: Node3D, nodModel: Node3D) -> HumanBones:
	nodIn.add_child(nodModel)
	var objOut: HumanBones = make(nodIn)
	if objOut == null:
		nodIn.remove_child(nodModel)
		return null
	if absf(objOut.fltHeadHigh / FLT_USUAL_HEAD - 1.0) > 0.15:
		nodModel.scale *= FLT_USUAL_HEAD / objOut.fltHeadHigh
		objOut = make(nodIn)
	for nodMixer: Node in nodModel.find_children("*", "AnimationMixer", true, false): # Its own clips would fight over the bones.
		(nodMixer as AnimationMixer).active = false
	return objOut


# ---------------------------------------------------------------- turning them

func has(enmBone: Bone) -> bool:
	return pckAt[enmBone] >= 0


## Where a bone is now, in make()'s node.
func at(enmBone: Bone) -> Vector3:
	return trnTo.affine_inverse() * _arrNow[pckAt[enmBone]].origin


## Turns the hips by basTurn from standing straight, and puts the middle between the hip joints at vc3Middle.
func place_hips(vc3Middle: Vector3, basTurn: Basis) -> void:
	var intHips: int = pckAt[Bone.HIPS]
	var vc3Joints: Vector3 = (_arrRest[pckAt[Bone.L_THIGH]].origin + _arrRest[pckAt[Bone.R_THIGH]].origin) * 0.5
	var basBy: Basis = _by(basTurn)
	var vc3At: Vector3 = trnTo * vc3Middle + basBy * (_arrRest[intHips].origin - vc3Joints)
	nodBones.set_bone_pose_position(intHips, _under(intHips).affine_inverse() * vc3At)
	_turn(intHips, basBy)
	_arrNow[intHips].origin = vc3At


## The back, bone by bone from how the hips are turned to how the chest is.
func bend_back(qtnPelvis: Quaternion, qtnChest: Quaternion) -> void:
	for intI: int in range(arrSpine.size()):
		_turn(arrSpine[intI], _by(Basis(qtnPelvis.slerp(qtnChest, float(intI + 1) / float(arrSpine.size())))))


func turn(enmBone: Bone, basTurn: Basis) -> void:
	if pckAt[enmBone] >= 0:
		_turn(pckAt[enmBone], _by(basTurn))


## Hangs an arm from another spot than the shoulder it belongs to (OwnArms). Before reach().
func hang(enmBone: Bone, vc3At: Vector3) -> void:
	var intBone: int = pckAt[enmBone]
	_dicHung[intBone] = _under(intBone).affine_inverse() * (trnTo * vc3At)
	nodBones.set_bone_pose_position(intBone, _dicHung[intBone])


## An arm or a leg from its first bone: its end at vc3To, or as near as it gets, and the elbow or knee on the side of vc3Way.
func reach(enmFirst: Bone, vc3To: Vector3, vc3Way: Vector3, bolLeg: bool) -> void:
	var intFirst: int = pckAt[enmFirst]
	var intSecond: int = pckAt[enmFirst + 1]
	var intEnd: int = pckAt[enmFirst + 2]
	var vc3From: Vector3 = _under(intFirst) * _hangs_at(intFirst)
	var vc3Rest1: Vector3 = _arrRest[intSecond].origin - _arrRest[intFirst].origin
	var vc3Rest2: Vector3 = _arrRest[intEnd].origin - _arrRest[intSecond].origin
	var fltOne: float = vc3Rest1.length()
	var fltTwo: float = vc3Rest2.length()
	var vc3Along: Vector3 = trnTo * vc3To - vc3From
	var fltLong: float = clampf(vc3Along.length(), absf(fltOne - fltTwo) * 1.01 + 0.0001, (fltOne + fltTwo) * 0.9995)
	vc3Along = vc3Along.normalized()
	var fltAlong: float = (fltOne * fltOne - fltTwo * fltTwo + fltLong * fltLong) / (2.0 * fltLong)
	var vc3Out: Vector3 = basTo * vc3Way
	vc3Out = (vc3Out - vc3Along * vc3Out.dot(vc3Along)).normalized()
	var vc3Middle: Vector3 = vc3From + vc3Along * fltAlong + vc3Out * sqrt(maxf(fltOne * fltOne - fltAlong * fltAlong, 0.0))
	var vc3End: Vector3 = vc3From + vc3Along * fltLong
	# Both turn about the joint's own hinge.
	var vc3Hinge: Vector3 = vc3Along.cross(vc3Out)
	var vc3RestWay: Vector3 = -basRest.z if bolLeg else basRest.z
	_turn(intFirst, _frame(vc3Middle - vc3From, vc3Hinge.cross(vc3Middle - vc3From)) * _frame(vc3Rest1, vc3RestWay).inverse())
	_turn(intSecond, _frame(vc3End - vc3Middle, vc3Hinge.cross(vc3End - vc3Middle)) * _frame(vc3Rest2, vc3RestWay).inverse())


## Turns a hand: which way the fingers point, and which way the palm faces. intSide: 0 left, 1 right.
func point_hand(intSide: int, vc3Along: Vector3, vc3Palm: Vector3) -> void:
	var intHand: int = pckAt[Bone.L_HAND + intSide * INT_RIGHT]
	_turn(intHand, _frame(basTo * vc3Along, basTo * vc3Palm) * _frame(_rest_along(intSide), _rest_palm(intSide)).inverse())


## Where the wrist has to be for the palm to touch where it should, for a hand of this size.
func wrist(objGrasp: Grasp) -> Vector3:
	var fltBig: float = fltHand / FLT_USUAL_HAND
	return objGrasp.vc3Touch - (objGrasp.vc3Along * FLT_TO_PALM + objGrasp.vc3Faces * FLT_PALM_THICK) * fltBig


## 0 straight to 1 a fist: the first finger, and the others.
func close_hand(intSide: int, vc2Curl: Vector2) -> void:
	if vc2Curl.distance_to(_pckCurls[intSide]) < 0.02:
		return
	_pckCurls[intSide] = vc2Curl
	for objFinger: Finger in _arrFingers[intSide]:
		var basBent: Basis = objFinger.basUnder * Basis(objFinger.vc3Axis, objFinger.fltFist * (vc2Curl.x if objFinger.bolIndex else vc2Curl.y)) * _arrRest[objFinger.intBone].basis
		nodBones.set_bone_pose_rotation(objFinger.intBone, basBent.orthonormalized().get_rotation_quaternion())


## A turn in make()'s node as a turn in the skeleton, from rest.
func _by(basTurn: Basis) -> Basis:
	return basTo * basTurn * basRest.inverse()


## Turns a bone by this much from how it is at rest, in the skeleton.
func _turn(intBone: int, basBy: Basis) -> void:
	var trnUnder: Transform3D = _under(intBone)
	var basWant: Basis = (basBy * _arrRest[intBone].basis).orthonormalized()
	nodBones.set_bone_pose_rotation(intBone, (trnUnder.basis.inverse() * basWant).orthonormalized().get_rotation_quaternion())
	_arrNow[intBone] = Transform3D(basWant, trnUnder * _hangs_at(intBone))


func _hangs_at(intBone: int) -> Vector3:
	return _dicHung[intBone] if _dicHung.has(intBone) else nodBones.get_bone_rest(intBone).origin


## What a bone hangs from, as it is now. (Reckoned here: asking the skeleton makes it work out all its bones again each time.)
func _under(intBone: int) -> Transform3D:
	var intAbove: int = _pckAbove[intBone]
	return _arrNow[intAbove] * _arrBetween[intBone] if intAbove >= 0 else _arrBetween[intBone]


static func _frame(vc3Along: Vector3, vc3Way: Vector3) -> Basis:
	var vc3Y: Vector3 = vc3Along.normalized()
	var vc3Z: Vector3 = (vc3Way - vc3Y * vc3Way.dot(vc3Y)).normalized()
	return Basis(vc3Y.cross(vc3Z), vc3Y, vc3Z)


func _rest_along(intSide: int) -> Vector3:
	var intHand: int = pckAt[Bone.L_HAND + intSide * INT_RIGHT]
	return (_arrRest[intHand].origin - _arrRest[pckAt[Bone.L_FOREARM + intSide * INT_RIGHT]].origin).normalized()


func _rest_palm(intSide: int) -> Vector3:
	return basRest.z.cross(_rest_along(intSide)) * (1.0 if intSide == 0 else -1.0)


# ---------------------------------------------------------------- getting to know the character

## "mixamorig:LeftArm", "upper_arm.L" and "LeftUpperArm" without what differs.
static func _plain(strBone: String) -> String:
	var strOut: String = strBone.get_slice(":", strBone.get_slice_count(":") - 1).to_lower()
	for strDrop: String in ["_", ".", " ", "-"]:
		strOut = strOut.replace(strDrop, "")
	return strOut.trim_prefix("mixamorig")


func _find() -> bool:
	var dicFound: Dictionary[String, int] = {}
	for intI: int in range(nodBones.get_bone_count()):
		dicFound.get_or_add(_plain(nodBones.get_bone_name(intI)), intI)
	pckAt.resize(Bone.size())
	pckAt.fill(-1)
	for enmBone: Bone in DIC_MIDDLE:
		pckAt[enmBone] = _first(dicFound, DIC_MIDDLE[enmBone])
	for enmBone: Bone in DIC_SIDES:
		for intSide: int in range(2):
			var arrNames: Array[String] = []
			for strName: String in DIC_SIDES[enmBone]:
				arrNames.append(["left", "right"][intSide] + strName)
				arrNames.append(strName + ["l", "r"][intSide])
			pckAt[enmBone + intSide * INT_RIGHT] = _first(dicFound, arrNames)
	var dicTold: Dictionary = nodBones.get_meta(META_BONES, {})
	for enmBone: Bone in DIC_PROFILE:
		var intTold: int = nodBones.find_bone(dicTold.get(DIC_PROFILE[enmBone], ""))
		if intTold >= 0:
			pckAt[enmBone] = intTold
	for enmBone: Bone in Bone.values():
		if pckAt[enmBone] < 0 and not enmBone in [Bone.NECK, Bone.L_TOES, Bone.R_TOES]:
			return false
	return true


static func _first(dicFound: Dictionary[String, int], arrNames: Array) -> int:
	for strName: String in arrNames:
		if dicFound.has(strName):
			return dicFound[strName]
	return -1


func _measure(nodModel: Node3D) -> void:
	nodBones.reset_bone_poses()
	for intI: int in range(nodBones.get_bone_count()):
		var trnBone: Transform3D = nodBones.get_bone_global_rest(intI)
		_arrRest.append(Transform3D(trnBone.basis.orthonormalized(), trnBone.origin))
	_arrNow = _arrRest.duplicate()
	var vc3HipL: Vector3 = _arrRest[pckAt[Bone.L_THIGH]].origin
	var vc3HipR: Vector3 = _arrRest[pckAt[Bone.R_THIGH]].origin
	var vc3Up: Vector3 = (_arrRest[pckAt[Bone.HEAD]].origin - (vc3HipL + vc3HipR) * 0.5).normalized()
	var vc3Right: Vector3 = (vc3HipR - vc3HipL).slide(vc3Up).normalized()
	basRest = Basis(vc3Right, vc3Up, vc3Right.cross(vc3Up))
	_find_back()
	# From the skeleton to nodModel, whichever way the character stands in it.
	var trnOut: Transform3D = Transform3D.IDENTITY
	var nodUp: Node = nodBones
	while nodUp != nodModel:
		if nodUp is Node3D:
			trnOut = (nodUp as Node3D).transform * trnOut
		nodUp = nodUp.get_parent()
	trnTo = trnOut.affine_inverse()
	basTo = trnTo.basis.orthonormalized()
	var fltSize: float = trnOut.basis.get_scale().y
	fltLeg = (_long(Bone.L_THIGH) + _long(Bone.L_SHIN)) * fltSize
	fltArm = (_long(Bone.L_ARM) + _long(Bone.L_FOREARM)) * fltSize
	var vc3Ankle: Vector3 = _arrRest[pckAt[Bone.L_FOOT]].origin
	fltAnkle = maxf((vc3Ankle - trnTo.origin).dot(vc3Up) * fltSize, 0.02)
	fltHeadHigh = (_arrRest[pckAt[Bone.HEAD]].origin - trnTo.origin).dot(vc3Up) * fltSize
	for intSide: int in range(2):
		for intToe: int in nodBones.get_bone_children(pckAt[Bone.L_FOOT + intSide * INT_RIGHT]):
			pckAt[Bone.L_TOES + intSide * INT_RIGHT] = intToe
			break
	if has(Bone.L_TOES):
		fltBall = clampf(-(_arrRest[pckAt[Bone.L_TOES]].origin - vc3Ankle).dot(basRest.z) * fltSize, 0.06, 0.2)
	fltHand = _hand_long() * fltSize
	_link()
	_find_fingers()


## To the first joint of the first finger that is not the thumb; of the usual size if there are no fingers.
func _hand_long() -> float:
	var fltMost: float = 0.0
	for intBone: int in nodBones.get_bone_children(pckAt[Bone.L_HAND]):
		if not nodBones.get_bone_name(intBone).to_lower().contains("thumb"):
			fltMost = maxf(fltMost, _arrRest[intBone].origin.distance_to(_arrRest[pckAt[Bone.L_HAND]].origin))
	# Some rigs have the bones inside the palm first: those begin close to the wrist.
	var fltUsual: float = FLT_USUAL_HAND * _long(Bone.L_FOREARM) / 0.255
	return fltMost if fltMost > fltUsual * 0.7 and fltMost < fltUsual * 1.5 else fltUsual


func _long(enmFrom: Bone) -> float:
	return _arrRest[pckAt[enmFrom]].origin.distance_to(_arrRest[pckAt[enmFrom + 1]].origin)


## The back goes up to the last bone that both arms hang from.
func _find_back() -> void:
	var arrLeft: Array[int] = _above(pckAt[Bone.L_ARM])
	for intBone: int in _above(pckAt[Bone.R_ARM]):
		if intBone in arrLeft:
			arrSpine.push_front(intBone)
	var intNeck: int = nodBones.get_bone_parent(pckAt[Bone.HEAD])
	if intNeck >= 0 and intNeck != pckAt[Bone.HIPS] and not intNeck in arrSpine:
		pckAt[Bone.NECK] = intNeck


## The bones it hangs from, up to the hips.
func _above(intBone: int) -> Array[int]:
	var arrOut: Array[int] = []
	var intI: int = nodBones.get_bone_parent(intBone)
	while intI >= 0 and intI != pckAt[Bone.HIPS]:
		arrOut.append(intI)
		intI = nodBones.get_bone_parent(intI)
	return arrOut


## For every bone: the next one above it that gets turned, and what is between them.
func _link() -> void:
	for intI: int in range(nodBones.get_bone_count()):
		var intParent: int = nodBones.get_bone_parent(intI)
		var intAbove: int = intParent
		while intAbove >= 0 and not (intAbove in pckAt or intAbove in arrSpine):
			intAbove = nodBones.get_bone_parent(intAbove)
		var trnParent: Transform3D = _arrRest[intParent] if intParent >= 0 else Transform3D.IDENTITY
		_pckAbove.append(intAbove)
		_arrBetween.append(_arrRest[intAbove].affine_inverse() * trnParent if intAbove >= 0 else trnParent)


func _find_fingers() -> void:
	for intSide: int in range(2):
		var arrTodo: Array[int] = []
		var arrThumb: Array[Finger] = []
		arrTodo.assign(nodBones.get_bone_children(pckAt[Bone.L_HAND + intSide * INT_RIGHT]))
		while not arrTodo.is_empty():
			var intBone: int = arrTodo.pop_back()
			var strName: String = nodBones.get_bone_name(intBone).to_lower()
			var bolThumb: bool = strName.contains("thumb")
			var pckNext: PackedInt32Array = nodBones.get_bone_children(intBone)
			arrTodo.append_array(Array(pckNext))
			var vc3Finger: Vector3 = _arrRest[pckNext[0]].origin - _arrRest[intBone].origin if not pckNext.is_empty() else _rest_along(intSide)
			# The fingers close towards the palm; the thumb goes across it as well.
			var vc3Axis: Vector3 = vc3Finger.cross(_rest_palm(intSide) + basRest.z if bolThumb else _rest_palm(intSide))
			if vc3Axis.length_squared() < 1e-12:
				continue
			var objFinger: Finger = Finger.new()
			objFinger.intBone = intBone
			objFinger.bolIndex = strName.contains("index")
			objFinger.vc3Axis = vc3Axis.normalized()
			objFinger.basUnder = _arrRest[nodBones.get_bone_parent(intBone)].basis.inverse()
			objFinger.fltFist = _fist(intBone)
			_arrFingers[intSide].append(objFinger)
			if bolThumb:
				arrThumb.append(objFinger)
		for objFinger: Finger in arrThumb:
			objFinger.fltFist = FLT_THUMB / float(arrThumb.size())


## How far this joint of a finger bends for a fist: the fewer there are, the further.
func _fist(intBone: int) -> float:
	var intJoints: int = 1
	var intUp: int = nodBones.get_bone_parent(intBone)
	while intUp != pckAt[Bone.L_HAND] and intUp != pckAt[Bone.R_HAND]:
		intJoints += 1
		intUp = nodBones.get_bone_parent(intUp)
	var pckNext: PackedInt32Array = nodBones.get_bone_children(intBone)
	while not pckNext.is_empty():
		intJoints += 1
		pckNext = nodBones.get_bone_children(pckNext[0])
	return FLT_FIST_TWO if intJoints < 3 else FLT_FIST
