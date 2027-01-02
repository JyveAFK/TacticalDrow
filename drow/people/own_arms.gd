class_name OwnArms
extends Node3D
## Your own arms, as you see them: both hands on your Rifle, the left one reloads and gives the hand signals. A child of the camera; Rifle makes it and
## calls hold() each frame once it has put itself where it belongs. Only draws: nothing here changes how the rifle shoots or moves.
##
## They are the arms of a whole character, cut off at the shoulders (_cut): your own model where you have one, or else the mannequin.

## Your own model for this, for ModelOverride; without it the team's is taken.
const STR_ID: String = "people/you"
## Your name in model_characters.cfg, for the class and the body set in the Characters tab.
const STR_YOU: String = "You"
## Where the shoulders are, from the eyes. They come along when a hand has to be further off than the arm is long.
const ARR_SHOULDERS: Array[Vector3] = [Vector3(-0.17, -0.3, 0.02), Vector3(0.2, -0.27, 0.06)]
const FLT_STRETCH: float = 0.955
const ARR_ELBOWS: Array[Vector3] = [Vector3(-0.75, -1.0, 0.1), Vector3(0.75, -1.0, 0.25)]
## The left wrist at the belt, from the eyes, out of sight.
const VC3_BELT: Vector3 = Vector3(-0.2, -0.56, -0.2)
## How quickly a signal begins and ends.
const FLT_SIGN_EASE: float = 9.0


var objBones: HumanBones
var nodRifle: Node3D
var nodMagazine: Node3D
var enmSign: PersonAnimator.Sign = PersonAnimator.Sign.NONE
## How the gun in them is held, and how far back its pump is now, metres (Rifle).
var objHold: RifleModel.Hold = RifleModel.Hold.new()
var fltPump: float = 0.0
## Nothing in it (Rifle): a crossbow shows it.
var bolSpent: bool = false
## Loading one at a time: how far the left hand has left the gun for that, and how far it is with this shell, 0 to 1.
var fltLoads: float = 0.0
var fltShell: float = 1.0
## Throwing: the left arm is drawn back (0 to 1), and swings forward from there (0 to 1). What is in the hand, or null.
var fltDrawn: float = 0.0
var fltSwing: float = 0.0
var nodInHand: Node3D
## Healing somebody with the free hand: how far it is held out, 0 to 1.
var fltMends: float = 0.0
## Casting a spell: which (Spells.Kind), and how far the hand is out for it, 0 to 1.
var enmCasts: Spells.Kind = Spells.Kind.BOLT
var fltCasts: float = 0.0
## Seconds into the signal, and how far the hand has gone from the rifle to it, 0 to 1.
var fltSignFor: float = 0.0
var fltSigning: float = 0.0
var _fltSignSpeed: float = 0.0
## The last one given, for the way back to the rifle; and where the hand was in the one before, when this one began half way through.
var _enmLast: PersonAnimator.Sign = PersonAnimator.Sign.NONE
var _objShown: Hand
var _objBefore: Hand
var _trnMagazine: Transform3D = Transform3D.IDENTITY


## A free hand from the eyes: the wrist, which way the fingers point and the palm faces, and how far it is closed.
class Hand:
	var vc3At: Vector3 = Vector3.ZERO
	var vc3Point: Vector3 = Vector3.UP
	var vc3Palm: Vector3 = Vector3.FORWARD
	var vc2Curl: Vector2 = Vector2(0.05, 0.05)


	func _init(vc3NewAt: Vector3, vc3NewPoint: Vector3, vc3NewPalm: Vector3, vc2NewCurl: Vector2 = Vector2(0.05, 0.05)) -> void:
		vc3At = vc3NewAt
		vc3Point = vc3NewPoint.normalized()
		vc3Palm = vc3NewPalm.normalized()
		vc2Curl = vc2NewCurl


	func toward(objTo: Hand, fltShare: float) -> Hand:
		return Hand.new(vc3At.lerp(objTo.vc3At, fltShare), PersonPose.between(vc3Point, objTo.vc3Point, fltShare), PersonPose.between(vc3Palm, objTo.vc3Palm, fltShare), vc2Curl.lerp(objTo.vc2Curl, fltShare))


## nodNewRifle: made by RifleModel, somewhere under the same camera.
func setup(nodNewRifle: Node3D) -> void:
	name = "Arms"
	take_rifle(nodNewRifle)
	for strId: String in [STR_ID, PersonModel.STR_TEAM_ID]:
		var nodOwn: Node3D = ModelOverride.instantiate_override(strId)
		if nodOwn == null:
			continue
		if nodOwn is CharacterModel:
			(nodOwn as CharacterModel).be(STR_YOU)
		objBones = HumanBones.fit(self, nodOwn)
		if objBones != null:
			break
		nodOwn.free()
		push_warning("%s has no skeleton with humanoid bones, so it is not used for your own arms." % strId)
	if objBones == null:
		objBones = HumanBones.fit(self, Mannequin.make(false, RifleModel.COL_LINE))
	for nodFound: Node in find_children("*", "GeometryInstance3D", true, false):
		var nodSkin: MeshInstance3D = nodFound as MeshInstance3D
		if nodSkin == null or not _cut(nodSkin):
			(nodFound as GeometryInstance3D).visible = false


## Another gun from now on, made by RifleModel.
func take_rifle(nodNewRifle: Node3D) -> void:
	nodRifle = nodNewRifle
	nodMagazine = nodRifle.get_node_or_null("Magazine") as Node3D
	if nodMagazine != null:
		_trnMagazine = nodMagazine.transform
	fltLoads = 0.0
	fltShell = 1.0


## Before hold(): the left hand fetches a shell and puts it in, 0 to 1; below 0: it is done with that.
func load_one(fltThrough: float, fltDelta: float) -> void:
	fltLoads = move_toward(fltLoads, 1.0 if fltThrough >= 0.0 else 0.0, fltDelta * 7.0)
	fltShell = fltThrough if fltThrough >= 0.0 else 1.0


## Before hold(): the left hand is held out to somebody, or goes back to the gun.
func mend(bolOn: bool, fltDelta: float) -> void:
	fltMends = move_toward(fltMends, 1.0 if bolOn else 0.0, fltDelta * 6.0)


## The left hand goes out for this spell (Spells.Kind), or, less than 0, back again.
func cast(intSpell: int, fltDelta: float) -> void:
	if intSpell >= 0:
		enmCasts = intSpell as Spells.Kind
	fltCasts = move_toward(fltCasts, 1.0 if intSpell >= 0 else 0.0, fltDelta * (9.0 if intSpell >= 0 else 5.0))


## Where the left palm is, from the eyes.
func palm() -> Vector3:
	return transform * (objBones.at(HumanBones.Bone.L_HAND) + Vector3(0.0, 0.0, -0.1))


## A hand signal of your own. Not while the hand is needed (Rifle knows).
func signal_with(enmNew: PersonAnimator.Sign) -> void:
	enmSign = enmNew
	fltSignFor = 0.0
	_objBefore = _objShown if fltSigning > 0.01 else null


## The colour of the lines on the sleeves: yours, or whose arms they are now.
func set_line(colLine: Color) -> void:
	Mannequin.set_line(self, colLine)


func stop_signal() -> void:
	enmSign = PersonAnimator.Sign.NONE


func is_signing() -> bool:
	return enmSign != PersonAnimator.Sign.NONE


## Puts the hands where they belong. trnRifle: the rifle as it is now, from the eyes. fltReload: 0 to 1 through a reload; below 0: none.
func hold(trnRifle: Transform3D, fltReload: float, fltDelta: float) -> void:
	_ease(fltDelta)
	_arm(1, _on_rifle(trnRifle, objHold.objGrip))
	var objFore: Hand = _free_hand() if objHold.bolOneHand else _on_rifle(trnRifle, objHold.objFore, Vector3(0.0, 0.0, fltPump))
	var objLeft: Hand = objFore
	var fltAway: float = 0.0
	if objHold.enmLoads == RifleModel.Loads.ON_TOP:
		objLeft = _load_on_top(trnRifle, fltReload, objFore)
	if fltReload >= 0.0 and objHold.enmLoads == RifleModel.Loads.BELOW:
		# In time with the sound: out at 0.1, in at 0.53, the bolt back and forth at 0.76 and 0.82.
		fltAway = smoothstep(0.11, 0.27, fltReload) - smoothstep(0.35, 0.525, fltReload)
		var objMagazine: Hand = _on_rifle(trnRifle, objHold.objMagazine).toward(_at_belt(), fltAway)
		var fltPull: float = smoothstep(0.7, 0.765, fltReload) - smoothstep(0.785, 0.825, fltReload)
		var objBolt: Hand = _on_rifle(trnRifle, objHold.objBolt, Vector3(0.0, 0.0, 0.06 * fltPull))
		objLeft = objLeft.toward(objMagazine, smoothstep(0.0, 0.095, fltReload))
		objLeft = objLeft.toward(objBolt, smoothstep(0.56, 0.7, fltReload))
		objLeft = objLeft.toward(objFore, smoothstep(0.84, 0.98, fltReload))
	elif fltLoads > 0.001:
		fltAway = smoothstep(0.0, 0.42, fltShell) - smoothstep(0.5, 0.92, fltShell)
		var objShell: Hand = _on_rifle(trnRifle, objHold.objMagazine)
		objLeft = objLeft.toward(objShell.toward(_at_belt(), fltAway), smoothstep(0.0, 1.0, fltLoads))
		if fltShell < 0.45: # Empty on its way down.
			fltAway = 1.0 if fltAway > 0.02 else 0.0
	elif fltSigning > 0.001:
		_objShown = _signal_hand()
		if _objBefore != null:
			_objShown = _objBefore.toward(_objShown, smoothstep(0.0, 0.3, fltSignFor))
		objLeft = objLeft.toward(_objShown, fltSigning)
	if fltMends > 0.001: # The open palm, out to the left.
		objLeft = objLeft.toward(Hand.new(Vector3(-0.24, -0.1, -0.52), Vector3(0.1, 0.9, -0.3), Vector3(0.1, -0.2, -1.0), Vector2(0.15, 0.15)), smoothstep(0.0, 1.0, fltMends))
	if fltCasts > 0.001:
		objLeft = objLeft.toward(_casting_hand(), smoothstep(0.0, 1.0, fltCasts))
	if fltDrawn > 0.001:
		objLeft = objLeft.toward(_throwing_hand(), smoothstep(0.0, 1.0, fltDrawn))
	_arm(0, objLeft)
	if nodInHand != null:
		nodInHand.transform = Transform3D(_held_in(objLeft), objBones.at(HumanBones.Bone.L_HAND) + objLeft.vc3Point * 0.09 + objLeft.vc3Palm * 0.035)
	if objHold.enmLoads != RifleModel.Loads.ON_TOP:
		_carry_magazine(trnRifle, fltAway)


## A crossbow: the hand draws the string back to the catch, fetches a bolt from the belt and lays it in on top. In time with the sound: the catch at
## 0.45, the bolt at 0.83.
func _load_on_top(trnRifle: Transform3D, fltReload: float, objFore: Hand) -> Hand:
	var bolLoads: bool = fltReload >= 0.0
	var fltDraws: float = smoothstep(0.17, 0.43, fltReload) if bolLoads else (0.0 if bolSpent else 1.0)
	RifleModel.draw_string(nodRifle, fltDraws)
	nodMagazine.visible = fltReload > 0.6 if bolLoads else not bolSpent
	nodMagazine.transform = _trnMagazine
	if not bolLoads:
		return objFore
	var vc3Hook: Vector3 = Vector3(-0.004, RifleModel.VC2_STRING.y + 0.014, lerpf(RifleModel.VC2_STRING_Z.x, RifleModel.VC2_STRING_Z.y, fltDraws) + 0.03)
	var objString: Hand = _on_rifle(trnRifle, HumanBones.Grasp.new(vc3Hook, Vector3(0.62, -0.25, -0.75), Vector3(0.0, -1.0, 0.2), Vector2(0.7, 0.7)))
	# Down to the belt and up again in a bow, over the gun, and then the bolt straight down.
	var fltBack: float = smoothstep(0.62, 0.79, fltReload)
	var vc3Over: Vector3 = Vector3(0.0, 0.05 * (1.0 - smoothstep(0.79, 0.83, fltReload)), 0.0)
	var objBolt: Hand = _at_belt().toward(_on_rifle(trnRifle, objHold.objMagazine, vc3Over), fltBack)
	objBolt.vc3At.y += 0.1 * sin(PI * fltBack)
	var objOut: Hand = objFore.toward(objString, smoothstep(0.0, 0.15, fltReload))
	objOut = objOut.toward(objBolt, smoothstep(0.45, 0.6, fltReload))
	objOut = objOut.toward(objFore, smoothstep(0.86, 0.98, fltReload))
	if fltReload > 0.6 and fltReload < 0.83:
		var trnHand: Transform3D = Transform3D(_held_in(objOut), objOut.vc3At)
		var objLaid: Hand = _on_rifle(Transform3D.IDENTITY, objHold.objMagazine)
		nodMagazine.transform = trnRifle.affine_inverse() * trnHand * Transform3D(_held_in(objLaid), objLaid.vc3At).affine_inverse() * _trnMagazine
	return objOut


## Nothing to hold: low at your side, half open, in reach of whatever it has to do next.
static func _free_hand() -> Hand:
	return Hand.new(Vector3(-0.25, -0.285, -0.36), Vector3(0.3, 0.3, -0.9), Vector3(0.75, -0.6, 0.0), Vector2(0.3, 0.4))


static func _at_belt() -> Hand:
	return Hand.new(VC3_BELT, Vector3(0.2, -0.9, -0.2), Vector3(1.0, 0.0, 0.1), Vector2(0.5, 0.6))


## Out of the rifle the magazine goes with the hand, down to the belt, where another one comes from.
func _carry_magazine(trnRifle: Transform3D, fltAway: float) -> void:
	if nodMagazine == null:
		return
	nodMagazine.visible = fltAway < 0.97
	nodMagazine.transform = _trnMagazine
	if fltAway > 0.001:
		var vc3Mag: Vector3 = objBones.at(HumanBones.Bone.L_HAND) + trnRifle.basis * (_trnMagazine.origin - objBones.wrist(objHold.objMagazine))
		nodMagazine.position = trnRifle.affine_inverse() * vc3Mag


## The signal's beginning and end, setting off as gently as it arrives.
func _ease(fltDelta: float) -> void:
	if enmSign != PersonAnimator.Sign.NONE:
		fltSignFor += fltDelta
		if fltSignFor >= PersonAnimator.ARR_SIGN_SECONDS[enmSign]:
			enmSign = PersonAnimator.Sign.NONE
	var fltQuick: float = FLT_SIGN_EASE * 2.0
	var fltOff: float = fltSigning - (1.0 if is_signing() else 0.0)
	var fltPush: float = (_fltSignSpeed + fltQuick * fltOff) * fltDelta
	var fltDies: float = exp(-fltQuick * fltDelta)
	_fltSignSpeed = (_fltSignSpeed - fltQuick * fltPush) * fltDies
	fltSigning = clampf((1.0 if is_signing() else 0.0) + (fltOff + fltPush) * fltDies, 0.0, 1.0)
	if is_signing():
		_enmLast = enmSign


## The signals of PersonAnimator._sign(), held where you see them yourself. The last one still while the hand goes back.
func _signal_hand() -> Hand:
	var fltT: float = fltSignFor
	var fltTwice: float = 0.5 - 0.5 * cos(maxf(fltT - 0.25, 0.0) * TAU / 0.65)
	match _enmLast:
		PersonAnimator.Sign.HOLD: # A fist, up and still.
			return Hand.new(Vector3(-0.23, -0.09, -0.46), Vector3(0.05, 1.0, 0.0), Vector3(-0.55, 0.0, -1.0), Vector2.ONE)
		PersonAnimator.Sign.FOLLOW: # The open hand up, and forward, twice.
			return Hand.new(Vector3(-0.24, -0.06, -0.4), Vector3(0.0, 1.0, 0.15), Vector3(0.2, 0.0, -1.0)).toward(Hand.new(Vector3(-0.17, -0.12, -0.55), Vector3(0.05, 0.3, -1.0), Vector3(0.0, -1.0, -0.2)), fltTwice)
		PersonAnimator.Sign.COVER: # A finger to the eyes, then out to where they will watch.
			return Hand.new(Vector3(-0.2, -0.14, -0.4), Vector3(0.45, 0.75, 0.45), Vector3(0.3, -0.5, 0.8), Vector2(0.0, 0.75)).toward(
					Hand.new(Vector3(-0.17, -0.1, -0.54), Vector3(0.08, 0.12, -1.0), Vector3(0.3, -1.0, 0.0), Vector2(0.0, 0.75)), smoothstep(0.75, 1.05, fltT))
		PersonAnimator.Sign.CLOSE: # Out to the side, and in, twice.
			return Hand.new(Vector3(-0.42, -0.1, -0.5), Vector3(-0.5, 0.8, -0.1), Vector3(0.6, 0.2, 0.8)).toward(Hand.new(Vector3(-0.2, -0.12, -0.42), Vector3(0.6, 0.75, 0.1), Vector3(0.3, -0.3, 0.9)), fltTwice)
		PersonAnimator.Sign.ATTACK: # The flat hand chops forward.
			return Hand.new(Vector3(-0.22, -0.02, -0.4), Vector3(0.0, 1.0, 0.1), Vector3.RIGHT).toward(Hand.new(Vector3(-0.17, -0.12, -0.56), Vector3(0.1, 0.1, -1.0), Vector3.RIGHT), smoothstep(0.35, 0.6, fltT))
		PersonAnimator.Sign.MOVE: # A finger pointing there, pushed forward twice.
			return Hand.new(Vector3(-0.2, -0.1, -0.44), Vector3(0.05, 0.3, -1.0), Vector3(0.2, -1.0, -0.2), Vector2(0.0, 0.75)).toward(
					Hand.new(Vector3(-0.16, -0.11, -0.56), Vector3(0.05, 0.1, -1.0), Vector3(0.2, -1.0, 0.0), Vector2(0.0, 0.75)), fltTwice)
		PersonAnimator.Sign.CAST: # As for a fire bolt.
			return Hand.new(Vector3(-0.17, -0.12, -0.58), Vector3(0.1, 0.9, -0.3), Vector3(0.1, -0.15, -1.0), Vector2(0.1, 0.15))
		_: # Fall back: the hand forward, and back over the shoulder, twice.
			return Hand.new(Vector3(-0.18, -0.1, -0.54), Vector3(0.0, 0.8, -0.6), Vector3(0.0, 0.6, 0.8)).toward(Hand.new(Vector3(-0.27, -0.08, -0.38), Vector3(-0.1, 0.75, 0.6), Vector3(0.0, -0.6, 0.75)), fltTwice)


## Each spell's: the open palm pushed out; the palm turned up; the hand swept across, closed.
func _casting_hand() -> Hand:
	match enmCasts:
		Spells.Kind.PULSE, Spells.Kind.RAISE, Spells.Kind.ABSORB:
			return Hand.new(Vector3(-0.17, -0.15, -0.5), Vector3(0.25, 0.25, -0.9), Vector3(0.1, 1.0, 0.25), Vector2(0.15, 0.2))
		Spells.Kind.BLINK:
			return Hand.new(Vector3(-0.1, -0.1, -0.46), Vector3(0.7, 0.7, -0.2), Vector3(0.1, 0.1, 1.0), Vector2(0.6, 0.7))
	return Hand.new(Vector3(-0.17, -0.12, -0.58), Vector3(0.1, 0.9, -0.3), Vector3(0.1, -0.15, -1.0), Vector2(0.1, 0.15))


## Drawn back beside the head, and then out in front.
func _throwing_hand() -> Hand:
	var objBack: Hand = Hand.new(Vector3(-0.3, 0.0, -0.3), Vector3(0.1, 0.9, 0.45), Vector3(0.3, 0.1, -1.0), Vector2(0.45, 0.55))
	var objOut: Hand = Hand.new(Vector3(-0.1, -0.02, -0.62), Vector3(0.1, 0.15, -1.0), Vector3(0.1, -1.0, -0.1), Vector2(0.05, 0.05))
	return objBack.toward(objOut, smoothstep(0.0, 1.0, fltSwing))


## How something lies in a hand.
static func _held_in(objHand: Hand) -> Basis:
	return Basis.looking_at(objHand.vc3Palm, objHand.vc3Point) if absf(objHand.vc3Palm.dot(objHand.vc3Point)) < 0.98 else Basis.IDENTITY


## A hand on the rifle, moved by vc3By along it.
func _on_rifle(trnRifle: Transform3D, objGrasp: HumanBones.Grasp, vc3By: Vector3 = Vector3.ZERO) -> Hand:
	return Hand.new(trnRifle * (objBones.wrist(objGrasp) + vc3By), trnRifle.basis * objGrasp.vc3Along, trnRifle.basis * objGrasp.vc3Faces, objGrasp.vc2Curl)


func _arm(intSide: int, objHand: Hand) -> void:
	var intBones: int = intSide * HumanBones.INT_RIGHT
	var vc3Shoulder: Vector3 = ARR_SHOULDERS[intSide]
	var vc3To: Vector3 = objHand.vc3At - vc3Shoulder
	var fltMost: float = objBones.fltArm * FLT_STRETCH
	if vc3To.length() > fltMost:
		vc3Shoulder += vc3To * (1.0 - fltMost / vc3To.length())
	objBones.hang((HumanBones.Bone.L_ARM + intBones) as HumanBones.Bone, vc3Shoulder)
	objBones.reach((HumanBones.Bone.L_ARM + intBones) as HumanBones.Bone, objHand.vc3At, ARR_ELBOWS[intSide], false)
	objBones.point_hand(intSide, objHand.vc3Point, objHand.vc3Palm)
	objBones.close_hand(intSide, objHand.vc2Curl)


# ---------------------------------------------------------------- only the arms

## Leaves only the arms of a mesh. False if there are none in it.
func _cut(nodSkin: MeshInstance3D) -> bool:
	if nodSkin.mesh == null or nodSkin.skin == null or nodSkin.get_node_or_null(nodSkin.skeleton) != objBones.nodBones:
		return false
	var pckBinds: PackedByteArray = _arm_binds(nodSkin.skin)
	var mshOut: ArrayMesh = ArrayMesh.new()
	for intI: int in range(nodSkin.mesh.get_surface_count()):
		var arrAll: Array = nodSkin.mesh.surface_get_arrays(intI)
		_shape(nodSkin, intI, arrAll)
		var bolTriangles: bool = not nodSkin.mesh is ArrayMesh or (nodSkin.mesh as ArrayMesh).surface_get_primitive_type(intI) == Mesh.PRIMITIVE_TRIANGLES
		if not bolTriangles or arrAll[Mesh.ARRAY_BONES] == null or not _keep_arms(arrAll, pckBinds):
			continue
		@warning_ignore("integer_division") # So many weights for each vertex: 4 or 8.
		var intEach: int = (arrAll[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size() / (arrAll[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrAll, [], {}, (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if intEach == 8 else 0) | _custom_kinds(nodSkin.mesh, intI))
		mshOut.surface_set_material(mshOut.get_surface_count() - 1, nodSkin.get_active_material(intI))
	if mshOut.get_surface_count() == 0:
		return false
	for intI: int in range(nodSkin.get_surface_override_material_count()):
		nodSkin.set_surface_override_material(intI, null)
	nodSkin.mesh = mshOut
	nodSkin.layers = RifleModel.INT_RENDER_LAYER
	nodSkin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodSkin.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4) # Always in view, wherever the bones are.
	return true


## Puts the blend shapes, as they are set now, into the mesh for good: the arms never change theirs, and the new mesh has none.
static func _shape(nodSkin: MeshInstance3D, intSurface: int, arrAll: Array) -> void:
	var mshFrom: ArrayMesh = nodSkin.mesh as ArrayMesh
	if mshFrom == null or nodSkin.get_blend_shape_count() == 0:
		return
	var arrShapes: Array[Array] = mshFrom.surface_get_blend_shape_arrays(intSurface)
	# Normalized: a shape says where everything goes to; relative: by how much it moves.
	var bolWhereTo: bool = mshFrom.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for intKind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		if not arrAll[intKind] is PackedVector3Array:
			continue
		var pckFrom: PackedVector3Array = arrAll[intKind]
		var pckNow: PackedVector3Array = pckFrom.duplicate()
		for intShape: int in range(arrShapes.size()):
			var fltMuch: float = nodSkin.get_blend_shape_value(intShape)
			if absf(fltMuch) < 0.001 or not arrShapes[intShape][intKind] is PackedVector3Array:
				continue
			var pckTo: PackedVector3Array = arrShapes[intShape][intKind]
			for intI: int in range(pckNow.size()):
				pckNow[intI] += (pckTo[intI] - pckFrom[intI] if bolWhereTo else pckTo[intI]) * fltMuch
		if intKind == Mesh.ARRAY_NORMAL:
			for intI: int in range(pckNow.size()):
				pckNow[intI] = pckNow[intI].normalized()
		arrAll[intKind] = pckNow


## What is in a mesh's extra channels (a third map of texture places ends up there), which add_surface_from_arrays() has to be told.
static func _custom_kinds(mshFrom: Mesh, intSurface: int) -> int:
	if not mshFrom is ArrayMesh:
		return 0
	var intAll: int = (1 << (Mesh.ARRAY_FORMAT_CUSTOM_BITS * 4)) - 1
	return (mshFrom as ArrayMesh).surface_get_format(intSurface) & (intAll << Mesh.ARRAY_FORMAT_CUSTOM_BASE)


## For each of the skin's binds: 1 if it is a bone of an arm, from the shoulder joint down.
func _arm_binds(resSkin: Skin) -> PackedByteArray:
	var pckOut: PackedByteArray = PackedByteArray()
	for intI: int in range(resSkin.get_bind_count()):
		var strBone: String = resSkin.get_bind_name(intI)
		var intBone: int = objBones.nodBones.find_bone(strBone) if strBone != "" else resSkin.get_bind_bone(intI)
		while intBone >= 0 and intBone != objBones.pckAt[HumanBones.Bone.L_ARM] and intBone != objBones.pckAt[HumanBones.Bone.R_ARM]:
			intBone = objBones.nodBones.get_bone_parent(intBone)
		pckOut.append(int(intBone >= 0))
	return pckOut


## Drops the triangles that go mostly with other bones, and what the rest has to do with those. False if nothing is left.
static func _keep_arms(arrAll: Array, pckBinds: PackedByteArray) -> bool:
	var pckBones: PackedInt32Array = arrAll[Mesh.ARRAY_BONES]
	var pckWeights: PackedFloat32Array = arrAll[Mesh.ARRAY_WEIGHTS]
	var intMany: int = (arrAll[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	@warning_ignore("integer_division")
	var intEach: int = pckWeights.size() / intMany
	var pckKeep: PackedByteArray = PackedByteArray()
	pckKeep.resize(intMany)
	for intI: int in range(intMany):
		var fltArms: float = 0.0
		var fltAll: float = 0.0
		for intJ: int in range(intI * intEach, (intI + 1) * intEach):
			fltAll += pckWeights[intJ]
			if pckBinds[pckBones[intJ]] == 1:
				fltArms += pckWeights[intJ]
		if fltArms < fltAll * 0.5 or fltArms <= 0.0:
			continue
		pckKeep[intI] = 1
		for intJ: int in range(intI * intEach, (intI + 1) * intEach):
			pckWeights[intJ] = pckWeights[intJ] / fltArms if pckBinds[pckBones[intJ]] == 1 else 0.0
	var pckOrder: PackedInt32Array = PackedInt32Array()
	if arrAll[Mesh.ARRAY_INDEX] != null:
		pckOrder = arrAll[Mesh.ARRAY_INDEX]
	else:
		pckOrder = PackedInt32Array(range(intMany))
	var pckLeft: PackedInt32Array = PackedInt32Array()
	for intI: int in range(0, pckOrder.size() - 2, 3):
		if pckKeep[pckOrder[intI]] == 1 and pckKeep[pckOrder[intI + 1]] == 1 and pckKeep[pckOrder[intI + 2]] == 1:
			pckLeft.append_array([pckOrder[intI], pckOrder[intI + 1], pckOrder[intI + 2]])
	arrAll[Mesh.ARRAY_WEIGHTS] = pckWeights
	arrAll[Mesh.ARRAY_INDEX] = pckLeft
	return not pckLeft.is_empty()
