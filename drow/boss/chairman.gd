class_name Chairman
extends CorpGuard
## The boss: a cyborg twice over, a Varrik body with a Sohl voice in it that wants to mend things. Made and looked after by BossFight; the numbers are in BossSettings.
##
## ARMOURED: walks at you, warns you, fires a long burst that turns slower than you run, and then has to cool: two vents open on its back, and only they can be hurt. Nothing holds it up.
## OPEN: both are broken. It can be hurt, snared, slowed and stunned now, and goes to the wall sockets to recharge. DESPERATE: the gun is gone, and it runs at whoever hurt it most.
## It sleeps, standing, until wake(): noise from upstairs does nothing.

signal woke
## One of its vents broke, or a step began, or it let go of a socket before it was full.
signal vent_broke
signal stepped(enmNew: Step)
signal interrupted
## A line of its own. bolSohl: the other voice.
signal spoke(strLine: String, bolSohl: bool)

enum Step { ARMOURED, OPEN, DESPERATE }
enum Does { WAKES, STALKS, WINDS_UP, FIRES, COOLS, TO_SOCKET, CHARGES, STAGGERS, SETS_OFF, RUSHES, RAISES, RESTS }

## The vents' shapes come after the trunk's and the head's (HitBody).
const INT_VENTS: int = 2
## A vent's middle from the body's, and its size, for somebody of the usual size, metres.
const VC3_VENT: Vector3 = Vector3(0.115, 1.3, 0.23)
const VC3_VENT_SIZE: Vector3 = Vector3(0.21, 0.36, 0.17)
## A bullet counts as from behind if it goes this much the way the boss looks; and beside the vents, on the back, it still does this share of its damage.
const FLT_BEHIND: float = 0.25
const FLT_NEAR_VENT: float = 0.4
const FLT_WAKES: float = 1.6
const FLT_STAGGERS: float = 2.4
const FLT_SETS_OFF: float = 0.55
## On its way to a socket for longer than this, seconds, it gives up; and how near it has to be, metres.
const FLT_GIVES_UP: float = 14.0
const FLT_AT_SOCKET: float = 1.3
## Somebody who feels less than this of a hit is standing fast.
const FLT_STANDS_FAST: float = 0.5
## Nobody seen for so long, seconds: it knows its own house, and comes.
const FLT_KNOWS: float = 3.0
## As high as its gun is, metres, before it is made bigger.
const FLT_GUN: float = 1.2
const COL_HOT: Color = Color(1.0, 0.32, 0.06)
const COL_SIGHT: Color = Color(1.0, 0.08, 0.04)

var resBoss: BossSettings
var enmStep: Step = Step.ARMOURED
var enmDoes: Does = Does.WAKES
var bolSleeps: bool = true
## How long it has been at what it does, seconds, and since the last socket.
var fltTime: float = 0.0
var fltSinceSocket: float = 0.0
## What is left of each vent.
var arrVents: Array[float] = [0.0, 0.0]
var arrSockets: Array[WallSocket] = []
var nodSocket: WallSocket
var fltHurtThere: float = 0.0
## How much each of you has done to it, and whom it is after.
var dicHurt: Dictionary[HitBody, float] = {}
var nodPrey: HitBody
## Where it thinks you are.
var vc3Last: Vector3 = Vector3.INF
var bolWarned: bool = false
var bolStruck: bool = false
var nodGear: ChairmanGear
var nodSight: MeshInstance3D
var nodVoice: AudioStreamPlayer3D
var nodHum: AudioStreamPlayer3D
var fltBoltWait: float = 0.0


func setup_chairman(nodNewTower: Tower, intNewLevel: int, nodNewFight: Fight, nodNewNav: NavTiles, resNewBoss: BossSettings) -> void:
	name = "Chairman"
	nodTower = nodNewTower
	intLevel = intNewLevel
	resBoss = resNewBoss
	setup_fighter(nodNewFight, nodNewNav, resBoss.resFighter.duplicate() as FighterSettings, HitBody.Party.GUARDS, PersonModel.animated(true))
	enmKind = Kind.ZEALOT
	fltGungHo = 1.0
	bolCalled = true # It sends for nobody.
	nodBody.fltBig = resBoss.fltBig
	nodBody.set_high(HitBody.FLT_TALL)
	arrVents = [resBoss.fltVent, resBoss.fltVent]
	for intI: int in range(2):
		var shpVent: BoxShape3D = BoxShape3D.new()
		shpVent.size = VC3_VENT_SIZE * resBoss.fltBig
		var nodVent: CollisionShape3D = CollisionShape3D.new()
		nodVent.shape = shpVent
		nodVent.position = vent_at(intI)
		nodBody.add_child(nodVent)
	_resist(1.0)
	nodBody.objHinders.fltResistsJammer = 1.0
	nodPerson.scale = Vector3.ONE * resBoss.fltBig
	nodPerson.take_gun(resFighter.resRifle.enmLook)
	nodGear = ChairmanGear.new()
	add_child(nodGear)
	nodGear.setup(self)
	nodSight = MeshInstance3D.new()
	var mshLine: BoxMesh = BoxMesh.new()
	mshLine.size = Vector3(0.025, 0.025, 1.0)
	mshLine.material = Tower._glow(COL_SIGHT, 4.0)
	nodSight.mesh = mshLine
	nodSight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodSight.top_level = true
	nodSight.hide()
	add_child(nodSight)
	nodVoice = _sounds(14.0)
	nodHum = _sounds(8.0)


## Where a vent is, 0 the left one, in its own space.
func vent_at(intI: int) -> Vector3:
	return VC3_VENT * Vector3(-1.0 if intI == 0 else 1.0, 1.0, 1.0) * resBoss.fltBig


func _sounds(fltFar: float) -> AudioStreamPlayer3D:
	var nodOut: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	nodOut.bus = &"Effects"
	nodOut.unit_size = fltFar
	nodOut.position.y = 1.6
	add_child(nodOut)
	return nodOut


func _say(nodFrom: AudioStreamPlayer3D, strSound: String) -> void:
	nodFrom.stream = load("res://drow/sound/%s.wav" % strSound) as AudioStream
	nodFrom.play()


## A cloud of bits, for steam, smoke and sparks: how many, for how long, seconds, how big and how fast.
static func puff(intMany: int, fltLasts: float, colBits: Color, fltSize: float, vc2Speed: Vector2, fltFalls: float) -> CPUParticles3D:
	var nodOut: CPUParticles3D = CPUParticles3D.new()
	nodOut.amount = intMany
	nodOut.lifetime = fltLasts
	nodOut.emitting = false
	nodOut.direction = Vector3.BACK
	nodOut.spread = 32.0
	nodOut.initial_velocity_min = vc2Speed.x
	nodOut.initial_velocity_max = vc2Speed.y
	nodOut.gravity = Vector3(0.0, fltFalls, 0.0)
	var mshBit: QuadMesh = QuadMesh.new()
	mshBit.size = Vector2.ONE * fltSize
	var matBit: StandardMaterial3D = StandardMaterial3D.new()
	matBit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matBit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matBit.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	matBit.vertex_color_use_as_albedo = true
	if fltSize > 0.1: # Round and soft, or it would be squares.
		var resFade: Gradient = Gradient.new()
		resFade.set_color(0, Color.WHITE)
		resFade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var resRound: GradientTexture2D = GradientTexture2D.new()
		resRound.gradient = resFade
		resRound.fill = GradientTexture2D.FILL_RADIAL
		resRound.fill_from = Vector2(0.5, 0.5)
		resRound.fill_to = Vector2(0.5, 0.0)
		resRound.width = 32
		resRound.height = 32
		matBit.albedo_texture = resRound
	mshBit.material = matBit
	nodOut.mesh = mshBit
	nodOut.color = colBits
	var resGrows: Curve = Curve.new()
	resGrows.add_point(Vector2(0.0, 0.4))
	resGrows.add_point(Vector2(1.0, 1.0 if fltSize > 0.1 else 0.2))
	nodOut.scale_amount_curve = resGrows
	var resGoes: Gradient = Gradient.new()
	resGoes.set_color(0, Color.WHITE)
	resGoes.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	nodOut.color_ramp = resGoes
	return nodOut


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	vc3Last -= vc3Offset


# ---------------------------------------------------------------- waking, and what a hit does

func wake() -> void:
	if not bolSleeps:
		return
	bolSleeps = false
	alarm()
	_do(Does.WAKES)
	_say(nodVoice, "boss_wakes")
	spoke.emit(resBoss.strWakes, false)
	woke.emit()


func alarm() -> void:
	if not bolSleeps:
		super()


func are_vents_open() -> bool:
	return enmStep == Step.ARMOURED and enmDoes == Does.COOLS


## 1 whole, 0 broken.
func vent_share(intI: int) -> float:
	return clampf(arrVents[intI] / resBoss.fltVent, 0.0, 1.0)


func _resist(fltShare: float) -> void:
	nodBody.objHinders.arrResists = [fltShare, fltShare]
	resFighter.fltResistsStun = fltShare


func gets_through(objHit: ShotHit) -> float:
	if enmStep != Step.ARMOURED:
		return resBoss.fltHeadShare if objHit.intShape == HitBody.INT_HEAD else 1.0
	if objHit.bolInside: # Gas, disease: there is nothing in there that breathes.
		return 0.0
	if not are_vents_open():
		objHit.bolOnPlates = true
		return 0.0
	if objHit.bolBlast:
		for intI: int in range(2):
			_hurt_vent(intI, objHit.fltDamage * resBoss.fltBlastShare, objHit.nodBy)
		return 0.0
	var bolBehind: bool = objHit.vc3Way.dot(-global_basis.z) > FLT_BEHIND
	if bolBehind and objHit.intShape >= INT_VENTS and arrVents[objHit.intShape - INT_VENTS] > 0.0:
		_hurt_vent(objHit.intShape - INT_VENTS, objHit.fltDamage, objHit.nodBy)
	elif bolBehind and objHit.intShape != HitBody.INT_HEAD:
		var intNear: int = 0 if to_local(objHit.vc3At).x < 0.0 else 1
		_hurt_vent(intNear if arrVents[intNear] > 0.0 else 1 - intNear, objHit.fltDamage * FLT_NEAR_VENT, objHit.nodBy)
	else:
		objHit.bolOnPlates = true
	return 0.0


func _hurt_vent(intI: int, fltBy: float, nodWho: HitBody) -> void:
	if arrVents[intI] <= 0.0:
		return
	_blame(nodWho, fltBy)
	arrVents[intI] -= fltBy
	if arrVents[intI] <= 0.0:
		arrVents[intI] = 0.0
		nodGear.break_vent(intI)
		nodCombat.crack(to_global(vent_at(intI)))
		vent_broke.emit()


func _blame(nodWho: HitBody, fltBy: float) -> void:
	if nodWho != null and nodWho.enmSide == HitBody.Party.TEAM:
		dicHurt[nodWho] = dicHurt.get(nodWho, 0.0) + fltBy


func _on_hurt(objHit: ShotHit) -> void:
	if bolSleeps:
		wake()
	if nodBody.bolDown:
		return
	if objHit.bolOnPlates:
		nodCombat.clank(objHit.vc3At)
	elif enmStep != Step.ARMOURED:
		_blame(objHit.nodBy, objHit.fltDamage)
		if enmDoes == Does.CHARGES:
			fltHurtThere += objHit.fltDamage
			if fltHurtThere > resBoss.fltChargeBreaks:
				_let_go_of_socket()
		if not objHit.bolSickness:
			nodPerson.hurt(objHit.vc3Way * 0.5)
	if objHit.fltStuns > 0.0:
		stun(objHit.fltStuns)
	if objHit.nodBy != null:
		hear(objHit.nodBy, objHit.nodBy.eye())


func keep_down(_fltBy: float) -> void:
	alarm() # Nothing makes it duck.


func stun(fltFor: float) -> void:
	if bolSleeps or enmStep == Step.ARMOURED or enmDoes == Does.STAGGERS:
		return
	super(fltFor)
	if enmDoes == Does.CHARGES:
		_let_go_of_socket()
	elif enmStep == Step.DESPERATE:
		_do(Does.RUSHES)
	else:
		_do(Does.STALKS)


## A flash is a short stun to it.
func dazzle(fltFor: float) -> void:
	stun(fltFor * 0.6)


func _suffers(_fltDelta: float) -> bool:
	return false


func _on_downed(objHit: ShotHit) -> void:
	super(objHit)
	nodSight.hide()
	nodHum.stop()
	_say(nodVoice, "boss_dies")
	nodGear.die()
	spoke.emit(resBoss.strDies, true)


# ---------------------------------------------------------------- what it does

func _do(enmNew: Does) -> void:
	enmDoes = enmNew
	fltTime = 0.0
	bolWarned = false
	nodSight.visible = enmNew == Does.WINDS_UP
	nodGear.open_vents(are_vents_open())
	match enmNew:
		Does.WINDS_UP:
			_say(nodHum, "boss_winds")
		Does.COOLS:
			_say(nodHum, "boss_vents")
		Does.CHARGES:
			fltHurtThere = 0.0
			nodSocket.bolBusy = true
			_say(nodHum, "boss_charges")
			spoke.emit(resBoss.strMends, true)
		Does.SETS_OFF:
			_say(nodVoice, "boss_rushes")
		Does.RAISES:
			bolStruck = false
			nodPerson.signal_with(PersonAnimator.Sign.ATTACK, nodPrey.eye())
			_say(nodHum, "boss_raises")
		_:
			if enmNew != Does.FIRES:
				nodHum.stop()


func _step(enmNew: Step) -> void:
	enmStep = enmNew
	nodBody.objHinders.clear()
	_do(Does.STAGGERS)
	_say(nodVoice, "boss_breaks")
	nodCombat.crack(nodBody.chest())
	if enmNew == Step.OPEN:
		_resist(resBoss.fltResists)
		nodBody.fltLeast = nodBody.fltMost * resBoss.fltDesperateUnder * 0.95 # One big hit doesn't skip a step.
		nodGear.shed_plates(nodCombat, global_position.y)
		spoke.emit(resBoss.strOpens, false)
		fltSinceSocket = 0.0
	else:
		nodBody.fltLeast = 0.0
		_drop_gun()
		spoke.emit(resBoss.strDesperate, false)
	stepped.emit(enmNew)


func _drop_gun() -> void:
	var nodGun: MeshInstance3D = nodPerson.nodRifle.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	nodCombat.shed(nodGun.mesh, nodGun.global_transform, -global_basis.z * 1.5 + Vector3.UP, global_position.y)
	nodPerson.take_gun(RifleSettings.Look.PISTOL) # Nobody sees it: the hands are up in front as if they held one.
	nodPerson.nodRifle.hide()
	nodGear.draw_blade()


func _tick(fltDelta: float) -> void:
	if not nodBody.bolDown and not bolSleeps and enmDoes != Does.STAGGERS:
		if enmStep == Step.ARMOURED and arrVents[0] + arrVents[1] <= 0.0:
			_step(Step.OPEN)
		elif enmStep == Step.OPEN and nodBody.share() < resBoss.fltDesperateUnder:
			if enmDoes == Does.CHARGES:
				_let_go_of_socket()
			_step(Step.DESPERATE)
	super(fltDelta)
	if nodSight.visible:
		_point()


func _look(fltSince: float) -> void:
	if bolSleeps:
		return
	super(fltSince)
	if enmStep == Step.DESPERATE:
		_pick_prey()


func _idle(fltDelta: float) -> void:
	if not bolSleeps:
		_act(fltDelta)


func _fight(fltDelta: float) -> void:
	_act(fltDelta)


func _act(fltDelta: float) -> void:
	fltDelta *= nodBody.objHinders.wits()
	fltTime += fltDelta
	fltSinceSocket += fltDelta
	_mind_you()
	fltWalkSpeed = resFighter.fltWalk
	fltRunSpeed = resBoss.fltRushes
	bolCrouch = false
	bolHurry = false
	bolStrolls = true
	bolAims = true
	var vc3Off: Vector3 = _flat(vc3Last) if vc3Last != Vector3.INF else -global_basis.z
	fltFace = atan2(-vc3Off.x, -vc3Off.z)
	match enmDoes:
		Does.WAKES:
			_stay()
			if fltTime > FLT_WAKES:
				_do(Does.STALKS)
		Does.STALKS:
			_stalk(vc3Off.length())
		Does.WINDS_UP:
			_stay()
			if fltTime > resBoss.fltWinds:
				_do(Does.FIRES)
		Does.FIRES:
			_stay()
			fltTurnsMost = deg_to_rad(resBoss.fltFollows)
			if fltTime > (resBoss.fltBurst if enmStep == Step.ARMOURED else resBoss.fltBurstOpen):
				_do(Does.COOLS if enmStep == Step.ARMOURED else Does.STALKS)
		Does.COOLS:
			_stay()
			fltFace = fltHeading
			bolAims = false
			if fltTime > resBoss.fltCools:
				_do(Does.STALKS)
		Does.TO_SOCKET:
			_walk_to_socket()
		Does.CHARGES:
			_charge(fltDelta)
		Does.STAGGERS:
			_stay()
			fltFace = fltHeading
			bolAims = false
			bolCrouch = fltTime < FLT_STAGGERS * 0.7
			if fltTime > FLT_STAGGERS:
				_do(Does.STALKS if enmStep != Step.DESPERATE else Does.SETS_OFF)
		_:
			_rush()


func _stay() -> void:
	bolHasGoal = false
	bolGoing = false


## Where you are as far as it knows; and after a while it knows anyway.
func _mind_you() -> void:
	if nodFoe != null and bolSees:
		vc3Last = nodFoe.global_position
	elif nodFoe != null and _seen_ago() < FLT_KNOWS:
		vc3Last = nodFight.last_seen(HitBody.Party.GUARDS, nodFoe)
	elif fltFooled <= 0.0:
		var nodNear: HitBody = _nearest()
		if nodNear != null:
			vc3Last = nodNear.global_position


func _nearest() -> HitBody:
	var nodOut: HitBody = null
	for nodWho: HitBody in nodFight.foes_of(HitBody.Party.GUARDS):
		if absf(nodWho.global_position.y - global_position.y) > Fight.FLT_FLOOR or is_fooled_by(nodWho):
			continue
		if nodOut == null or nodWho.global_position.distance_to(global_position) < nodOut.global_position.distance_to(global_position):
			nodOut = nodWho
	return nodOut


func _stalk(fltFar: float) -> void:
	if enmStep == Step.OPEN and fltSinceSocket > resBoss.fltSocketEvery and nodBody.share() < resBoss.fltChargesUnder:
		nodSocket = _next_socket()
		if nodSocket != null:
			_do(Does.TO_SOCKET)
			return
	if bolSees and fltFar < resBoss.fltLikes:
		_stay()
	elif vc3Last != Vector3.INF:
		go_to(vc3Last)
	if bolSees and fltFar < resBoss.fltFiresFrom and fltTime > resBoss.fltBetween and not nodPerson.is_signing():
		_do(Does.WINDS_UP)


# ---------------------------------------------------------------- the gun

## Along its barrels, not at you: what you run out of misses you, and what you stand behind stops it.
func _ahead() -> Vector3:
	var vc3From: Vector3 = _gun_at()
	var fltDown: float = 0.0
	if vc3Last != Vector3.INF:
		var vc3To: Vector3 = nodFoe.chest() if nodFoe != null and bolSees else vc3Last + Vector3.UP * 1.1
		fltDown = clampf((vc3To.y - vc3From.y) / maxf(_flat(vc3To).length(), 1.5), -0.5, 0.5)
	return (-global_basis.z + Vector3.UP * fltDown).normalized()


func _gun_at() -> Vector3:
	return global_position + Vector3.UP * FLT_GUN * resBoss.fltBig


func _shoot(fltDelta: float) -> void:
	if enmDoes != Does.FIRES:
		return
	fltShotWait -= fltDelta
	while fltShotWait <= 0.0:
		fltShotWait += 60.0 / resFighter.resRifle.fltRoundsPerMinute
		var vc3Way: Vector3 = _ahead()
		var vc2Off: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * tan(deg_to_rad(resBoss.fltSpread))
		vc3Way = (Basis.looking_at(vc3Way) * Vector3(vc2Off.x, vc2Off.y, -1.0)).normalized()
		var vc3Muzzle: Vector3 = nodPerson.muzzle() if nodPerson.is_fresh() else _gun_at() - global_basis.z
		nodPerson.fire()
		var arrSkip: Array[RID] = []
		nodCombat.shoot(_gun_at(), vc3Way, vc3Muzzle, resFighter.resRifle, arrSkip, intBulletMask, nodBody)
		nodCombat.bang(vc3Muzzle, COL_HOT, 0.8, resFighter.resRifle)


## The line that shows where it is about to fire.
func _point() -> void:
	var vc3From: Vector3 = _gun_at()
	var vc3To: Vector3 = vc3From + _ahead() * resBoss.fltFiresFrom
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, 1))
	if not dicHit.is_empty():
		vc3To = dicHit["position"]
	if nodPerson.is_fresh():
		vc3From = nodPerson.muzzle()
	nodSight.global_transform = Transform3D(Basis.looking_at(vc3To - vc3From).scaled_local(Vector3(1.0, 1.0, vc3From.distance_to(vc3To))), (vc3From + vc3To) * 0.5)
	(nodSight.mesh.surface_get_material(0) as StandardMaterial3D).emission_energy_multiplier = 2.0 + 6.0 * fltTime / resBoss.fltWinds


func _show() -> void:
	super()
	nodPerson.vc3Speed = velocity / resBoss.fltBig
	nodPerson.bolReady = not bolSleeps
	nodPerson.bolAim = enmDoes in [Does.WINDS_UP, Does.FIRES] and not bolSleeps
	if nodPerson.bolAim:
		nodPerson.vc3Aim = _gun_at() + _ahead() * 12.0


# ---------------------------------------------------------------- recharging

func _next_socket() -> WallSocket:
	var nodOut: WallSocket = null
	for nodOne: WallSocket in arrSockets:
		if nodOne.bolLive and (nodOut == null or nodOne.global_position.distance_to(global_position) < nodOut.global_position.distance_to(global_position)):
			nodOut = nodOne
	return nodOut


func _walk_to_socket() -> void:
	bolAims = false
	fltWalkSpeed = resBoss.fltSocketWalk
	if not nodSocket.bolLive or fltTime > FLT_GIVES_UP:
		fltSinceSocket = 0.0
		_do(Does.STALKS)
	elif _flat(nodSocket.stand()).length() < FLT_AT_SOCKET:
		_do(Does.CHARGES)
	else:
		go_to(nodSocket.stand())


func _charge(fltDelta: float) -> void:
	_stay()
	bolAims = false
	var vc3Off: Vector3 = _flat(nodSocket.global_position)
	fltFace = atan2(-vc3Off.x, -vc3Off.z)
	nodBody.heal(resBoss.fltChargeHeals * fltDelta)
	fltBoltWait -= fltDelta
	if fltBoltWait <= 0.0:
		fltBoltWait = 0.16
		nodCombat.bolt(nodSocket.middle(), nodBody.chest() + _near() * 0.6, WallSocket.COL_LIVE)
	if not nodSocket.bolLive: # Shot from under its hands.
		_let_go_of_socket()
	elif fltTime > resBoss.fltCharges or nodBody.share() >= 1.0:
		_leave_socket()


func _leave_socket() -> void:
	nodSocket.blow()
	fltSinceSocket = 0.0
	_do(Does.STALKS)


func _let_go_of_socket() -> void:
	_leave_socket()
	interrupted.emit()


# ---------------------------------------------------------------- without the gun

## Somebody standing fast close by; or else whoever did the most to it and is still up.
func _pick_prey() -> void:
	if enmDoes == Does.RAISES and is_instance_valid(nodPrey) and not nodPrey.bolDown:
		return
	var nodWas: HitBody = nodPrey
	nodPrey = null
	var fltBest: float = -1.0
	for nodWho: HitBody in nodFight.foes_of(HitBody.Party.GUARDS):
		if absf(nodWho.global_position.y - global_position.y) > Fight.FLT_FLOOR or nodWho.bolUnseen or is_fooled_by(nodWho):
			continue
		var fltScore: float = dicHurt.get(nodWho, 0.0) + 1.0 / (1.0 + nodWho.global_position.distance_to(global_position))
		if nodWho.fltFeels < FLT_STANDS_FAST and nodWho.global_position.distance_to(global_position) < resBoss.fltDrawn:
			fltScore += 100000.0
		if fltScore > fltBest:
			fltBest = fltScore
			nodPrey = nodWho
	if nodPrey != null:
		nodFoe = nodPrey
		vc3Last = nodPrey.global_position
	if nodPrey != nodWas and nodPrey != null and enmDoes == Does.RUSHES and nodWas != null:
		_do(Does.SETS_OFF) # A moment's warning for the next one.


func _rush() -> void:
	if not is_instance_valid(nodPrey) or nodPrey.bolDown:
		_pick_prey()
	if nodPrey == null:
		_stay()
		return
	var vc3Off: Vector3 = _flat(nodPrey.global_position)
	fltFace = atan2(-vc3Off.x, -vc3Off.z)
	match enmDoes:
		Does.SETS_OFF:
			_stay()
			if fltTime > FLT_SETS_OFF:
				_do(Does.RUSHES)
		Does.RUSHES:
			bolStrolls = false
			bolHurry = true
			if vc3Off.length() < resBoss.fltReach * 0.8 and nodFight.is_clear(nodBody.chest(), nodPrey.chest()):
				_do(Does.RAISES)
			else:
				go_to(nodPrey.global_position)
		Does.RAISES:
			_stay()
			if fltTime > resBoss.fltRaises and not bolStruck:
				bolStruck = true
				_strike(vc3Off)
				_do(Does.RESTS)
		Does.RESTS:
			_stay()
			if fltTime > (resBoss.fltRestsHeld if nodPrey.fltFeels < FLT_STANDS_FAST else resBoss.fltRests):
				_do(Does.RUSHES)


## You had time to step back.
func _strike(vc3Off: Vector3) -> void:
	if vc3Off.length() > resBoss.fltReach or (-global_basis.z).angle_to(vc3Off) > 1.0 or not nodFight.is_clear(nodBody.chest(), nodPrey.chest()):
		return
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = resBoss.fltBlow
	objHit.vc3Way = vc3Off.normalized()
	objHit.vc3Normal = -objHit.vc3Way
	objHit.vc3At = nodPrey.chest()
	objHit.objStruck = nodPrey
	objHit.nodBy = nodBody
	nodPrey.take_hit(objHit)
	nodCombat.thump(nodPrey.chest())
