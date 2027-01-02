class_name GuardSuppressor
extends CorpGuard
## A guard who holds you and the team up, of two kinds. The mage (violet, a pistol) casts a snare or a slow with the free hand, for mana. The tech one (blue, a box with aerials on the
## back) throws a few cans of sticky foam and has a brain jammer, which slows whoever of you is near, through walls. What it does and costs: HoldSettings. What they put down, and who is hit by it: GuardHolds.
##
## It can all be seen coming and broken: a ring on the floor shows where, for a second or so, and a hit, a stun or a flashbang stops it. A mage's thorns wither when the mage goes down; a stun
## puts the jammer out; and a mage whose magic a necromancer has tapped has only the pistol left.

enum Trick { NONE, SNARE, SLOW, FOAM }

const ARR_KINDS: Array[Kind] = [Kind.MAGE, Kind.TECH]
const FLT_THINKS: float = 0.25
## A snare this often when both would do; otherwise the slow.
const FLT_SNARES: float = 0.6
## So long after something it did it stands out of cover for the next, seconds.
const FLT_STAYS_OUT: float = 0.4
## The jammer is switched on for somebody this much nearer than it reaches.
const FLT_WELL_IN: float = 0.85

var nodHolds: GuardHolds
var resHold: HoldSettings = HoldSettings.shared()
var fltMana: float = 0.0
var intCans: int = 0
## What it is doing now, for how long, and where it will be put.
var enmTrick: Trick = Trick.NONE
var fltTrickFor: float = 0.0
var vc3Spot: Vector3 = Vector3.INF
var fltThinkWait: float = 0.0
## Nothing of it for so long, seconds: one was broken off.
var fltRests: float = 0.0
## The jammer: how long it still whines before it starts, how long it still goes on, and until it can again, seconds.
var fltJamWarm: float = 0.0
var fltJam: float = 0.0
var fltJamWait: float = 0.0
var nodGlow: MeshInstance3D
## The mage's violet, or the box on the other's back.
var nodGear: Node3D
## Its magic is gone: a necromancer took it.
var bolEmpty: bool = false


## A guard of any kind.
static func make(enmWhich: Kind) -> CorpGuard:
	return GuardSuppressor.new() if enmWhich in ARR_KINDS else CorpGuard.new()


func setup_guard(nodNewTower: Tower, intNewLevel: int, nodNewFight: Fight, nodNewNav: NavTiles, enmNewKind: Kind = Kind.MAGE) -> void:
	super(nodNewTower, intNewLevel, nodNewFight, nodNewNav, enmNewKind)
	nodHolds = nodNewFight.nodHolds
	fltMana = resHold.fltMana
	intCans = resHold.intCans
	nodGear = GuardKit.mage(nodPerson, nodPose) if is_mage() else GuardKit.tech(nodPerson, nodPose)
	if nodPerson != null:
		nodPerson.take_gun(resFighter.resRifle.enmLook)
	nodGlow = GuardKit.hand_glow(color_of(Trick.SNARE if is_mage() else Trick.FOAM))
	nodGlow.hide()
	add_child(nodGlow)


func is_mage() -> bool:
	return enmKind == Kind.MAGE


static func color_of(enmWhich: Trick) -> Color:
	match enmWhich:
		Trick.SLOW:
			return Spells.ARR_COLOURS[Spells.Kind.SLOW]
		Trick.FOAM:
			return Spells.ARR_COLOURS[Spells.Kind.FOAM]
	return Spells.ARR_COLOURS[Spells.Kind.SNARE]


func takes(enmWhich: Trick) -> float:
	return resHold.fltThrowTakes if enmWhich == Trick.FOAM else resHold.fltCastTakes


func reach_of(enmWhich: Trick) -> float:
	match enmWhich:
		Trick.SLOW:
			return resHold.fltSlowReach
		Trick.FOAM:
			return resHold.fltFoamReach
	return resHold.fltSnareReach


## How far it is with what it is doing, 0 to 1.
func trick_share() -> float:
	return clampf(fltTrickFor / maxf(takes(enmTrick), 0.1), 0.0, 1.0) if enmTrick != Trick.NONE else 0.0


func is_jamming() -> bool:
	return fltJam > 0.0


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	vc3Spot -= vc3Offset


# ---------------------------------------------------------------- each tick

func _tick(fltDelta: float) -> void:
	if not nodBody.bolDown:
		_mind_magic(fltDelta)
		_mind_jammer(fltDelta)
		if enmTrick != Trick.NONE and (is_hindered() or not bolAlert or nodFoe == null or nodFoe.bolDown):
			_break_off()
	super(fltDelta)
	_show_hand()


func _mind_magic(fltDelta: float) -> void:
	if not is_mage():
		return
	fltMana = minf(fltMana + fltDelta * resHold.fltMana / maxf(resHold.fltRefill, 0.1), resHold.fltMana)
	if not bolEmpty and nodBody.fltMagic <= 0.0:
		bolEmpty = true
		_break_off()
		GuardKit.put_out(nodGear, nodPerson)
	if bolEmpty:
		fltMana = 0.0


func _fight(fltDelta: float) -> void:
	if enmTrick != Trick.NONE:
		_go_on(fltDelta)
		return
	super(fltDelta)
	fltRests = maxf(fltRests - fltDelta, 0.0)
	fltThinkWait -= fltDelta
	if fltThinkWait > 0.0:
		return
	fltThinkWait = FLT_THINKS
	var enmNext: Trick = _choose()
	if enmNext != Trick.NONE:
		_begin(enmNext)


## What it would do to whoever it fights, if it can now.
func _choose() -> Trick:
	if nodHolds == null or not nodHolds.is_free() or fltRests > 0.0 or fltReload > 0.0 or not bolSees or fltSeen < resHold.fltSeenFor or bolFallsBack or nodBody.fltHigh < FLT_LOW_DOWN:
		return Trick.NONE
	var fltFar: float = nodFoe.global_position.distance_to(global_position)
	if fltFar < resHold.vc2Far.x or fltFar > resHold.vc2Far.y or (nodPerson != null and nodPerson.is_signing()):
		return Trick.NONE
	var bolSnared: bool = nodFoe.objHinders.is_on(Hindrance.Kind.SNARE)
	if not is_mage():
		return Trick.FOAM if intCans > 0 and not bolSnared else Trick.NONE
	var bolSlowed: bool = nodFoe.objHinders.is_on(Hindrance.Kind.SLOW)
	if bolEmpty or (bolSnared and bolSlowed):
		return Trick.NONE
	var bolSnares: bool = bolSlowed or (not bolSnared and randf() < FLT_SNARES)
	if fltMana < (resHold.fltSnareCost if bolSnares else resHold.fltSlowCost):
		return Trick.NONE
	return Trick.SNARE if bolSnares else Trick.SLOW


## The hand comes up. Where it goes is settled now: whoever is there has until it goes off to get out.
func _begin(enmNew: Trick) -> void:
	vc3Spot = nodHolds.floor_under(nodFoe)
	if vc3Spot == Vector3.INF:
		return
	enmTrick = enmNew
	fltTrickFor = 0.0
	intBurst = 0
	nodHolds.warn(self, vc3Spot, reach_of(enmNew), color_of(enmNew), takes(enmNew))


## It stands there and does nothing else.
func _go_on(fltDelta: float) -> void:
	var vc3Off: Vector3 = _flat(vc3Spot)
	fltFace = atan2(-vc3Off.x, -vc3Off.z)
	forget_goal()
	bolCrouch = false
	bolAims = false
	fltTurnLeft = maxf(fltTurnLeft, FLT_STAYS_OUT)
	if nodPerson != null and not nodPerson.is_signing(): # The hand goes on.
		nodPerson.signal_with(PersonAnimator.Sign.CAST, vc3Spot)
	fltTrickFor += fltDelta * nodBody.objHinders.wits()
	if fltTrickFor >= takes(enmTrick):
		_let_go()


func _let_go() -> void:
	match enmTrick:
		Trick.SNARE:
			fltMana -= resHold.fltSnareCost
		Trick.SLOW:
			fltMana -= resHold.fltSlowCost
		Trick.FOAM:
			intCans -= 1
	var enmDone: Trick = enmTrick
	enmTrick = Trick.NONE
	nodHolds.put_down(self, enmDone, _hand(), vc3Spot)


func _break_off() -> void:
	if enmTrick == Trick.NONE:
		return
	enmTrick = Trick.NONE
	fltRests = resHold.fltBroken
	nodHolds.broken(self)


func _shoot(fltDelta: float) -> void:
	if enmTrick == Trick.NONE:
		super(fltDelta)


func _on_hurt(objHit: ShotHit) -> void:
	super(objHit)
	if not objHit.bolSickness:
		_break_off()


func stun(fltFor: float) -> void:
	super(fltFor)
	if fltStun > 0.0:
		_break_off()
		_jammer_off()


func _on_downed(objHit: ShotHit) -> void:
	super(objHit)
	_break_off()
	_jammer_off()
	nodGlow.hide()
	if nodHolds != null:
		nodHolds.gone(self)


func give_body() -> Node3D:
	GuardKit.put_out(nodGear, nodPerson)
	return super()


# ---------------------------------------------------------------- the jammer

func _mind_jammer(fltDelta: float) -> void:
	if is_mage() or nodHolds == null:
		return
	fltJamWait = maxf(fltJamWait - fltDelta, 0.0)
	if fltJam > 0.0:
		var fltWas: float = fltJam
		fltJam = maxf(fltJam - fltDelta, 0.0)
		nodHolds.jam(self, ceili(fltWas) != ceili(fltJam))
		return
	if fltJamWarm > 0.0:
		fltJamWarm -= fltDelta
		if fltJamWarm <= 0.0:
			fltJamWarm = 0.0
			fltJam = resHold.fltJamLasts
			fltJamWait = resHold.fltJamCools
			nodHolds.jam(self, true)
		return
	if fltJamWait <= 0.0 and bolAlert and fltStun <= 0.0 and nodFoe != null and _seen_ago() < 2.0 and nodHolds.is_round(nodFoe, global_position, resHold.fltJamReach * FLT_WELL_IN):
		fltJamWarm = resHold.fltJamWarms
		nodHolds.whine(self)


func _jammer_off() -> void:
	if fltJam > 0.0 or fltJamWarm > 0.0:
		fltJamWait = resHold.fltJamCools
	fltJam = 0.0
	fltJamWarm = 0.0


# ---------------------------------------------------------------- what you see of it

## Its free hand, held out.
func _hand() -> Vector3:
	return global_position + Vector3.UP * 1.45 + global_basis * Vector3(-0.22, 0.0, -0.5)


func _show_hand() -> void:
	nodGlow.visible = enmTrick != Trick.NONE
	if nodGlow.visible:
		nodGlow.global_position = _hand()
		nodGlow.scale = Vector3.ONE * lerpf(0.3, 1.0, trick_share())
		(nodGlow.material_override as StandardMaterial3D).albedo_color = color_of(enmTrick) * 2.5
