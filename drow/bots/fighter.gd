class_name Fighter
extends Bot
## A Bot with a rifle: notices the other side, takes cover from them, steps out or stands up to fire a burst, ducks when bullets come close, and
## moves on after a while. The numbers are in FighterSettings. What it does when there is nobody to fight is up to _idle() (CorpGuard, TeamMate).

const FLT_LOOK_EVERY: float = 0.16
## It fires when it looks this nearly the right way, radians.
const FLT_FACING: float = 0.22
## Faster than this somebody runs, and walks, as far as others hear it, metres a second. Lower than FLT_LOW_DOWN they are crouched, metres.
const FLT_RUNS: float = 3.2
const FLT_WALKS: float = 1.0
const FLT_LOW_DOWN: float = 1.5
## How far to either side of its door it can shoot, radians.
const FLT_SEAT_ARC: float = 1.2
## Added to how far off its shots go when it only knows where they were, degrees.
const FLT_BLINDLY: float = 2.0
const FLT_CROUCH_SECONDS: float = 0.22
## In tear gas it looks this far for clean air, metres, and again after so long, seconds; it is hurt and coughs this often.
const VC2_AIR: Vector2 = Vector2(4.0, 11.0)
const FLT_AIR_AGAIN: float = 0.9
const FLT_COUGHS: float = 0.7
## Stunned again soon after, it is for this share of the time; until it has had its wits about it for so long, seconds.
const FLT_STUN_AGAIN: float = 0.35
const FLT_STUN_WEARS_OFF: float = 6.0
## It twitches this often, seconds.
const FLT_TWITCHES: float = 0.22
## With a disease it loses health this often, seconds.
const FLT_SICKENS: float = 1.0
const COL_FLASH: Color = Color(1.0, 0.8, 0.6)

var resFighter: FighterSettings
var nodBody: HitBody
var nodCombat: Combat
## The animated person, or null with FighterSettings.bolBoxes: then nodPose is the part of the boxes that bends and falls over.
var nodPerson: PersonAnimator
var nodPose: Node3D
## The body armour it wears, or null.
var nodPlates: Node3D
## How fast it goes with what it wears, as a share of the usual.
var fltCarry: float = 1.0
var intBulletMask: int = 0
## Knows there is a fight: looks for them, and shoots.
var bolAlert: bool = false
## Whom it fights, whether it sees them now, and for how long it has.
var nodFoe: HitBody
var bolSees: bool = false
var fltSeen: float = 0.0
var fltNotice: float = 0.0
var fltLookWait: float = 0.0
## Bullets close by: 0 calm, 1 keeps its head down.
var fltPressed: float = 0.0
## Blinded by a flashbang for this much longer, seconds. Tear gas: how bad it is, 0 to 1, whether it is in it now, and whether it is on its way out of it.
var fltBlind: float = 0.0
var fltChoke: float = 0.0
## Caught a disease: it goes on hurting for this much longer, seconds, and hurts again after so long.
var fltSick: float = 0.0
var fltSickWait: float = 0.0
## Struck by the arc gun or a shockwave: it can't do anything for this much longer, seconds; and how long ago that last ended.
var fltStun: float = 0.0
var fltSinceStun: float = 100.0
## Who blinked away from it, and for how much longer it doesn't see them, seconds; and whether that is how it lost them.
var nodFooledBy: HitBody
var fltFooled: float = 0.0
var bolWasFooled: bool = false
var bolInGas: bool = false
var bolChokes: bool = false
var fltAirWait: float = 0.0
var fltCoughWait: float = 0.0
var objCover: Fight.Cover
var bolInCover: bool = false
## Out of its cover, to shoot.
var bolOut: bool = false
var fltTurnLeft: float = 0.0
var fltStay: float = 0.0
var fltCoverWait: float = 0.0
## Standing (0) to crouched (1), and which it wants.
var fltCrouch: float = 0.0
var bolCrouch: bool = false
var fltFallen: float = 0.0
var intRounds: int = 0
var intBurst: int = 0
var fltShotWait: float = 0.0
var fltReload: float = 0.0
## In the gunship, which moves it (GunshipRide): it looks and shoots out of its door, and doesn't walk. fltSeatYaw: the way out.
var bolSeated: bool = false
var fltSeatYaw: float = 0.0


func setup_fighter(nodNewFight: Fight, nodNewNav: NavTiles, resNewFighter: FighterSettings, enmSide: HitBody.Party, nodLook: Node3D) -> void:
	setup_bot(nodNewFight, nodNewNav, nodLook)
	nodCombat = nodFight.nodCombat
	resFighter = resNewFighter
	fltWalkSpeed = resFighter.fltWalk
	fltRunSpeed = resFighter.fltRun
	fltTurnsMost = deg_to_rad(resFighter.fltTurns) if resFighter.fltTurns > 0.0 else INF
	intBulletMask = Combat.INT_GUARD_MASK if enmSide == HitBody.Party.GUARDS else Combat.INT_SHOT_MASK
	nodPerson = nodLook as PersonAnimator
	if nodPerson != null:
		nodPerson.intGroundMask = collision_mask
	else:
		nodPose = nodLook.get_node("Pose") as Node3D
	nodBody = HitBody.new()
	nodBody.setup(enmSide, resFighter.fltHealth, resFighter.fltRestores)
	nodBody.cbGetsThrough = gets_through
	nodBody.fltMagic = resFighter.fltMagic
	nodBody.bolLiving = resFighter.bolLiving
	nodBody.plates_cracked.connect(_on_plates_cracked)
	nodBody.objHinders.arrResists = [resFighter.fltResistsSnare, resFighter.fltResistsSlow]
	nodBody.objHinders.fltResistsJammer = resFighter.fltResistsJammer
	add_child(nodBody)
	nodBody.hurt.connect(_on_hurt)
	nodBody.downed.connect(_on_downed)
	if nodPerson != null:
		nodBody.up_again.connect(nodPerson.rise)
	intRounds = resFighter.resRifle.intMagazine
	fltLookWait = randf() * FLT_LOOK_EVERY
	if resFighter.resPlates != null:
		wear_plates(resFighter.resPlates)


func _enter_tree() -> void:
	nodFight.join(nodBody)
	nodFight.arrBots.append(self)


func _exit_tree() -> void:
	nodFight.leave(nodBody)
	nodFight.arrBots.erase(self)


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	if objCover != null:
		objCover.vc3At -= vc3Offset
		objCover.vc3Out -= vc3Offset


func wants_spot(vc3At: Vector3) -> bool:
	return (objCover.vc3At if objCover != null else global_position).distance_to(vc3At) < 1.4


# ---------------------------------------------------------------- what happens to it

func keep_down(fltBy: float) -> void:
	fltPressed = minf(fltPressed + fltBy, 1.2)
	alarm()


## A shot of the other side's, fired at vc3From.
func hear(nodWho: HitBody, vc3From: Vector3) -> void:
	alarm()
	_found(nodWho)
	if not bolSees:
		nodFight.report(nodBody.enmSide, nodWho, vc3From - Vector3.UP * 1.5)


func alarm() -> void:
	bolAlert = true


## Somebody was there and is gone, in a blink: it goes on looking at where they were.
func fool(nodWho: HitBody) -> void:
	if resFighter.fltFooledFor <= 0.0:
		return
	nodFooledBy = nodWho
	fltFooled = resFighter.fltFooledFor
	bolWasFooled = true
	if nodFoe == nodWho:
		bolSees = false
		fltSeen = 0.0


func is_fooled_by(nodWho: HitBody) -> bool:
	return fltFooled > 0.0 and nodFooledBy == nodWho


## It knows where they are after all.
func _found(nodWho: HitBody) -> void:
	if nodFooledBy == nodWho:
		fltFooled = 0.0
		bolWasFooled = false


## Body armour: it takes most of each hit until it cracks, and is heavy.
func wear_plates(resPlates: PlateSettings) -> void:
	nodBody.wear_plates(resPlates)
	fltWalkSpeed *= resPlates.fltCarry / fltCarry
	fltRunSpeed *= resPlates.fltCarry / fltCarry
	fltCarry = resPlates.fltCarry
	if nodPlates == null:
		nodPlates = GuardKit.plates(nodPerson, nodPose)


## The share of a hit that gets through to its health.
func gets_through(objHit: ShotHit) -> float:
	return nodBody.plates_let(objHit)


func _on_plates_cracked() -> void:
	if nodPlates == null or not is_inside_tree():
		return
	nodCombat.crack(nodBody.chest())
	GuardKit.shed(nodPlates, nodCombat, global_basis.z * 0.5, global_position.y)
	nodPlates.queue_free()
	nodPlates = null
	fltWalkSpeed /= fltCarry
	fltRunSpeed /= fltCarry
	fltCarry = 1.0


func _on_hurt(objHit: ShotHit) -> void:
	if nodPerson != null and not nodBody.bolDown:
		nodPerson.hurt(objHit.vc3Way)
	if objHit.bolOnPlates:
		nodCombat.clank(objHit.vc3At)
	if objHit.bolSickness:
		alarm()
		return
	keep_down(0.35)
	if objHit.fltStuns > 0.0 and not nodBody.bolDown:
		stun(objHit.fltStuns)
	if objHit.nodBy != null and not nodBody.bolDown:
		hear(objHit.nodBy, objHit.nodBy.eye())


func _on_downed(objHit: ShotHit) -> void:
	if nodPerson != null:
		nodPerson.fall(objHit.vc3Way)
	bolHasGoal = false
	fltStun = 0.0
	fltSick = 0.0
	drop_cover()
	nodFoe = null
	bolSees = false


# ---------------------------------------------------------------- each tick

## On a clock for the recorder (DrowLag). What each does goes in _tick().
func _physics_process(fltDelta: float) -> void:
	var intFrom: int = Time.get_ticks_usec()
	_tick(fltDelta)
	LagRecorder.add(DrowLag.intGuards if nodBody.enmSide == HitBody.Party.GUARDS else DrowLag.intTeam, Time.get_ticks_usec() - intFrom)


func _tick(fltDelta: float) -> void:
	fltFallen = move_toward(fltFallen, 1.0 if nodBody.bolDown else 0.0, fltDelta * 3.5)
	fltCrouch = move_toward(fltCrouch, 1.0 if bolCrouch and not nodBody.bolDown else 0.0, fltDelta / FLT_CROUCH_SECONDS)
	nodBody.set_high(lerpf(HitBody.FLT_TALL, HitBody.FLT_CROUCHED, fltCrouch))
	if nodPerson != null:
		_show()
	else:
		nodPose.scale.y = lerpf(1.0, HitBody.FLT_CROUCHED / HitBody.FLT_TALL, fltCrouch)
		nodPose.rotation.x = fltFallen * fltFallen * PI * 0.5
		nodPose.position.y = fltFallen * 0.16
	if bolSeated:
		_sit(fltDelta)
		return
	bolLies = nodBody.bolDown or (nodPerson != null and nodPerson.is_rising())
	if bolLies: # On their feet first, then on.
		bolHasGoal = false
		bolGoing = false
		bolAims = false
		super._physics_process(fltDelta)
		return
	fltPressed = maxf(fltPressed - fltDelta * 0.3, 0.0)
	fltFooled = maxf(fltFooled - fltDelta, 0.0)
	fltLegs = nodBody.objHinders.legs()
	var fltWits: float = nodBody.objHinders.wits()
	fltTurnsMost = deg_to_rad(resFighter.fltTurns) * fltWits if resFighter.fltTurns > 0.0 else INF
	_sicken(fltDelta)
	if nodBody.bolDown:
		return
	if _is_stunned(fltDelta) or _suffers(fltDelta):
		super._physics_process(fltDelta)
		return
	fltLookWait -= fltDelta
	if fltLookWait <= 0.0:
		_look((FLT_LOOK_EVERY - fltLookWait) * fltWits) # Slowed, it takes longer to be sure of anything.
		fltLookWait = FLT_LOOK_EVERY
	if bolAlert and nodFoe != null:
		_fight(fltDelta)
	else:
		drop_cover()
		bolAims = false
		bolCrouch = false
		_idle(fltDelta)
	_shoot(fltDelta * fltWits)
	super._physics_process(fltDelta)


## A flashbang: it sees nothing for so long, seconds.
func dazzle(fltFor: float) -> void:
	alarm()
	fltBlind = maxf(fltBlind, fltFor)
	fltCoughWait = 0.0


## It can't move, see or shoot for so long, seconds. Only guards: the team's suits are earthed.
func stun(fltFor: float) -> void:
	if nodBody.enmSide == HitBody.Party.TEAM:
		return
	alarm()
	fltFor *= 1.0 - resFighter.fltResistsStun
	if fltStun <= 0.0 and fltSinceStun < FLT_STUN_WEARS_OFF:
		fltFor *= FLT_STUN_AGAIN
	fltStun = maxf(fltStun, fltFor)
	fltCoughWait = 0.0


## It twitches where it stands.
func _is_stunned(fltDelta: float) -> bool:
	fltSinceStun += fltDelta
	if fltStun <= 0.0:
		return false
	fltStun = maxf(fltStun - fltDelta, 0.0)
	fltSinceStun = 0.0
	bolSees = false
	fltSeen = 0.0
	bolAims = false
	bolCrouch = true
	drop_cover()
	forget_goal()
	fltFace = fltHeading
	fltCoughWait -= fltDelta
	if fltCoughWait <= 0.0:
		fltCoughWait = FLT_TWITCHES
		if nodPerson != null:
			nodPerson.hurt(Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU))
		var vc3At: Vector3 = nodBody.chest()
		nodCombat.bolt(vc3At + _near(), vc3At + _near(), RifleModel.COL_ARC)
	return true


static func _near() -> Vector3:
	return Vector3(randf_range(-0.3, 0.3), randf_range(-0.6, 0.5), randf_range(-0.3, 0.3))


## In a disease cloud, and for a while after: it loses health, and fights on. Only guards catch it.
func _sicken(fltDelta: float) -> void:
	if nodFight.nodGrenades == null or nodBody.enmSide == HitBody.Party.TEAM:
		return
	if Engine.get_physics_frames() % 8 == get_index() % 8 and nodFight.nodGrenades.is_in_disease(nodBody.eye()):
		fltSick = MagicSettings.shared().fltClings
	if fltSick <= 0.0:
		return
	fltSick -= fltDelta
	fltSickWait -= fltDelta
	if fltSickWait > 0.0:
		return
	fltSickWait = FLT_SICKENS
	nodCombat.cough(nodBody.eye())
	var objAche: ShotHit = ShotHit.new() # Nobody's, as with tear gas.
	objAche.fltDamage = MagicSettings.shared().fltSickens * FLT_SICKENS
	objAche.bolSickness = true
	objAche.bolInside = true
	nodBody.take_hit(objAche)


## Blind, or in tear gas: it can't fight then. Only guards are; the team throws them, and is ready for it.
func _suffers(fltDelta: float) -> bool:
	if nodFight.nodGrenades == null or nodBody.enmSide == HitBody.Party.TEAM:
		return false
	fltBlind = maxf(fltBlind - fltDelta, 0.0)
	fltAirWait -= fltDelta
	fltCoughWait -= fltDelta
	if Engine.get_physics_frames() % 8 == get_index() % 8:
		bolInGas = nodFight.nodGrenades.is_in_tear_gas(nodBody.eye())
	fltChoke = clampf(fltChoke + (fltDelta / 0.8 if bolInGas else -fltDelta / 4.0), 0.0, 1.0)
	if fltBlind <= 0.0 and not bolInGas and fltChoke < 0.5:
		if bolChokes:
			bolChokes = false
			bolStrolls = false
		return false
	bolSees = false
	fltSeen = 0.0
	bolAims = false
	drop_cover()
	if bolInGas:
		alarm()
	if fltCoughWait <= 0.0:
		fltCoughWait = FLT_COUGHS * randf_range(0.8, 1.3)
		_reel()
	if fltBlind > 0.0: # Low, its arms before its eyes, turning this way and that.
		forget_goal()
		bolCrouch = true
		fltFace = fltHeading + sin(fltBlind * 3.0) * 0.9
		return true
	bolCrouch = false
	bolChokes = true
	bolStrolls = true # No running while it can't breathe.
	if bolInGas and fltAirWait <= 0.0:
		fltAirWait = FLT_AIR_AGAIN
		var vc3Air: Vector3 = _clean_air()
		if vc3Air != Vector3.INF:
			go_right_to(vc3Air)
	return true


func _reel() -> void:
	if nodPerson != null:
		nodPerson.hurt(Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 0.8)
	if not bolInGas:
		return
	nodCombat.cough(nodBody.eye())
	var objSting: ShotHit = ShotHit.new() # Nobody's: it doesn't tell them where you are.
	objSting.bolInside = true
	objSting.fltDamage = nodFight.nodGrenades.resSettings.fltStings * FLT_COUGHS
	nodBody.take_hit(objSting)


## The nearest spot to walk to without gas, or INF.
func _clean_air() -> Vector3:
	var vc3Out: Vector3 = Vector3.INF
	var fltBest: float = INF
	for intI: int in range(10):
		var vc3Want: Vector3 = global_position + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(VC2_AIR.x, VC2_AIR.y)
		var vc3On: Vector3 = nodNav.nearest(vc3Want)
		if vc3On.distance_to(vc3Want) > 1.5 or nodFight.nodGrenades.is_in_tear_gas(vc3On + Vector3.UP * 1.5):
			continue
		var fltWalk: float = nodNav.walk(global_position, vc3On, 30.0)
		if fltWalk < fltBest:
			fltBest = fltWalk
			vc3Out = vc3On
	return vc3Out


## Tells the animated person what they do.
func _show() -> void:
	nodPerson.vc3Speed = velocity
	nodPerson.fltGrace = resFighter.fltGrace * PaceSettings.shared().fltGrace
	nodPerson.bolOnFloor = is_on_floor()
	nodPerson.bolSits = bolSeated
	nodPerson.bolCrouch = bolCrouch and not bolSeated
	nodPerson.fltHelped = nodBody.fltHelped
	nodPerson.fltReload = 1.0 - fltReload / resFighter.resRifle.fltReloadSeconds if fltReload > 0.0 else -1.0
	nodPerson.bolReady = bolAlert
	nodPerson.bolAim = bolAlert and nodFoe != null and (bolSees or bolAims)
	if nodPerson.bolAim:
		nodPerson.vc3Aim = nodFoe.chest() if bolSees else nodFight.last_seen(nodBody.enmSide, nodFoe) + Vector3.UP * 1.3


func _sit(fltDelta: float) -> void:
	bolCrouch = true
	fltFace = fltSeatYaw
	if not nodBody.bolDown:
		fltLookWait -= fltDelta
		if fltLookWait <= 0.0:
			_look(FLT_LOOK_EVERY - fltLookWait)
			fltLookWait = FLT_LOOK_EVERY
		if bolAlert and bolSees:
			var vc3Off: Vector3 = _flat(nodFoe.global_position)
			var fltTurn: float = angle_difference(fltSeatYaw, atan2(-vc3Off.x, -vc3Off.z))
			if absf(fltTurn) < FLT_SEAT_ARC:
				fltFace = fltSeatYaw + fltTurn
				_shoot(fltDelta)
	fltHeading = lerp_angle(fltHeading, fltFace, 1.0 - exp(-9.0 * fltDelta))
	rotation = Vector3(0.0, fltHeading, 0.0)


## Nobody to fight.
func _idle(_fltDelta: float) -> void:
	pass


## Where it may look for cover: round which spot, and how far from it.
func _round() -> Vector3:
	return global_position


func _roam() -> float:
	return 10.0


## What speaks against fighting from a spot, in metres of walking; INF: never there.
func spot_cost(_vc3At: Vector3, _vc3Foe: Vector3) -> float:
	return 0.0


## How far from the foe it likes to be, metres.
func likes_from(_vc3Foe: Vector3) -> float:
	return resFighter.fltLikes


## Where to shoot from while there is no cover to be had.
func _stand(_vc3Foe: Vector3) -> Vector3:
	return global_position


# ---------------------------------------------------------------- noticing

func _look(fltSince: float) -> void:
	var vc3Eye: Vector3 = nodBody.eye()
	var vc3Ahead: Vector3 = -global_basis.z
	var fltAside: float = deg_to_rad(resFighter.fltSeesAsideAlert if bolAlert else resFighter.fltSeesAside) + 0.001 # Or 180 would leave out who is right behind.
	var nodBest: HitBody = null
	var fltBest: float = INF
	for nodWho: HitBody in nodFight.foes_of(nodBody.enmSide):
		var vc3Off: Vector3 = nodWho.chest() - vc3Eye
		var fltFar: float = vc3Off.length()
		if fltFar > sees_as_far(nodWho, resFighter.fltSees):
			continue
		if is_fooled_by(nodWho) or vc3Ahead.angle_to(Vector3(vc3Off.x, 0.0, vc3Off.z)) > fltAside:
			continue
		var fltScore: float = fltFar - (5.0 if nodWho == nodFoe else 0.0)
		if fltScore < fltBest and nodFight.can_see(vc3Eye, nodWho, sees_heat()):
			fltBest = fltScore
			nodBest = nodWho
	if nodBest == null:
		bolSees = false
		fltSeen = maxf(fltSeen - fltSince, 0.0)
		fltNotice = maxf(fltNotice - fltSince * 0.3, 0.0)
		if bolAlert:
			_listen()
			nodFoe = nodFight.nearest_known(nodBody.enmSide, global_position, _reach())
		return
	if not bolAlert:
		var fltShare: float = clampf((fltBest - 5.0) / (resFighter.fltSees - 5.0), 0.0, 1.0)
		fltNotice += fltSince / lerpf(resFighter.fltNoticeNear, resFighter.fltNoticeFar, fltShare)
		if fltNotice < 1.0:
			return
		alarm()
	fltSeen = fltSeen + fltSince if bolSees and nodBest == nodFoe else 0.0
	nodFoe = nodBest
	bolSees = true
	_found(nodBest)
	nodFight.report(nodBody.enmSide, nodBest, nodBest.global_position)


## How far off it sees them as they are lit now, metres; fltUsual: where it is light. Elves see in the dark.
func sees_as_far(_nodWho: HitBody, fltUsual: float) -> float:
	return fltUsual


## Smoke and gas are nothing to it.
func sees_heat() -> bool:
	return false


## In a fight: steps close by that it doesn't see give them away.
func _listen() -> void:
	if resFighter.fltHearsRun <= 0.0:
		return
	for nodWho: HitBody in nodFight.foes_of(nodBody.enmSide):
		var nodWalks: WalkController = nodWho.get_parent() as WalkController
		if nodWalks == null or nodWalks.fltSpeed < FLT_WALKS or nodWho.bolUnseen or nodWho.fltHigh < FLT_LOW_DOWN:
			continue
		var vc3Off: Vector3 = nodWho.global_position - global_position
		var fltFar: float = resFighter.fltHearsRun if nodWalks.fltSpeed > FLT_RUNS else resFighter.fltHearsWalk
		if absf(vc3Off.y) < Fight.FLT_FLOOR and nodFight.hears_steps(global_position, nodWho.global_position, fltFar):
			_found(nodWho)
			nodFight.report(nodBody.enmSide, nodWho, nodWho.global_position)


## How far up or down it minds somebody it can't see, metres.
func _reach() -> float:
	return Fight.FLT_FLOOR


# ---------------------------------------------------------------- moving in a fight

func drop_cover() -> void:
	objCover = null
	bolInCover = false
	bolOut = false


func _fight(fltDelta: float) -> void:
	var vc3Foe: Vector3 = nodFoe.eye() if bolSees else nodFight.last_seen(nodBody.enmSide, nodFoe) + Vector3.UP * 1.5
	var vc3Off: Vector3 = _flat(vc3Foe)
	fltFace = atan2(-vc3Off.x, -vc3Off.z)
	bolAims = bolSees or not bolGoing or objCover == null
	bolHurry = true
	fltStay -= fltDelta
	fltCoverWait -= fltDelta
	if (objCover == null or fltStay <= 0.0 or _is_flanked(vc3Foe)) and fltCoverWait <= 0.0 and not _is_busy() and _may_look_for_cover():
		var objNew: Fight.Cover = nodFight.find_cover(self, vc3Foe, _round(), _roam())
		fltCoverWait = _cover_again(objNew != null)
		if objNew != null:
			objCover = objNew
			bolInCover = false
			bolOut = false
			fltStay = randf_range(resFighter.fltStayLeast, resFighter.fltStayMost)
	if _is_busy():
		return
	if objCover == null:
		# Nowhere to hide: fire from where it is, low, a little closer if there is nobody to be seen.
		bolCrouch = bolSees and fltPressed > 0.3
		if bolSees:
			go_to(_stand(vc3Foe))
		elif fltSeen <= 0.0:
			_search(vc3Foe)
		return
	if not bolInCover:
		go_to(objCover.vc3At)
		bolCrouch = false
		if global_position.distance_to(objCover.vc3At) < 0.7:
			bolInCover = true
			bolOut = false
			fltTurnLeft = randf_range(0.2, 0.7)
		return
	# In and out of it by turns.
	fltTurnLeft -= fltDelta
	if bolOut and fltPressed > 0.75:
		fltTurnLeft = 0.0
	if fltTurnLeft <= 0.0 and (bolOut or fltPressed < 0.7) and (bolOut or fltReload <= 0.0):
		bolOut = not bolOut
		fltTurnLeft = randf_range(resFighter.fltOutLeast, resFighter.fltOutMost) if bolOut else randf_range(resFighter.fltInLeast, resFighter.fltInMost)
	go_to(objCover.vc3Out if bolOut else objCover.vc3At)
	bolCrouch = not bolOut
	# Nobody there any more: go and look.
	if bolOut and not bolSees and _seen_ago() > 5.0:
		_lost(vc3Foe)


## In cover, and nobody to be seen for a while.
func _lost(vc3Foe: Vector3) -> void:
	fltStay = 0.0
	_search(vc3Foe)


## Looking for cover takes long: one a tick, whoever it is.
func _may_look_for_cover() -> bool:
	return nodFight.intCoverTick != Engine.get_physics_frames()


## Seconds until it may look again, after finding some or not.
func _cover_again(_bolFound: bool) -> float:
	return randf_range(0.25, 0.5)


## Where to go when it has lost them.
func _search(vc3Foe: Vector3) -> void:
	go_to(vc3Foe - Vector3.UP * 1.5)
	bolCrouch = false


func _seen_ago() -> float:
	var varSeen: Variant = nodFight.arrKnown[nodBody.enmSide].get(nodFoe)
	return (varSeen as Fight.Seen).fltAgo if varSeen != null else 100.0


## Something more pressing than the fight (getting somebody up).
func _is_busy() -> bool:
	return false


## Its cover doesn't hide it any more.
func _is_flanked(vc3Foe: Vector3) -> bool:
	return bolInCover and not bolOut and bolSees and fltLookWait == FLT_LOOK_EVERY and fltStay < resFighter.fltStayLeast - 1.0 \
			and nodFight.is_clear(vc3Foe, objCover.vc3At + Vector3.UP * 0.7)


# ---------------------------------------------------------------- shooting

func _shoot(fltDelta: float) -> void:
	fltShotWait = maxf(fltShotWait - fltDelta, 0.0)
	if fltReload > 0.0:
		fltReload -= fltDelta * nodBody.objBoosts.more(&"hands")
		if fltReload <= 0.0:
			intRounds = resFighter.resRifle.intMagazine
		return
	if intRounds <= 0:
		fltReload = resFighter.resRifle.fltReloadSeconds
		intBurst = 0
		fltTurnLeft = minf(fltTurnLeft, 0.0) if bolOut else fltTurnLeft # Back into cover for it.
		return
	if fltShotWait > 0.0 or (bolCrouch and bolInCover):
		return
	var bolPins: bool = bolAlert and not bolSees and _pins()
	if not bolPins and (not (bolAlert and bolSees) or fltSeen < resFighter.fltReacts):
		return
	if absf(angle_difference(fltHeading, fltFace)) > FLT_FACING or bolRun and vc3Move.length() > 0.5:
		return
	if nodPerson != null and nodPerson.is_signing(): # One hand on the rifle.
		return
	if nodBody.eye().distance_to(nodFoe.chest()) > resFighter.resRifle.fltRange: # An arc gun doesn't reach far.
		return
	if intBurst <= 0:
		intBurst = randi_range(resFighter.intBurstLeast, resFighter.intBurstMost)
	_fire(bolPins)
	intBurst -= 1
	fltShotWait = 60.0 / resFighter.resRifle.fltRoundsPerMinute if intBurst > 0 else randf_range(resFighter.fltPauseLeast, resFighter.fltPauseMost)


func _shakes() -> float:
	return nodFight.nodGrenades.resSettings.fltShakes if nodFight.nodGrenades != null else 0.0


## Whether it goes on shooting at where it last saw somebody, to keep them there.
func _pins() -> bool:
	return false


## bolBlindly: at where it last saw them.
func _fire(bolBlindly: bool = false) -> void:
	intRounds -= 1
	var vc3Eye: Vector3 = nodBody.eye()
	var fltOff: float = lerpf(resFighter.fltFirst, resFighter.fltBest, clampf(fltSeen / resFighter.fltSettles, 0.0, 1.0)) * nodBody.objBoosts.less(&"steady")
	var nodWalks: WalkController = nodFoe.get_parent() as WalkController
	if nodWalks != null:
		fltOff += resFighter.fltAtRunner * clampf(nodWalks.fltSpeed / 6.0, 0.0, 1.0)
	fltOff += resFighter.fltWalking * clampf(fltSpeed / fltRunSpeed, 0.0, 1.0) + fltPressed * 1.5 + fltChoke * _shakes() + nodFoe.fltHarder + nodBody.fltHarder * 0.5
	var vc3At: Vector3 = nodFoe.chest() if nodFight.is_clear(vc3Eye, nodFoe.chest()) else nodFoe.eye()
	if bolBlindly:
		fltOff += FLT_BLINDLY
		vc3At = nodFight.last_seen(nodBody.enmSide, nodFoe) + Vector3.UP * 1.25
	var vc2Off: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * tan(deg_to_rad(fltOff))
	var vc3To: Vector3 = vc3Eye.direction_to(vc3At)
	var basAim: Basis = Basis.looking_at(vc3To) if absf(vc3To.y) < 0.99 else Basis.IDENTITY
	var vc3Way: Vector3 = (basAim * Vector3(vc2Off.x, vc2Off.y, -1.0)).normalized()
	var vc3Muzzle: Vector3 = global_position + Vector3.UP * (nodBody.fltHigh - 0.45) + global_basis * Vector3(0.1, 0.0, -0.95)
	if nodPerson != null:
		if nodPerson.is_fresh():
			vc3Muzzle = nodPerson.muzzle()
		nodPerson.fire()
	var arrSkip: Array[RID] = []
	nodCombat.shoot(vc3Eye, vc3Way, vc3Muzzle, resFighter.resRifle, arrSkip, intBulletMask, nodBody)
	nodCombat.bang(vc3Muzzle, COL_FLASH.lerp(resFighter.resRifle.colTracer, 0.5), 1.0 if nodBody.enmSide == HitBody.Party.TEAM else 0.82, resFighter.resRifle)
