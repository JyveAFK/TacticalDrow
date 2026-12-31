class_name PersonPose
extends RefCounted
## How a person holds themselves at one moment: where the hips are, how the parts are turned, what the hands and feet do. PersonAnimator makes a few of
## these a frame, mixes them, and turns the bones to match. In the person's own space: metres, facing -z, right is +x, turns from standing straight.
## Of what there are two, the left one comes first.

## The middle between the hip joints. y is metres over the ground.
var vc3Hips: Vector3 = Vector3(0.0, 0.95, 0.0)
var qtnPelvis: Quaternion = Quaternion.IDENTITY
var qtnChest: Quaternion = Quaternion.IDENTITY
var qtnHead: Quaternion = Quaternion.IDENTITY
## The rifle's grip from the middle between the shoulders, and how the rifle is turned.
var vc3Rifle: Vector3 = Vector3(0.12, -0.3, -0.24)
var qtnRifle: Quaternion = Quaternion.IDENTITY
## How much further back along the rifle than usual the left hand holds it, metres.
var fltForeBack: float = 0.0
## 1: the hand holds the rifle; 0: it is where vc3Hand says.
var pckHolds: PackedFloat32Array = PackedFloat32Array([1.0, 1.0])
## A free hand: the wrist from its shoulder in arm lengths, which way the fingers point and the palm faces, and how far it is closed (first finger, others).
var pckHand: PackedVector3Array = PackedVector3Array([Vector3(-0.15, -0.9, -0.1), Vector3(0.15, -0.9, -0.1)])
var pckPoint: PackedVector3Array = PackedVector3Array([Vector3(0.0, -1.0, -0.1), Vector3(0.0, -1.0, -0.1)])
var pckPalm: PackedVector3Array = PackedVector3Array([Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0)])
var pckCurl: PackedVector2Array = PackedVector2Array([Vector2(0.25, 0.3), Vector2(0.25, 0.3)])
## The side the elbows and knees are on.
var pckElbow: PackedVector3Array = PackedVector3Array([Vector3(-0.6, -1.0, 0.25), Vector3(0.7, -1.0, 0.3)])
var pckKnee: PackedVector3Array = PackedVector3Array([Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, -1.0)])
## The ground under the ankles, which way the feet point (radians, + left), and how far the heel is up (or, below 0, the toes).
var pckFoot: PackedVector3Array = PackedVector3Array([Vector3(-0.1, 0.0, 0.0), Vector3(0.1, 0.0, 0.0)])
var pckFootTurn: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


## This much (0 to 1) of the way to another one. Changes this one.
func mix(objTo: PersonPose, fltShare: float) -> void:
	if fltShare <= 0.001:
		return
	vc3Hips = vc3Hips.lerp(objTo.vc3Hips, fltShare)
	qtnPelvis = qtnPelvis.slerp(objTo.qtnPelvis, fltShare)
	mix_top(objTo, fltShare)
	for intI: int in range(2):
		pckKnee[intI] = pckKnee[intI].lerp(objTo.pckKnee[intI], fltShare)
		pckFoot[intI] = pckFoot[intI].lerp(objTo.pckFoot[intI], fltShare)
		pckFootTurn[intI] = pckFootTurn[intI].lerp(objTo.pckFootTurn[intI], fltShare)


## The same, for all above the hips.
func mix_top(objTo: PersonPose, fltShare: float) -> void:
	if fltShare <= 0.001:
		return
	qtnChest = qtnChest.slerp(objTo.qtnChest, fltShare)
	qtnHead = qtnHead.slerp(objTo.qtnHead, fltShare)
	mix_arms(objTo, fltShare)


## The same, for the rifle and the arms.
func mix_arms(objTo: PersonPose, fltShare: float) -> void:
	if fltShare <= 0.001:
		return
	vc3Rifle = vc3Rifle.lerp(objTo.vc3Rifle, fltShare)
	qtnRifle = qtnRifle.slerp(objTo.qtnRifle, fltShare)
	fltForeBack = lerpf(fltForeBack, objTo.fltForeBack, fltShare)
	for intI: int in range(2):
		pckHolds[intI] = lerpf(pckHolds[intI], objTo.pckHolds[intI], fltShare)
		pckHand[intI] = pckHand[intI].lerp(objTo.pckHand[intI], fltShare)
		pckPoint[intI] = between(pckPoint[intI], objTo.pckPoint[intI], fltShare)
		pckPalm[intI] = between(pckPalm[intI], objTo.pckPalm[intI], fltShare)
		pckCurl[intI] = pckCurl[intI].lerp(objTo.pckCurl[intI], fltShare)
		pckElbow[intI] = pckElbow[intI].lerp(objTo.pckElbow[intI], fltShare)


## A direction this much of the way from one to another. (Vector3.slerp() complains when they are nearly the same.)
static func between(vc3From: Vector3, vc3To: Vector3, fltShare: float) -> Vector3:
	var vc3Out: Vector3 = vc3From.lerp(vc3To, fltShare)
	return vc3Out.normalized() if vc3Out.length_squared() > 1e-4 else vc3To


## A turn: leaning back (+) or forward, to the left (+) or right, and tipping over to the left (+) or right, radians.
static func turned(fltBack: float, fltLeft: float = 0.0, fltTip: float = 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(fltBack, fltLeft, fltTip))
