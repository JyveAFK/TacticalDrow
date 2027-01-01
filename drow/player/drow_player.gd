class_name DrowPlayer
extends CityPlayer
## You, on foot and in first person. BubbleCity's CityPlayer does the walking, swimming, manholes, being put on a road and being caught
## when you fall through the world, and is what the traffic and the craft in the air know you by; this changes what you see and leaves out
## the courier's vehicles, which are made but never called.
##
## The view is the world's FlyCamera, at the eyes: the city follows it. F flies off with it and comes down again, for looking the city over.

## Backspace was pressed: you want to be put back.
signal lost_way

## The eyes' height: standing, crouched, and down.
const FLT_EYE: float = 1.66
const FLT_EYE_LOW: float = 1.08
const FLT_EYE_DOWN: float = 0.4
const FLT_CROUCH_SECONDS: float = 0.18
## How far up and down you can look, radians.
const FLT_LOOK_LIMIT: float = 1.5
## The view's up and down as you walk: how high, metres, and how long a step is, metres.
const FLT_SWAY: float = 0.022
const FLT_STEP: float = 1.7

## What you can take, and how much of it comes back a second, once nobody has hit you for a while.
@export var fltHealth: float = 100.0
@export var fltRestores: float = 22.0

var fltStepped: float = 0.0
var fltSwayShare: float = 0.0
var nodRifle: Rifle
## How fast you go, and your stamina: PaceSettings has the numbers.
var objPace: PlayerPace = PlayerPace.new()
## What bullets hit; Fight knows it.
var nodBody: HitBody = HitBody.new()
var bolCrouch: bool = false
## Standing (0) to crouched (1); on your feet (0) to down (1).
var fltLow: float = 0.0
var fltFallen: float = 0.0
## The rifle is up: false in the lift's cabin or a seat.
var bolArmed: bool = true
## You can't walk now (busy at the computer, in a seat).
var bolRooted: bool = false
## In the gunship, which moves you (GunshipRide).
var bolSeated: bool = false
## In it, at the gun or the stick: the rifle is away.
var bolMans: bool = false
## Where you see from instead of your own eyes, or Vector3.INF. For this frame only (GunshipRide).
var vc3EyeAt: Vector3 = Vector3.INF
## Your view is on its way from one body to another (DreamWalk): how far it still is from your eyes and your look, and the rifle is away.
var vc3EyeOff: Vector3 = Vector3.ZERO
var vc2LookOff: Vector2 = Vector2.ZERO
var bolBetween: bool = false


func _ready() -> void:
	nodBody.bolAbsent = true


func _exit_tree() -> void:
	if not nodBody.is_inside_tree():
		nodBody.queue_free()


## Your rifle, on the camera. nodCombat: where its bullets go.
func arm(nodCombat: Combat) -> void:
	nodRifle = Rifle.new()
	nodRifle.name = "Rifle"
	nodCamera.add_child(nodRifle)
	nodRifle.setup(nodCamera, nodCombat)
	nodRifle.nodBody = nodBody
	nodRifle.kicked.connect(_on_kicked)


func make_bodies() -> void:
	super()
	nodWalker.collision_mask |= Tower.INT_GLASS_LAYER
	nodBody.setup(HitBody.Party.TEAM, fltHealth, fltRestores)
	nodWalker.add_child(nodBody)
	# You see your shadow but not yourself. Hiding the walker instead could stop its place being smoothed between physics ticks.
	for nodPart: Node in nodWalker.find_children("*", "GeometryInstance3D", true, false):
		(nodPart as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## The prompt line, without the courier's first hint.
func make_ui(nodLayer: CanvasLayer) -> void:
	super(nodLayer)
	fltMessage = 0.0


## Puts you at world x, z on the first floor under height fltY, once the city there is solid. bolWaiting until then.
func deploy(fltX: float, fltZ: float, fltY: float) -> void:
	if not bolPlaying:
		_take_over()
	_use(Mode.FOOT)
	objPace.rest()
	bolCrouch = false # Not as you, or whoever you came home from, ended the last go.
	fltLow = 0.0
	place_at(fltX, fltZ, fltY, false)


func toggle_play() -> void:
	super()
	bolPlaceHint = false # It is about the courier's phone.


## None of the courier's vehicles.
func owns(_intWhich: int) -> bool:
	return false


## Not on the city's own layer: bullets hit your HitBody, team mates walk through you, and nobody's look is blocked by you.
func _solid(intWhich: int, bolSolid: bool) -> void:
	super(intWhich, bolSolid)
	if intWhich == Mode.FOOT and bolSolid:
		nodWalker.collision_layer = Bot.INT_LAYER


## On your feet, with both hands free, and not down.
func can_shoot() -> bool:
	return is_afoot() and not nodBody.bolDown


## Backspace: not to the nearest road, but to where you started.
func back_to_road() -> void:
	lost_way.emit()


## Out in the world as somebody on foot, down or not.
func is_afoot() -> bool:
	return bolPlaying and bolInputEnabled and intMode == Mode.FOOT and not (bolRiding or bolWaiting or bolHeld or nodWalker.bolSwimming or nodWalker.bolClimbing)


func _process(fltDelta: float) -> void:
	super(fltDelta)
	if nodRifle != null:
		nodRifle.nodWalker = nodWalker
		nodRifle.bolReady = can_shoot() and bolArmed and not bolMans and not bolBetween
	nodBody.bolAbsent = not is_afoot()
	if Input.is_action_just_pressed("drow_crouch") and can_shoot() and not bolSeated:
		bolCrouch = not bolCrouch
	if nodBody.bolDown or (bolCrouch and Input.is_action_just_pressed("move_fast")):
		bolCrouch = false
	var bolLow: bool = bolCrouch or bolSeated or (bolInputEnabled and Input.is_action_pressed("drow_duck"))
	fltLow = move_toward(fltLow, 1.0 if bolLow else 0.0, fltDelta / FLT_CROUCH_SECONDS)
	fltFallen = move_toward(fltFallen, 1.0 if nodBody.bolDown else 0.0, fltDelta * 2.5)
	nodBody.set_high(lerpf(HitBody.FLT_TALL, HitBody.FLT_CROUCHED, fltLow))


## You are in another body from now on (DreamWalk), or back in your own. HitBody and Rifle have swapped their parts by now.
func take_body(trnAt: Transform3D, vc3Speed: Vector3, vc2Look: Vector2, bolLow: bool) -> void:
	nodWalker.teleport(trnAt)
	nodWalker.velocity = vc3Speed
	objPace.rest() # Their lungs, not yours; and yours rest while you are away.
	fltCamYaw = wrapf(vc2Look.x, -PI, PI)
	fltCamPitch = clampf(vc2Look.y, -FLT_LOOK_LIMIT, FLT_LOOK_LIMIT)
	fltFallen = 1.0 if nodBody.bolDown else 0.0
	bolCrouch = bolLow and not nodBody.bolDown
	fltLow = 1.0 if bolCrouch else 0.0
	fltFalling = 0.0


## Running faster than you walk: louder, and the team hurries too.
func is_running() -> bool:
	return objPace.is_run(nodWalker.fltSpeed)


## Aiming slows you down, and so does firing: no running then. Swimming is as it was.
func _drive() -> void:
	super()
	if nodBody.bolDown or bolRooted:
		nodWalker.vc3Move = Vector3.ZERO
		nodWalker.bolJump = false
	if not nodWalker.bolSwimming:
		objPace.drive(nodWalker, nodRifle, fltLow, nodRifle == null or not nodRifle.is_busy(), get_physics_process_delta_time())


func _on_kicked(vc2Turn: Vector2) -> void:
	fltCamYaw = wrapf(fltCamYaw + vc2Turn.x, -PI, PI)
	fltCamPitch = clampf(fltCamPitch + vc2Turn.y, -FLT_LOOK_LIMIT, FLT_LOOK_LIMIT)


func _look(fltYaw: float, fltPitch: float) -> void:
	var fltShare: float = nodRifle.look_share() if nodRifle != null else 1.0
	fltCamYaw = wrapf(fltCamYaw + fltYaw * fltShare, -PI, PI)
	fltCamPitch = clampf(fltCamPitch + fltPitch * fltShare * (-1.0 if GameSettings.bolInvertY else 1.0), -FLT_LOOK_LIMIT, FLT_LOOK_LIMIT)


func _set_view(fltHeading: float) -> void:
	super(fltHeading)
	fltCamPitch = 0.0


## The view from your eyes.
func _follow(fltDelta: float) -> void:
	if bolInputEnabled:
		var vc2Stick: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if vc2Stick != Vector2.ZERO:
			var fltTurn: float = FLT_STICK_TURN * fltDelta / maxf(Engine.time_scale, 0.01) # As fast as ever while time is slowed (KeyDial).
			_look(-vc2Stick.x * fltTurn, -vc2Stick.y * fltTurn * 0.7)
	var vc3Eye: Vector3 = nodWalker.feet_drawn() + Vector3.UP * (lerpf(lerpf(FLT_EYE, FLT_EYE_LOW, smoothstep(0.0, 1.0, fltLow)), FLT_EYE_DOWN, smoothstep(0.0, 1.0, fltFallen)) + _sway(fltDelta))
	if nodWalker.bolSwimming and not nodWalker.bolClimbing:
		vc3Eye.y = nodWalker.fltWaterY + FLT_CAM_OVER_WATER
	nodCamera.global_position = vc3Eye + vc3EyeOff if vc3EyeAt == Vector3.INF else vc3EyeAt
	var vc2Kick: Vector2 = nodRifle.vc2Kick if nodRifle != null else Vector2.ZERO
	if can_shoot() and not bolSeated:
		vc2Kick += objPace.shake(fltDelta)
	nodCamera.fltYaw = fltCamYaw + vc2Kick.x + vc2LookOff.x
	nodCamera.fltPitch = clampf(fltCamPitch + vc2Kick.y + vc2LookOff.y, -FLT_LOOK_LIMIT, FLT_LOOK_LIMIT)
	nodCamera._apply_rotation()
	if fltFallen > 0.0 and not bolBetween:
		nodCamera.rotation.z = fltFallen * 0.9


## A little up and down with each step.
func _sway(fltDelta: float) -> float:
	var bolSteps: bool = nodWalker.is_on_floor() and nodWalker.fltSpeed > 0.5
	fltSwayShare = move_toward(fltSwayShare, 1.0 if bolSteps else 0.0, fltDelta * 5.0)
	if bolSteps:
		fltStepped = fposmod(fltStepped + nodWalker.fltSpeed * fltDelta / FLT_STEP, 1.0)
	return sin(fltStepped * TAU) * FLT_SWAY * fltSwayShare
