class_name Rifle
extends Node3D
## Your rifle: a child of the camera. Fires while DrowControls' "drow_fire" is held, aims with "drow_aim", reloads with "drow_reload" or when empty.
##
## Bullets go from the middle of the view, not the muzzle, so they land where the crosshair is; the tracer starts at the muzzle. Whoever
## carries it (DrowPlayer, RangePlayer) sets nodWalker and bolReady each tick, turns the view by what kicked() says, adds vc2Kick to it, and
## asks look_share(), walk_share() and is_busy(). The numbers are in RifleSettings.

## The view turns for good by this much (x: to the left, y: up), radians.
signal kicked(vc2Turn: Vector2)
signal landed(objHit: ShotHit)

const VC3_HIP: Vector3 = Vector3(0.17, -0.17, -0.42)
const VC3_AIMED: Vector3 = Vector3(0.0, -0.108, -0.34)
## Reloading: how far it moves, and turns.
const VC3_RELOAD: Vector3 = Vector3(-0.05, 0.05, -0.03)
const VC3_RELOAD_TURN: Vector3 = Vector3(0.3, 0.3, -0.5)
const FLT_MUZZLE: float = 0.62
## Nearer to a wall than this, the rifle comes back towards you, metres.
const FLT_WALL: float = 1.05

@export var resSettings: RifleSettings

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
var nodArms: OwnArms
var nodFlash: MeshInstance3D
var nodFlashLight: OmniLight3D
var nodShot: AudioStreamPlayer
var nodHands: AudioStreamPlayer


func setup(nodNewCamera: Camera3D, nodNewCombat: Combat) -> void:
	nodCamera = nodNewCamera
	nodCombat = nodNewCombat
	fltUsualView = nodCamera.fov
	if resSettings == null:
		resSettings = load("res://drow/combat/rifle.tres") as RifleSettings
	intRounds = resSettings.intMagazine
	nodModel = RifleModel.make()
	add_child(nodModel)
	nodArms = OwnArms.new()
	nodCamera.add_child(nodArms)
	nodArms.setup(nodModel)
	_make_flash()
	nodShot = _make_sound("res://drow/sound/rifle.wav", 6)
	nodHands = _make_sound("res://drow/sound/reload.wav", 2)
	position = VC3_HIP


## Looking round, as a share of the usual: slower while aiming.
func look_share() -> float:
	if bolMounted:
		return tan(deg_to_rad(fltMountedView * 0.5)) / tan(deg_to_rad(fltUsualView * 0.5))
	return lerpf(1.0, resSettings.fltAimedLook, fltAim)


func walk_share() -> float:
	return lerpf(1.0, resSettings.fltAimedWalk, fltAim)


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
	if is_reloading() or intRounds >= resSettings.intMagazine:
		return
	fltReload = resSettings.fltReloadSeconds
	nodHands.play()


## You have somebody else's rifle now, with what is in it, and they have yours (DreamWalk).
func swap_rounds_with(nodOther: Fighter) -> void:
	var intMine: int = intRounds
	var fltMine: float = fltReload
	intRounds = mini(nodOther.intRounds, resSettings.intMagazine)
	fltReload = minf(maxf(nodOther.fltReload, 0.0), resSettings.fltReloadSeconds)
	nodOther.intRounds = intMine
	nodOther.fltReload = fltMine
	fltAim = 0.0
	fltBloom = 0.0
	fltWait = 0.0
	vc2Kick = Vector2.ZERO


## Your left hand gives a signal, if it is free: not while you fire, aim or reload.
func signal_with(enmSign: PersonAnimator.Sign) -> void:
	if bolReady and not is_busy() and not is_reloading():
		nodArms.signal_with(enmSign)


func _physics_process(fltDelta: float) -> void:
	if nodCamera == null:
		return
	visible = bolReady
	nodArms.visible = bolReady
	if is_busy() or is_reloading() or not bolReady:
		nodArms.stop_signal()
	var bolAims: bool = bolReady and not is_reloading() and Input.is_action_pressed("drow_aim")
	fltAim = move_toward(fltAim, 1.0 if bolAims else 0.0, fltDelta / resSettings.fltAimSeconds)
	fltBloom = maxf(fltBloom - resSettings.fltSettles * fltDelta, 0.0)
	fltWait = maxf(fltWait - fltDelta, -fltDelta) # Below 0: what is left of this tick counts towards the next shot.
	if is_reloading():
		fltReload -= fltDelta
		if fltReload <= 0.0:
			fltReload = 0.0
			intRounds = resSettings.intMagazine
	# Just pressed counts too: a quick click can be over again before the next tick.
	bolFiring = bolReady and not is_reloading() and (Input.is_action_pressed("drow_fire") or Input.is_action_just_pressed("drow_fire"))
	if not bolFiring:
		bolDryClicked = false
		if bolReady and Input.is_action_just_pressed("drow_reload"):
			reload()
		return
	if intRounds <= 0:
		if not bolDryClicked:
			bolDryClicked = true
			reload()
		return
	if fltWait <= 0.0:
		fltWait += 60.0 / resSettings.fltRoundsPerMinute
		_fire()


func _fire() -> void:
	intRounds -= 1
	# Evenly over the circle.
	var vc2Off: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * deg_to_rad(spread())
	var basView: Basis = nodCamera.global_basis.orthonormalized()
	var vc3Way: Vector3 = (basView * Vector3(tan(vc2Off.x), tan(vc2Off.y), -1.0)).normalized()
	var arrSkip: Array[RID] = []
	if nodWalker != null:
		arrSkip.append(nodWalker.get_rid())
	var objHit: ShotHit = nodCombat.shoot(nodCamera.global_position, vc3Way, nodFlash.global_position, resSettings, arrSkip, Combat.INT_SHOT_MASK, nodBody)
	if objHit != null:
		landed.emit(objHit)
	fltBloom = minf(fltBloom + resSettings.fltPerShot, resSettings.fltMostBloom)
	var vc2Shot: Vector2 = Vector2(randf_range(-1.0, 1.0) * resSettings.fltKickSide, resSettings.fltKickUp * randf_range(0.85, 1.15))
	vc2Shot *= deg_to_rad(1.0) * lerpf(1.0, resSettings.fltAimedKick, fltAim)
	vc2Kick += vc2Shot * (1.0 - resSettings.fltKickStays)
	kicked.emit(vc2Shot * resSettings.fltKickStays)
	fltShove = resSettings.fltShove
	fltFlash = 0.045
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
	position = VC3_HIP.lerp(VC3_AIMED, smoothstep(0.0, 1.0, fltAim)) + VC3_RELOAD * fltUp + Vector3(0.0, 0.012 * fltTap, fltShove + fltWallShove)
	rotation = Vector3(-vc2Lag.y * fltLoose + fltShove * 0.6 * fltLoose, -vc2Lag.x * fltLoose, 0.0) + VC3_RELOAD_TURN * fltUp + Vector3(0.05 * fltTap, 0.0, 0.0)
	nodArms.hold(transform, fltThrough if is_reloading() else -1.0, fltDelta)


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
	nodFlash.position = Vector3(0.0, 0.028, -FLT_MUZZLE)
	nodFlash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodFlash.visible = false
	add_child(nodFlash)
	nodFlashLight = OmniLight3D.new()
	nodFlashLight.position = nodFlash.position + Vector3(0.0, 0.05, -0.2)
	nodFlashLight.light_color = Color(0.8, 0.55, 1.0)
	nodFlashLight.light_energy = 2.5
	nodFlashLight.omni_range = 9.0
	nodFlashLight.light_cull_mask = 0xFFFFF & ~RifleModel.INT_RENDER_LAYER # This near, it would turn the rifle white.
	nodFlashLight.visible = false
	add_child(nodFlashLight)


func _make_sound(strPath: String, intAtOnce: int) -> AudioStreamPlayer:
	var nodOut: AudioStreamPlayer = AudioStreamPlayer.new()
	nodOut.stream = load(strPath) as AudioStream
	nodOut.bus = &"Effects"
	nodOut.max_polyphony = intAtOnce
	add_child(nodOut)
	return nodOut
