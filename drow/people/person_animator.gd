class_name PersonAnimator
extends Node3D
## Moves a person: walks, runs, sidesteps, kneels, aims, fires, reloads, flinches, falls, gets up, helps, sits in a door and gives hand signals. There
## are no recorded clips. Everything is worked out each frame from what the person is doing, and each part eases in and out by itself, so one thing always
## flows into the next, half way through too. Works on any humanoid skeleton (HumanBones): the mannequin, or a model of your own (PersonModel.animated).
##
## Drop it in: child of whoever walks, at their feet, facing -z; call setup() with the model. Set the variables under "what the person does" as it
## happens; call fire(), hurt() and signal_with(). The feet stay on their spots (PersonSteps), whatever way the parent goes.

## The hand signals.
enum Sign { NONE, FOLLOW, COVER, CLOSE, HOLD, ATTACK, FALL_BACK, MOVE, CAST }

const META_ARMS_OUT: StringName = &"arms_out"
## How long each takes, seconds.
const ARR_SIGN_SECONDS: Array[float] = [0.0, 1.7, 2.0, 1.7, 1.8, 1.4, 1.8, 1.7, 0.75]
const FLT_FALL_SECONDS: float = 1.0
const FLT_RISE_SECONDS: float = 1.1
## Further off than these they are moved less often: metres, and every so many frames.
const ARR_FAR: Array[Vector2i] = [Vector2i(60, 6), Vector2i(35, 3), Vector2i(20, 2)]
## Carrying it, the left hand is this much further back than where it shoots from, metres, and that elbow on this side. (Where the hands go: RifleModel.hold_of().)
const FLT_FORE_BACK: float = 0.07
const VC3_ELBOW_OUT: Vector3 = Vector3(-1.0, -0.6, 0.0)
## The same with fltArmsOut at 1; and how far the rifle is moved then, towards the left arm so that it bends more, metres.
const VC3_ELBOW_WIDE: Vector3 = Vector3(-1.0, -0.25, 0.0)
const VC3_OUT_BY: Vector3 = Vector3(-0.08, 0.02, -0.02)
## From the ground to the hip joints: on one knee, crouched and walking, sitting, metres.
const FLT_KNEEL: float = 0.5
const FLT_CROUCH: float = 0.62
const FLT_SEAT: float = 0.11
## With fltGrace at 1: this share of the way from side to side between their feet is left as they walk, and this share of how the rifle and the hips bob.
const FLT_LINE: float = 0.3
const FLT_STEADY: float = 0.25

# --- what the person does ---
## In the world, metres a second.
var vc3Speed: Vector3 = Vector3.ZERO
var bolOnFloor: bool = true
var bolCrouch: bool = false
var bolSits: bool = false
## Expects a fight: the rifle is up. bolAim: at vc3Aim, in the world.
var bolReady: bool = false
var bolAim: bool = false
var vc3Aim: Vector3 = Vector3.ZERO
## 0 to 1 through a reload; below 0: none.
var fltReload: float = -1.0
var bolDown: bool = false
## How far somebody is with getting them up, 0 to 1.
var fltHelped: float = 0.0
## Gets somebody up, who is here, in the world.
var bolHelps: bool = false
var vc3Helps: Vector3 = Vector3.ZERO
## Whom a hand signal is for: they look there.
var vc3Audience: Vector3 = Vector3.INF
## How lightly they move, for elves: 0 as people do; 1: on the balls of their feet and almost in one line, the head and the rifle level, leaning into a
## start and out of a stop. Only how it looks: nobody gets faster. A bit more than 1 works too.
var fltGrace: float = 0.0
## Every frame, however far off and seen or not (for the checks).
var bolAlways: bool = false
## What can be stood on.
var intGroundMask: int = 1

var objBones: HumanBones
var objSteps: PersonSteps = PersonSteps.new()
var nodRifle: Node3D
var nodMagazine: Node3D
## How the gun is held.
var objHold: RifleModel.Hold = RifleModel.Hold.new()
var nodMask: Node3D
## 0 to 1: how much further out they keep their elbows, for a bulky vest. A model says so itself, with META_ARMS_OUT on its root (the Characters tab's slider).
var fltArmsOut: float = 0.0
## Where on the rifle the left wrist is, when it holds it.
var vc3ForeNow: Vector3 = Vector3.ZERO
## What glows on their armour.
var colLine: Color = Color.WHITE
var nodOnScreen: VisibleOnScreenNotifier3D
## How far each has eased in, 0 to 1.
var fltAiming: float = 0.0
var fltReadied: float = 0.0
var fltKnee: float = 0.0
var fltLow: float = 0.0
var fltSitting: float = 0.0
var fltRunning: float = 0.0
var fltMoving: float = 0.0
var fltHelping: float = 0.0
var fltReloading: float = 0.0
var fltSigning: float = 0.0
var fltAir: float = 0.0
## Seconds since they went down, or since they began to get up; -1: neither.
var fltFell: float = -1.0
var fltRises: float = -1.0
var fltPropped: float = 0.0
## They fall backwards (1) or on their face (-1). bolOnBack: always backwards.
var fltFallsBack: float = 1.0
var bolOnBack: bool = false
var qtnLies: Quaternion = Quaternion.IDENTITY
var enmSign: Sign = Sign.NONE
var fltSignFor: float = 0.0
var fltSignWait: float = 0.0

## How fast each of the easings above goes.
enum Part { MOVING, RUNNING, LOW, KNEE, SITTING, READIED, AIMING, RELOADING, HELPING, AIR, SIGNING }

## The last signal as it was shown; and the one before, when a new one began half way through.
var _objSigned: PersonPose
var _objSignBefore: PersonPose
var _pckSpeeds: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _vc3Way: Vector3 = Vector3.ZERO
var _vc3Push: Vector3 = Vector3.ZERO
var _fltPelvisYaw: float = 0.0
var _bolBackwards: bool = false
var _vc3AimAt: Vector3 = Vector3(0.0, 0.0, -1.0)
var _vc2Look: Vector2 = Vector2.ZERO
var _fltHips: float = 0.95
var _fltKick: float = 0.0
var _vc2Flinch: Vector2 = Vector2.ZERO
var _vc2FlinchSpeed: Vector2 = Vector2.ZERO
var _fltClock: float = 0.0
var _trnLast: Transform3D = Transform3D.IDENTITY
var _bolFresh: bool = true
var _bolStill: bool = false
var _fltOwed: float = 0.0
var _intTurn: int = 0
var _trnMagazine: Transform3D = Transform3D.IDENTITY


## nodModel: a character that HumanBones knows. False if it doesn't. nodNewRifle: made by RifleModel, or null.
func setup(nodModel: Node3D, nodNewRifle: Node3D) -> bool:
	objBones = HumanBones.fit(self, nodModel)
	if objBones == null:
		return false
	fltArmsOut = clampf(float(nodModel.get_meta(META_ARMS_OUT, 0.0)), 0.0, 1.0)
	nodRifle = nodNewRifle
	if nodRifle != null:
		add_child(nodRifle)
		# It is put in the hands every frame, as the bones are: nothing to smooth.
		nodRifle.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_find_magazine()
	nodOnScreen = VisibleOnScreenNotifier3D.new()
	nodOnScreen.aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 2.8, 3.0))
	add_child(nodOnScreen)
	objSteps.cbGround = _ground
	_fltClock = randf() * 100.0
	_intTurn = randi() % 12
	return true


## Another gun in their hands from now on.
func take_gun(enmLook: RifleSettings.Look) -> void:
	if nodRifle != null:
		remove_child(nodRifle)
		nodRifle.queue_free()
	nodRifle = RifleModel.make(1, enmLook)
	objHold = RifleModel.hold_of(enmLook)
	add_child(nodRifle)
	nodRifle.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_find_magazine()


func _find_magazine() -> void:
	nodMagazine = nodRifle.get_node_or_null("Magazine") as Node3D
	if nodMagazine != null:
		_trnMagazine = nodMagazine.transform


# ---------------------------------------------------------------- what happens to them

func fire() -> void:
	_fltKick = minf(_fltKick + 1.0, 1.6)
	enmSign = Sign.NONE


## Hit by something going vc3Hit, in the world.
func hurt(vc3Hit: Vector3) -> void:
	var vc3Here: Vector3 = global_basis.inverse() * vc3Hit.normalized()
	_vc2FlinchSpeed += Vector2(vc3Here.z, -vc3Here.x) * 4.5


## Down, by something going vc3Hit, in the world. They go the way it pushes them, if there is room.
func fall(vc3Hit: Vector3) -> void:
	bolDown = true
	fltFell = 0.0
	fltRises = -1.0
	fltPropped = 0.0
	_bolStill = false
	enmSign = Sign.NONE
	var vc3Here: Vector3 = global_basis.inverse() * vc3Hit
	fltFallsBack = 1.0 if vc3Here.z >= 0.0 or bolOnBack else -1.0
	if is_inside_tree() and not bolOnBack and _room(fltFallsBack) < 1.3 and _room(-fltFallsBack) > _room(fltFallsBack):
		fltFallsBack = -fltFallsBack
	# Along the slope or the stairs they lie on.
	var fltHead: float = clampf(_ground(Vector3(0.0, 0.0, 0.8 * fltFallsBack)), -0.5, 0.5)
	var fltFeet: float = clampf(_ground(Vector3(0.0, 0.0, -0.4 * fltFallsBack)), -0.5, 0.5)
	qtnLies = Quaternion(Vector3.RIGHT, -atan2(fltHead - fltFeet, 1.2) * fltFallsBack)


func rise() -> void:
	bolDown = false
	_bolStill = false
	fltRises = 0.0


## Here from one moment to the next, on their feet or lying there already.
func appear(bolLies: bool) -> void:
	bolDown = false
	_bolStill = false
	_bolFresh = true
	fltFell = -1.0
	fltRises = -1.0
	fltPropped = 0.0
	enmSign = Sign.NONE
	if bolLies:
		fall(Vector3.ZERO)
		fltFell = FLT_FALL_SECONDS


## The mask of your own body (PersonMask), and its colour on the armour; or off again.
func wear_mask(bolOn: bool) -> void:
	if nodMask == null:
		if not bolOn:
			return
		nodMask = PersonMask.make(objBones)
	nodMask.visible = bolOn
	Mannequin.set_line(self, PersonMask.COL_LINE if bolOn else colLine)


## Whether they are still getting to their feet.
func is_rising() -> bool:
	return fltRises >= 0.0 and fltRises < FLT_RISE_SECONDS * 0.8


## A hand signal, to whoever is at vc3To, after fltWait seconds.
func signal_with(enmNew: Sign, vc3To: Vector3, fltWait: float = 0.0) -> void:
	enmSign = enmNew
	vc3Audience = vc3To
	fltSignWait = fltWait
	fltSignFor = 0.0
	_objSignBefore = _objSigned if fltSigning > 0.01 else null


## Whether they are giving one, or about to.
func is_signing() -> bool:
	return enmSign != Sign.NONE and fltSignFor < ARR_SIGN_SECONDS[enmSign]


## Where the muzzle is drawn, in the world.
func muzzle() -> Vector3:
	return global_transform * (nodRifle.transform * Vector3(0.0, objHold.fltBarrel, -objHold.fltMuzzle))


## Whether they were moved just now, so that muzzle() is right.
func is_fresh() -> bool:
	return nodRifle != null and not _bolFresh and _fltOwed < 0.1


# ---------------------------------------------------------------- each frame

func _process(fltDelta: float) -> void:
	if objBones == null or _bolStill:
		return
	_fltOwed += fltDelta
	_intTurn += 1
	if not bolAlways and not _bolFresh and not _is_turn():
		return
	var fltStep: float = minf(_fltOwed, 0.1)
	_fltOwed = 0.0
	var intFrom: int = Time.get_ticks_usec()
	animate(fltStep)
	LagRecorder.add(DrowLag.intPeople, Time.get_ticks_usec() - intFrom)


## Seldom when they are far off, and hardly when nobody sees them.
func _is_turn() -> bool:
	if not nodOnScreen.is_on_screen():
		return _intTurn % 12 == 0
	var nodCamera: Camera3D = get_viewport().get_camera_3d()
	if nodCamera == null:
		return true
	var fltFar: float = nodCamera.global_position.distance_to(global_position)
	for vc2Far: Vector2i in ARR_FAR:
		if fltFar > float(vc2Far.x):
			return _intTurn % vc2Far.y == 0
	return true


## Moves them on by fltDelta seconds.
func animate(fltDelta: float) -> void:
	var trnNow: Transform3D = get_global_transform_interpolated().orthonormalized()
	_fltClock += fltDelta
	objSteps.fltGrace = clampf(fltGrace, 0.0, 1.0)
	_ease(fltDelta, trnNow)
	var arrHomes: Array[Transform3D] = _homes()
	var trnMoved: Transform3D = trnNow.affine_inverse() * _trnLast
	trnMoved.origin /= scale.x # Somebody bigger takes bigger steps.
	if _bolFresh or trnMoved.origin.length() > 1.0 + _vc3Way.length() * fltDelta:
		_bolFresh = false
		trnMoved = Transform3D.IDENTITY
		objSteps.reset(arrHomes)
	_trnLast = trnNow
	if fltSitting > 0.95 or fltAir > 0.5 or fltFell > 0.6:
		objSteps.reset(arrHomes)
	else:
		objSteps.tick(fltDelta, trnMoved, arrHomes, _vc3Way, fltRunning, lerpf(1.0, 0.72, maxf(fltLow, absf(sin(_fltPelvisYaw)))), fltKnee)
	var objPose: PersonPose = _stand(fltDelta)
	_carry(objPose, trnNow)
	if fltSitting > 0.001:
		_sit(objPose)
	if fltReloading > 0.001:
		objPose.mix_arms(_reload(objPose), fltReloading)
	if fltHelping > 0.001:
		_help(objPose, trnNow)
	if fltSigning > 0.001:
		_sign(objPose, trnNow)
	_shake(objPose)
	if fltFell >= 0.0 or fltRises >= 0.0:
		_lie(objPose)
	_apply(objPose)
	if bolDown and fltFell > FLT_FALL_SECONDS + 0.5 and not bolOnBack:
		_bolStill = true


## Eases fltIs on or off, setting off as gently as it arrives. enmPart: whose speed to keep.
func _to(enmPart: Part, fltIs: float, bolOn: bool, fltPerSecond: float, fltDelta: float) -> float:
	return _towards(enmPart, fltIs, 1.0 if bolOn else 0.0, fltPerSecond, fltDelta)


func _towards(enmPart: Part, fltIs: float, fltWant: float, fltPerSecond: float, fltDelta: float) -> float:
	var fltQuick: float = fltPerSecond * 2.0
	var fltOff: float = fltIs - fltWant
	var fltPush: float = (_pckSpeeds[enmPart] + fltQuick * fltOff) * fltDelta
	var fltDies: float = exp(-fltQuick * fltDelta)
	_pckSpeeds[enmPart] = (_pckSpeeds[enmPart] - fltQuick * fltPush) * fltDies
	return clampf(fltWant + (fltOff + fltPush) * fltDies, 0.0, 1.0)


## Everything eases towards what they do now.
func _ease(fltDelta: float, trnNow: Transform3D) -> void:
	var vc3Want: Vector3 = trnNow.basis.inverse() * vc3Speed
	vc3Want = Vector3.ZERO if bolSits or bolDown else Vector3(vc3Want.x, 0.0, vc3Want.z)
	var vc3Was: Vector3 = _vc3Way
	_vc3Way = _vc3Way.lerp(vc3Want, 1.0 - exp(-14.0 * fltDelta))
	_vc3Push = _vc3Push.lerp((_vc3Way - vc3Was) / maxf(fltDelta, 0.001), 1.0 - exp(-lerpf(7.0, 4.5, objSteps.fltGrace) * fltDelta))
	var fltPace: float = _vc3Way.length()
	fltRunning = _towards(Part.RUNNING, fltRunning, smoothstep(2.9, 4.6, fltPace), 8.0, fltDelta)
	fltMoving = _to(Part.MOVING, fltMoving, fltPace > 0.3, 9.0, fltDelta)
	var bolRuns: bool = fltPace > 3.6
	fltLow = _to(Part.LOW, fltLow, bolCrouch or bolHelps, 9.0, fltDelta)
	fltKnee = _to(Part.KNEE, fltKnee, (bolCrouch or bolHelps) and fltPace < 0.5, 8.0, fltDelta)
	fltSitting = _to(Part.SITTING, fltSitting, bolSits, 6.5, fltDelta)
	fltReadied = _to(Part.READIED, fltReadied, bolReady or bolAim, 7.0, fltDelta)
	fltAiming = _to(Part.AIMING, fltAiming, bolAim and not bolRuns and fltReload < 0.0 and not bolHelps, 9.0, fltDelta)
	fltReloading = _to(Part.RELOADING, fltReloading, fltReload >= 0.0 and fltReload < 0.93, 10.0, fltDelta)
	fltHelping = _to(Part.HELPING, fltHelping, bolHelps and trnNow.origin.distance_to(vc3Helps) < 1.9, 7.0, fltDelta)
	fltAir = _to(Part.AIR, fltAir, not bolOnFloor and not bolSits and not bolDown, 9.0, fltDelta)
	# The hand signal.
	if enmSign != Sign.NONE:
		if fltSignWait > 0.0:
			fltSignWait -= fltDelta
		else:
			fltSignFor += fltDelta
	var bolSigns: bool = enmSign != Sign.NONE and fltSignWait <= 0.0 and fltSignFor < ARR_SIGN_SECONDS[enmSign]
	fltSigning = _to(Part.SIGNING, fltSigning, bolSigns and fltReload < 0.0, 8.5, fltDelta)
	# The hips turn part of the way to where they go, and go backwards rather than twist right round.
	var fltTo: float = 0.0
	if fltPace > 0.3:
		var fltWay: float = atan2(-_vc3Way.x, -_vc3Way.z)
		_bolBackwards = absf(fltWay) > (1.6 if _bolBackwards else 2.0)
		if _bolBackwards:
			fltWay = wrapf(fltWay + PI, -PI, PI)
		fltTo = clampf(fltWay * 0.6, -0.95, 0.95)
	_fltPelvisYaw = lerpf(_fltPelvisYaw, fltTo, 1.0 - exp(-8.0 * fltDelta))
	# Where the rifle points.
	if bolAim:
		var vc3To: Vector3 = trnNow.affine_inverse() * vc3Aim - Vector3(0.0, _fltHips + 0.5, 0.0)
		if vc3To.length() > 0.5:
			var fltYaw: float = clampf(atan2(-vc3To.x, -vc3To.z), -1.3, 1.3)
			var fltUp: float = clampf(atan2(vc3To.y, Vector2(vc3To.x, vc3To.z).length()), -1.1, 1.1)
			_vc3AimAt = PersonPose.between(_vc3AimAt, Vector3(-sin(fltYaw) * cos(fltUp), sin(fltUp), -cos(fltYaw) * cos(fltUp)), 1.0 - exp(-13.0 * fltDelta))
	else:
		_vc3AimAt = PersonPose.between(_vc3AimAt, Vector3.FORWARD, 1.0 - exp(-4.0 * fltDelta))
	# Looking about, more so when nothing is going on.
	var fltIdle: float = (1.0 - fltAiming) * (1.0 - 0.7 * fltMoving)
	var vc2To: Vector2 = Vector2(sin(_fltClock * 0.37) + sin(_fltClock * 0.83 + 1.3) * 0.6, sin(_fltClock * 0.51 + 2.0) * 0.12) * 0.42 * fltIdle
	if fltSigning > 0.05 and vc3Audience != Vector3.INF:
		var vc3You: Vector3 = trnNow.affine_inverse() * vc3Audience - Vector3(0.0, _fltHips + 0.7, 0.0)
		vc2To = Vector2(clampf(atan2(-vc3You.x, -vc3You.z), -1.2, 1.2), clampf(atan2(vc3You.y, Vector2(vc3You.x, vc3You.z).length()), -0.5, 0.5))
	_vc2Look = _vc2Look.lerp(vc2To, 1.0 - exp(-5.0 * fltDelta))
	# Kick and flinch: springs.
	_fltKick *= exp(-15.0 * fltDelta)
	var fltLeft: float = fltDelta
	while fltLeft > 0.0: # In small steps, or it would swing out ever further.
		var fltPart: float = minf(fltLeft, 1.0 / 60.0)
		_vc2FlinchSpeed += (-_vc2Flinch * 160.0 - _vc2FlinchSpeed * 17.0) * fltPart
		_vc2Flinch += _vc2FlinchSpeed * fltPart
		fltLeft -= fltPart
	if bolDown and fltFell >= 0.0:
		fltFell += fltDelta
		fltPropped = lerpf(fltPropped, clampf(fltHelped * 1.6, 0.0, 1.0), 1.0 - exp(-4.0 * fltDelta))
	if fltRises >= 0.0:
		fltRises += fltDelta
		if fltRises > FLT_RISE_SECONDS:
			fltRises = -1.0
			fltFell = -1.0


# ---------------------------------------------------------------- the legs, and standing

## Where the feet belong, standing as they do now.
func _homes() -> Array[Transform3D]:
	var arrOut: Array[Transform3D] = []
	# Aiming, the left foot is a little in front.
	var fltBlade: float = maxf(fltAiming, fltReadied * 0.6) * (1.0 - fltMoving)
	# With grace they step almost in one line, going forward or back.
	var fltAlong: float = absf(_vc3Way.rotated(Vector3.UP, -_fltPelvisYaw).z) / maxf(_vc3Way.length(), 0.3)
	var fltLine: float = lerpf(1.0, FLT_LINE, minf(fltGrace, 1.2) * fltMoving * fltAlong)
	for intI: int in range(2):
		var fltSide: float = -1.0 if intI == 0 else 1.0
		var vc3At: Vector3 = Vector3(fltSide * lerpf(0.11, 0.075, fltRunning) * fltLine, 0.0, 0.0)
		vc3At += Vector3(fltSide * 0.025, 0.0, fltSide * 0.13) * fltBlade
		vc3At = vc3At.lerp(Vector3(-0.13, 0.0, -0.27) if intI == 0 else Vector3(0.13, 0.0, 0.34), fltKnee)
		vc3At.x += fltSide * 0.03 * fltLow * (1.0 - fltKnee)
		var fltOut: float = -fltSide * lerpf(0.16, 0.05, maxf(fltMoving, fltKnee)) - (0.25 * fltBlade if intI == 1 else 0.0)
		arrOut.append(Transform3D(Basis(Vector3.UP, _fltPelvisYaw + fltOut), vc3At.rotated(Vector3.UP, _fltPelvisYaw)))
	return arrOut


## On their feet or a knee: hips, back and head, with the steps they take.
func _stand(fltDelta: float) -> PersonPose:
	var objOut: PersonPose = PersonPose.new()
	var fltPace: float = _vc3Way.length()
	var fltTurnOver: float = objSteps.fltPhase * TAU
	var fltWalks: float = clampf(fltPace / 2.4, 0.0, 1.0) * fltMoving
	var fltBobs: float = lerpf(1.0, FLT_STEADY, objSteps.fltGrace)
	for intI: int in range(2):
		var objFoot: PersonSteps.Foot = objSteps.arrFeet[intI]
		var vc3Hang: Vector3 = Vector3(-0.1 if intI == 0 else 0.1, 0.12, -0.1 if intI == 0 else 0.12)
		objOut.pckFoot[intI] = objFoot.vc3At.lerp(vc3Hang, fltAir)
		objOut.pckFootTurn[intI] = Vector2(objFoot.fltTurn, lerpf(objFoot.fltPitch, 0.5, fltAir))
		var fltOut: float = objFoot.fltTurn * 0.6 + _fltPelvisYaw * 0.4
		objOut.pckKnee[intI] = Vector3(-sin(fltOut), 0.0, -cos(fltOut)) + Vector3(-0.12 if intI == 0 else 0.12, 0.0, 0.0) * (1.0 - fltRunning)
	# As high as they stand, or as the legs reach: that is where the bob of walking comes from.
	var fltTall: float = objBones.fltAnkle + objBones.fltLeg * lerpf(lerpf(0.985, 0.965, fltWalks), 0.9, fltRunning)
	# With grace the knees stay a little bent, so that the hips need not go up and down over each foot.
	fltTall -= objBones.fltLeg * 0.018 * smoothstep(0.0, 0.8, objSteps.fltGrace) * fltWalks
	var fltWant: float = lerpf(lerpf(fltTall, FLT_CROUCH, fltLow), FLT_KNEEL, fltKnee)
	var vc3Middle: Vector3 = Vector3(0.0, 0.0, 0.03 * fltLow * (1.0 - fltKnee))
	# Over whichever foot carries them.
	vc3Middle.x += (sin(fltTurnOver + 0.6) * -0.022 * fltWalks + sin(_fltClock * 0.42) * 0.014 * (1.0 - fltMoving)) * (1.0 - fltKnee)
	for intI: int in range(2):
		var vc3Foot: Vector3 = objOut.pckFoot[intI]
		var fltHeel: float = maxf(objOut.pckFootTurn[intI].y, 0.0)
		var vc2Off: Vector2 = Vector2(vc3Foot.x - vc3Middle.x - (-0.09 if intI == 0 else 0.09), vc3Foot.z - vc3Middle.z)
		vc2Off = vc2Off.limit_length(maxf(vc2Off.length() - sin(fltHeel) * 0.1, 0.0))
		var fltReach: float = objBones.fltLeg * 0.995
		var fltMost: float = vc3Foot.y + objBones.fltAnkle + sin(fltHeel) * objBones.fltBall + sqrt(maxf(fltReach * fltReach - vc2Off.length_squared(), 0.04))
		if not objSteps.arrFeet[intI].bolSwings or fltMoving < 0.5:
			fltWant = minf(fltWant, fltMost)
	_fltHips = lerpf(_fltHips, fltWant, 1.0 - exp(-(16.0 if fltMoving > 0.5 else 10.0) * fltDelta))
	vc3Middle.y = _fltHips + fltRunning * 0.035 * fltBobs * sin(fltTurnOver * 2.0 + 1.0)
	objOut.vc3Hips = vc3Middle
	# The hips and the shoulders turn against each other with the steps, and the body leans the way it goes and is pushed.
	var fltSwing: float = sin(fltTurnOver + 0.4) * fltWalks * lerpf(0.1, 0.2, fltRunning)
	var vc3Lean: Vector3 = (_vc3Way * lerpf(0.026, 0.038, fltRunning) + _vc3Push.limit_length(20.0) * 0.007 * (1.0 + 0.9 * fltGrace)).limit_length(0.34)
	var qtnLean: Quaternion = Quaternion.from_euler(Vector3(vc3Lean.z, 0.0, -vc3Lean.x))
	objOut.qtnPelvis = Quaternion(Vector3.UP, _fltPelvisYaw + fltSwing) * Quaternion.from_euler(Vector3(-0.2 * fltLow, 0.0, 0.03 * sin(fltTurnOver) * fltWalks))
	objOut.qtnPelvis = qtnLean.slerp(Quaternion.IDENTITY, 0.5) * objOut.qtnPelvis
	var fltBreath: float = sin(_fltClock * 1.7) * 0.012
	var fltBent: float = -0.05 * fltReadied - lerpf(0.42, 0.2, fltKnee) * fltLow + fltBreath
	objOut.qtnChest = qtnLean * PersonPose.turned(fltBent, _fltPelvisYaw * 0.25 - fltSwing * lerpf(0.7, 0.45, objSteps.fltGrace), sin(_fltClock * 0.42) * -0.015)
	objOut.qtnHead = qtnLean.slerp(Quaternion.IDENTITY, 0.7) * PersonPose.turned(-0.04 + _vc2Look.y, _vc2Look.x)
	return objOut


# ---------------------------------------------------------------- the rifle

## The rifle low, up and ready, across the chest while running, or at the shoulder; the arms go with it.
func _carry(objPose: PersonPose, _trnNow: Transform3D) -> void:
	var fltBobs: float = lerpf(1.0, FLT_STEADY, objSteps.fltGrace)
	var fltBob: float = sin(objSteps.fltPhase * TAU * 2.0) * fltMoving * fltBobs
	var fltSway: float = sin(objSteps.fltPhase * TAU) * fltMoving * fltBobs
	var qtnChest: Quaternion = objPose.qtnChest
	# Low: across the body, the muzzle down to the left. Ready: higher and straighter. Running: up across the chest.
	# So near that the left arm stays well bent: nearly straight, its elbow could only lie against the body.
	var vc3At: Vector3 = Vector3(0.1, -0.2, -0.24).lerp(Vector3(0.08, -0.17, -0.19), fltReadied).lerp(Vector3(0.13, -0.27, -0.23), fltRunning)
	var qtnAt: Quaternion = PersonPose.turned(-0.3, 0.95, 0.15).slerp(PersonPose.turned(-0.34, 0.58), fltReadied).slerp(PersonPose.turned(0.4, 0.85, 0.1), fltRunning)
	if objHold.bolOneHand: # On its own side, and the other arm free.
		vc3At = Vector3(0.2, -0.38, -0.2).lerp(Vector3(0.17, -0.27, -0.29), fltReadied).lerp(Vector3(0.21, -0.3, -0.2), fltRunning)
		qtnAt = PersonPose.turned(-0.75, 0.12).slerp(PersonPose.turned(-0.25, 0.1), fltReadied).slerp(PersonPose.turned(0.2, 0.2), fltRunning)
		_free_arm(objPose)
	else:
		vc3At += VC3_OUT_BY * fltArmsOut
	objPose.fltForeBack = lerpf(FLT_FORE_BACK, 0.0, fltRunning)
	objPose.pckElbow = PackedVector3Array([VC3_ELBOW_OUT.lerp(VC3_ELBOW_WIDE, fltArmsOut), objPose.pckElbow[1].lerp(Vector3(1.0, -0.4, 0.2), fltArmsOut)])
	vc3At += Vector3(fltSway * lerpf(0.008, 0.03, fltRunning), fltBob * lerpf(0.008, 0.022, fltRunning), 0.0)
	qtnAt = PersonPose.turned(fltBob * 0.03, fltSway * lerpf(0.03, 0.1, fltRunning)) * qtnAt
	objPose.vc3Rifle = qtnChest * vc3At
	objPose.qtnRifle = qtnChest * qtnAt
	if fltAiming < 0.001:
		return
	# At the shoulder: the chest comes round with the rifle, the left shoulder in front, and the cheek goes down to the stock.
	var objAim: PersonPose = PersonPose.new()
	var fltYaw: float = atan2(-_vc3AimAt.x, -_vc3AimAt.z)
	var fltUp: float = asin(clampf(_vc3AimAt.y, -1.0, 1.0))
	objAim.qtnChest = PersonPose.turned(fltUp * 0.55 - 0.1 - 0.1 * fltLow, fltYaw * 0.9 - 0.42 * (1.0 - 0.5 * fltMoving))
	objAim.qtnRifle = Quaternion(Basis.looking_at(_vc3AimAt)) * PersonPose.turned(0.05 * _fltKick)
	objAim.vc3Rifle = objAim.qtnRifle * Vector3(0.085, 0.045 + fltBob * 0.005, -0.3 + 0.035 * _fltKick)
	objAim.qtnHead = PersonPose.turned(fltUp * 0.95, fltYaw, -0.16) * PersonPose.turned(-0.12)
	objAim.pckElbow = PackedVector3Array([Vector3(-0.35, -1.0, 0.1), Vector3(0.75, -0.8, 0.2)])
	if objHold.bolOneHand: # Held out, that shoulder in front, and the free hand before the chest.
		objAim.qtnChest = PersonPose.turned(fltUp * 0.55 - 0.08 - 0.1 * fltLow, fltYaw * 0.9 + 0.3 * (1.0 - 0.5 * fltMoving))
		objAim.vc3Rifle = objAim.qtnRifle * Vector3(0.08, 0.05 + fltBob * 0.005, -0.47 + 0.035 * _fltKick)
		objAim.pckHolds[0] = 0.0
		objAim.pckHand[0] = objAim.qtnChest * Vector3(0.0, -0.5, -0.42)
		objAim.pckPoint[0] = objAim.qtnChest * Vector3(0.55, 0.6, -0.55).normalized()
		objAim.pckPalm[0] = objAim.qtnChest * Vector3(0.5, -0.7, -0.3).normalized()
		objAim.pckElbow[0] = VC3_ELBOW_OUT
	objPose.mix_top(objAim, fltAiming)


## The left arm with nothing to hold: it swings against the legs, and comes up half open when they expect a fight.
func _free_arm(objPose: PersonPose) -> void:
	var fltSwing: float = sin(objSteps.fltPhase * TAU + 0.4) * fltMoving * lerpf(0.13, 0.36, fltRunning)
	var fltUp: float = maxf(fltReadied * 0.9, fltRunning)
	objPose.pckHolds[0] = 0.0
	objPose.pckHand[0] = objPose.qtnChest * (Vector3(-0.24, -0.88, -0.14).lerp(Vector3(-0.16, -0.62, -0.46), fltUp) + Vector3(0.0, 0.0, -fltSwing))
	objPose.pckPoint[0] = objPose.qtnChest * Vector3(0.05, -1.0, -0.2).lerp(Vector3(0.3, 0.15, -0.95), fltUp).normalized()
	objPose.pckPalm[0] = objPose.qtnChest * Vector3(1.0, 0.0, 0.1).lerp(Vector3(0.85, -0.5, 0.1), fltUp).normalized()
	objPose.pckCurl[0] = Vector2(0.3, 0.4)


## The left hand takes the magazine out, a new one from the belt, and puts it in.
func _reload(objFrom: PersonPose) -> PersonPose:
	var objOut: PersonPose = PersonPose.new()
	var qtnChest: Quaternion = objFrom.qtnChest
	objOut.pckElbow = objFrom.pckElbow.duplicate()
	objOut.pckHolds = objFrom.pckHolds.duplicate()
	objOut.pckHand = objFrom.pckHand.duplicate()
	objOut.pckPoint = objFrom.pckPoint.duplicate()
	objOut.pckPalm = objFrom.pckPalm.duplicate()
	objOut.pckCurl = objFrom.pckCurl.duplicate()
	objOut.vc3Rifle = qtnChest * Vector3(0.14, -0.17, -0.25)
	objOut.qtnRifle = qtnChest * PersonPose.turned(0.32, 0.3, -0.45) * PersonPose.turned(sin(clampf((fltReload - 0.66) / 0.1, 0.0, 1.0) * PI) * 0.12)
	return objOut


## 0 to 1: the left hand is at the magazine; and at the belt.
func _reload_hand() -> Vector2:
	var fltP: float = clampf(fltReload, 0.0, 1.0) if fltReload >= 0.0 else 1.0
	return Vector2(smoothstep(0.04, 0.18, fltP) - smoothstep(0.8, 0.93, fltP), smoothstep(0.24, 0.42, fltP) - smoothstep(0.5, 0.68, fltP)) * fltReloading


# ---------------------------------------------------------------- the rest

## On the edge of a floor (the gunship's door), the legs hanging out.
func _sit(objPose: PersonPose) -> void:
	var fltSwing: float = sin(_fltClock * 1.3) * 0.04
	var objSeat: PersonPose = PersonPose.new()
	objSeat.vc3Hips = Vector3(0.0, FLT_SEAT, -0.24)
	objSeat.qtnPelvis = PersonPose.turned(0.1)
	objSeat.pckFoot = PackedVector3Array([Vector3(-0.15, -0.46, -0.76 + fltSwing), Vector3(0.15, -0.44, -0.74 - fltSwing)])
	objSeat.pckFootTurn = PackedVector2Array([Vector2(0.1, 0.25), Vector2(-0.1, 0.2)])
	objSeat.pckKnee = PackedVector3Array([Vector3(-0.1, 1.0, -1.0), Vector3(0.1, 1.0, -1.0)])
	# Only the legs and hips: above that they go on as they were.
	var objTop: PersonPose = PersonPose.new()
	objTop.mix_top(objPose, 1.0)
	objPose.mix(objSeat, fltSitting)
	objPose.mix_top(objTop, 1.0)


## On a knee beside somebody, the left hand on them.
func _help(objPose: PersonPose, trnNow: Transform3D) -> void:
	var vc3Them: Vector3 = trnNow.affine_inverse() * vc3Helps
	var fltTo: float = clampf(atan2(-vc3Them.x, -vc3Them.z), -0.9, 0.9)
	var fltWork: float = sin(_fltClock * 5.5)
	var objOut: PersonPose = PersonPose.new()
	objOut.qtnChest = PersonPose.turned(-0.62 + fltWork * 0.025, fltTo * 0.6 - 0.2)
	objOut.qtnHead = PersonPose.turned(-0.75, fltTo * 0.7)
	objOut.vc3Rifle = objOut.qtnChest * Vector3(0.2, -0.36, -0.08)
	objOut.qtnRifle = PersonPose.turned(-0.35, 0.15, -0.5)
	objOut.pckHolds[0] = 0.0
	objOut.pckHand[0] = Vector3(0.12, -0.72 + fltWork * 0.03, -0.55).rotated(Vector3.UP, fltTo * 0.6)
	objOut.pckPoint[0] = Vector3(0.1, -0.5, -1.0).normalized()
	objOut.pckPalm[0] = Vector3(0.0, -1.0, 0.5).normalized()
	objOut.pckCurl[0] = Vector2(0.15, 0.15)
	objPose.mix_top(objOut, fltHelping)


## The left arm gives the signal, while the right one keeps the rifle low.
func _sign(objPose: PersonPose, _trnNow: Transform3D) -> void:
	if enmSign == Sign.NONE and _objSigned != null: # Broken off: from where the hand is, back to the rifle.
		objPose.mix_top(_objSigned, fltSigning)
		return
	var objOut: PersonPose = PersonPose.new()
	var qtnChest: Quaternion = objPose.qtnChest
	var fltT: float = fltSignFor
	objOut.qtnChest = qtnChest
	objOut.qtnHead = PersonPose.turned(-0.04 + _vc2Look.y, _vc2Look.x)
	objOut.pckHolds[0] = 0.0
	objOut.vc3Rifle = qtnChest * Vector3(0.19, -0.34, -0.2)
	objOut.qtnRifle = qtnChest * PersonPose.turned(-0.55, 0.3)
	var vc3Hand: Vector3 = Vector3.ZERO
	var vc3Point: Vector3 = Vector3.UP
	var vc3Palm: Vector3 = Vector3.FORWARD
	var vc3Elbow: Vector3 = Vector3(-1.0, -0.6, 0.1)
	var vc2Curl: Vector2 = Vector2(0.05, 0.05)
	match enmSign:
		Sign.HOLD: # A fist, up beside the head, and still.
			vc3Hand = Vector3(-0.34, 0.42, -0.24)
			vc2Curl = Vector2.ONE
		Sign.FOLLOW: # The open hand up, and forward, twice.
			var fltWave: float = 0.5 - 0.5 * cos(maxf(fltT - 0.25, 0.0) * TAU / 0.65)
			vc3Hand = Vector3(-0.3, 0.55, 0.05).slerp(Vector3(-0.12, 0.22, -0.88), fltWave)
			vc3Point = Vector3(0.0, 1.0, 0.15).slerp(Vector3(0.0, 0.25, -1.0), fltWave)
			vc3Palm = Vector3(0.2, 0.0, -1.0).slerp(Vector3(0.0, -1.0, -0.2), fltWave)
		Sign.COVER: # Two fingers to the eyes, then out to where they will watch.
			var fltOut: float = smoothstep(0.75, 1.05, fltT)
			vc3Hand = Vector3(0.16, 0.24, -0.4).lerp(Vector3(-0.15, 0.12, -0.93), fltOut)
			vc3Point = Vector3(0.55, 0.55, 0.6).normalized().slerp(Vector3(-0.05, 0.05, -1.0).normalized(), fltOut)
			vc3Palm = Vector3(0.3, -0.6, 0.6).normalized().slerp(Vector3(0.0, -1.0, 0.0), fltOut)
			vc2Curl = Vector2(0.0, 0.75)
		Sign.CLOSE: # The arm out to the side, and in to the shoulder, twice.
			var fltIn: float = 0.5 - 0.5 * cos(maxf(fltT - 0.25, 0.0) * TAU / 0.65)
			vc3Hand = Vector3(-0.9, 0.22, -0.2).slerp(Vector3(-0.2, 0.3, -0.35), fltIn)
			vc3Point = Vector3(-1.0, 0.3, -0.1).normalized().slerp(Vector3(0.5, 0.85, 0.1).normalized(), fltIn)
			vc3Palm = Vector3(0.1, 0.3, 1.0).normalized().slerp(Vector3(0.6, -0.4, 0.6).normalized(), fltIn)
		Sign.ATTACK: # The flat hand chops forward.
			var fltChop: float = smoothstep(0.35, 0.6, fltT)
			vc3Hand = Vector3(-0.25, 0.6, 0.0).slerp(Vector3(-0.05, 0.05, -0.97), fltChop)
			vc3Point = Vector3(0.0, 1.0, 0.05).normalized().slerp(Vector3(0.0, 0.0, -1.0), fltChop)
			vc3Palm = Vector3.RIGHT
		Sign.FALL_BACK: # The hand over the shoulder and back, twice.
			var fltBack: float = 0.5 - 0.5 * cos(maxf(fltT - 0.25, 0.0) * TAU / 0.7)
			vc3Hand = Vector3(-0.2, 0.25, -0.62).slerp(Vector3(-0.3, 0.45, 0.12), fltBack)
			vc3Point = Vector3(0.0, 0.8, -0.6).normalized().slerp(Vector3(0.0, 0.5, 0.85).normalized(), fltBack)
			vc3Palm = Vector3(0.0, 0.6, 0.8).normalized().slerp(Vector3(0.0, -0.85, 0.5).normalized(), fltBack)
		Sign.MOVE: # A finger pointing there, pushed forward twice.
			var fltPush: float = 0.5 - 0.5 * cos(maxf(fltT - 0.25, 0.0) * TAU / 0.65)
			vc3Hand = Vector3(-0.2, 0.2, -0.62).lerp(Vector3(-0.1, 0.12, -0.94), fltPush)
			vc3Point = Vector3(0.0, 0.25, -1.0).lerp(Vector3(0.0, -0.05, -1.0), fltPush)
			vc3Palm = Vector3(0.0, -1.0, 0.0)
			vc2Curl = Vector2(0.0, 0.75)
		Sign.CAST: # No signal: a spell. The open palm pushed out in front.
			vc3Hand = Vector3(-0.2, 0.05, -0.5).lerp(Vector3(-0.1, 0.1, -0.9), smoothstep(0.1, 0.3, fltT))
			vc3Point = Vector3(0.0, 0.9, -0.35)
			vc3Palm = Vector3(0.05, -0.3, -1.0)
			vc2Curl = Vector2(0.1, 0.15)
	var qtnYaw: Quaternion = Quaternion(Vector3.UP, qtnChest.get_euler().y)
	objOut.pckHand[0] = qtnYaw * vc3Hand
	objOut.pckPoint[0] = qtnYaw * vc3Point.normalized()
	objOut.pckPalm[0] = qtnYaw * vc3Palm.normalized()
	objOut.pckElbow[0] = qtnYaw * vc3Elbow
	objOut.pckCurl[0] = vc2Curl
	if _objSignBefore != null:
		var objNew: PersonPose = objOut
		objOut = PersonPose.new()
		objOut.mix_top(_objSignBefore, 1.0)
		objOut.mix_top(objNew, smoothstep(0.0, 0.3, fltSignFor))
	_objSigned = objOut
	objPose.mix_top(objOut, fltSigning)


## What a hit does to them.
func _shake(objPose: PersonPose) -> void:
	var vc2By: Vector2 = _vc2Flinch.limit_length(0.5)
	if vc2By.length() < 0.001:
		return
	var qtnBy: Quaternion = PersonPose.turned(vc2By.x, 0.0, vc2By.y)
	objPose.qtnChest = qtnBy * objPose.qtnChest
	objPose.qtnHead = qtnBy * qtnBy * objPose.qtnHead
	objPose.vc3Rifle = qtnBy * objPose.vc3Rifle
	objPose.qtnRifle = qtnBy * objPose.qtnRifle


## Falling, lying, propped up while somebody helps, and getting up again: a few moments of it, each eased into before the last is over.
func _lie(objPose: PersonPose) -> void:
	var fltT: float = fltFell / FLT_FALL_SECONDS if fltFell >= 0.0 else 1.0
	var fltUp: float = clampf(fltRises / FLT_RISE_SECONDS, 0.0, 1.0) if fltRises >= 0.0 else 0.0
	if fltUp <= 0.0 or fltT < 1.0:
		objPose.mix(_buckled(), smoothstep(0.0, 0.34, fltT))
	else:
		objPose.mix(_buckled(), 1.0 - smoothstep(0.55, 1.0, fltUp))
	objPose.mix(_seated_down(), smoothstep(0.2, 0.6, fltT) * (1.0 - smoothstep(0.3, 0.75, fltUp)))
	var fltFlat: float = smoothstep(0.42, 0.95, fltT)
	fltFlat *= 1.0 - fltPropped * 0.6
	objPose.mix(_flat(), fltFlat * (1.0 - smoothstep(0.0, 0.45, fltUp)))


## The knees give way.
func _buckled() -> PersonPose:
	var objOut: PersonPose = PersonPose.new()
	var bolBack: bool = fltFallsBack > 0.0
	objOut.vc3Hips = Vector3(0.0, 0.58, 0.16) if bolBack else Vector3(0.0, 0.5, -0.12)
	objOut.qtnPelvis = PersonPose.turned(0.3 if bolBack else -0.15, 0.1)
	objOut.qtnChest = PersonPose.turned(-0.25 if bolBack else -0.5, 0.2, 0.1)
	objOut.qtnHead = PersonPose.turned(-0.55 if bolBack else -0.8, 0.3, 0.15)
	objOut.vc3Rifle = Vector3(0.22, -0.42, -0.2)
	objOut.qtnRifle = PersonPose.turned(-0.7, 0.4)
	objOut.pckHolds[0] = 0.2
	objOut.pckHand[0] = Vector3(0.1, -0.55, -0.35)
	objOut.pckPoint[0] = Vector3(0.8, -0.3, -0.5).normalized()
	objOut.pckPalm[0] = Vector3(0.4, 0.0, 0.9).normalized()
	objOut.pckFoot = PackedVector3Array([Vector3(-0.14, 0.0, -0.14), Vector3(0.14, 0.0, 0.02)]) if bolBack else PackedVector3Array([Vector3(-0.13, 0.0, 0.16), Vector3(0.13, 0.0, 0.3)])
	objOut.pckFootTurn = PackedVector2Array([Vector2(0.2, 0.2), Vector2(-0.2, 0.3)]) if bolBack else PackedVector2Array([Vector2(0.1, 0.8), Vector2(-0.1, 1.0)])
	return objOut


## On the ground, not yet flat: sitting back, or on hands and knees.
func _seated_down() -> PersonPose:
	var objOut: PersonPose = PersonPose.new()
	var bolBack: bool = fltFallsBack > 0.0
	objOut.vc3Hips = Vector3(0.02, 0.14, 0.42) if bolBack else Vector3(0.0, 0.42, -0.08)
	objOut.qtnPelvis = PersonPose.turned(0.55 if bolBack else -0.7)
	objOut.qtnChest = PersonPose.turned(0.35 if bolBack else -1.15, 0.12)
	objOut.qtnHead = PersonPose.turned(-0.1 if bolBack else -0.8, 0.1)
	objOut.vc3Rifle = Vector3(0.4, -0.42, -0.08)
	objOut.qtnRifle = PersonPose.turned(-0.05, 0.3, -1.2)
	objOut.pckHolds[0] = 0.0
	objOut.pckHand[0] = Vector3(-0.3, -0.75, 0.42) if bolBack else Vector3(-0.1, -0.85, -0.4)
	objOut.pckPoint[0] = Vector3(-0.4, -0.3, 0.8).normalized() if bolBack else Vector3(0.0, -0.3, -1.0).normalized()
	objOut.pckPalm[0] = Vector3(0.0, -1.0, -0.3).normalized()
	objOut.pckElbow[0] = Vector3(-0.8, -0.1, 0.6)
	if bolBack:
		objOut.pckFoot = PackedVector3Array([Vector3(-0.16, 0.0, -0.24), Vector3(0.17, 0.0, -0.36)])
		objOut.pckKnee = PackedVector3Array([Vector3(-0.15, 1.0, -0.6), Vector3(0.2, 1.0, -0.6)])
	else:
		objOut.pckFoot = PackedVector3Array([Vector3(-0.12, 0.02, 0.36), Vector3(0.13, 0.02, 0.38)])
		objOut.pckFootTurn = PackedVector2Array([Vector2(0.1, 1.4), Vector2(-0.1, 1.4)])
	return objOut


## Lying: on the back, a hand on the wound and one knee up; or on the face.
func _flat() -> PersonPose:
	var objOut: PersonPose = PersonPose.new()
	var bolBack: bool = fltFallsBack > 0.0
	var fltBreath: float = sin(_fltClock * 2.6) * 0.012 if bolOnBack else 0.0
	objOut.pckHolds = PackedFloat32Array([0.0, 0.0])
	objOut.pckCurl = PackedVector2Array([Vector2(0.2, 0.3), Vector2(0.3, 0.4)])
	if bolBack:
		objOut.vc3Hips = Vector3(0.03, 0.12, 0.44)
		objOut.qtnPelvis = PersonPose.turned(1.53, 0.0, 0.05)
		objOut.qtnChest = PersonPose.turned(1.5 + fltBreath, 0.0, -0.06)
		objOut.qtnHead = PersonPose.turned(1.3, 0.0, 0.0) * PersonPose.turned(0.0, 0.45)
		objOut.pckFoot = PackedVector3Array([Vector3(-0.2, 0.0, -0.05), Vector3(0.2, 0.05, -0.42)])
		objOut.pckFootTurn = PackedVector2Array([Vector2(0.15, 0.0), Vector2(-0.7, -0.9)])
		objOut.pckKnee = PackedVector3Array([Vector3(-0.25, 1.0, -0.2), Vector3(0.5, 1.0, 0.0)])
		objOut.pckHand = PackedVector3Array([Vector3(0.22, 0.24, -0.55), Vector3(0.75, -0.14, -0.42)])
		objOut.pckPoint = PackedVector3Array([Vector3(0.85, 0.1, -0.4).normalized(), Vector3(0.7, -0.1, -0.7).normalized()])
		objOut.pckPalm = PackedVector3Array([Vector3(0.1, -1.0, 0.0).normalized(), Vector3(0.0, 1.0, 0.1).normalized()])
		objOut.pckElbow = PackedVector3Array([Vector3(-1.0, -0.2, 0.0), Vector3(0.6, -0.4, 0.8)])
		objOut.vc3Rifle = Vector3(0.62, -0.08, -0.35)
	else:
		objOut.vc3Hips = Vector3(-0.02, 0.12, -0.36)
		objOut.qtnPelvis = PersonPose.turned(-1.52, 0.0, 0.08)
		objOut.qtnChest = PersonPose.turned(-1.5, 0.0, -0.08)
		objOut.qtnHead = PersonPose.turned(-1.45, 0.0, 0.0) * PersonPose.turned(0.0, 0.9)
		objOut.pckFoot = PackedVector3Array([Vector3(-0.2, 0.0, 0.62), Vector3(0.2, 0.0, 0.56)])
		objOut.pckFootTurn = PackedVector2Array([Vector2(0.5, 1.5), Vector2(-0.6, 1.5)])
		objOut.pckKnee = PackedVector3Array([Vector3(-1.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0)])
		objOut.pckHand = PackedVector3Array([Vector3(-0.5, -0.1, -0.5), Vector3(0.6, -0.1, 0.3)])
		objOut.pckPoint = PackedVector3Array([Vector3(0.2, 0.0, -1.0).normalized(), Vector3(0.5, 0.0, 0.8).normalized()])
		objOut.pckPalm = PackedVector3Array([Vector3(0.0, -1.0, 0.0), Vector3(0.0, 1.0, 0.0)])
		objOut.pckElbow = PackedVector3Array([Vector3(-1.0, 0.0, 0.3), Vector3(1.0, 0.1, 0.0)])
		objOut.vc3Rifle = Vector3(0.55, -0.08, -0.1)
	objOut.qtnRifle = PersonPose.turned(0.0, 0.35, -1.5)
	_tilt(objOut)
	return objOut


## Everything of a lying pose along the ground they lie on.
func _tilt(objPose: PersonPose) -> void:
	if qtnLies.is_equal_approx(Quaternion.IDENTITY):
		return
	objPose.vc3Hips = qtnLies * objPose.vc3Hips
	objPose.vc3Hips.y += 0.03
	objPose.qtnPelvis = qtnLies * objPose.qtnPelvis
	objPose.qtnChest = qtnLies * objPose.qtnChest
	objPose.qtnHead = qtnLies * objPose.qtnHead
	objPose.vc3Rifle = qtnLies * objPose.vc3Rifle
	objPose.qtnRifle = qtnLies * objPose.qtnRifle
	for intI: int in range(2):
		objPose.pckFoot[intI] = qtnLies * objPose.pckFoot[intI]
		objPose.pckHand[intI] = qtnLies * objPose.pckHand[intI]


# ---------------------------------------------------------------- on to the bones

func _apply(objPose: PersonPose) -> void:
	objBones.place_hips(objPose.vc3Hips, Basis(objPose.qtnPelvis))
	objBones.bend_back(objPose.qtnPelvis, objPose.qtnChest)
	objBones.turn(HumanBones.Bone.NECK, Basis(objPose.qtnChest.slerp(objPose.qtnHead, 0.5)))
	objBones.turn(HumanBones.Bone.HEAD, Basis(objPose.qtnHead))
	for intI: int in range(2):
		_apply_leg(objPose, intI)
	# The rifle, then the hands on it. (The upper arms are turned once first, to know where the shoulders are.)
	objBones.turn(HumanBones.Bone.L_ARM, Basis(objPose.qtnChest))
	objBones.turn(HumanBones.Bone.R_ARM, Basis(objPose.qtnChest))
	var vc3Middle: Vector3 = (objBones.at(HumanBones.Bone.L_ARM) + objBones.at(HumanBones.Bone.R_ARM)) * 0.5
	var trnRifle: Transform3D = Transform3D(Basis(objPose.qtnRifle), vc3Middle + objPose.vc3Rifle)
	if nodRifle != null:
		nodRifle.transform = trnRifle
	_apply_arm(objPose, 1, trnRifle, objBones.wrist(objHold.objGrip), objHold.objGrip, Vector2.ZERO)
	vc3ForeNow = objBones.wrist(objHold.objFore) + Vector3(0.0, 0.0, objPose.fltForeBack if objHold.bolSlides else 0.0)
	_apply_arm(objPose, 0, trnRifle, vc3ForeNow, objHold.objFore, _reload_hand())


func _apply_leg(objPose: PersonPose, intI: int) -> void:
	var fltPitch: float = objPose.pckFootTurn[intI].y
	var basFlat: Basis = Basis(Vector3.UP, objPose.pckFootTurn[intI].x)
	var basFoot: Basis = basFlat * Basis(Vector3.RIGHT, -fltPitch)
	# It turns about the ball when the heel is up, and about the heel when the toes are.
	var vc3Pivot: Vector3 = Vector3(0.0, 0.0, -objBones.fltBall if fltPitch > 0.0 else 0.06)
	var vc3Ankle: Vector3 = objPose.pckFoot[intI] + basFlat * vc3Pivot + basFoot * (Vector3(0.0, objBones.fltAnkle, 0.0) - vc3Pivot)
	var intSide: int = intI * HumanBones.INT_RIGHT
	objBones.reach(HumanBones.Bone.L_THIGH + intSide, vc3Ankle, objPose.pckKnee[intI], true)
	objBones.turn(HumanBones.Bone.L_FOOT + intSide, basFoot)
	objBones.turn(HumanBones.Bone.L_TOES + intSide, basFlat * Basis(Vector3.RIGHT, -minf(fltPitch, 0.0) - maxf(fltPitch - 1.1, 0.0) * 2.0))


## vc3On: the wrist on the rifle; objGrasp: how it holds on there. vc2Reload: _reload_hand().
func _apply_arm(objPose: PersonPose, intI: int, trnRifle: Transform3D, vc3On: Vector3, objGrasp: HumanBones.Grasp, vc2Reload: Vector2) -> void:
	var intSide: int = intI * HumanBones.INT_RIGHT
	var fltHolds: float = maxf(objPose.pckHolds[intI], vc2Reload.x)
	var vc3Shoulder: Vector3 = objBones.at(HumanBones.Bone.L_ARM + intSide)
	var vc3Free: Vector3 = vc3Shoulder + objPose.pckHand[intI] * objBones.fltArm
	var vc3Held: Vector3 = trnRifle * vc3On
	var vc3Fingers: Vector3 = trnRifle.basis * objGrasp.vc3Along
	var vc3Faces: Vector3 = trnRifle.basis * objGrasp.vc3Faces
	if vc2Reload.x > 0.0:
		var vc3Belt: Vector3 = vc3Shoulder + objPose.qtnChest * Vector3(0.0, -0.44, -0.1)
		vc3Held = vc3Held.lerp((trnRifle * objBones.wrist(objHold.objMagazine)).lerp(vc3Belt, vc2Reload.y), vc2Reload.x)
		vc3Fingers = PersonPose.between(vc3Fingers, PersonPose.between(trnRifle.basis * objHold.objMagazine.vc3Along, Vector3(0.2, -0.9, 0.2).normalized(), vc2Reload.y), vc2Reload.x)
		vc3Faces = PersonPose.between(vc3Faces, PersonPose.between(trnRifle.basis * objHold.objMagazine.vc3Faces, Vector3(1.0, 0.0, 0.1).normalized(), vc2Reload.y), vc2Reload.x)
	var vc3To: Vector3 = vc3Free.lerp(vc3Held, fltHolds)
	objBones.reach(HumanBones.Bone.L_ARM + intSide, vc3To, objPose.qtnChest * objPose.pckElbow[intI], false)
	objBones.point_hand(intI, PersonPose.between(objPose.pckPoint[intI], vc3Fingers, fltHolds), PersonPose.between(objPose.pckPalm[intI], vc3Faces, fltHolds))
	objBones.close_hand(intI, objPose.pckCurl[intI].lerp(objGrasp.vc2Curl, fltHolds))
	if intI == 0 and nodMagazine != null:
		# Out of the rifle it goes with the hand, down to the belt, where another one comes from.
		var bolOut: bool = vc2Reload.y > 0.02
		var vc3Mag: Vector3 = objBones.at(HumanBones.Bone.L_HAND) + trnRifle.basis * (_trnMagazine.origin - objBones.wrist(objHold.objMagazine))
		nodMagazine.transform = Transform3D(_trnMagazine.basis, trnRifle.affine_inverse() * vc3Mag) if bolOut else _trnMagazine
		nodMagazine.visible = vc2Reload.y < 0.85


# ---------------------------------------------------------------- the ground

## How high the ground is there, in their own space: 0 where none is found.
func _ground(vc3At: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	var trnHere: Transform3D = get_global_transform_interpolated()
	var vc3Spot: Vector3 = trnHere * Vector3(vc3At.x, 0.0, vc3At.z)
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3Spot + Vector3.UP * PersonSteps.FLT_GROUND, vc3Spot - Vector3.UP * PersonSteps.FLT_GROUND, intGroundMask)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	return (dicHit["position"] as Vector3).y - vc3Spot.y if not dicHit.is_empty() else 0.0


## How much room there is behind them (1) or in front (-1), up to 2 m.
func _room(fltWay: float) -> float:
	var vc3From: Vector3 = global_position + Vector3.UP * 0.4
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3From + global_basis.z * 2.0 * fltWay, intGroundMask))
	return vc3From.distance_to(dicHit["position"] as Vector3) if not dicHit.is_empty() else 2.0
