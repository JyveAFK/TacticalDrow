class_name Rifle
extends Node3D
## Your guns: a child of the camera. You carry two, on a dial on one key (KeyDial); which two, and which is the tap, is their DialList's order. Fires while DrowControls' "drow_fire" is held, aims with "drow_aim", reloads with "drow_reload" or when empty.
## In a team mate's body you have the two guns of their class (TeamClass) on the same key, and yours wait for you (swap_with). Grenades and gas that a gun
## fires are Grenades' (launched).
##
## Bullets go from the middle of the view, not the muzzle, so they land where the crosshair is; the tracer starts at the muzzle. Whoever
## carries it (DrowPlayer, RangePlayer) sets nodWalker and bolReady each tick, turns the view by what kicked() says, adds vc2Kick to it, and
## asks look_share() and is_busy(); PlayerPace asks aimed_walk(). The numbers are in RifleSettings, a file for each gun.

## The view turns for good by this much (x: to the left, y: up), radians.
signal kicked(vc2Turn: Vector2)
signal landed(objHit: ShotHit)
## A grenade or a can of gas left the barrel.
signal launched(resGun: RifleSettings, vc3From: Vector3, vc3Way: Vector3)

## Reloading: how far it moves, and turns.
const VC3_RELOAD: Vector3 = Vector3(-0.05, 0.05, -0.03)
const VC3_RELOAD_TURN: Vector3 = Vector3(0.3, 0.3, -0.5)
## The same for one that is loaded on top, and for one that goes down out of sight for it.
const VC3_TOP: Vector3 = Vector3(-0.06, 0.03, -0.02)
const VC3_TOP_TURN: Vector3 = Vector3(0.05, 0.3, 0.35)
const VC3_LOWER: Vector3 = Vector3(0.02, -0.5, 0.1)
const VC3_LOWER_TURN: Vector3 = Vector3(-0.8, 0.2, 0.0)
## Left-handed: everything you see of the gun and your arms the other way round.
const VC3_MIRROR: Vector3 = Vector3(-1.0, 1.0, 1.0)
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
## Those of the classes: on the test range you have them all, in a mission whoever you are in has them.
const DIC_CLASS_GUNS: Dictionary[String, String] = {
	"minigun": "res://drow/combat/weapons/minigun.tres",
	"grenade_launcher": "res://drow/combat/weapons/grenade_launcher.tres",
	"burst_rifle": "res://drow/combat/weapons/burst_rifle.tres",
	"crossbow": "res://drow/combat/weapons/crossbow.tres",
	"compact_smg": "res://drow/combat/weapons/compact_smg.tres",
	"arc_gun": "res://drow/combat/weapons/arc_gun.tres",
	"gas_launcher": "res://drow/combat/weapons/gas_launcher.tres",
	"lightning_wand": "res://drow/combat/weapons/lightning_wand.tres",
}
## Taken from a boss (BossSpoils): a third one, once it is yours.
const DIC_SPOILS: Dictionary[String, String] = {
	"chairmans_gun": "res://drow/boss/chairmans_gun.tres",
}
const INT_CARRIES: int = 2
## The barrels of a minigun: turns a second at full speed, and how much longer they take to stop than to start.
const FLT_TURNS: float = 9.0
const FLT_SPINS_DOWN: float = 1.6


## One you have with you.
class Gun:
	extends RefCounted
	var strKey: String = ""
	var resGun: RifleSettings
	var intLeft: int = 0
	## As many more besides; less than 0: no end of them.
	var intSpare: int = -1

	func _init(strNewKey: String, resNewGun: RifleSettings) -> void:
		strKey = strNewKey
		resGun = resNewGun
		intLeft = resGun.intMagazine
		intSpare = resGun.intSpare

	func is_empty() -> bool:
		return intLeft <= 0 and intSpare == 0

## Nearer to a wall than this, the rifle comes back towards you, metres.
const FLT_WALL: float = 1.05

## The one in your hands.
var resSettings: RifleSettings
var objHold: RifleModel.Hold
var nodDial: KeyDial = KeyDial.new()
## The same key while you are in a team mate: their two.
var nodTheirDial: KeyDial = KeyDial.new()
## All of them, for the test range, instead of two.
var bolCarriesAll: bool = false
var arrGuns: Array[Gun] = []
var objGun: Gun
## The one that is coming up, or null, and how long until it is there.
var objNext: Gun
var fltChange: float = 0.0
## You are in somebody else's body, with their guns.
var bolBorrowed: bool = false
## The left hand has something else to do (Grenades): no firing, aiming or reloading.
var bolHandAway: bool = false
## It is throwing one, not only aiming it.
var bolThrowing: bool = false
## It casts a spell (Spells). A gun for one hand goes on firing meanwhile.
var bolCasts: bool = false
var fltAway: float = 0.0
## The trigger was pulled this long ago, for guns that fire once a pull; since the last shot, for the pump.
var fltPulled: float = 1.0
var fltSinceShot: float = 10.0
## How many of this burst are still to come, and how fast the barrels turn, 0 to 1.
var intBurst: int = 0
var fltSpin: float = 0.0
var fltTurned: float = 0.0
## Firing uses nothing up and the barrels turn at once (ClassAbilities).
var bolUnbound: bool = false
## You aim with a gun that heals; and whom it heals now, or null (ClassAbilities).
var bolMends: bool = false
var nodMends: HitBody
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
var nodBarrels: Node3D
var vc3Pump: Vector3 = Vector3.ZERO
## What was in your hands when you left your body.
var objMine: Gun
var arrMine: Array[Gun] = []
var nodArms: OwnArms
var nodFlash: MeshInstance3D
var nodFlashLight: OmniLight3D
var nodShot: AudioStreamPlayer
var nodHands: AudioStreamPlayer
var nodWhirr: AudioStreamPlayer


func setup(nodNewCamera: Camera3D, nodNewCombat: Combat) -> void:
	nodCamera = nodNewCamera
	nodCombat = nodNewCombat
	fltUsualView = nodCamera.fov
	_make_flash()
	nodShot = _make_sound(6)
	nodHands = _make_sound(2)
	nodWhirr = _make_sound(1)
	var resWhirr: AudioStreamWAV = (load("res://drow/sound/barrels.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	resWhirr.loop_mode = AudioStreamWAV.LOOP_FORWARD
	resWhirr.loop_end = floori(resWhirr.get_length() * float(resWhirr.mix_rate))
	nodWhirr.stream = resWhirr
	nodDial.name = "WeaponsDial"
	nodDial.setup(all_list() if bolCarriesAll else weapons_list(), func() -> bool: return not bolBorrowed and can_change())
	nodDial.objList.intOnKey = 0 if bolCarriesAll else INT_CARRIES
	nodTheirDial.name = "TheirWeaponsDial"
	nodTheirDial.setup(DialList.new(), func() -> bool: return bolBorrowed and can_change())
	nodTheirDial.objList.strAction = "drow_weapons"
	nodTheirDial.chosen.connect(func(objChoice: DialList.Choice) -> void: take(objChoice.strKey))
	add_child(nodTheirDial)
	nodDial.objList.arrFound.clear() # The list outlives the world.
	nodDial.chosen.connect(func(objChoice: DialList.Choice) -> void: take(objChoice.strKey))
	nodDial.objList.changed.connect(_pack)
	add_child(nodDial)
	_pack()
	position = objHold.vc3Hip


# ---------------------------------------------------------------- which gun

## What is on the key, as the game comes: the first two are what you carry. Only one of them all is heavy, so it is never two heavy ones.
static func weapons_list() -> DialList:
	return DialList.shared("weapons", "Weapons", "drow_weapons", choices(DIC_GUNS.keys()))


## For the test range: the classes' guns too.
static func all_list() -> DialList:
	return DialList.shared("weapons_range", "Weapons", "drow_weapons", choices(DIC_GUNS.keys() + DIC_CLASS_GUNS.keys()))


static func choices(arrKeys: Array) -> Array[DialList.Choice]:
	var arrAll: Array[DialList.Choice] = []
	for strKey: String in arrKeys:
		var resGun: RifleSettings = settings_of(strKey)
		arrAll.append(DialList.Choice.new(arrAll.size(), strKey, resGun.strName, "%s. %s" % [resGun.weight_name().capitalize(), resGun.strHint]))
	return arrAll


static func settings_of(strKey: String) -> RifleSettings:
	return load(DIC_GUNS.get(strKey, DIC_CLASS_GUNS.get(strKey, DIC_SPOILS.get(strKey, ""))) as String) as RifleSettings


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
		arrGuns.append(objNew if objNew != null else Gun.new(objChoice.strKey, settings_of(objChoice.strKey)))
	if objNext != null and not arrGuns.has(objNext):
		objNext = null
		fltChange = 0.0
	if not arrGuns.has(objGun):
		_hold(arrGuns[0])


## One you found, on your key after the two you carry until the mission is over (refill). In a mate's body it waits for you with yours.
func find_gun(strKey: String) -> void:
	nodDial.objList.arrFound.append(choices([strKey])[0])
	_pack()


## Everything loaded again, and the first in your hands: for another go.
func refill() -> void:
	nodDial.objList.arrFound.clear()
	bolBorrowed = false
	arrGuns.clear()
	objGun = null
	_pack()


## Both hands are on your gun.
func is_free() -> bool:
	return bolReady and not bolBorrowed and not is_hand_away()


## To another gun. Also with a grenade in hand that you only aim: you put it back then.
func can_change() -> bool:
	return bolReady and not bolThrowing and not (bolCasts and not objHold.bolOneHand)


## The gun can't be used for what the left hand does.
func is_hand_away() -> bool:
	return bolHandAway or (bolCasts and not objHold.bolOneHand)


## The key's dial now: yours, or that of whoever you are in.
func dial() -> KeyDial:
	return nodTheirDial if bolBorrowed else nodDial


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
	intBurst = 0
	fltSpin = 0.0
	if nodModel != null:
		remove_child(nodModel)
		nodModel.queue_free()
	nodModel = RifleModel.make(RifleModel.INT_RENDER_LAYER, resSettings.enmLook)
	add_child(nodModel)
	nodPump = nodModel.get_node_or_null("Pump") as Node3D
	vc3Pump = nodPump.position if nodPump != null else Vector3.ZERO
	nodBarrels = nodModel.get_node_or_null("Barrels") as Node3D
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
	return bolFiring or fltAim > 0.1 or intBurst > 0


func is_reloading() -> bool:
	return fltReload > 0.0


## How far off the middle a shot can go now, degrees.
func spread() -> float:
	if bolMounted:
		return fltMountedSpread
	var fltMoves: float = clampf(nodWalker.fltSpeed / nodWalker.fltRunSpeed, 0.0, 1.0) if nodWalker != null else 0.0
	return (lerpf(resSettings.fltHip, resSettings.fltAimed, fltAim) + (fltMoves * resSettings.fltMoving + fltBloom) * lerpf(1.0, 0.35, fltAim)) * (nodBody.objBoosts.less(&"steady") if nodBody != null else 1.0)


func reload() -> void:
	if is_reloading() or objNext != null or intRounds >= resSettings.intMagazine or objGun.intSpare == 0:
		return
	fltReload = resSettings.fltReloadSeconds
	intBurst = 0
	nodHands.play()


## You go into a team mate (bolOut), and have their guns with what is in them, or you are back, and they have them again (DreamWalk). The first is the one
## they fight with by themselves: as full as they had it. Yours stay as you left them: your body fights on with a rifle like the team's.
func swap_with(nodMate: TeamMate, bolOut: bool) -> void:
	objNext = null
	fltChange = 0.0
	if bolOut:
		objGun.intLeft = intRounds
		objMine = objGun
		arrMine = arrGuns
		bolBorrowed = true
		arrGuns = nodMate.arrGuns
		nodTheirDial.objList.arrChoices = choices(nodMate.resClass.arrGuns)
		var fltThrough: float = clampf(nodMate.fltReload / nodMate.resFighter.resRifle.fltReloadSeconds, 0.0, 1.0)
		arrGuns[0].intLeft = ceili(float(nodMate.intRounds) / float(nodMate.resFighter.resRifle.intMagazine) * float(arrGuns[0].resGun.intMagazine))
		_hold(arrGuns[0])
		if intRounds < resSettings.intMagazine:
			fltReload = fltThrough * resSettings.fltReloadSeconds
		nodMate.outfit(true)
	else:
		nodMate.outfit(false)
		var bolFirst: bool = objGun == arrGuns[0]
		objGun.intLeft = intRounds
		nodMate.intRounds = floori(float(arrGuns[0].intLeft) / float(arrGuns[0].resGun.intMagazine) * float(nodMate.resFighter.resRifle.intMagazine))
		nodMate.fltReload = fltReload / resSettings.fltReloadSeconds * nodMate.resFighter.resRifle.fltReloadSeconds if bolFirst else 0.0
		bolBorrowed = false
		bolUnbound = false
		nodMends = null
		arrGuns = arrMine
		objGun = null # Theirs is put away already.
		_hold(objMine)
		_pack() # In case you changed what you carry meanwhile.
	fltAim = 0.0
	vc2Kick = Vector2.ZERO


## Your left hand gives a signal, if it is free: not while you fire, aim or reload.
func signal_with(enmSign: PersonAnimator.Sign) -> void:
	if bolReady and not is_busy() and not is_reloading() and not bolHandAway and not bolCasts and objNext == null:
		nodArms.signal_with(enmSign)


func _physics_process(fltDelta: float) -> void:
	if nodCamera == null:
		return
	visible = bolReady
	nodArms.visible = bolReady
	if is_busy() or is_reloading() or not bolReady:
		nodArms.stop_signal()
	_change(fltDelta)
	var bolHands: bool = bolReady and objNext == null and not is_hand_away()
	bolMends = bolHands and not bolCasts and resSettings.fltHeals > 0.0 and not is_reloading() and Input.is_action_pressed("drow_aim")
	if not bolMends:
		nodMends = null
	var bolAims: bool = bolHands and nodMends == null and not is_reloading() and Input.is_action_pressed("drow_aim")
	fltAim = move_toward(fltAim, 1.0 if bolAims else 0.0, fltDelta / resSettings.fltAimSeconds)
	fltBloom = maxf(fltBloom - resSettings.fltSettles * fltDelta, 0.0)
	var fltHands: float = fltDelta * (nodBody.objHinders.wits() if nodBody != null else 1.0) # Slowed, you load and fire slower.
	fltWait = maxf(fltWait - fltHands, -fltHands) # Below 0: what is left of this tick counts towards the next shot.
	if is_reloading():
		fltReload -= fltHands * (nodBody.objBoosts.more(&"hands") if nodBody != null else 1.0)
		if fltReload <= 0.0:
			_loaded()
	# One by one: a pull on the trigger is enough of it.
	if resSettings.bolLoadsItself and intRounds <= 0 and bolHands and fltSinceShot > 0.25:
		reload()
	if is_reloading() and resSettings.bolSingly and intRounds > 0 and Input.is_action_just_pressed("drow_fire"):
		fltReload = 0.0
	# Just pressed counts too: a quick click can be over again before the next tick.
	bolFiring = bolHands and not is_reloading() and (Input.is_action_pressed("drow_fire") or Input.is_action_just_pressed("drow_fire"))
	fltPulled = 0.0 if bolFiring and Input.is_action_just_pressed("drow_fire") else fltPulled + fltDelta
	fltSinceShot += fltDelta
	_turn_barrels(bolFiring or bolAims, fltDelta)
	if not bolHands or is_reloading() or intRounds <= 0:
		intBurst = 0
	if intBurst > 0:
		if fltWait <= 0.0:
			_shoot()
		return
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
	if fltWait <= 0.0 and (resSettings.bolAutomatic or fltPulled < FLT_EAGER) and (resSettings.fltSpinUp <= 0.0 or fltSpin >= 1.0):
		fltPulled = 1.0
		intBurst = resSettings.intBurst
		_shoot()


## The next of a burst, or the only one.
func _shoot() -> void:
	intBurst -= 1
	fltWait += 60.0 / resSettings.fltRoundsPerMinute + (resSettings.fltBurstRest if intBurst <= 0 else 0.0)
	_fire()


## A minigun's: faster while you fire or aim.
func _turn_barrels(bolOn: bool, fltDelta: float) -> void:
	if resSettings.fltSpinUp <= 0.0:
		return
	if bolOn and bolUnbound:
		fltSpin = 1.0
	fltSpin = move_toward(fltSpin, 1.0 if bolOn else 0.0, fltDelta / (resSettings.fltSpinUp * (1.0 if bolOn else FLT_SPINS_DOWN)))


## The magazine is in, or one more shell: then the next, until it is full.
func _loaded() -> void:
	fltReload = 0.0
	if not resSettings.bolSingly:
		_fill(resSettings.intMagazine - intRounds)
		return
	_fill(1)
	reload()


func _fill(intMany: int) -> void:
	if objGun.intSpare >= 0:
		intMany = mini(intMany, objGun.intSpare)
		objGun.intSpare -= intMany
	intRounds += intMany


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
	if not bolUnbound:
		intRounds -= 1
	fltSinceShot = 0.0
	# Evenly over the circle.
	var vc2Off: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * deg_to_rad(spread())
	var basView: Basis = nodCamera.global_basis.orthonormalized()
	var arrSkip: Array[RID] = []
	if nodWalker != null:
		arrSkip.append(nodWalker.get_rid())
	var objBest: ShotHit = null
	var bolThrows: bool = resSettings.enmFires in [RifleSettings.Fires.GRENADE, RifleSettings.Fires.GAS]
	if bolThrows:
		launched.emit(resSettings, nodCamera.global_position, (basView * Vector3(tan(vc2Off.x), tan(vc2Off.y), -1.0)).normalized())
		nodCombat.flew.emit(nodCamera.global_position, nodCamera.global_position, nodBody, resSettings.fltLoud) # It is heard as a shot is.
	for intI: int in range(0 if bolThrows else resSettings.intPellets):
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
	fltAway = lerpf(fltAway, 0.45 if is_hand_away() else 0.0, 1.0 - exp(-12.0 * fltDelta))
	var fltGone: float = fltAway
	if objNext != null:
		fltGone = maxf(fltGone, 1.0 - absf(2.0 * fltChange / objNext.resGun.fltDraw - 1.0))
	fltGone = smoothstep(0.0, 1.0, fltGone)
	var vc3Up: Vector3 = VC3_RELOAD
	var vc3UpTurn: Vector3 = VC3_RELOAD_TURN
	match objHold.enmLoads:
		RifleModel.Loads.ON_TOP:
			vc3Up = VC3_TOP
			vc3UpTurn = VC3_TOP_TURN
		RifleModel.Loads.OUT_OF_SIGHT:
			vc3Up = VC3_LOWER
			vc3UpTurn = VC3_LOWER_TURN
			fltTap = 0.0
	var bolLeft: bool = GameSettings.bolLeftHanded
	var vc3At: Vector3 = objHold.vc3Hip.lerp(Vector3(0.0, -objHold.fltSight, -objHold.fltAimed), smoothstep(0.0, 1.0, fltAim)) + vc3Up * fltUp + VC3_AWAY * fltGone \
			+ Vector3(0.0, 0.012 * fltTap, fltShove + fltWallShove)
	var vc3Turn: Vector3 = Vector3(-vc2Lag.y * fltLoose + fltShove * 0.6 * fltLoose, (vc2Lag.x if bolLeft else -vc2Lag.x) * fltLoose, 0.0) + vc3UpTurn * fltUp + VC3_AWAY_TURN * fltGone + Vector3(0.05 * fltTap, 0.0, 0.0)
	var trnHeld: Transform3D = Transform3D(Basis.from_euler(vc3Turn), vc3At)
	var trnSide: Transform3D = Transform3D(Basis.from_scale(VC3_MIRROR if bolLeft else Vector3.ONE), Vector3.ZERO)
	transform = trnSide * trnHeld
	nodArms.transform = trnSide
	nodArms.bolSpent = intRounds <= 0
	nodArms.fltPump = 0.0
	fltTurned = fmod(fltTurned + fltSpin * FLT_TURNS * TAU * fltDelta, TAU)
	if nodBarrels != null:
		nodBarrels.rotation.z = fltTurned
	nodWhirr.pitch_scale = lerpf(0.35, 1.0, fltSpin)
	nodWhirr.volume_db = linear_to_db(maxf(fltSpin * 0.5, 0.001))
	if (fltSpin > 0.0) != nodWhirr.playing:
		nodWhirr.playing = fltSpin > 0.0
	nodArms.mend(nodMends != null, fltDelta)
	if nodPump != null:
		nodArms.fltPump = FLT_PUMP * sin(PI * clampf(inverse_lerp(VC2_PUMP.x, VC2_PUMP.y, fltSinceShot), 0.0, 1.0))
		nodPump.position = vc3Pump + Vector3(0.0, 0.0, nodArms.fltPump)
	if resSettings.bolSingly:
		nodArms.load_one(fltThrough if is_reloading() else -1.0, fltDelta)
	nodArms.hold(trnHeld, fltThrough if is_reloading() and not resSettings.bolSingly else -1.0, fltDelta)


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
