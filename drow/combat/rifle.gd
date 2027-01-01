class_name Rifle
extends Node3D
## Your guns: a child of the camera. You carry two, on a dial on one key (KeyDial); which two, and which is the tap, is their DialList's order. Fires while DrowControls' "drow_fire" is held, aims with "drow_aim", reloads with "drow_reload" or when empty.
## In a team mate's body you have their rifle, and yours wait for you (swap_with).
##
## Bullets go from the middle of the view, not the muzzle, so they land where the crosshair is; the tracer starts at the muzzle. Whoever
## carries it (DrowPlayer, RangePlayer) sets nodWalker and bolReady each tick, turns the view by what kicked() says, adds vc2Kick to it, and
## asks look_share() and is_busy(); PlayerPace asks aimed_walk(). The numbers are in RifleSettings, a file for each gun.

## The view turns for good by this much (x: to the left, y: up), radians.
signal kicked(vc2Turn: Vector2)
signal landed(objHit: ShotHit)

## Where the rifle is carried; the others: RifleModel.hold_of().
const VC3_HIP: Vector3 = Vector3(0.17, -0.17, -0.42)
## Reloading: how far it moves, and turns.
const VC3_RELOAD: Vector3 = Vector3(-0.05, 0.05, -0.03)
const VC3_RELOAD_TURN: Vector3 = Vector3(0.3, 0.3, -0.5)
## Changing guns, or throwing something: how far down it goes, and turns.
const VC3_AWAY: Vector3 = Vector3(0.05, -0.34, 0.08)
const VC3_AWAY_TURN: Vector3 = Vector3(-0.7, 0.25, 0.0)
## A pull on the trigger counts for this long, if the gun isn't ready for the next shot yet, seconds.
const FLT_EAGER: float = 0.14
## After a shot the shotgun's pump goes back and forth between these, seconds, this far, metres.
const VC2_PUMP: Vector2 = Vector2(0.2, 0.52)
const FLT_PUMP: float = 0.085
## Every gun of yours, by the name it is saved under: the first two are what you start with.
const DIC_GUNS: Dictionary[String, String] = {
	"rifle": "res://drow/combat/rifle.tres",
	"silenced_pistol": "res://drow/combat/weapons/silenced_pistol.tres",
	"smg": "res://drow/combat/weapons/smg.tres",
	"shotgun": "res://drow/combat/weapons/shotgun.tres",
	"machine_gun": "res://drow/combat/weapons/machine_gun.tres",
}
const INT_CARRIES: int = 2


## One you have with you.
class Gun:
	extends RefCounted
	var strKey: String = ""
	var resGun: RifleSettings
	var intLeft: int = 0

	func _init(strNewKey: String, resNewGun: RifleSettings) -> void:
		strKey = strNewKey
		resGun = resNewGun
		intLeft = resGun.intMagazine

## Nearer to a wall than this, the rifle comes back towards you, metres.
const FLT_WALL: float = 1.05

## The one in your hands.
var resSettings: RifleSettings
var objHold: RifleModel.Hold
var nodDial: KeyDial = KeyDial.new()
## All of them, for the test range, instead of two.
var bolCarriesAll: bool = false
var arrGuns: Array[Gun] = []
var objGun: Gun
## The one that is coming up, or null, and how long until it is there.
var objNext: Gun
var fltChange: float = 0.0
## You are in somebody else's body, with their rifle.
var bolBorrowed: bool = false
## The left hand has something else to do (Grenades): no firing, aiming or reloading.
var bolHandAway: bool = false
var fltAway: float = 0.0
## The trigger was pulled this long ago, for guns that fire once a pull; since the last shot, for the pump.
var fltPulled: float = 1.0
var fltSinceShot: float = 10.0
## Up in front of you to load one at a time: 0 to 1.
var fltLoading: float = 0.0
var nodCamera: Camera3D
var nodCombat: Combat
var nodWalker: WalkController
## Yours, so that others know who fires at them.
var nodBody: HitBody
## Whether you could shoot now: on your feet, no menu open.
var bolReady: bool = false
## You are at a gun that is not this one: the crosshair stays, for it.
var bolMounted: bool = false
## How far off the middle that gun's shots can go, degrees.
var fltMountedSpread: float = 0.0
## How wide you see at that gun, degrees: less is zoomed in.
var fltMountedView: float = 75.0
var intRounds: int = 0
var fltReload: float = 0.0
## From the hip (0) to aiming (1).
var fltAim: float = 0.0
## What the last shots added to the spread, degrees.
var fltBloom: float = 0.0
## How far the view is off from recoil that comes back by itself (x: to the left, y: up), radians.
var vc2Kick: Vector2 = Vector2.ZERO
var bolFiring: bool = false
var fltWait: float = 0.0
var fltShove: float = 0.0
var fltWallShove: float = 0.0
var fltFlash: float = 0.0
var fltUsualView: float = 75.0
var vc2Lag: Vector2 = Vector2.ZERO
var vc2LastLook: Vector2 = Vector2.ZERO
var bolDryClicked: bool = false
var nodModel: Node3D
var nodPump: Node3D
var vc3Pump: Vector3 = Vector3.ZERO
## What was in your hands when you left your body.
var objMine: Gun
var nodArms: OwnArms
var nodFlash: MeshInstance3D
var nodFlashLight: OmniLight3D
var nodShot: AudioStreamPlayer
var nodHands: AudioStreamPlayer


func setup(nodNewCamera: Camera3D, nodNewCombat: Combat) -> void:
	nodCamera = nodNewCamera
	nodCombat = nodNewCombat
	fltUsualView = nodCamera.fov
	_make_flash()
	nodShot = _make_sound(6)
	nodHands = _make_sound(2)
	nodDial.name = "WeaponsDial"
	nodDial.setup(weapons_list(), is_free)
	nodDial.objList.intOnKey = 0 if bolCarriesAll else INT_CARRIES
	nodDial.chosen.connect(func(objChoice: DialList.Choice) -> void: take(objChoice.strKey))
	nodDial.objList.changed.connect(_pack)
	add_child(nodDial)
	_pack()
	position = objHold.vc3Hip


# ---------------------------------------------------------------- which gun

## What is on the key, as the game comes: the first two are what you carry. Only one of them all is heavy, so it is never two heavy ones.
static func weapons_list() -> DialList:
	var arrAll: Array[DialList.Choice] = []
	for strKey: String in DIC_GUNS:
		var resGun: RifleSettings = load(DIC_GUNS[strKey]) as RifleSettings
		arrAll.append(DialList.Choice.new(arrAll.size(), strKey, resGun.strName, "%s. %s" % [resGun.weight_name().capitalize(), resGun.strHint]))
	return DialList.shared("weapons", "Weapons", "drow_weapons", arrAll)


## Takes along what the list says now. Whatever you had already keeps the rounds in it; if the one in your hands stays behind, you have the first.
func _pack() -> void:
	if bolBorrowed:
		return
	var arrWere: Array[Gun] = arrGuns
	arrGuns = []
	for objChoice: DialList.Choice in nodDial.objList.on_key():
		var objNew: Gun = null
		for objWas: Gun in arrWere:
			if objWas.strKey == objChoice.strKey:
				objNew = objWas
		arrGuns.append(objNew if objNew != null else Gun.new(objChoice.strKey, load(DIC_GUNS[objChoice.strKey]) as RifleSettings))
	if objNext != null and not arrGuns.has(objNext):
		objNext = null
		fltChange = 0.0
	if not arrGuns.has(objGun):
		_hold(arrGuns[0])


## Everything loaded again, and the first in your hands: for another go.
func refill() -> void:
	bolBorrowed = false
	arrGuns.clear()
	objGun = null
	_pack()


## Both hands free, to change guns or throw something.
func is_free() -> bool:
	return bolReady and not bolBorrowed and not bolHandAway


## Puts the one in your hands away and takes this one. Breaks off a reload.
func take(strKey: String) -> void:
	var objNow: Gun = objNext if objNext != null else objGun
	for objNew: Gun in arrGuns:
		if objNew.strKey == strKey and objNew != objNow:
			objNext = objNew
			fltChange = objNew.resGun.fltDraw
			fltReload = 0.0
			nodHands.stop()


## This one is in your hands from now on.
func _hold(objNew: Gun) -> void:
	if objGun != null:
		objGun.intLeft = intRounds
	objGun = objNew
	resSettings = objGun.resGun
	intRounds = objGun.intLeft
	objHold = RifleModel.hold_of(resSettings.enmLook)
	fltReload = 0.0
	fltLoading = 0.0
	fltBloom = 0.0
	fltWait = 0.0
	fltPulled = 1.0
	fltSinceShot = 10.0
	if nodModel != null:
		remove_child(nodModel)
		nodModel.queue_free()
	nodModel = RifleModel.make(RifleModel.INT_RENDER_LAYER, resSettings.enmLook)
	add_child(nodModel)
	nodPump = nodModel.get_node_or_null("Pump") as Node3D
	vc3Pump = nodPump.position if nodPump != null else Vector3.ZERO
	if nodArms == null:
		nodArms = OwnArms.new()
		nodCamera.add_child(nodArms)
		nodArms.setup(nodModel)
	else:
		nodArms.take_rifle(nodModel)
	nodArms.objHold = objHold
	nodFlash.position = Vector3(0.0, objHold.fltBarrel, -objHold.fltMuzzle)
	nodFlashLight.position = nodFlash.position + Vector3(0.0, 0.05, -0.2)
	nodShot.stream = load(resSettings.strShot) as AudioStream
	nodShot.volume_db = resSettings.fltVolume
	nodHands.stream = load(resSettings.strReload) as AudioStream


# ---------------------------------------------------------------- asking

## Looking round, as a share of the usual: slower while aiming.
func look_share() -> float:
	if bolMounted:
		return tan(deg_to_rad(fltMountedView * 0.5)) / tan(deg_to_rad(fltUsualView * 0.5))
	return lerpf(1.0, resSettings.fltAimedLook, fltAim)


## How fast you walk with it up or down, from your usual walk and the one while aiming a rifle (PlayerPace). Lighter guns slow you less.
func aimed_walk(fltUsual: float, fltAimedRifle: float) -> float:
	return lerpf(fltUsual, minf(fltAimedRifle * resSettings.fltAimedWalk / RifleSettings.FLT_RIFLE_AIMED_WALK, fltUsual), fltAim)


## Firing or aiming: no running.
func is_busy() -> bool:
	return bolFiring or fltAim > 0.1


func is_reloading() -> bool:
	return fltReload > 0.0


## How far off the middle a shot can go now, degrees.
func spread() -> float:
	if bolMounted:
		return fltMountedSpread
	var fltMoves: float = clampf(nodWalker.fltSpeed / nodWalker.fltRunSpeed, 0.0, 1.0) if nodWalker != null else 0.0
	return lerpf(resSettings.fltHip, resSettings.fltAimed, fltAim) + (fltMoves * resSettings.fltMoving + fltBloom) * lerpf(1.0, 0.35, fltAim)


func reload() -> void:
	if is_reloading() or objNext != null or intRounds >= resSettings.intMagazine:
		return
	fltReload = resSettings.fltReloadSeconds
	nodHands.play()


## You go into a team mate (bolOut), and have their rifle with what is in it, or you are back, and they have it again (DreamWalk). Yours stay as you left
## them: your body fights on with a rifle like the team's.
func swap_with(nodMate: Fighter, bolOut: bool) -> void:
	objNext = null
	fltChange = 0.0
	if bolOut:
		objGun.intLeft = intRounds
		objMine = objGun
		bolBorrowed = true
		var objTheirs: Gun = Gun.new("rifle", load(DIC_GUNS["rifle"]) as RifleSettings)
		objTheirs.intLeft = mini(nodMate.intRounds, objTheirs.resGun.intMagazine)
		_hold(objTheirs)
		fltReload = minf(maxf(nodMate.fltReload, 0.0), resSettings.fltReloadSeconds)
		nodMate.intRounds = nodMate.resFighter.resRifle.intMagazine
		nodMate.fltReload = 0.0
	else:
		nodMate.intRounds = intRounds
		nodMate.fltReload = fltReload
		bolBorrowed = false
		_hold(objMine)
		_pack() # In case you changed what you carry meanwhile.
	fltAim = 0.0
	vc2Kick = Vector2.ZERO


## Your left hand gives a signal, if it is free: not while you fire, aim or reload.
func signal_with(enmSign: PersonAnimator.Sign) -> void:
	if bolReady and not is_busy() and not is_reloading() and not bolHandAway and objNext == null:
		nodArms.signal_with(enmSign)


func _physics_process(fltDelta: float) -> void:
	if nodCamera == null:
		return
	visible = bolReady
	nodArms.visible = bolReady
	if is_busy() or is_reloading() or not bolReady:
		nodArms.stop_signal()
	_change(fltDelta)
	var bolHands: bool = bolReady and objNext == null and not bolHandAway
	var bolAims: bool = bolHands and not is_reloading() and Input.is_action_pressed("drow_aim")
	fltAim = move_toward(fltAim, 1.0 if bolAims else 0.0, fltDelta / resSettings.fltAimSeconds)
	fltBloom = maxf(fltBloom - resSettings.fltSettles * fltDelta, 0.0)
	fltWait = maxf(fltWait - fltDelta, -fltDelta) # Below 0: what is left of this tick counts towards the next shot.
	if is_reloading():
		fltReload -= fltDelta
		if fltReload <= 0.0:
			_loaded()
	# One by one: a pull on the trigger is enough of it.
	if is_reloading() and resSettings.bolSingly and intRounds > 0 and Input.is_action_just_pressed("drow_fire"):
		fltReload = 0.0
	# Just pressed counts too: a quick click can be over again before the next tick.
	bolFiring = bolHands and not is_reloading() and (Input.is_action_pressed("drow_fire") or Input.is_action_just_pressed("drow_fire"))
	fltPulled = 0.0 if bolFiring and Input.is_action_just_pressed("drow_fire") else fltPulled + fltDelta
	fltSinceShot += fltDelta
	if not bolFiring:
		bolDryClicked = false
		if bolHands and Input.is_action_just_pressed("drow_reload"):
			reload()
		return
	if intRounds <= 0:
		if not bolDryClicked:
			bolDryClicked = true
			reload()
		return
	if fltWait <= 0.0 and (resSettings.bolAutomatic or fltPulled < FLT_EAGER):
		fltPulled = 1.0
		fltWait += 60.0 / resSettings.fltRoundsPerMinute
		_fire()


## The magazine is in, or one more shell: then the next, until it is full.
func _loaded() -> void:
	fltReload = 0.0
	if not resSettings.bolSingly:
		intRounds = resSettings.intMagazine
		return
	intRounds += 1
	reload()


## The old gun goes down, and half way the new one comes up.
func _change(fltDelta: float) -> void:
	if objNext == null:
		return
	fltChange -= fltDelta
	if objGun != objNext and fltChange <= objNext.resGun.fltDraw * 0.5:
		_hold(objNext)
	if fltChange <= 0.0:
		objNext = null
		fltChange = 0.0


func _fire() -> void:
	intRounds -= 1
	fltSinceShot = 0.0
	# Evenly over the circle.
	var vc2Off: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * deg_to_rad(spread())
	var basView: Basis = nodCamera.global_basis.orthonormalized()
	var arrSkip: Array[RID] = []
	if nodWalker != null:
		arrSkip.append(nodWalker.get_rid())
	var objBest: ShotHit = null
	for intI: int in range(resSettings.intPellets):
		var vc2One: Vector2 = vc2Off
		if resSettings.intPellets > 1:
			vc2One += Vector2.from_angle(randf() * TAU) * sqrt(randf()) * deg_to_rad(resSettings.fltPelletSpread)
		var vc3Way: Vector3 = (basView * Vector3(tan(vc2One.x), tan(vc2One.y), -1.0)).normalized()
		var objHit: ShotHit = nodCombat.shoot(nodCamera.global_position, vc3Way, nodFlash.global_position, resSettings, arrSkip, Combat.INT_SHOT_MASK, nodBody, intI > 1)
		if objHit != null and (objBest == null or objHit.enmResult > objBest.enmResult):
			objBest = objHit
	if objBest != null:
		landed.emit(objBest)
	fltBloom = minf(fltBloom + resSettings.fltPerShot, resSettings.fltMostBloom)
	var vc2Shot: Vector2 = Vector2(randf_range(-1.0, 1.0) * resSettings.fltKickSide, resSettings.fltKickUp * randf_range(0.85, 1.15))
	vc2Shot *= deg_to_rad(1.0) * lerpf(1.0, resSettings.fltAimedKick, fltAim)
	vc2Kick += vc2Shot * (1.0 - resSettings.fltKickStays)
	kicked.emit(vc2Shot * resSettings.fltKickStays)
	fltShove = resSettings.fltShove
	fltFlash = 0.045 if resSettings.fltLoud > RifleSettings.FLT_QUIET else 0.0
	nodFlash.rotation.z = randf() * TAU
	nodShot.pitch_scale = randf_range(0.96, 1.04)
	nodShot.play()


## What you see of it: back from the shot, lagging behind your turns, up in front of you to reload, at the eye to aim; and your hands on it.
func _process(fltDelta: float) -> void:
	if nodCamera == null:
		return
	vc2Kick *= exp(-resSettings.fltKickBack * fltDelta)
	fltShove *= exp(-16.0 * fltDelta)
	nodFlash.visible = fltFlash > 0.0
	nodFlashLight.visible = fltFlash > 0.0
	nodFlash.scale = Vector3.ONE * lerpf(1.0, 0.45, fltAim) # Smaller while aiming, or you can't see what you shoot at.
	fltFlash = maxf(fltFlash - fltDelta, 0.0) # After showing it, so that even a slow frame has it once.
	nodCamera.fov = fltMountedView if bolMounted else lerpf(fltUsualView, resSettings.fltAimedView, smoothstep(0.0, 1.0, fltAim))
	var vc2Look: Vector2 = Vector2(nodCamera.global_rotation.y, nodCamera.global_rotation.x)
	var vc2Turned: Vector2 = Vector2(wrapf(vc2Look.x - vc2LastLook.x, -PI, PI), vc2Look.y - vc2LastLook.y)
	vc2LastLook = vc2Look
	vc2Lag = ((vc2Lag + vc2Turned * 0.35) * exp(-10.0 * fltDelta)).limit_length(0.09)
	var fltLoose: float = lerpf(1.0, 0.25, fltAim)
	fltWallShove = lerpf(fltWallShove, _wall_shove(), 1.0 - exp(-14.0 * fltDelta))
	# Up in front of you to reload, turned so that you see the magazine.
	var fltThrough: float = 1.0 - fltReload / resSettings.fltReloadSeconds if is_reloading() else 0.0
	var fltUp: float = smoothstep(0.0, 0.16, fltThrough) - smoothstep(0.84, 1.0, fltThrough)
	var fltTap: float = _tap(fltThrough, 0.526) + 0.7 * _tap(fltThrough, 0.82) # The magazine going in, and the bolt.
	if resSettings.bolSingly:
		fltLoading = move_toward(fltLoading, 1.0 if is_reloading() else 0.0, fltDelta * 5.0)
		fltUp = smoothstep(0.0, 1.0, fltLoading)
		fltTap = 0.5 * _tap(fltThrough, 0.92)
	fltAway = lerpf(fltAway, 0.45 if bolHandAway else 0.0, 1.0 - exp(-12.0 * fltDelta))
	var fltGone: float = fltAway
	if objNext != null:
		fltGone = maxf(fltGone, 1.0 - absf(2.0 * fltChange / objNext.resGun.fltDraw - 1.0))
	fltGone = smoothstep(0.0, 1.0, fltGone)
	position = objHold.vc3Hip.lerp(Vector3(0.0, -objHold.fltSight, -objHold.fltAimed), smoothstep(0.0, 1.0, fltAim)) + VC3_RELOAD * fltUp + VC3_AWAY * fltGone \
			+ Vector3(0.0, 0.012 * fltTap, fltShove + fltWallShove)
	rotation = Vector3(-vc2Lag.y * fltLoose + fltShove * 0.6 * fltLoose, -vc2Lag.x * fltLoose, 0.0) + VC3_RELOAD_TURN * fltUp + VC3_AWAY_TURN * fltGone + Vector3(0.05 * fltTap, 0.0, 0.0)
	nodArms.fltPump = 0.0
	if nodPump != null:
		nodArms.fltPump = FLT_PUMP * sin(PI * clampf(inverse_lerp(VC2_PUMP.x, VC2_PUMP.y, fltSinceShot), 0.0, 1.0))
		nodPump.position = vc3Pump + Vector3(0.0, 0.0, nodArms.fltPump)
	if resSettings.bolSingly:
		nodArms.load_one(fltThrough if is_reloading() else -1.0, fltDelta)
	nodArms.hold(transform, fltThrough if is_reloading() and not resSettings.bolSingly else -1.0, fltDelta)


## A jolt at fltAt that is gone soon after.
static func _tap(fltNow: float, fltAt: float) -> float:
	var fltSince: float = (fltNow - fltAt) / 0.03
	return fltSince * exp(1.0 - fltSince) if fltSince > 0.0 else 0.0


## How far it has to come back so as not to stick through what is in front of you, metres.
func _wall_shove() -> float:
	if nodWalker == null or not bolReady:
		return 0.0
	var vc3From: Vector3 = nodCamera.global_position
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, vc3From - nodCamera.global_basis.z * FLT_WALL, Combat.INT_SHOT_MASK, [nodWalker.get_rid()])
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	return 0.0 if dicHit.is_empty() else clampf(FLT_WALL - vc3From.distance_to(dicHit["position"]), 0.0, 0.42)


## The picture of a muzzle flash.
static func glow() -> Texture2D:
	var resGlow: Gradient = Gradient.new()
	resGlow.colors = PackedColorArray([Color(1.0, 0.95, 1.0, 1.0), Color(0.6, 0.2, 1.0, 0.0)])
	var texGlow: GradientTexture2D = GradientTexture2D.new()
	texGlow.gradient = resGlow
	texGlow.fill = GradientTexture2D.FILL_RADIAL
	texGlow.fill_from = Vector2(0.5, 0.5)
	texGlow.fill_to = Vector2(1.0, 0.5)
	return texGlow


func _make_flash() -> void:
	var matGlow: StandardMaterial3D = StandardMaterial3D.new()
	matGlow.albedo_texture = glow()
	matGlow.albedo_color = Color(2.0, 2.0, 2.0)
	matGlow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matGlow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matGlow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	matGlow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mshGlow: QuadMesh = QuadMesh.new()
	mshGlow.size = Vector2(0.26, 0.17)
	mshGlow.material = matGlow
	nodFlash = MeshInstance3D.new()
	nodFlash.mesh = mshGlow
	nodFlash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodFlash.visible = false
	add_child(nodFlash)
	nodFlashLight = OmniLight3D.new()
	nodFlashLight.light_color = Color(0.8, 0.55, 1.0)
	nodFlashLight.light_energy = 2.5
	nodFlashLight.omni_range = 9.0
	nodFlashLight.light_cull_mask = 0xFFFFF & ~RifleModel.INT_RENDER_LAYER # This near, it would turn the rifle white.
	nodFlashLight.visible = false
	add_child(nodFlashLight)


func _make_sound(intAtOnce: int) -> AudioStreamPlayer:
	var nodOut: AudioStreamPlayer = AudioStreamPlayer.new()
	nodOut.bus = &"Effects"
	nodOut.max_polyphony = intAtOnce
	add_child(nodOut)
	return nodOut
