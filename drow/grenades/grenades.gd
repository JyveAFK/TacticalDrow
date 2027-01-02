class_name Grenades
extends Node3D
## Your grenades: explosive, smoke, flashbang and tear gas, on a dial on one key (KeyDial). A tap throws the first where you look; press and hold, and you see
## where it will go, with time slowed, until you let go or call it off by aiming. Here is also what each does to whom. One in each world, as Combat.
##
## Smoke and tear gas are GasClouds (addons/web_gas): they fill the room and go round corners. Nobody sees far in them (Fight.can_see asks seen_through()),
## and guards in tear gas cough, lose health and go for clean air (Fighter). The numbers are in grenades.tres.

## It went off, or began to let its gas out.
signal went_off(enmKind: Kind, vc3At: Vector3)

## DISEASE is no grenade: the spell makes it (brew).
enum Kind { EXPLOSIVE, SMOKE, FLASH, TEAR, DISEASE }

## What they bounce off: the city, the traffic and glass. They go past people.
const INT_MASK: int = 1 | 4 | Tower.INT_GLASS_LAYER
const ARR_NAMES: Array[String] = ["Explosive", "Smoke", "Flashbang", "Tear gas", "Disease cloud"]
const ARR_COLOURS: Array[Color] = [Color(1.0, 0.3, 0.1), Color(0.75, 0.78, 0.85), Color(1.0, 0.95, 0.5), Color(0.95, 0.6, 0.4), Color(0.55, 0.85, 0.2)]
const INT_CLOUDS: int = 2
const INT_BLASTS: int = 3
## Smoke and gas begin this long after the first bounce, seconds.
const FLT_GAS_FUSE: float = 0.55
## Fired into the open, one goes off after this long, seconds.
const FLT_LATEST_FIRED: float = 4.0
## Drawing the arm back and swinging it, seconds; it leaves the hand part of the way through the swing.
const FLT_DRAWS: float = 0.15
const FLT_SWINGS: float = 0.16
const FLT_LETS_GO: float = 0.55
## The way it will go is worked out this far, seconds, and shown with dots this far apart, metres.
const FLT_AHEAD: float = 2.6
const FLT_DOTS: float = 0.45
const INT_DOTS: int = 70
const FLT_NOTE: float = 1.8
## Let out in the gunship's wind, this share of it is left to be seen at all; and less wind than this, 0 to 1, doesn't matter.
const FLT_WASHED: float = 0.35
const FLT_CALM: float = 0.15

var resSettings: GrenadeSettings = load("res://drow/grenades/grenades.tres") as GrenadeSettings
var nodCamera: Camera3D
var nodRifle: Rifle
## Null on the test range.
var nodFight: Fight
var nodDial: KeyDial = KeyDial.new()
var arrLeft: Array[int] = [0, 0, 0, 0]
## Never runs out, on the test range.
var bolEndless: bool = false
var dicClouds: Dictionary[Kind, Array] = {}
## func(vc3At: Vector3) -> float: how hard the gunship's blades blow there, 0 to 1 (GunshipRide.wash_at).
var cbWash: Callable = Callable()
var arrBooms: Array[Blast] = []
var arrFlashes: Array[Blast] = []
var intBoom: int = 0
var intFlash: int = 0
## The one you are throwing: 0 drawing back, 1 swinging, 2 gone; -1: none.
var intThrow: int = -1
var enmThrown: Kind = Kind.EXPLOSIVE
var enmInHand: int = -1
## Where the one you aim would first touch something, or INF; and whether that is being shown.
var vc3Lands: Vector3 = Vector3.INF
var bolShows: bool = false
## How white your screen is from a flashbang, 0 to 1.
var fltWhite: float = 0.0
var strNote: String = ""
var fltNote: float = 0.0
var nodDots: MultiMeshInstance3D
var nodRing: MeshInstance3D
var matDots: StandardMaterial3D
var nodPin: AudioStreamPlayer
var nodEars: AudioStreamPlayer


## nodNewSun lights the gas. nodNewFight: null where there is nobody to fight.
func setup(nodNewCamera: Camera3D, nodNewRifle: Rifle, nodNewFight: Fight, nodNewSun: DirectionalLight3D) -> void:
	nodCamera = nodNewCamera
	nodRifle = nodNewRifle
	nodFight = nodNewFight
	nodRifle.launched.connect(launch)
	if nodFight != null:
		nodFight.nodGrenades = self
	nodDial.name = "GrenadesDial"
	nodDial.setup(grenades_list(), is_free)
	nodDial.chosen.connect(func(objChoice: DialList.Choice) -> void: throw(objChoice.intWhich as Kind))
	add_child(nodDial)
	for enmKind: Kind in [Kind.SMOKE, Kind.TEAR, Kind.DISEASE] as Array[Kind]:
		dicClouds[enmKind] = []
		for intI: int in range(INT_CLOUDS):
			var nodCloud: GasCloud = GasCloud.new()
			nodCloud.set_up(WebGasField.GasType.SMOKE if enmKind == Kind.SMOKE else WebGasField.GasType.TEAR_GAS,
					resSettings.fltSmokeSight if enmKind == Kind.SMOKE else resSettings.fltGasSight, nodNewSun)
			if enmKind == Kind.DISEASE:
				nodCloud.be_disease()
			nodCloud.nodGrenades = self
			add_child(nodCloud)
			dicClouds[enmKind].append(nodCloud)
	for intI: int in range(INT_BLASTS * 2):
		var nodBlast: Blast = Blast.new()
		nodBlast.make(intI >= INT_BLASTS)
		add_child(nodBlast)
		(arrFlashes if intI >= INT_BLASTS else arrBooms).append(nodBlast)
	_make_dots()
	nodPin = _make_sound("res://drow/sound/pin.wav", -4.0)
	nodEars = _make_sound("res://drow/sound/ears.wav", 0.0)
	refill()


## What is on the key, as the game comes: a tap, press and hold, and then scrolling.
static func grenades_list() -> DialList:
	var arrAll: Array[DialList.Choice] = [
		DialList.Choice.new(Kind.EXPLOSIVE, "explosive", "Explosive", "For a group behind cover. Walls stop it; it hurts you too.", true),
		DialList.Choice.new(Kind.SMOKE, "smoke", "Smoke", "Nobody sees through it, they or you.", true),
		DialList.Choice.new(Kind.FLASH, "flash", "Flashbang", "Blinds guards for some seconds. Look away yourself.", true),
		DialList.Choice.new(Kind.TEAR, "tear", "Tear gas", "Drives guards out coughing, and hurts them. Goes round corners.", true),
	]
	return DialList.shared("grenades", "Grenades", "drow_grenades", arrAll)


# ---------------------------------------------------------------- asking

func is_free() -> bool:
	return intThrow < 0 and not nodRifle.bolCasts and nodRifle.bolReady and not nodRifle.bolBorrowed


## How much of somebody at vc3To is seen from vc3From through smoke and gas: 1 all, 0 nothing.
func seen_through(vc3From: Vector3, vc3To: Vector3) -> float:
	var fltOut: float = 1.0
	for enmKind: Kind in dicClouds:
		for nodCloud: GasCloud in dicClouds[enmKind]:
			fltOut *= nodCloud.seen_through(vc3From, vc3To)
	return fltOut


func is_in_tear_gas(vc3At: Vector3) -> bool:
	for nodCloud: GasCloud in dicClouds[Kind.TEAR]:
		if nodCloud.is_in_gas(vc3At):
			return true
	return false


func is_in_disease(vc3At: Vector3) -> bool:
	for nodCloud: GasCloud in dicClouds[Kind.DISEASE]:
		if nodCloud.is_in_gas(vc3At):
			return true
	return false


## Under the gunship's blades smoke and gas are gone at once: how hard they blow there, 0 to 1.
func wash_at(vc3At: Vector3) -> float:
	return cbWash.call(vc3At) as float if cbWash.is_valid() else 0.0


## What the wind would do to smoke or gas let out there, in a few words, or nothing.
func wind_text(vc3At: Vector3) -> String:
	if wash_at(vc3At) > FLT_CALM:
		return "the rotor blows it away"
	return "a fan blows it along" if TowerFan.wind_at(self, vc3At) != Vector3.ZERO else ""


# ---------------------------------------------------------------- before and after a mission

## All of them again, and nothing left in the air.
func refill() -> void:
	for nodThing: Node in get_children():
		if nodThing is Grenade or nodThing is WebPusher:
			nodThing.queue_free()
		elif nodThing is Blast:
			(nodThing as Blast).clear()
	for enmKind: Kind in dicClouds:
		for nodCloud: GasCloud in dicClouds[enmKind]:
			nodCloud.intAwaited = 0
			nodCloud.clear_all()
	arrLeft.fill(resSettings.intEach)
	fltWhite = 0.0
	fltNote = 0.0
	_end_throw()
	_count()


## So many more of each.
func find(intMore: int) -> void:
	for intI: int in range(arrLeft.size()):
		arrLeft[intI] += intMore
	_count()


func _count() -> void:
	for objChoice: DialList.Choice in nodDial.objList.arrUsual:
		objChoice.strNote = "" if bolEndless else str(arrLeft[objChoice.intWhich])


## The floating origin moved everything by -vc3Offset.
func shift(vc3Offset: Vector3) -> void:
	for nodThing: Node in get_children():
		if nodThing is Grenade:
			(nodThing as Grenade).shift(vc3Offset)
		elif nodThing is GasCloud:
			(nodThing as GasCloud).shift(vc3Offset)
		elif nodThing is Blast or nodThing is WebPusher:
			(nodThing as Node3D).position -= vc3Offset


# ---------------------------------------------------------------- throwing

func throw(enmKind: Kind) -> void:
	if arrLeft[enmKind] <= 0:
		strNote = "No %s left" % ARR_NAMES[enmKind].to_lower()
		fltNote = FLT_NOTE
		return
	enmThrown = enmKind
	intThrow = 0
	nodRifle.bolThrowing = true
	if nodRifle.nodArms.fltDrawn < 0.5:
		nodPin.play()


## Draws the arm back while you hold the key or have just tapped it, and swings it.
func _physics_process(fltDelta: float) -> void:
	var nodArms: OwnArms = nodRifle.nodArms
	if intThrow >= 0 and (not nodRifle.bolReady or nodRifle.bolBorrowed):
		_end_throw() # You went down, or left.
	var bolAims: bool = nodDial.is_pointing() and arrLeft[nodDial.picked().intWhich] > 0
	var bolDraws: bool = bolAims or intThrow == 0 or intThrow == 1
	if bolDraws and nodArms.fltDrawn <= 0.0 and bolAims:
		nodPin.play()
	_take_in_hand(int(enmThrown) if intThrow in [0, 1] else (nodDial.picked().intWhich if bolAims else -1))
	nodArms.fltDrawn = move_toward(nodArms.fltDrawn, 1.0 if bolDraws else 0.0, fltDelta / FLT_DRAWS / maxf(Engine.time_scale, 0.35) if bolDraws else fltDelta / 0.25)
	if bolAims or intThrow == 0 or nodArms.fltDrawn <= 0.0:
		nodArms.fltSwing = move_toward(nodArms.fltSwing, 0.0, fltDelta / 0.1) # Back from the last one.
	if intThrow == 0 and nodArms.fltDrawn >= 1.0 and nodArms.fltSwing <= 0.0:
		intThrow = 1
	elif intThrow == 1:
		nodArms.fltSwing = minf(nodArms.fltSwing + fltDelta / FLT_SWINGS, 1.0)
		if nodArms.fltSwing >= FLT_LETS_GO and enmInHand >= 0:
			_let_go()
			intThrow = -1
	elif not bolDraws and nodArms.fltSwing > 0.0:
		nodArms.fltSwing = minf(nodArms.fltSwing + fltDelta / FLT_SWINGS, 1.0)
	nodRifle.bolThrowing = intThrow >= 0
	nodRifle.bolHandAway = bolDraws or intThrow >= 0 or nodArms.fltDrawn > 0.4


func _end_throw() -> void:
	intThrow = -1
	nodRifle.bolThrowing = false
	nodRifle.bolHandAway = false
	_take_in_hand(-1)


func _take_in_hand(intWhich: int) -> void:
	if intWhich == enmInHand:
		return
	enmInHand = intWhich
	var nodArms: OwnArms = nodRifle.nodArms
	if nodArms.nodInHand != null:
		nodArms.nodInHand.queue_free()
		nodArms.nodInHand = null
	if intWhich >= 0:
		nodArms.nodInHand = Grenade.look_of(intWhich as Kind, RifleModel.INT_RENDER_LAYER)
		nodArms.add_child(nodArms.nodInHand)


func _let_go() -> void:
	if not bolEndless:
		arrLeft[enmThrown] -= 1
	_count()
	_take_in_hand(-1)
	var vc3From: Vector3 = _hand()
	var pckWay: PackedVector3Array = way(vc3From, _speed())
	var nodNew: Grenade = Grenade.new()
	var nodCloud: GasCloud = _cloud_for(enmThrown, pckWay[-1]) if dicClouds.has(enmThrown) else null
	nodNew.make(enmThrown, self, nodCloud)
	nodNew.fltFuse = resSettings.fltFuse if enmThrown == Kind.EXPLOSIVE else (resSettings.fltFlashFuse if enmThrown == Kind.FLASH else FLT_GAS_FUSE)
	nodNew.position = to_local(vc3From)
	nodNew.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	add_child(nodNew)
	nodNew.launch(_speed())


## Out of a launcher, along vc3Way: explosive, or tear gas.
func launch(resGun: RifleSettings, vc3From: Vector3, vc3Way: Vector3) -> void:
	var enmKind: Kind = Kind.TEAR if resGun.enmFires == RifleSettings.Fires.GAS else Kind.EXPLOSIVE
	var vc3Speed: Vector3 = vc3Way * resGun.fltThrow
	var vc3Out: Vector3 = vc3From + vc3Way * 0.6
	if _free_share(vc3From, vc3Out + vc3Way * 0.1) < 1.0:
		vc3Out = vc3From
	var nodNew: Grenade = Grenade.new()
	nodNew.make(enmKind, self, _cloud_for(enmKind, way(vc3Out, vc3Speed)[-1]) if dicClouds.has(enmKind) else null)
	nodNew.bolFired = true
	nodNew.fltPower = resGun.fltPower
	nodNew.fltFuse = FLT_LATEST_FIRED if enmKind == Kind.EXPLOSIVE else FLT_GAS_FUSE
	nodNew.position = to_local(vc3Out)
	nodNew.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	add_child(nodNew)
	nodNew.launch(vc3Speed)


## Where it leaves from: your free hand, or your eyes if that is in a wall.
func _hand() -> Vector3:
	var vc3Eye: Vector3 = nodCamera.global_position
	var vc3Hand: Vector3 = vc3Eye + nodCamera.global_basis.orthonormalized() * Vector3(0.12 if GameSettings.bolLeftHanded else -0.12, 0.0, -0.45)
	var vc3Past: Vector3 = vc3Hand + vc3Eye.direction_to(vc3Hand) * 0.12
	return vc3Hand if _free_share(vc3Eye, vc3Past) >= 1.0 else vc3Eye


## How much of a straight way a grenade gets along before it touches something, 0 to 1. As thick as it is: a line goes past the corner of a rack that it catches on.
func _free_share(vc3From: Vector3, vc3To: Vector3) -> float:
	var shpBall: SphereShape3D = SphereShape3D.new()
	shpBall.radius = Grenade.FLT_RADIUS
	var prmBall: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmBall.shape = shpBall
	prmBall.transform.origin = vc3From
	prmBall.motion = vc3To - vc3From
	prmBall.collision_mask = INT_MASK
	return get_world_3d().direct_space_state.cast_motion(prmBall)[0]


func _speed() -> Vector3:
	return -nodCamera.global_basis.z.normalized() * resSettings.fltThrow + Vector3.UP * resSettings.fltLob


## The way one goes from there until it first touches something, step by step as the physics takes them.
func way(vc3From: Vector3, vc3Speed: Vector3) -> PackedVector3Array:
	var pckOut: PackedVector3Array = PackedVector3Array([vc3From])
	var vc3Fall: Vector3 = Vector3.DOWN * float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	var fltTick: float = 1.0 / float(Engine.physics_ticks_per_second)
	var vc3At: Vector3 = vc3From
	var vc3Last: Vector3 = vc3From
	for intI: int in range(ceili(FLT_AHEAD / fltTick)):
		vc3Speed += vc3Fall * fltTick
		vc3At += vc3Speed * fltTick
		if intI % 3 < 2:
			continue
		var fltFree: float = _free_share(vc3Last, vc3At)
		if fltFree < 1.0:
			pckOut.append(vc3Last.lerp(vc3At, fltFree))
			return pckOut
		pckOut.append(vc3At)
		vc3Last = vc3At
	return pckOut


## The cloud for one that is about to land there: one that is there already, or else one that has nothing to do, or else the first, which ends what it did.
func _cloud_for(enmKind: Kind, vc3At: Vector3) -> GasCloud:
	var nodBest: GasCloud = null
	for nodCloud: GasCloud in dicClouds[enmKind]:
		if not nodCloud.is_idle() and nodCloud.covers(vc3At):
			nodCloud.intAwaited += 1
			return nodCloud
		if nodBest == null and nodCloud.is_idle():
			nodBest = nodCloud
	if nodBest == null:
		nodBest = dicClouds[enmKind][0]
		dicClouds[enmKind].reverse()
	nodBest.intAwaited = 1
	nodBest.go_round(vc3At)
	return nodBest


# ---------------------------------------------------------------- what they do

## Smoke or tear gas starts coming out. False: its cloud is still finding the walls.
func let_out(nodBy: Grenade) -> bool:
	if not nodBy.nodCloud.bolReady:
		return false
	var bolSmoke: bool = nodBy.enmKind == Kind.SMOKE
	nodBy.nodCloud.intAwaited = maxi(nodBy.nodCloud.intAwaited - 1, 0)
	var bolWashed: bool = wash_at(nodBy.global_position) > FLT_CALM
	if bolWashed:
		strNote = "The rotor blows it away"
		fltNote = FLT_NOTE
	nodBy.nodCloud.release(nodBy.global_position, (resSettings.fltSmoke if bolSmoke else resSettings.fltGas) * (FLT_WASHED if bolWashed else 1.0), resSettings.fltSmokeStays if bolSmoke else resSettings.fltGasStays)
	nodBy.nodClink.stream = load("res://drow/sound/hiss.wav") as AudioStream
	nodBy.nodClink.pitch_scale = 1.0
	nodBy.nodClink.play()
	went_off.emit(nodBy.enmKind, nodBy.global_position)
	return true


## A disease cloud is about to come up there: it looks for the walls meanwhile. Then let it out.
func brew(vc3At: Vector3) -> GasCloud:
	return _cloud_for(Kind.DISEASE, vc3At)


## False: it is still finding the walls.
func let_disease_out(nodCloud: GasCloud, vc3At: Vector3) -> bool:
	if not nodCloud.bolReady:
		return false
	nodCloud.intAwaited = maxi(nodCloud.intAwaited - 1, 0)
	var resMagic: MagicSettings = MagicSettings.shared()
	nodCloud.release(vc3At + Vector3.UP * 0.1, resMagic.fltDiseaseBig * (FLT_WASHED if wash_at(vc3At) > FLT_CALM else 1.0), resMagic.fltDiseaseStays)
	went_off.emit(Kind.DISEASE, vc3At)
	return true


func go_off(nodBy: Grenade) -> void:
	var vc3At: Vector3 = nodBy.global_position
	nodBy.queue_free()
	if nodBy.enmKind == Kind.EXPLOSIVE:
		arrBooms[intBoom].go(vc3At)
		intBoom = (intBoom + 1) % INT_BLASTS
		_hurt_round(vc3At, nodBy.fltPower)
		WebPusher.explode(self, vc3At, 2.6, 3.0) # Blows smoke and gas aside.
	else:
		arrFlashes[intFlash].go(vc3At)
		intFlash = (intFlash + 1) % INT_BLASTS
		_blind_round(vc3At)
	if nodFight != null:
		nodFight.noise(nodRifle.nodBody, vc3At, resSettings.fltHeard)
	went_off.emit(nodBy.enmKind, vc3At)


## Everybody and everything a bullet can hurt, by how near they are and whether there is a wall in between. fltPower: how far and how hard, as a
## share of a thrown one.
func _hurt_round(vc3At: Vector3, fltPower: float) -> void:
	var vc3From: Vector3 = vc3At + Vector3.UP * 0.25
	var shpReach: SphereShape3D = SphereShape3D.new()
	shpReach.radius = resSettings.fltReach * fltPower
	var prmReach: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmReach.shape = shpReach
	prmReach.transform.origin = vc3From
	prmReach.collision_mask = Combat.INT_LAYER | Combat.INT_TEAM_LAYER
	var arrDone: Array[Object] = []
	var objBest: ShotHit = null
	for dicHit: Dictionary in get_world_3d().direct_space_state.intersect_shape(prmReach, 64):
		var nodWho: Node3D = dicHit["collider"] as Node3D
		if nodWho == null or arrDone.has(nodWho) or not nodWho.has_method("take_hit"):
			continue
		arrDone.append(nodWho)
		var nodHurt: HitBody = nodWho as HitBody
		var vc3To: Vector3 = nodHurt.chest() if nodHurt != null else nodWho.global_position + Vector3.UP * 0.1
		var fltShare: float = clampf(inverse_lerp(resSettings.fltReach * fltPower, resSettings.fltFull * fltPower, vc3From.distance_to(vc3To)), 0.0, 1.0)
		if nodHurt != null and nodHurt.enmSide == HitBody.Party.TEAM:
			fltShare *= resSettings.fltYouShare if nodHurt == nodRifle.nodBody else resSettings.fltTeamShare
		if fltShare <= 0.0 or not (_is_open(vc3From, vc3To) or (nodHurt != null and _is_open(vc3From, nodHurt.eye()))):
			continue
		var objHit: ShotHit = ShotHit.new()
		objHit.vc3At = vc3To
		objHit.vc3Way = vc3From.direction_to(vc3To)
		objHit.vc3Normal = -objHit.vc3Way
		objHit.fltDamage = resSettings.fltDamage * fltPower * fltShare
		objHit.fltBreaks = resSettings.fltBreaks
		objHit.bolBlast = true
		objHit.nodBy = nodRifle.nodBody if nodHurt != nodRifle.nodBody else null
		nodWho.call("take_hit", objHit)
		if nodHurt != nodRifle.nodBody and (objBest == null or objHit.enmResult > objBest.enmResult):
			objBest = objHit
	if objBest != null:
		nodRifle.landed.emit(objBest)
	var fltShock: float = clampf(1.0 - vc3At.distance_to(nodCamera.global_position) / 25.0, 0.0, 1.0)
	nodRifle.vc2Kick += Vector2(randf_range(-1.0, 1.0), randf_range(0.4, 1.0)) * 0.07 * fltShock * fltShock


func _is_open(vc3From: Vector3, vc3To: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, 1)).is_empty()


func _blind_round(vc3At: Vector3) -> void:
	var vc3From: Vector3 = vc3At + Vector3.UP * 0.25
	if nodFight != null:
		for nodBot: Fighter in nodFight.arrBots:
			var fltFar: float = nodBot.nodBody.eye().distance_to(vc3From)
			if nodBot.nodBody.enmSide == HitBody.Party.TEAM or nodBot.nodBody.bolDown or fltFar > resSettings.fltFlashReach or not _is_open(vc3From, nodBot.nodBody.eye()):
				continue
			var bolFaces: bool = (-nodBot.global_basis.z).dot(nodBot.nodBody.eye().direction_to(vc3From)) > -0.1
			nodBot.dazzle(lerpf(resSettings.fltBlindNear, resSettings.fltBlindFar, fltFar / resSettings.fltFlashReach) * (1.0 if bolFaces else 0.5))
	var vc3Eye: Vector3 = nodCamera.global_position
	var fltOff: float = vc3Eye.distance_to(vc3From)
	if fltOff > resSettings.fltFlashReach * 1.5 or not _is_open(vc3From, vc3Eye):
		return
	var bolSeen: bool = nodCamera.is_position_in_frustum(vc3From)
	var fltHow: float = clampf(1.4 - fltOff / (resSettings.fltFlashReach * 1.1), 0.0, 1.0) * (1.0 if bolSeen else 0.3)
	fltWhite = maxf(fltWhite, resSettings.fltWhite * fltHow)
	nodEars.volume_db = linear_to_db(maxf(fltHow, 0.01))
	nodEars.play()


# ---------------------------------------------------------------- what you see of it

func _process(fltDelta: float) -> void:
	fltWhite = maxf(fltWhite - fltDelta * lerpf(0.75, 0.3, fltWhite), 0.0)
	fltNote = maxf(fltNote - fltDelta, 0.0)
	bolShows = nodDial.is_pointing() and arrLeft[nodDial.picked().intWhich] > 0
	nodDots.visible = bolShows
	nodRing.visible = bolShows
	if not bolShows:
		vc3Lands = Vector3.INF
		return
	matDots.albedo_color = Color(ARR_COLOURS[nodDial.picked().intWhich], 0.85)
	var pckWay: PackedVector3Array = way(_hand(), _speed())
	vc3Lands = pckWay[-1]
	nodRing.global_position = vc3Lands
	var intDot: int = 0
	var fltOver: float = FLT_DOTS * 4.0 # Not in your face.
	for intI: int in range(1, pckWay.size()):
		var fltLong: float = pckWay[intI - 1].distance_to(pckWay[intI])
		while fltOver < fltLong and intDot < INT_DOTS:
			nodDots.multimesh.set_instance_transform(intDot, Transform3D(Basis.IDENTITY, pckWay[intI - 1].lerp(pckWay[intI], fltOver / fltLong)))
			intDot += 1
			fltOver += FLT_DOTS
		fltOver -= fltLong
	nodDots.multimesh.visible_instance_count = intDot


func _make_dots() -> void:
	matDots = StandardMaterial3D.new()
	matDots.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matDots.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matDots.disable_fog = true
	var mshDot: SphereMesh = SphereMesh.new()
	mshDot.radius = 0.028
	mshDot.height = 0.056
	mshDot.radial_segments = 8
	mshDot.rings = 4
	mshDot.material = matDots
	nodDots = MultiMeshInstance3D.new()
	nodDots.multimesh = MultiMesh.new()
	nodDots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	nodDots.multimesh.mesh = mshDot
	nodDots.multimesh.instance_count = INT_DOTS
	nodDots.top_level = true
	nodDots.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	nodDots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodDots.visible = false
	add_child(nodDots)
	var mshRing: TorusMesh = TorusMesh.new()
	mshRing.inner_radius = 0.24
	mshRing.outer_radius = 0.3
	mshRing.material = matDots
	nodRing = MeshInstance3D.new()
	nodRing.mesh = mshRing
	nodRing.top_level = true
	nodRing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodRing.visible = false
	add_child(nodRing)


func _make_sound(strPath: String, fltLoud: float) -> AudioStreamPlayer:
	var nodOut: AudioStreamPlayer = AudioStreamPlayer.new()
	nodOut.stream = load(strPath) as AudioStream
	nodOut.bus = &"Effects"
	nodOut.volume_db = fltLoud
	add_child(nodOut)
	return nodOut
