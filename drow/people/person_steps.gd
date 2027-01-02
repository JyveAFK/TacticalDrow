class_name PersonSteps
extends RefCounted
## Where a person's feet are. A foot on the ground stays on its spot in the world until it is lifted, so feet don't slide, whatever way and however
## fast the person goes; the next step lands where the body will be. Standing still, a foot is only moved when the body has turned or shifted away from it.
##
## PersonAnimator calls tick() each frame. Positions are in the person's own space.

## A foot is put right when it is further off than this, metres, or turned further, radians; and the second once they have stood for a while.
const FLT_OFF: float = 0.15
const FLT_OFF_LONG: float = 0.06
const FLT_TWIST: float = 0.6
const FLT_SETTLED: float = 0.5
## Such a step takes this long, seconds.
const FLT_STEP: float = 0.3
## Slower than this is standing, metres a second.
const FLT_STILL: float = 0.25
## How far up and down the ground is looked for, metres.
const FLT_GROUND: float = 0.5
## With fltGrace at 1: how far the heel is still up as the ball of the foot touches the ground, radians; how far a foot swings out round the other one,
## metres; and the seconds of FLT_STEP.
const FLT_BALL_FIRST: float = 0.38
const FLT_ROUND_BY: float = 0.055
const FLT_STEP_SOFT: float = 0.42
## Getting going, the first steps are shorter by this share, for so many seconds, so that no foot is left behind.
const FLT_FIRST_SHORTER: float = 0.45
const FLT_FIRST: float = 0.7


class Foot:
	var vc3At: Vector3 = Vector3.ZERO
	var fltTurn: float = 0.0
	## Heel up (+) or toes up (-), radians.
	var fltPitch: float = 0.0
	var bolSwings: bool = false
	## 0 to 1 through the air, from where, and whether that is a step of walking.
	var fltSwing: float = 0.0
	var vc3From: Vector3 = Vector3.ZERO
	var fltTurnFrom: float = 0.0
	var fltPitchFrom: float = 0.0
	var bolGait: bool = false
	## The ground where it will land.
	var fltGround: float = 0.0


var arrFeet: Array[Foot] = [Foot.new(), Foot.new()]
## 0 to 1 through two steps.
var fltPhase: float = 0.0
## The share of that each foot is on the ground, and how far the two steps go, metres.
var fltDuty: float = 0.6
var fltStride: float = 1.2
var fltStood: float = 0.0
## Seconds since they set off.
var fltWent: float = 0.0
## How lightly they step, from 0: a heel first, and down with a tread, to 1: put down without a sound, on the ball of the foot, and rolled off.
var fltGrace: float = 0.0
## func(vc3At: Vector3) -> float: how high the ground is there, both in the person's space.
var cbGround: Callable = Callable()


## Both feet where they belong, at once.
func reset(arrHomes: Array[Transform3D]) -> void:
	for intI: int in range(2):
		var objFoot: Foot = arrFeet[intI]
		objFoot.vc3At = arrHomes[intI].origin
		objFoot.vc3At.y = _ground(objFoot.vc3At)
		objFoot.fltTurn = arrHomes[intI].basis.get_euler().y
		objFoot.bolSwings = false
		objFoot.fltPitch = 0.0


## trnMoved: from the person's space a moment ago to the same now. arrHomes: where the feet belong under the body, standing. vc3Speed: how the person
## goes, in their own space. fltRun: 0 walking to 1 running. fltShort: steps are this share of their usual length. fltKnee: how far they kneel.
func tick(fltDelta: float, trnMoved: Transform3D, arrHomes: Array[Transform3D], vc3Speed: Vector3, fltRun: float, fltShort: float, fltKnee: float) -> void:
	var fltPace: float = vc3Speed.length()
	var vc3Way: Vector3 = vc3Speed / fltPace if fltPace > 0.01 else Vector3.ZERO
	var bolMoves: bool = fltPace > FLT_STILL
	var fltTurned: float = trnMoved.basis.get_euler().y
	fltDuty = lerpf(lerpf(0.62, 0.5, smoothstep(0.8, 2.6, fltPace)), 0.35, fltRun)
	fltStride = (0.75 + 0.48 * fltPace) * fltShort
	# A little longer forward; shorter back, where a long one would make them dip.
	fltStride *= 1.0 + fltGrace * lerpf(0.05, -0.2, smoothstep(0.3, 0.8, _backwards(arrHomes[0], vc3Way)))
	fltStride *= 1.0 - FLT_FIRST_SHORTER * smoothstep(0.0, 0.7, fltGrace) * (1.0 - smoothstep(0.0, FLT_FIRST, fltWent))
	if bolMoves:
		if fltStood > 0.1: # Off with the foot that is further behind.
			var intBack: int = 0 if (arrFeet[0].vc3At - arrFeet[1].vc3At).dot(vc3Way) < 0.0 else 1
			fltPhase = fltDuty if intBack == 0 else fposmod(fltDuty - 0.5, 1.0)
		fltStood = 0.0
		fltWent += fltDelta
		fltPhase = fposmod(fltPhase + fltPace * fltDelta / fltStride, 1.0)
	else:
		fltStood += fltDelta
		fltWent = 0.0
	for intI: int in range(2):
		var objFoot: Foot = arrFeet[intI]
		var vc3Home: Vector3 = arrHomes[intI].origin
		var fltHomeTurn: float = arrHomes[intI].basis.get_euler().y
		objFoot.vc3At = trnMoved * objFoot.vc3At
		objFoot.vc3From = trnMoved * objFoot.vc3From
		objFoot.fltTurn = wrapf(objFoot.fltTurn + fltTurned, -PI, PI)
		objFoot.fltTurnFrom = wrapf(objFoot.fltTurnFrom + fltTurned, -PI, PI)
		var fltAhead: float = -Vector3(sin(fltHomeTurn), 0.0, cos(fltHomeTurn)).dot(vc3Way) # 1 going forward, -1 back.
		var vc3Land: Vector3 = vc3Home + vc3Way * fltDuty * fltStride * 0.46 * clampf(fltPace, 0.0, 1.0) if bolMoves else vc3Home
		if not objFoot.bolSwings and _is_due(intI, bolMoves, vc3Home, fltHomeTurn):
			objFoot.bolSwings = true
			objFoot.bolGait = bolMoves
			objFoot.fltSwing = 0.0
			objFoot.vc3From = objFoot.vc3At
			objFoot.fltTurnFrom = objFoot.fltTurn
			objFoot.fltPitchFrom = objFoot.fltPitch
			objFoot.fltGround = _ground(vc3Land)
		if objFoot.bolSwings:
			if not objFoot.bolGait: # It was being put right: that is finished first.
				vc3Land = vc3Home
			var fltQuick: float = fltPace / fltStride / (1.0 - fltDuty) if bolMoves and objFoot.bolGait else 1.0 / lerpf(FLT_STEP, FLT_STEP_SOFT, fltGrace)
			var fltBefore: float = objFoot.fltSwing
			objFoot.fltSwing = minf(objFoot.fltSwing + fltDelta * maxf(fltQuick, 1.6), 1.0)
			if fltBefore < 0.6 and objFoot.fltSwing >= 0.6: # Once more, now that it is nearly there.
				objFoot.fltGround = _ground(vc3Land)
			_swing(objFoot, -1.0 if intI == 0 else 1.0, vc3Land, fltHomeTurn, fltAhead, fltRun, fltPace)
		else:
			# On the ground: flat, and the heel comes up as the body leaves it behind.
			var fltBehind: float = (vc3Home - objFoot.vc3At).dot(vc3Way) * fltAhead if bolMoves else 0.0
			# With grace it comes down slowly from the ball, and is up again sooner.
			var fltHeel: float = clampf((fltBehind - lerpf(0.1, 0.05, fltGrace)) * lerpf(2.4, 2.8, fltGrace), 0.0, 0.9)
			objFoot.fltPitch = lerpf(objFoot.fltPitch, fltHeel, 1.0 - exp(-(lerpf(16.0, 11.0, fltGrace) if fltHeel < objFoot.fltPitch else 16.0) * fltDelta))
	# On one knee the right foot stands on its toes.
	arrFeet[1].fltPitch = maxf(arrFeet[1].fltPitch, fltKnee * 1.05)


## 1: straight back, 0: to the side, -1: ahead.
func _backwards(trnHome: Transform3D, vc3Way: Vector3) -> float:
	return trnHome.basis.z.dot(vc3Way)


func _is_due(intI: int, bolMoves: bool, vc3Home: Vector3, fltHomeTurn: float) -> bool:
	var objFoot: Foot = arrFeet[intI]
	if bolMoves:
		var fltThrough: float = (fposmod(fltPhase + 0.5 * float(intI), 1.0) - fltDuty) / (1.0 - fltDuty)
		return fltThrough >= 0.0 and fltThrough < 0.4
	if arrFeet[1 - intI].bolSwings:
		return false
	var fltOff: float = Vector2(vc3Home.x - objFoot.vc3At.x, vc3Home.z - objFoot.vc3At.z).length()
	return fltOff > (FLT_OFF_LONG if fltStood > FLT_SETTLED else FLT_OFF) or absf(angle_difference(objFoot.fltTurn, fltHomeTurn)) > FLT_TWIST


func _swing(objFoot: Foot, fltSide: float, vc3Land: Vector3, fltHomeTurn: float, fltAhead: float, fltRun: float, fltPace: float) -> void:
	var fltS: float = objFoot.fltSwing
	var fltAlong: float = fltS * fltS * (3.0 - 2.0 * fltS)
	var vc3To: Vector3 = Vector3(vc3Land.x, objFoot.fltGround, vc3Land.z)
	objFoot.vc3At = objFoot.vc3From.lerp(vc3To, fltAlong)
	# Up onto a step early, down from one late.
	var bolUp: bool = objFoot.fltGround > objFoot.vc3From.y
	objFoot.vc3At.y = lerpf(objFoot.vc3From.y, objFoot.fltGround, smoothstep(0.0, 0.55, fltS) if bolUp else smoothstep(0.35, 1.0, fltS))
	var fltLift: float = lerpf(lerpf(0.05, 0.09, clampf(fltPace / 2.0, 0.0, 1.0)), 0.3, fltRun * maxf(fltAhead, 0.3))
	var fltArc: float = sin(PI * pow(fltS, 0.85))
	# With grace it is lifted early, and is nearly still when it touches the ground; and goes round the other foot, as they step almost in one line.
	objFoot.vc3At.y += fltLift * lerpf(fltArc, pow(sin(PI * pow(fltS, 0.75)), 2.0), fltGrace)
	if objFoot.bolGait:
		objFoot.vc3At += Basis(Vector3.UP, fltHomeTurn).x * (fltSide * FLT_ROUND_BY * fltGrace * absf(fltAhead) * fltArc)
	objFoot.fltTurn = lerp_angle(objFoot.fltTurnFrom, fltHomeTurn, fltAlong)
	var fltLands: float = -0.32 * fltAhead * (1.0 - 0.7 * fltRun) * clampf(fltPace / 1.5, 0.0, 1.0)
	fltLands = lerpf(fltLands, FLT_BALL_FIRST * clampf(fltPace, 0.35, 1.0), smoothstep(0.0, 0.8, fltGrace))
	var fltTucked: float = lerpf(0.35, 1.0, fltRun) * maxf(fltAhead, 0.0) * clampf(fltPace / 1.5, 0.0, 1.0)
	objFoot.fltPitch = lerpf(lerpf(objFoot.fltPitchFrom, fltTucked, smoothstep(0.0, 0.4, fltS)), fltLands, smoothstep(0.35, 0.95, fltS))
	if fltS >= 1.0:
		objFoot.bolSwings = false
		objFoot.vc3At = vc3To


func _ground(vc3At: Vector3) -> float:
	return cbGround.call(vc3At) if cbGround.is_valid() else 0.0
