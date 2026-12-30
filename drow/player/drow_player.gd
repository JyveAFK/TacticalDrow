class_name DrowPlayer
extends CityPlayer
## You, on foot and in first person. BubbleCity's CityPlayer does the walking, swimming, manholes, being put on a road and being caught
## when you fall through the world, and is what the traffic and the craft in the air know you by; this changes what you see and leaves out
## the courier's vehicles, which are made but never called.
##
## The view is the world's FlyCamera, at the eyes: the city follows it. F flies off with it and comes down again, for looking the city over.

const FLT_EYE: float = 1.66
## How far up and down you can look, radians.
const FLT_LOOK_LIMIT: float = 1.5
## The view's up and down as you walk: how high, metres, and how long a step is, metres.
const FLT_SWAY: float = 0.022
const FLT_STEP: float = 1.7

## Walking and running, metres a second: quicker than the courier's walk.
@export var fltWalk: float = 3.6
@export var fltRun: float = 6.6

var fltStepped: float = 0.0
var fltSwayShare: float = 0.0
var nodRifle: Rifle


## Your rifle, on the camera. nodCombat: where its bullets go.
func arm(nodCombat: Combat) -> void:
	nodRifle = Rifle.new()
	nodRifle.name = "Rifle"
	nodCamera.add_child(nodRifle)
	nodRifle.setup(nodCamera, nodCombat)
	nodRifle.kicked.connect(_on_kicked)


func make_bodies() -> void:
	super()
	nodWalker.fltWalkSpeed = fltWalk
	nodWalker.fltRunSpeed = fltRun
	# You see your shadow but not yourself. Hiding the walker instead could stop its place being smoothed between physics ticks.
	for nodPart: Node in nodWalker.find_children("*", "GeometryInstance3D", true, false):
		(nodPart as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## The prompt line, without the courier's first hint.
func make_ui(nodLayer: CanvasLayer) -> void:
	super(nodLayer)
	fltMessage = 0.0


## Puts you on the nearest street to world x, z, once the city there is solid. bolWaiting until then.
func deploy(fltX: float, fltZ: float) -> void:
	if not bolPlaying:
		_take_over()
	_use(Mode.FOOT)
	place_at(fltX, fltZ, NAN, true)


func toggle_play() -> void:
	super()
	bolPlaceHint = false # It is about the courier's phone.


## None of the courier's vehicles.
func owns(_intWhich: int) -> bool:
	return false


## On your feet, with both hands free.
func can_shoot() -> bool:
	return bolPlaying and bolInputEnabled and intMode == Mode.FOOT and not (bolRiding or bolWaiting or bolHeld or nodWalker.bolSwimming or nodWalker.bolClimbing)


func _process(fltDelta: float) -> void:
	super(fltDelta)
	if nodRifle != null:
		nodRifle.nodWalker = nodWalker
		nodRifle.bolReady = can_shoot()


## Aiming slows you down, and so does firing: no running then.
func _drive() -> void:
	super()
	if nodRifle != null:
		nodWalker.bolRun = nodWalker.bolRun and not nodRifle.is_busy()
		nodWalker.vc3Move *= nodRifle.walk_share()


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
			_look(-vc2Stick.x * FLT_STICK_TURN * fltDelta, -vc2Stick.y * FLT_STICK_TURN * 0.7 * fltDelta)
	var vc3Eye: Vector3 = nodWalker.feet_drawn() + Vector3.UP * (FLT_EYE + _sway(fltDelta))
	if nodWalker.bolSwimming and not nodWalker.bolClimbing:
		vc3Eye.y = nodWalker.fltWaterY + FLT_CAM_OVER_WATER
	nodCamera.global_position = vc3Eye
	var vc2Kick: Vector2 = nodRifle.vc2Kick if nodRifle != null else Vector2.ZERO
	nodCamera.fltYaw = fltCamYaw + vc2Kick.x
	nodCamera.fltPitch = clampf(fltCamPitch + vc2Kick.y, -FLT_LOOK_LIMIT, FLT_LOOK_LIMIT)
	nodCamera._apply_rotation()


## A little up and down with each step.
func _sway(fltDelta: float) -> float:
	var bolSteps: bool = nodWalker.is_on_floor() and nodWalker.fltSpeed > 0.5
	fltSwayShare = move_toward(fltSwayShare, 1.0 if bolSteps else 0.0, fltDelta * 5.0)
	if bolSteps:
		fltStepped = fposmod(fltStepped + nodWalker.fltSpeed * fltDelta / FLT_STEP, 1.0)
	return sin(fltStepped * TAU) * FLT_SWAY * fltSwayShare
