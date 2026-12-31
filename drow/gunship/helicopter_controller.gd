class_name HelicopterController
extends Node3D
## A transport helicopter to fly yourself or leave to its autopilot. The pilot's seat: fly it by hand, land and
## lift off. The gunner's seat: the autopilot circles the landmark with your door facing in, and you work the
## machine gun. By code: tell the autopilot where to go and it flies there, holds, circles, or lands and lifts
## off again. It banks into turns, leans into speeding up and carries passengers in seats. Hurt badly it smokes;
## shot down it spins, falls and crashes.
## Moved by code, not by the physics engine: its place eases towards where it wants to be. By hand it stops at
## walls, rotor included, and hard knocks hurt it; the autopilot goes where it is told. It started as the
## gunship of JyveAFK/militarymissions.
##
## Drop it in:
##   1. Make a HelicopterController node. Its origin is the ground under the middle of the cabin, and it
##      faces -Z. It starts standing where you put it (bolStartFlying: in the air, holding there).
##   2. Give it orders: fly_to(), fly_along(), hold_at(), circle(), land_at(). Points are world positions of the origin,
##      so land_at() takes a point on the ground or roof. It flies in a straight line and looks out for
##      nothing on the way but the ground right under it: choose points with clear air between them
##      (fly_along() takes several, and flies past all but the last without stopping).
##      land_at() first gets above the pad, then comes straight down, so it needs clear sky and about
##      17 x 17 metres. An order while it stands makes it lift off.
##   3. If your ground has no collision (a heightmap terrain), set cbGroundHeight to a
##      func(x: float, z: float) -> float. Otherwise rays find the ground on intGroundMask.
##   4. Passengers: put them at seat_transform(i) each frame while it flies. They face out of the doors.
##   5. The door gun: aim_at(), then set bolTrigger. It needs half a second to spin up, and overheats after
##      twelve seconds of firing. Hot, it steams (bolSteam) and its rounds go wider (fltHotSpreadDeg, spread_deg()). Rounds hit on intShotMask and call take_damage(amount, position, direction,
##      source) on the collider or its first parent with that method. For your own bullets turn bolOwnRounds
##      off and use the signal round_fired. bolZoom zooms in, eased: with your own camera, give it view_fov() and
##      turn it at look_share() of the usual speed.
##      With bolPlayerControlled you sit in it: it makes the view and reads the keys below.
##   6. Hits on it: its hull is a body on intHullLayer (0: nothing can touch it), open at the doors, which
##      passes on take_damage() and take_blast(). With bolHullOnlyLanded it is there only on the ground, so
##      it can't push passengers about in the air.
##   7. A placeholder is built (bolMakeModel); give scnModel your own (origin on the ground, facing -Z, or
##      +Z with bolModelFacesBack). Optional children, found by the end of their name: Blades_Main and
##      Blades_Back, turned about their own Y and X.
##   8. In a world with a floating origin, connect shift(): it moves this node too.
##
##   9. Flying by hand: sit(Seat.PILOT) or take_controls(), then set vc3Stick and fltStickTurn each tick (with
##      bolPlayerControlled the keys do). sit(Seat.GUNNER) or release_controls() gives it back to the autopilot,
##      which circles the landmark: set_landmark(), or the last circle(), or else the spot right below. Any
##      order takes the controls from the pilot; moving the stick takes them back. bolAutopilotOnly locks them:
##      nobody can take over. Near the ground it slows its sink by itself; it stands once it is slow and low.
##
## Keys (the default actions, with bolPlayerControlled; left and right stick and the triggers on a pad):
##   P            the pilot's seat or the gunner's
##   L, O, F      the autopilot: land, circle, fly to, where you are looking
## In the pilot's seat:
##   W / S        forward / back              A / D        turn
##   Q / E        sideways                    Space / C    up / down
##   Mouse        look round                  V            from behind or from the cockpit
## In the gunner's seat:
##   Mouse        aim                         Left mouse   fire
##   Right mouse  zoom in while held
##   G            across to the other door

signal lifted_off
signal touched_down
## fly_to(), fly_along() or hold_at() has got there.
signal arrived
signal side_changed(strSide: String)
signal seat_changed(enmSeat: Seat)
## By hand (true) or by the autopilot.
signal controls_changed(bolByHand: bool)
## Flown by hand into something, or down too hard: how fast, m/s.
signal bumped(fltSpeed: float)
signal round_fired(vc3Muzzle: Vector3, vc3Way: Vector3)
signal damaged(fltAmount: float, nodSource: Node)
## Shot down: it starts to fall.
signal destroyed(nodSource: Node)
## It has hit the ground after being shot down.
signal crashed

enum Mode { LANDED, HOLD, GOTO, CIRCLE, LAND, FALLING, CRASHED, MANUAL }
enum Seat { GUNNER, PILOT }

const DIC_DEFAULT_KEYS: Dictionary[String, Key] = {
	"helicopter_swap_side": KEY_G,
	"helicopter_circle": KEY_O,
	"helicopter_land": KEY_L,
	"helicopter_fly": KEY_F,
	"helicopter_seat": KEY_P,
	"helicopter_view": KEY_V,
	"helicopter_forward": KEY_W,
	"helicopter_back": KEY_S,
	"helicopter_turn_left": KEY_A,
	"helicopter_turn_right": KEY_D,
	"helicopter_side_left": KEY_Q,
	"helicopter_side_right": KEY_E,
	"helicopter_up": KEY_SPACE,
	"helicopter_down": KEY_C,
}
const DIC_DEFAULT_PAD_BUTTONS: Dictionary[String, JoyButton] = {
	"helicopter_seat": JOY_BUTTON_Y,
	"helicopter_swap_side": JOY_BUTTON_LEFT_SHOULDER,
	"helicopter_land": JOY_BUTTON_A,
	"helicopter_view": JOY_BUTTON_RIGHT_STICK,
}
## The axis and which way along it.
const DIC_DEFAULT_PAD_AXES: Dictionary[String, Vector2i] = {
	"helicopter_forward": Vector2i(JOY_AXIS_LEFT_Y, -1),
	"helicopter_back": Vector2i(JOY_AXIS_LEFT_Y, 1),
	"helicopter_side_left": Vector2i(JOY_AXIS_LEFT_X, -1),
	"helicopter_side_right": Vector2i(JOY_AXIS_LEFT_X, 1),
	"helicopter_turn_left": Vector2i(JOY_AXIS_RIGHT_X, -1),
	"helicopter_turn_right": Vector2i(JOY_AXIS_RIGHT_X, 1),
	"helicopter_up": Vector2i(JOY_AXIS_TRIGGER_RIGHT, 1),
	"helicopter_down": Vector2i(JOY_AXIS_TRIGGER_LEFT, 1),
}
const STR_FIRE: String = "helicopter_fire"
const STR_ZOOM: String = "helicopter_zoom"
const FLT_GRAVITY: float = 9.8
## Closer to its point than this, fly_to() has arrived.
const FLT_ARRIVED: float = 2.0
## This near over the pad, it comes down.
const FLT_OVER_PAD: float = 1.5
## Slowest sink on the way down, so the last bit doesn't take forever.
const FLT_LAST_SINK: float = 0.5
const FLT_LOOK_FAR: float = 1500.0
## By hand: it stands once it is this near the ground, metres, and slower than this over it and downwards, m/s.
const FLT_STANDS: float = 0.05
const FLT_STANDS_SPEED: float = 5.0
## The steepest slope it can be set down on by hand: the upward part of the ground's normal (0.82 is 35 degrees).
const FLT_SLOPE_UP: float = 0.82
## The rotor: how far it reaches, and how high it is.
const FLT_ROTOR: float = 7.1
const FLT_ROTOR_HIGH: float = 3.8
const FLT_CABIN_FLOOR: float = 0.6

@export_group("Flying")
## Speed of fly_to() when you don't give one, m/s.
@export var fltCruiseSpeed: float = 30.0
@export var fltAcceleration: float = 9.0
## How fast the nose comes round, degrees per second.
@export var fltTurnRateDeg: float = 52.0
## How softly the autopilot goes into a turn and out of it again: how fast the turning itself may change, degrees per second, each second.
@export var fltTurnEaseDeg: float = 40.0
## How softly it starts to speed up, slow down or change course: how fast its acceleration may change, m/s2 each second.
@export var fltPushEase: float = 14.0
## How high above the pad land_at() comes in, metres.
@export var fltApproachHeight: float = 25.0
## Fastest climb and sink on a landing, m/s.
@export var fltLandingSink: float = 6.0
@export var bolStartFlying: bool = false

@export_group("By hand")
## Only the autopilot flies it: the pilot's seat can't be taken.
@export var bolAutopilotOnly: bool = false:
	set(bolNew):
		bolAutopilotOnly = bolNew
		if bolNew and is_node_ready():
			sit(Seat.GUNNER)
## Fastest forward, sideways (and back), and up and down, m/s.
@export var fltHandSpeed: float = 42.0
@export var fltHandSide: float = 14.0
@export var fltHandClimb: float = 10.0
@export var fltHandTurnDeg: float = 75.0
## What it stops at.
@export_flags_3d_physics var intObstacleMask: int = 1
## Knocks slower than this do nothing, m/s; each m/s more costs this much health.
@export var fltSafeKnock: float = 4.0
@export var fltKnockDamage: float = 70.0
## The view from behind: how far back, and how high over its middle, metres.
@export var vc2ChaseAt: Vector2 = Vector2(19.0, 3.5)

@export_group("Ground")
## Physics layers the ground rays hit (0: use cbGroundHeight only).
@export_flags_3d_physics var intGroundMask: int = 1

@export_group("Door gun")
@export var fltRoundsPerSecond: float = 16.0
@export var fltRoundDamage: float = 34.0
@export var fltGunRange: float = 450.0
@export var fltSpreadDeg: float = 0.6
@export var fltSpoolSeconds: float = 0.5
@export var fltSpinDownSeconds: float = 1.5
## Firing from cold until it overheats, seconds.
@export var fltHeatSeconds: float = 12.0
## From overheated back to cold, seconds.
@export var fltCoolSeconds: float = 5.0
## Overheated, it fires again once its heat (0 to 1) is down to this.
@export_range(0.0, 1.0) var fltResumeHeat: float = 0.35
## Hotter than this it steams, and its rounds go wider and wider.
@export_range(0.0, 0.99) var fltHotFrom: float = 0.4
## How much wider they go when it is about to overheat, degrees (0: heat doesn't touch the aim).
@export var fltHotSpreadDeg: float = 1.6
## Steam from the barrel while it is hot.
@export var bolSteam: bool = true
## How far it swings either side of straight out, down and up, degrees.
@export var vc3GunArcDeg: Vector3 = Vector3(80.0, 80.0, 25.0)
## Its rounds are rays that call take_damage(). Off: only the signal round_fired.
@export var bolOwnRounds: bool = true
@export_flags_3d_physics var intShotMask: int = 1

@export_group("Damage")
@export var fltMaxHealth: float = 2400.0
## It smokes below this share of its health.
@export_range(0.0, 1.0) var fltSmokeBelow: float = 0.35
## The layer of its hull, for bullets (and people) to hit. 0: no hull.
@export_flags_3d_physics var intHullLayer: int = 1
## The hull is only there while it stands on the ground.
@export var bolHullOnlyLanded: bool = false

@export_group("Player")
## You sit in it: makes the view and reads the keys.
@export var bolPlayerControlled: bool = true
## Read the keys and mouse (off e.g. while a menu is open).
@export var bolInputEnabled: bool = true
## Mouse look speed, radians a pixel.
@export var fltMouseSensitivity: float = 0.0025
@export var fltViewFov: float = 75.0
## The view zoomed in at the door gun, degrees: smaller is closer. Looking round slows down to match.
@export_range(5.0, 75.0) var fltZoomFov: float = 25.0
## From the usual view to zoomed in, seconds.
@export var fltZoomSeconds: float = 0.2

## Where you start.
@export var enmStartSeat: Seat = Seat.GUNNER

@export_group("Model")
@export var bolMakeModel: bool = true
## Your own helicopter (instead of the placeholder).
@export var scnModel: PackedScene
## Your model's nose points to +Z.
@export var bolModelFacesBack: bool = false
@export var colBody: Color = Color(0.13, 0.13, 0.17)
@export var colTrim: Color = Color(0.45, 0.16, 0.7)
## Where passengers stand or sit, from the origin: right side first, then left.
@export var arrSeats: Array[Vector3] = [Vector3(0.8, 0.6, -1.15), Vector3(-0.8, 0.6, -1.15), Vector3(0.8, 0.6, 1.15), Vector3(-0.8, 0.6, 1.15)]
## The right door gun's pivot; the left one mirrors it.
@export var vc3GunAt: Vector3 = Vector3(1.2, 1.45, 0.0)
## The pilot's eye, in front of the placeholder's glass.
@export var vc3CockpitAt: Vector3 = Vector3(0.0, 1.95, -3.65)
@export_group("")

## func(x: float, z: float) -> float: the ground height, for ground without collision.
var cbGroundHeight: Callable = Callable()

var enmMode: Mode = Mode.LANDED
var vc3Velocity: Vector3 = Vector3.ZERO
## The way the nose points, radians about Y; 0 looks along -Z.
var fltYaw: float = 0.0
var fltBank: float = 0.0
var fltLean: float = 0.0
## 0 standing still to 1 at full speed.
var fltRotor: float = 0.0
var fltHealth: float = 0.0
## Tests and cutscenes: nothing hurts it.
var bolInvulnerable: bool = false
## Which door's gun is manned, "right" or "left"; circle() turns this side inwards.
var strSide: String = "right"
## By hand: right, up and forward, each -1 to 1; and the turn, to the left, -1 to 1.
var vc3Stick: Vector3 = Vector3.ZERO
var fltStickTurn: float = 0.0
var enmSeat: Seat = Seat.GUNNER
## The pilot sees it from behind (or from the cockpit).
var bolChaseView: bool = true
var bolTrigger: bool = false
var bolFiring: bool = false
var bolOverheated: bool = false
var fltHeat: float = 0.0
## Zoom in at the door gun. In the pilot's seat it does nothing.
var bolZoom: bool = false
## From the usual view (0) to zoomed in (1).
var fltZoom: float = 0.0
var nodCamera: Camera3D
var nodModel: Node3D

var _vc3Point: Vector3 = Vector3.ZERO
## Where fly_along() goes after _vc3Point.
var _arrNext: Array[Vector3] = []
var _fltSpeed: float = 30.0
var _fltPadYaw: float = NAN
var _fltRadius: float = 120.0
var _fltHeight: float = 45.0
var _bolTold: bool = true
var _bolComingDown: bool = false
var _fltSpin: float = 0.0
var _fltHeld: float = 0.0
var _fltNextRound: float = 0.0
var _vc2Look: Vector2 = Vector2(0.0, -0.35)
## The pilot's look round, away from straight ahead, and how long since the mouse moved.
var _vc2Round: Vector2 = Vector2.ZERO
var _fltStill: float = 0.0
var _vc3Landmark: Vector3 = Vector3.INF
var _fltTurning: float = 0.0
## What the autopilot is speeding up by, m/s2.
var _vc3Pushing: Vector3 = Vector3.ZERO
var _fltNoKnock: float = 0.0
var _nodFeeler: AnimatableBody3D
var _bolSettling: bool = false          # the hull is against a slope and it is being set down there
var _vc3Against: Vector3 = Vector3.ZERO # which way the last thing _slide() met faces, zero for nothing
var _dicGuns: Dictionary[String, Node3D] = {}
var _nodMainBlades: Node3D
var _nodTailBlades: Node3D
var _nodHull: Hull
var _nodSmoke: CPUParticles3D
## The steam at each gun's muzzle.
var _dicSteam: Dictionary[String, CPUParticles3D] = {}


## The body others hit; hands the hits on.
class Hull:
	extends AnimatableBody3D
	var nodOwner: HelicopterController

	func take_damage(fltAmount: float, vc3At: Vector3, vc3Way: Vector3, nodSource: Node) -> void:
		nodOwner.take_damage(fltAmount, vc3At, vc3Way, nodSource)

	func take_blast(fltAmount: float, vc3From: Vector3, nodSource: Node) -> void:
		nodOwner.take_blast(fltAmount, vc3From, nodSource)


func _ready() -> void:
	fltHealth = fltMaxHealth
	enmSeat = Seat.GUNNER if bolAutopilotOnly else enmStartSeat
	fltYaw = global_rotation.y
	_vc3Point = global_position
	if bolStartFlying:
		enmMode = Mode.HOLD
		fltRotor = 1.0
	if bolMakeModel:
		_make_model()
	_make_guns()
	_make_smoke()
	if intHullLayer != 0:
		_make_hull()
	_make_feeler()
	if bolPlayerControlled:
		ensure_actions()
		nodCamera = Camera3D.new()
		nodCamera.name = "DoorView"
		nodCamera.fov = fltViewFov
		nodCamera.far = 4000.0
		nodCamera.top_level = true
		# It follows the drawn helicopter every frame by itself.
		nodCamera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(nodCamera)
		nodCamera.make_current()
		_place_camera()


## Adds the helicopter_* actions to the InputMap, for any the project doesn't define.
static func ensure_actions() -> void:
	for strAction: String in DIC_DEFAULT_KEYS:
		if InputMap.has_action(strAction):
			continue
		InputMap.add_action(strAction)
		var evKey: InputEventKey = InputEventKey.new()
		evKey.physical_keycode = DIC_DEFAULT_KEYS[strAction]
		InputMap.action_add_event(strAction, evKey)
		if DIC_DEFAULT_PAD_BUTTONS.has(strAction):
			var evPad: InputEventJoypadButton = InputEventJoypadButton.new()
			evPad.button_index = DIC_DEFAULT_PAD_BUTTONS[strAction]
			InputMap.action_add_event(strAction, evPad)
		if DIC_DEFAULT_PAD_AXES.has(strAction):
			var evAxis: InputEventJoypadMotion = InputEventJoypadMotion.new()
			evAxis.axis = DIC_DEFAULT_PAD_AXES[strAction].x as JoyAxis
			evAxis.axis_value = float(DIC_DEFAULT_PAD_AXES[strAction].y)
			InputMap.action_add_event(strAction, evAxis)
	if not InputMap.has_action(STR_FIRE):
		InputMap.add_action(STR_FIRE)
		var evButton: InputEventMouseButton = InputEventMouseButton.new()
		evButton.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(STR_FIRE, evButton)
	if not InputMap.has_action(STR_ZOOM):
		InputMap.add_action(STR_ZOOM)
		var evZoom: InputEventMouseButton = InputEventMouseButton.new()
		evZoom.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(STR_ZOOM, evZoom)


# ---------------------------------------------------------------- orders

## Flies straight to vc3Point and holds there: signal arrived.
func fly_to(vc3Point: Vector3, fltSpeed: float = 0.0) -> void:
	if _order(Mode.GOTO, vc3Point):
		_fltSpeed = fltSpeed if fltSpeed > 0.0 else fltCruiseSpeed


## Past each point in turn without stopping, and holds at the last: signal arrived.
func fly_along(arrPoints: Array[Vector3], fltSpeed: float = 0.0) -> void:
	if arrPoints.is_empty():
		return
	fly_to(arrPoints[0], fltSpeed)
	_arrNext = arrPoints.slice(1)


## Stays at vc3Point, or eases there if it is a little way off.
func hold_at(vc3Point: Vector3) -> void:
	if _order(Mode.HOLD, vc3Point):
		_fltSpeed = 6.0


## Round and round vc3Centre, fltHeight above it, with the manned door facing in.
func circle(vc3Centre: Vector3, fltRadius: float = 120.0, fltHeight: float = 45.0, fltSpeed: float = 15.0) -> void:
	if _order(Mode.CIRCLE, vc3Centre):
		set_landmark(vc3Centre, fltRadius, fltHeight)
		_fltSpeed = fltSpeed


## What it circles when nobody flies it by hand.
func set_landmark(vc3Centre: Vector3, fltRadius: float = 120.0, fltHeight: float = 45.0) -> void:
	_vc3Landmark = vc3Centre
	_fltRadius = fltRadius
	_fltHeight = fltHeight


## Lands on vc3Pad: signal touched_down. fltPadYaw is the way it faces there (radians about Y); left out, it lands as it came.
func land_at(vc3Pad: Vector3, fltPadYaw: float = NAN) -> void:
	if enmMode == Mode.LANDED and global_position.distance_to(vc3Pad) < 0.5:
		return
	if _order(Mode.LAND, vc3Pad):
		_fltPadYaw = fltPadYaw
		_bolComingDown = false


## Puts it somewhere at once, standing or (bolFlying) holding in the air.
func place(trnAt: Transform3D, bolFlying: bool) -> void:
	fltYaw = trnAt.basis.get_euler().y
	fltBank = 0.0
	fltLean = 0.0
	vc3Velocity = Vector3.ZERO
	_vc3Pushing = Vector3.ZERO
	_fltTurning = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, fltYaw), trnAt.origin)
	_vc3Point = trnAt.origin
	_arrNext.clear()
	_bolTold = true
	enmMode = Mode.HOLD if bolFlying else Mode.LANDED
	if bolFlying:
		fltRotor = 1.0
	_set_hull()
	reset_physics_interpolation()


## The floating origin moved everything by -vc3Offset: this node goes along.
func shift(vc3Offset: Vector3) -> void:
	global_position -= vc3Offset
	_vc3Point -= vc3Offset
	if _vc3Landmark != Vector3.INF:
		_vc3Landmark -= vc3Offset
	for intI: int in range(_arrNext.size()):
		_arrNext[intI] -= vc3Offset
	reset_physics_interpolation()
	if nodCamera != null:
		_place_camera()


func is_landed() -> bool:
	return enmMode == Mode.LANDED


func is_down() -> bool:
	return enmMode == Mode.FALLING or enmMode == Mode.CRASHED


func is_by_hand() -> bool:
	return enmMode == Mode.MANUAL


func forward() -> Vector3:
	return Basis(Vector3.UP, fltYaw) * Vector3.FORWARD


func _order(enmNew: Mode, vc3Point: Vector3) -> bool:
	if is_down():
		return false
	var bolStood: bool = enmMode == Mode.LANDED
	var bolByHand: bool = enmMode == Mode.MANUAL
	enmMode = enmNew
	_vc3Point = vc3Point
	_arrNext.clear()
	_bolTold = false
	if bolStood:
		_set_hull()
		lifted_off.emit()
	if bolByHand:
		controls_changed.emit(false)
	return true


# ---------------------------------------------------------------- seats and controls

## Into the pilot's or the gunner's seat. False if that can't be: down, or bolAutopilotOnly.
func sit(enmNew: Seat) -> bool:
	if enmNew == enmSeat:
		return true
	if enmNew == Seat.PILOT and (bolAutopilotOnly or is_down()):
		return false
	enmSeat = enmNew
	bolTrigger = false
	_vc2Round = Vector2.ZERO
	_vc2Look = Vector2(0.0, -0.35)
	if enmNew == Seat.PILOT:
		take_controls()
	else:
		release_controls()
	seat_changed.emit(enmSeat)
	return true


## From now on vc3Stick and fltStickTurn fly it. Standing, it stays until the stick says up. False if that can't be.
func take_controls() -> bool:
	if bolAutopilotOnly or is_down():
		return false
	vc3Stick = Vector3.ZERO
	fltStickTurn = 0.0
	_vc3Pushing = Vector3.ZERO
	if enmMode != Mode.LANDED and enmMode != Mode.MANUAL:
		enmMode = Mode.MANUAL
		_arrNext.clear()
		controls_changed.emit(true)
	return true


## Back to the autopilot: round the landmark, or the spot right below. Standing, it stays.
func release_controls() -> void:
	if enmMode != Mode.MANUAL:
		return
	if _vc3Landmark == Vector3.INF:
		circle(global_position + Vector3.DOWN * 45.0, 60.0)
	else:
		circle(_vc3Landmark, _fltRadius, _fltHeight)


func _wants_to_fly() -> bool:
	return vc3Stick.length() > 0.15 or absf(fltStickTurn) > 0.15


# ---------------------------------------------------------------- passengers

func seat_count() -> int:
	return arrSeats.size()


## Where passenger intSeat's feet are and the way they face (level, out of their door), as drawn this frame.
func seat_transform(intSeat: int) -> Transform3D:
	var trnDrawn: Transform3D = get_global_transform_interpolated() if is_inside_tree() else transform
	var fltOut: float = signf(arrSeats[intSeat].x)
	return Transform3D(Basis(Vector3.UP, fltYaw - fltOut * PI * 0.5), trnDrawn * arrSeats[intSeat])


# ---------------------------------------------------------------- the pilot

func _physics_process(fltDelta: float) -> void:
	fltRotor = move_toward(fltRotor, 0.0 if enmMode == Mode.CRASHED else (0.6 if enmMode == Mode.LANDED else 1.0), fltDelta * 0.4)
	if enmMode == Mode.CRASHED:
		return
	if enmMode == Mode.FALLING:
		_fall(fltDelta)
		return
	if bolPlayerControlled:
		_read_keys()
	if enmSeat == Seat.PILOT:
		if enmMode == Mode.LANDED:
			if vc3Stick.y > 0.15 and not bolAutopilotOnly:
				enmMode = Mode.MANUAL
				_fltTurning = 0.0
				_set_hull()
				lifted_off.emit()
				controls_changed.emit(true)
		elif enmMode != Mode.MANUAL and _wants_to_fly():
			# The stick takes over from the autopilot.
			var vc3Held: Vector3 = vc3Stick
			var fltHeldTurn: float = fltStickTurn
			if take_controls():
				vc3Stick = vc3Held
				fltStickTurn = fltHeldTurn
	if enmMode == Mode.LANDED:
		vc3Velocity = Vector3.ZERO
	elif enmMode == Mode.MANUAL:
		_fly_by_hand(fltDelta)
	else:
		_fly(fltDelta)
	_work_gun(fltDelta)


func _read_keys() -> void:
	var bolReads: bool = bolInputEnabled
	if enmSeat == Seat.GUNNER:
		bolTrigger = bolReads and Input.is_action_pressed(STR_FIRE)
		bolZoom = bolReads and Input.is_action_pressed(STR_ZOOM)
		aim_at(_look_point())
		return
	bolTrigger = false
	bolZoom = false
	read_stick(bolReads)


## Sets the stick from the helicopter_* actions, or to the middle.
func read_stick(bolReads: bool = true) -> void:
	if not bolReads:
		vc3Stick = Vector3.ZERO
		fltStickTurn = 0.0
		return
	vc3Stick = Vector3(Input.get_axis("helicopter_side_left", "helicopter_side_right"), Input.get_axis("helicopter_down", "helicopter_up"),
		Input.get_axis("helicopter_back", "helicopter_forward"))
	fltStickTurn = Input.get_axis("helicopter_turn_right", "helicopter_turn_left")


func _fly_by_hand(fltDelta: float) -> void:
	_fltNoKnock = maxf(_fltNoKnock - fltDelta, 0.0)
	_fltTurning = lerpf(_fltTurning, clampf(fltStickTurn, -1.0, 1.0) * deg_to_rad(fltHandTurnDeg), minf(fltDelta * 5.0, 1.0))
	fltYaw = wrapf(fltYaw + _fltTurning * fltDelta, -PI, PI)
	var vc3Hold: Vector3 = vc3Stick.clamp(-Vector3.ONE, Vector3.ONE)
	var basLevel: Basis = Basis(Vector3.UP, fltYaw)
	var vc3Want: Vector3 = basLevel * Vector3(vc3Hold.x * fltHandSide, 0.0, -vc3Hold.z * (fltHandSpeed if vc3Hold.z > 0.0 else fltHandSide))
	vc3Want.y = vc3Hold.y * fltHandClimb
	var fltFloor: float = _ground_under(global_position, 20.0)
	# Slower and slower towards the ground, as a pilot does.
	vc3Want.y = maxf(vc3Want.y, -maxf((global_position.y - fltFloor) * 0.8, 1.2))
	var vc3Push: Vector3 = vc3Want - vc3Velocity
	vc3Velocity = vc3Velocity.move_toward(vc3Want, fltAcceleration * 1.6 * fltDelta)
	_tilt(_fltTurning, vc3Push, fltDelta)
	var vc3Pos: Vector3 = _settle(fltDelta, fltFloor, vc3Hold) if _bolSettling else _slide(global_position, fltDelta)
	fltFloor = _ground_under(vc3Pos, 20.0)
	_bolSettling = _can_settle(vc3Pos.y - fltFloor, vc3Hold)
	if vc3Pos.y <= fltFloor + FLT_STANDS and vc3Velocity.y <= 0.0:
		var fltAcross: float = Vector2(vc3Velocity.x, vc3Velocity.z).length()
		if fltAcross < FLT_STANDS_SPEED and -vc3Velocity.y < FLT_STANDS_SPEED:
			global_position = vc3Pos
			_bolSettling = false
			_touch_down(fltFloor)
			controls_changed.emit(false)
			return
		_knock(maxf(-vc3Velocity.y, fltAcross * 0.5))
		if is_down():
			return
		vc3Pos.y = fltFloor + FLT_STANDS
		vc3Velocity = Vector3(vc3Velocity.x * 0.7, absf(vc3Velocity.y) * 0.3 + 1.0, vc3Velocity.z * 0.7)
	global_transform = Transform3D(basLevel * Basis(Vector3.BACK, fltBank) * Basis(Vector3.RIGHT, fltLean), vc3Pos)


## True while it is being lowered gently onto a slope its hull already touches, fltGap above the ground under its middle.
## The gap has to be one that the slope explains: on the edge of a wall it doesn't settle.
func _can_settle(fltGap: float, vc3Hold: Vector3) -> bool:
	if vc3Hold.y > -0.15 or Vector2(vc3Hold.x, vc3Hold.z).length() > 0.15 or vc3Velocity.length() > FLT_STANDS_SPEED:
		return false
	if _bolSettling:
		return true
	if _vc3Against.y < FLT_SLOPE_UP:
		return false
	var fltSteep: float = Vector2(_vc3Against.x, _vc3Against.z).length() / _vc3Against.y
	# The hull's far corner and the tail's end: how far out they are, and how high above the skids.
	return fltGap < maxf(fltSteep * 4.3 - 0.6, fltSteep * 9.9 - 1.7) + 0.15


## Straight down through the last bit, as the autopilot lands: the hull would hold it off the slope.
func _settle(fltDelta: float, fltFloor: float, vc3Hold: Vector3) -> Vector3:
	vc3Velocity = Vector3(0.0, vc3Hold.y * 1.2, 0.0)
	var vc3To: Vector3 = global_position + vc3Velocity * fltDelta
	vc3To.y = maxf(vc3To.y, fltFloor)
	return vc3To


## Where this tick's flight ends: along whatever is in the way.
func _slide(vc3From: Vector3, fltDelta: float) -> Vector3:
	var vc3At: Vector3 = vc3From
	var vc3Left: Vector3 = vc3Velocity * fltDelta
	var objHit: KinematicCollision3D = KinematicCollision3D.new()
	_vc3Against = Vector3.ZERO
	for intTry: int in range(4):
		if not _nodFeeler.test_move(Transform3D(Basis(Vector3.UP, fltYaw), vc3At), vc3Left, objHit, 0.02):
			return vc3At + vc3Left
		vc3At += objHit.get_travel()
		vc3Left = objHit.get_remainder()
		var vc3Out: Vector3 = objHit.get_normal()
		_vc3Against = vc3Out
		var fltInto: float = -vc3Velocity.dot(vc3Out)
		if fltInto > 0.0:
			_knock(fltInto)
			vc3Velocity += vc3Out * fltInto * 1.25
		vc3Left = vc3Left.slide(vc3Out)
	return vc3At


func _knock(fltHard: float) -> void:
	if fltHard < fltSafeKnock or _fltNoKnock > 0.0:
		return
	_fltNoKnock = 0.4
	bumped.emit(fltHard)
	take_damage((fltHard - fltSafeKnock) * fltKnockDamage, global_position, vc3Velocity.normalized(), null)


func _fly(fltDelta: float) -> void:
	var vc3Pos: Vector3 = global_position
	var vc3To: Vector3 = _vc3Point - vc3Pos
	var vc3Flat: Vector3 = Vector3(vc3To.x, 0.0, vc3To.z)
	var vc3Want: Vector3 = Vector3.ZERO
	var vc3Face: Vector3 = forward()
	# How fast the way it should face is itself coming round, radians a second to the left.
	var fltRound: float = 0.0
	match enmMode:
		Mode.GOTO, Mode.HOLD:
			if not _arrNext.is_empty() and vc3To.length() < maxf(vc3Velocity.length() * 1.2, FLT_ARRIVED):
				_vc3Point = _arrNext.pop_front()
				vc3To = _vc3Point - vc3Pos
				vc3Flat = Vector3(vc3To.x, 0.0, vc3To.z)
			vc3Want = vc3To.normalized() * (_speed_for(vc3To.length(), _fltSpeed) if _arrNext.is_empty() else _fltSpeed)
			if vc3Flat.length() > 8.0:
				vc3Face = vc3Flat.normalized()
		Mode.CIRCLE:
			var vc3Out: Vector3 = -vc3Flat.normalized() if vc3Flat.length() > 1.0 else Vector3.RIGHT
			# The way round that keeps the manned door facing in.
			var vc3Along: Vector3 = Vector3.UP.cross(vc3Out) * (-1.0 if strSide == "right" else 1.0)
			var fltAway: float = vc3Flat.length()
			var fltFast: float = _fltSpeed
			if fltAway > _fltRadius:
				# From outside it makes for the side of the circle, not its middle, and so meets it already going round.
				fltFast = clampf(_speed_for(fltAway - _fltRadius, fltCruiseSpeed), _fltSpeed, maxf(fltCruiseSpeed, _fltSpeed))
				var fltAcross: float = _fltRadius / fltAway
				var fltIn: float = minf(sqrt(1.0 - fltAcross * fltAcross), (fltAway - _fltRadius) * 0.5 / fltFast)
				vc3Want = (vc3Along * sqrt(1.0 - fltIn * fltIn) - vc3Out * fltIn) * fltFast
			else:
				vc3Want = vc3Along * _fltSpeed + vc3Out * minf((_fltRadius - fltAway) * 0.4, 12.0)
			vc3Face = vc3Want.normalized()
			fltRound = vc3Want.dot(vc3Along) / maxf(fltAway, _fltRadius * 0.5) * (-1.0 if strSide == "right" else 1.0)
			vc3Want.y = clampf((vc3To.y + _fltHeight) * 0.6, -6.0, 6.0)
		Mode.LAND:
			vc3Want = _landing_velocity(vc3To, vc3Flat)
			if vc3Flat.length() > 12.0:
				vc3Face = vc3Flat.normalized()
			elif not is_nan(_fltPadYaw):
				vc3Face = Basis(Vector3.UP, _fltPadYaw) * Vector3.FORWARD
	var vc3Push: Vector3 = vc3Want - vc3Velocity
	_ease_velocity(vc3Want, fltRound, fltDelta)
	vc3Pos += vc3Velocity * fltDelta
	var fltFloor: float = _ground_under(vc3Pos)
	if vc3Pos.y < fltFloor:
		vc3Pos.y = fltFloor
		vc3Velocity.y = maxf(vc3Velocity.y, 0.0)
	_turn(vc3Face, fltRound, vc3Push, fltDelta)
	global_transform = Transform3D(Basis(Vector3.UP, fltYaw) * Basis(Vector3.BACK, fltBank) * Basis(Vector3.RIGHT, fltLean), vc3Pos)
	if enmMode == Mode.LAND and _bolComingDown and vc3Pos.y - maxf(_vc3Point.y, fltFloor) < 0.03:
		_touch_down(maxf(_vc3Point.y, fltFloor))
	elif not _bolTold and _arrNext.is_empty() and (enmMode == Mode.GOTO or enmMode == Mode.HOLD) and vc3Pos.distance_to(_vc3Point) < FLT_ARRIVED:
		_bolTold = true
		arrived.emit()


## As fast as it may go and still stop in fltFar metres.
func _speed_for(fltFar: float, fltTop: float) -> float:
	return minf(minf(fltTop, fltFar * 0.8), sqrt(2.0 * fltAcceleration * 0.6 * fltFar))


## First up (or down) to the height it comes in at, then over the pad, then straight down.
func _landing_velocity(vc3To: Vector3, vc3Flat: Vector3) -> Vector3:
	var fltFar: float = vc3Flat.length()
	if fltFar < FLT_OVER_PAD and Vector3(vc3Velocity.x, 0.0, vc3Velocity.z).length() < 1.5:
		_bolComingDown = true
	elif fltFar > FLT_OVER_PAD * 3.0:
		_bolComingDown = false
	var vc3Want: Vector3 = vc3Flat.normalized() * _speed_for(fltFar, fltCruiseSpeed)
	if _bolComingDown:
		vc3Want.y = -clampf(-vc3To.y * 0.5, FLT_LAST_SINK, fltLandingSink)
		# The nose comes round before the skids touch.
		if not is_nan(_fltPadYaw) and absf(angle_difference(fltYaw, _fltPadYaw)) > 0.05 and vc3To.y > -2.0:
			vc3Want.y = 0.0
		return vc3Want
	var fltShort: float = vc3To.y + fltApproachHeight
	vc3Want.y = clampf(fltShort * 0.6, -fltLandingSink, fltLandingSink)
	# From below the pad, up first: a roof's walls are in the way.
	if fltShort > fltApproachHeight * 0.5 and fltFar > FLT_OVER_PAD:
		vc3Want.x = 0.0
		vc3Want.z = 0.0
	return vc3Want


func _touch_down(fltAt: float) -> void:
	enmMode = Mode.LANDED
	vc3Velocity = Vector3.ZERO
	_vc3Pushing = Vector3.ZERO
	_fltTurning = 0.0
	fltBank = 0.0
	fltLean = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, fltYaw), Vector3(global_position.x, fltAt, global_position.z))
	_set_hull()
	touched_down.emit()


## Towards the velocity it wants, the push building up and easing off.
func _ease_velocity(vc3Want: Vector3, fltRound: float, fltDelta: float) -> void:
	var vc3Off: Vector3 = vc3Want - vc3Velocity
	# As hard as still lets it ease off in time; and what it takes to follow the curve.
	var fltPush: float = minf(minf(fltAcceleration, sqrt(2.0 * fltPushEase * vc3Off.length()) * 0.7), vc3Off.length() * 3.0)
	var vc3Push: Vector3 = vc3Off.normalized() * fltPush + Vector3.UP.cross(vc3Want) * fltRound
	_vc3Pushing = _vc3Pushing.move_toward(vc3Push, fltPushEase * fltDelta)
	vc3Velocity += _vc3Pushing * fltDelta


## Brings the nose round to vc3Face: into the turn and out of it softly, without swinging past. fltRound: how fast vc3Face itself comes round.
func _turn(vc3Face: Vector3, fltRound: float, vc3Push: Vector3, fltDelta: float) -> void:
	var fltOff: float = angle_difference(fltYaw, atan2(-vc3Face.x, -vc3Face.z)) if Vector2(vc3Face.x, vc3Face.z).length() > 0.01 else 0.0
	var fltEase: float = deg_to_rad(fltTurnEaseDeg)
	var fltMost: float = deg_to_rad(fltTurnRateDeg)
	# No faster than it can stop turning in what is left.
	var fltTurn: float = signf(fltOff) * minf(sqrt(2.0 * fltEase * absf(fltOff)) * 0.7, absf(fltOff) * 1.5)
	_fltTurning = move_toward(_fltTurning, clampf(fltTurn + fltRound, -fltMost, fltMost), fltEase * fltDelta)
	fltYaw = wrapf(fltYaw + _fltTurning * fltDelta, -PI, PI)
	_tilt(_fltTurning, vc3Push, fltDelta)


## Leans it: into a turn (fltRate, radians a second to the left), and the way it speeds up and flies.
func _tilt(fltRate: float, vc3Push: Vector3, fltDelta: float) -> void:
	var fltWantBank: float = clampf(fltRate * vc3Velocity.length() * 0.03, -0.45, 0.45)
	if enmMode == Mode.MANUAL:
		var vc3Right: Vector3 = Basis(Vector3.UP, fltYaw) * Vector3.RIGHT
		fltWantBank = clampf(fltWantBank - vc3Push.dot(vc3Right) * 0.015 - vc3Velocity.dot(vc3Right) * 0.01, -0.45, 0.45)
	var fltWantLean: float = -clampf(vc3Push.dot(forward()) * 0.03 + vc3Velocity.dot(forward()) * 0.004, -0.25, 0.25)
	# Level near the pad, so both skids touch at once.
	if enmMode == Mode.LAND and _bolComingDown:
		var fltLevel: float = clampf((global_position.y - _vc3Point.y - 0.5) / 6.0, 0.0, 1.0)
		fltWantBank *= fltLevel
		fltWantLean *= fltLevel
	fltBank = lerpf(fltBank, fltWantBank, minf(fltDelta * 3.0, 1.0))
	fltLean = lerpf(fltLean, fltWantLean, minf(fltDelta * 2.0, 1.0))


func _ground_under(vc3At: Vector3, fltDeep: float = 5.0) -> float:
	if cbGroundHeight.is_valid():
		return float(cbGroundHeight.call(vc3At.x, vc3At.z))
	if intGroundMask == 0:
		return -INF
	var arrSkip: Array[RID] = []
	if _nodHull != null:
		arrSkip.append(_nodHull.get_rid())
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3At + Vector3.UP * 2.0, vc3At + Vector3.DOWN * fltDeep, intGroundMask, arrSkip)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	return -INF if dicHit.is_empty() else (dicHit["position"] as Vector3).y


# ---------------------------------------------------------------- the door gun

## Points the manned gun at vc3Target, as far as it swings.
func aim_at(vc3Target: Vector3) -> void:
	var nodGun: Node3D = _dicGuns[strSide]
	var trnDoor: Transform3D = (nodGun.get_parent() as Node3D).global_transform * Transform3D(_door_basis(strSide), nodGun.position)
	var vc3Local: Vector3 = trnDoor.affine_inverse() * vc3Target
	var fltAcross: float = clampf(atan2(-vc3Local.x, -vc3Local.z), -deg_to_rad(vc3GunArcDeg.x), deg_to_rad(vc3GunArcDeg.x))
	var fltUp: float = clampf(atan2(vc3Local.y, Vector2(vc3Local.x, vc3Local.z).length()), -deg_to_rad(vc3GunArcDeg.y), deg_to_rad(vc3GunArcDeg.z))
	nodGun.basis = _door_basis(strSide) * Basis(Vector3.UP, fltAcross) * Basis(Vector3.RIGHT, fltUp)


## How wide the gunner sees now, degrees: from fltUsual down to fltZoomFov.
func view_fov(fltUsual: float) -> float:
	return lerpf(fltUsual, minf(fltZoomFov, fltUsual), smoothstep(0.0, 1.0, fltZoom))


## Looking round, as a share of the usual speed: things cross the screen as fast zoomed in as not.
func look_share(fltUsual: float) -> float:
	return tan(deg_to_rad(view_fov(fltUsual) * 0.5)) / tan(deg_to_rad(fltUsual * 0.5))


## Across to the other door's gun. While circling, it goes round the other way to match.
func swap_side() -> void:
	strSide = "left" if strSide == "right" else "right"
	_fltSpin = 0.0
	_fltHeld = 0.0
	_vc2Look.x = 0.0
	side_changed.emit(strSide)


func muzzle() -> Vector3:
	return (_dicGuns[strSide].get_node("Muzzle") as Node3D).global_position


## The way out of a door is its -Z.
func _door_basis(strDoor: String) -> Basis:
	return Basis(Vector3.UP, -PI * 0.5 if strDoor == "right" else PI * 0.5)


func _work_gun(fltDelta: float) -> void:
	_fltNextRound = maxf(_fltNextRound - fltDelta, -fltDelta)
	if bolTrigger:
		_fltSpin = minf(_fltSpin + fltDelta / fltSpoolSeconds, 1.0)
		_fltHeld += fltDelta
	else:
		_fltSpin = maxf(_fltSpin - fltDelta / fltSpinDownSeconds, 0.0)
		_fltHeld = 0.0
	bolFiring = bolTrigger and _fltHeld >= fltSpoolSeconds and not bolOverheated
	if not bolFiring:
		fltHeat = maxf(fltHeat - fltDelta / fltCoolSeconds, 0.0)
		if bolOverheated and fltHeat <= fltResumeHeat:
			bolOverheated = false
		return
	fltHeat = minf(fltHeat + fltDelta / fltHeatSeconds, 1.0)
	while _fltNextRound <= 0.0:
		_fltNextRound += 1.0 / fltRoundsPerSecond
		_fire_round()
	if fltHeat >= 1.0:
		bolOverheated = true
		bolFiring = false


## How hot it is of what matters: 0 up to fltHotFrom, 1 about to overheat. Overheated it stays above 0 until it fires again.
func hot_share() -> float:
	var fltHot: float = clampf(inverse_lerp(fltHotFrom, 1.0, fltHeat), 0.0, 1.0)
	return maxf(fltHot, 0.25) if bolOverheated else fltHot


## How far off the middle a round can go now, degrees.
func spread_deg() -> float:
	return fltSpreadDeg + fltHotSpreadDeg * hot_share()


## Thin at first, thick when it is about to overheat and while it can't fire.
func _update_steam() -> void:
	for strDoor: String in _dicSteam:
		var nodSteam: CPUParticles3D = _dicSteam[strDoor]
		var fltThick: float = hot_share() if strDoor == strSide and not is_down() else 0.0
		nodSteam.emitting = fltThick > 0.0
		if nodSteam.emitting:
			nodSteam.color.a = lerpf(0.02, 0.15, 1.0 if bolOverheated else fltThick)


func _fire_round() -> void:
	var vc3Muzzle: Vector3 = muzzle()
	var basGun: Basis = _dicGuns[strSide].global_transform.basis.orthonormalized()
	var fltOff: float = deg_to_rad(spread_deg()) * sqrt(randf())
	var vc3Way: Vector3 = (basGun * (Basis(Vector3.BACK, randf() * TAU) * Basis(Vector3.RIGHT, fltOff)) * Vector3.FORWARD).normalized()
	round_fired.emit(vc3Muzzle, vc3Way)
	if not bolOwnRounds:
		return
	var arrSkip: Array[RID] = []
	if _nodHull != null:
		arrSkip.append(_nodHull.get_rid())
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3Muzzle, vc3Muzzle + vc3Way * fltGunRange, intShotMask, arrSkip)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	if dicHit.is_empty():
		return
	var nodHit: Node = dicHit["collider"] as Node
	while nodHit != null and not nodHit.has_method("take_damage"):
		nodHit = nodHit.get_parent()
	if nodHit != null:
		nodHit.call("take_damage", fltRoundDamage, dicHit["position"], vc3Way, self)


# ---------------------------------------------------------------- the player

func _unhandled_input(evInput: InputEvent) -> void:
	if not bolPlayerControlled or not bolInputEnabled or is_down():
		return
	var evMouse: InputEventMouseMotion = evInput as InputEventMouseMotion
	if evMouse != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if enmSeat == Seat.PILOT:
			_vc2Round -= evMouse.relative * fltMouseSensitivity
			_vc2Round = Vector2(wrapf(_vc2Round.x, -PI, PI), clampf(_vc2Round.y, -1.2, 1.0))
			_fltStill = 0.0
			return
		_vc2Look -= evMouse.relative * fltMouseSensitivity * look_share(fltViewFov)
		_vc2Look.x = clampf(_vc2Look.x, -deg_to_rad(vc3GunArcDeg.x), deg_to_rad(vc3GunArcDeg.x))
		_vc2Look.y = clampf(_vc2Look.y, -deg_to_rad(vc3GunArcDeg.y), deg_to_rad(vc3GunArcDeg.z))
	elif evInput.is_action_pressed("helicopter_seat"):
		sit(Seat.GUNNER if enmSeat == Seat.PILOT else Seat.PILOT)
	elif evInput.is_action_pressed("helicopter_view"):
		bolChaseView = not bolChaseView
	elif evInput.is_action_pressed("helicopter_swap_side") and enmSeat == Seat.GUNNER:
		swap_side()
	elif evInput.is_action_pressed("helicopter_circle"):
		circle(_look_point())
	elif evInput.is_action_pressed("helicopter_land"):
		land_at(_look_point())
	elif evInput.is_action_pressed("helicopter_fly"):
		fly_to(_look_point() + Vector3.UP * _fltHeight)


func _process(fltDelta: float) -> void:
	if _nodMainBlades != null:
		_nodMainBlades.rotate_object_local(Vector3.UP, fltDelta * 28.0 * fltRotor)
	if _nodTailBlades != null:
		_nodTailBlades.rotate_object_local(Vector3.RIGHT, fltDelta * 40.0 * fltRotor)
	_update_steam()
	if enmSeat == Seat.PILOT:
		fltZoom = 0.0
	else:
		fltZoom = move_toward(fltZoom, 1.0 if bolZoom and not is_down() else 0.0, fltDelta / maxf(fltZoomSeconds, 0.001))
	# Flying on, the pilot's look comes back to straight ahead once the mouse rests.
	_fltStill += fltDelta
	if _fltStill > 1.5 and vc3Velocity.length() > 5.0:
		_vc2Round *= exp(-2.5 * fltDelta)
	if nodCamera != null and not is_down():
		_place_camera()


## The pilot's eye, in the world, as drawn this frame, looking along basLook: behind it, clear of walls, or in the cockpit.
func pilot_eye(basLook: Basis) -> Vector3:
	var trnDrawn: Transform3D = get_global_transform_interpolated()
	if not bolChaseView:
		return trnDrawn * vc3CockpitAt
	var vc3From: Vector3 = trnDrawn.origin + Vector3.UP * (2.0 + vc2ChaseAt.y)
	var vc3To: Vector3 = vc3From + basLook.z * vc2ChaseAt.x
	var arrSkip: Array[RID] = []
	if _nodHull != null:
		arrSkip.append(_nodHull.get_rid())
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, intObstacleMask | intGroundMask, arrSkip))
	if not dicHit.is_empty():
		vc3To = vc3From.lerp(dicHit["position"], 0.92)
	if cbGroundHeight.is_valid():
		vc3To.y = maxf(vc3To.y, float(cbGroundHeight.call(vc3To.x, vc3To.z)) + 0.5)
	return vc3To


## The gunner's eye, in the world, as drawn this frame: just behind and above the gun.
func gunner_eye() -> Vector3:
	return get_global_transform_interpolated() * (_dicGuns[strSide].position + _door_basis(strSide) * Vector3(0.0, 0.42, 0.2))


## The gunner turns no further than the gun swings.
func _place_camera() -> void:
	nodCamera.fov = view_fov(fltViewFov)
	var trnDrawn: Transform3D = get_global_transform_interpolated()
	if enmSeat == Seat.PILOT:
		var fltDrawnYaw: float = trnDrawn.basis.get_euler().y
		var basLook: Basis = Basis(Vector3.UP, fltDrawnYaw + _vc2Round.x) * Basis(Vector3.RIGHT, _vc2Round.y - (0.12 if bolChaseView else 0.08))
		nodCamera.global_transform = Transform3D(basLook, pilot_eye(basLook))
		return
	var basDoor: Basis = trnDrawn.basis.orthonormalized() * _door_basis(strSide)
	nodCamera.global_transform = Transform3D(basDoor * Basis(Vector3.UP, _vc2Look.x) * Basis(Vector3.RIGHT, _vc2Look.y),
		gunner_eye())


## What the middle of the gunner's view is on.
func _look_point() -> Vector3:
	var vc3From: Vector3 = nodCamera.global_position
	var vc3Way: Vector3 = -nodCamera.global_basis.z
	var arrSkip: Array[RID] = []
	if _nodHull != null:
		arrSkip.append(_nodHull.get_rid())
	var prmRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, vc3From + vc3Way * FLT_LOOK_FAR, intShotMask | intGroundMask, arrSkip)
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(prmRay)
	if not dicHit.is_empty():
		return dicHit["position"]
	# Ground without collision: step along the view until it is under it.
	if cbGroundHeight.is_valid():
		for intStep: int in range(1, 300):
			var vc3At: Vector3 = vc3From + vc3Way * (float(intStep) * 5.0)
			var fltGround: float = float(cbGroundHeight.call(vc3At.x, vc3At.z))
			if vc3At.y <= fltGround:
				return Vector3(vc3At.x, fltGround, vc3At.z)
	return prmRay.to


# ---------------------------------------------------------------- damage

func take_damage(fltAmount: float, _vc3At: Vector3, _vc3Way: Vector3, nodSource: Node) -> void:
	if bolInvulnerable or is_down() or nodSource == self:
		return
	fltHealth -= fltAmount
	damaged.emit(fltAmount, nodSource)
	_nodSmoke.emitting = fltHealth < fltMaxHealth * fltSmokeBelow
	if fltHealth <= 0.0:
		enmMode = Mode.FALLING
		bolTrigger = false
		bolFiring = false
		destroyed.emit(nodSource)


func take_blast(fltAmount: float, vc3From: Vector3, nodSource: Node) -> void:
	take_damage(fltAmount, vc3From, vc3From.direction_to(global_position), nodSource)


func _fall(fltDelta: float) -> void:
	vc3Velocity.y -= FLT_GRAVITY * fltDelta
	vc3Velocity.x *= 0.99
	vc3Velocity.z *= 0.99
	fltYaw += fltDelta * 2.5
	fltBank = move_toward(fltBank, 0.4, fltDelta * 0.6)
	var vc3Pos: Vector3 = global_position
	# In short steps: it falls faster than the ground ray is long.
	var intSteps: int = maxi(ceili(vc3Velocity.length() * fltDelta / 1.5), 1)
	for intStep: int in range(intSteps):
		vc3Pos += vc3Velocity * fltDelta / float(intSteps)
		var fltFloor: float = _ground_under(vc3Pos)
		if vc3Pos.y <= fltFloor:
			vc3Pos.y = fltFloor
			enmMode = Mode.CRASHED
			break
	global_transform = Transform3D(Basis(Vector3.UP, fltYaw) * Basis(Vector3.BACK, fltBank), vc3Pos)
	if enmMode == Mode.CRASHED:
		vc3Velocity = Vector3.ZERO
		crashed.emit()


# ---------------------------------------------------------------- the model

func _make_model() -> void:
	nodModel = Node3D.new()
	nodModel.name = "Model"
	add_child(nodModel)
	if scnModel == null:
		_make_placeholder()
		return
	var nodCustom: Node3D = scnModel.instantiate() as Node3D
	nodModel.add_child(nodCustom)
	if bolModelFacesBack:
		nodModel.rotation.y = PI
	for nodPart: Node in nodCustom.find_children("*", "Node3D", true, false):
		if String(nodPart.name).ends_with("Blades_Main"):
			_nodMainBlades = nodPart as Node3D
		elif String(nodPart.name).ends_with("Blades_Back"):
			_nodTailBlades = nodPart as Node3D


func _make_placeholder() -> void:
	var matBody: StandardMaterial3D = _paint(colBody)
	var matTrim: StandardMaterial3D = _paint(colTrim)
	var matGlass: StandardMaterial3D = _paint(Color(0.05, 0.07, 0.1))
	matGlass.metallic = 0.6
	matGlass.roughness = 0.15
	# The cabin, open at both sides between z -1.9 and 1.9.
	_box(Vector3(2.5, 0.15, 5.0), Vector3(0.0, FLT_CABIN_FLOOR - 0.075, 0.3), matBody)
	_box(Vector3(2.5, 0.2, 5.0), Vector3(0.0, 2.6, 0.3), matBody)
	for fltSide: float in [-1.0, 1.0]:
		_box(Vector3(0.08, 2.0, 0.3), Vector3(fltSide * 1.21, 1.55, -2.05), matBody)
		_box(Vector3(0.08, 2.0, 0.9), Vector3(fltSide * 1.21, 1.55, 2.35), matBody)
		_box(Vector3(0.1, 0.12, 5.0), Vector3(fltSide * 1.24, 0.62, 0.3), matTrim)
		# Skids, with their struts.
		_box(Vector3(0.12, 0.1, 5.2), Vector3(fltSide * 1.35, 0.05, -0.2), matBody)
		for fltZ: float in [-1.6, 1.4]:
			_box(Vector3(0.1, 0.55, 0.1), Vector3(fltSide * 1.25, 0.32, fltZ), matBody)
	_box(Vector3(2.4, 2.0, 0.1), Vector3(0.0, 1.55, 2.75), matBody)
	# The nose and its glass.
	_box(Vector3(2.3, 0.9, 1.9), Vector3(0.0, 0.98, -3.1), matBody)
	_box(Vector3(2.1, 1.05, 1.3), Vector3(0.0, 1.95, -2.85), matGlass)
	# Engines, tail boom and fin.
	_box(Vector3(1.5, 0.6, 3.2), Vector3(0.0, 2.95, 0.6), matBody)
	_box(Vector3(0.6, 0.7, 6.4), Vector3(0.0, 2.2, 5.9), matBody)
	_box(Vector3(0.2, 1.9, 1.0), Vector3(0.0, 3.1, 8.8), matTrim)
	_box(Vector3(2.6, 0.1, 0.7), Vector3(0.0, 2.3, 8.2), matBody)
	_box(Vector3(0.25, 0.6, 0.25), Vector3(0.0, 3.5, 0.0), matBody)
	_nodMainBlades = Node3D.new()
	_nodMainBlades.name = "Blades_Main"
	_nodMainBlades.position = Vector3(0.0, 3.8, 0.0)
	nodModel.add_child(_nodMainBlades)
	_box(Vector3(14.5, 0.06, 0.4), Vector3.ZERO, matBody, _nodMainBlades)
	_box(Vector3(0.4, 0.06, 14.5), Vector3.ZERO, matBody, _nodMainBlades)
	_nodTailBlades = Node3D.new()
	_nodTailBlades.name = "Blades_Back"
	_nodTailBlades.position = Vector3(0.22, 3.6, 8.9)
	nodModel.add_child(_nodTailBlades)
	_box(Vector3(0.05, 2.4, 0.2), Vector3.ZERO, matBody, _nodTailBlades)
	_box(Vector3(0.05, 0.2, 2.4), Vector3.ZERO, matBody, _nodTailBlades)


func _make_guns() -> void:
	var matGun: StandardMaterial3D = _paint(Color(0.06, 0.06, 0.07))
	for strDoor: String in ["right", "left"]:
		var nodGun: Node3D = Node3D.new()
		nodGun.name = "DoorGun_%s" % strDoor
		nodGun.position = Vector3(vc3GunAt.x if strDoor == "right" else -vc3GunAt.x, vc3GunAt.y, vc3GunAt.z)
		nodGun.basis = _door_basis(strDoor)
		add_child(nodGun)
		_box(Vector3(0.14, 0.2, 0.6), Vector3(0.0, 0.0, 0.0), matGun, nodGun)
		_box(Vector3(0.06, 0.06, 0.8), Vector3(0.0, 0.03, -0.7), matGun, nodGun)
		var nodMuzzle: Marker3D = Marker3D.new()
		nodMuzzle.name = "Muzzle"
		nodMuzzle.position = Vector3(0.0, 0.03, -1.15)
		nodGun.add_child(nodMuzzle)
		_dicGuns[strDoor] = nodGun
		if bolSteam:
			_dicSteam[strDoor] = _make_steam(nodMuzzle)


func _make_steam(nodMuzzle: Node3D) -> CPUParticles3D:
	var nodSteam: CPUParticles3D = CPUParticles3D.new()
	nodSteam.name = "Steam"
	nodSteam.emitting = false
	nodSteam.amount = 48
	nodSteam.lifetime = 0.9
	# It stays with the barrel however fast it flies, and drifts off to the side, out of the gunner's aim.
	nodSteam.local_coords = true
	nodSteam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	nodSteam.emission_box_extents = Vector3(0.02, 0.02, 0.2)
	nodSteam.position = Vector3(0.0, 0.03, 0.2)
	nodSteam.direction = Vector3(1.0, 0.3, 0.0)
	nodSteam.spread = 16.0
	nodSteam.gravity = Vector3(0.9, 0.1, 0.0)
	nodSteam.initial_velocity_min = 0.25
	nodSteam.initial_velocity_max = 0.6
	nodSteam.scale_amount_min = 0.7
	nodSteam.scale_amount_max = 1.3
	# Each puff grows and fades.
	var crvGrows: Curve = Curve.new()
	crvGrows.add_point(Vector2(0.0, 0.25))
	crvGrows.add_point(Vector2(1.0, 1.0))
	nodSteam.scale_amount_curve = crvGrows
	var resFade: Gradient = Gradient.new()
	resFade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	nodSteam.color_ramp = resFade
	nodSteam.color = Color(0.85, 0.88, 0.95, 0.1)
	var resSoft: Gradient = Gradient.new()
	resSoft.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var texPuff: GradientTexture2D = GradientTexture2D.new()
	texPuff.width = 64
	texPuff.height = 64
	texPuff.gradient = resSoft
	texPuff.fill = GradientTexture2D.FILL_RADIAL
	texPuff.fill_from = Vector2(0.5, 0.5)
	texPuff.fill_to = Vector2(1.0, 0.5)
	var matSteam: StandardMaterial3D = StandardMaterial3D.new()
	matSteam.albedo_texture = texPuff
	matSteam.vertex_color_use_as_albedo = true
	matSteam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matSteam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matSteam.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var mshPuff: QuadMesh = QuadMesh.new()
	mshPuff.size = Vector2(0.34, 0.34)
	mshPuff.material = matSteam
	nodSteam.mesh = mshPuff
	nodSteam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodMuzzle.add_child(nodSteam)
	return nodSteam


func _make_hull() -> void:
	_nodHull = Hull.new()
	_nodHull.name = "Hull"
	_nodHull.nodOwner = self
	_nodHull.sync_to_physics = false
	_nodHull.collision_mask = 0
	add_child(_nodHull)
	# Size and middle of each: floor, roof and engines, nose, back of the cabin, tail.
	for arrPart: Array in [[Vector3(2.7, 0.6, 5.0), Vector3(0.0, 0.3, 0.3)], [Vector3(2.5, 0.8, 5.0), Vector3(0.0, 2.9, 0.3)],
			[Vector3(2.4, 2.2, 2.15), Vector3(0.0, 1.4, -2.975)], [Vector3(2.5, 1.9, 0.9), Vector3(0.0, 1.55, 2.35)], [Vector3(0.6, 0.9, 6.4), Vector3(0.0, 2.2, 5.9)]]:
		var shpPart: BoxShape3D = BoxShape3D.new()
		shpPart.size = arrPart[0]
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.shape = shpPart
		nodShape.position = arrPart[1]
		_nodHull.add_child(nodShape)
	_set_hull()


## What stops it when flown by hand: never in anybody's way itself.
func _make_feeler() -> void:
	_nodFeeler = AnimatableBody3D.new()
	_nodFeeler.name = "Feeler"
	_nodFeeler.sync_to_physics = false
	_nodFeeler.collision_layer = 0
	_nodFeeler.collision_mask = intObstacleMask
	add_child(_nodFeeler)
	if _nodHull != null:
		_nodFeeler.add_collision_exception_with(_nodHull)
	var shpBody: BoxShape3D = BoxShape3D.new()
	shpBody.size = Vector3(2.6, 2.4, 7.0)
	var shpTail: BoxShape3D = BoxShape3D.new()
	shpTail.size = Vector3(0.8, 2.4, 7.0)
	var shpRotor: CylinderShape3D = CylinderShape3D.new()
	shpRotor.radius = FLT_ROTOR
	shpRotor.height = 0.4
	for arrPart: Array in [[shpBody, Vector3(0.0, 1.8, -0.6)], [shpTail, Vector3(0.0, 2.9, 6.3)], [shpRotor, Vector3(0.0, FLT_ROTOR_HIGH, 0.0)]]:
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.shape = arrPart[0]
		nodShape.position = arrPart[1]
		_nodFeeler.add_child(nodShape)


func _set_hull() -> void:
	if _nodHull != null:
		_nodHull.collision_layer = intHullLayer if enmMode == Mode.LANDED or not bolHullOnlyLanded else 0


func _make_smoke() -> void:
	_nodSmoke = CPUParticles3D.new()
	_nodSmoke.name = "Smoke"
	_nodSmoke.emitting = false
	_nodSmoke.amount = 40
	_nodSmoke.lifetime = 2.5
	_nodSmoke.local_coords = false
	_nodSmoke.direction = Vector3.UP
	_nodSmoke.spread = 20.0
	_nodSmoke.gravity = Vector3(0.0, 1.5, 0.0)
	_nodSmoke.initial_velocity_min = 1.0
	_nodSmoke.initial_velocity_max = 3.0
	_nodSmoke.scale_amount_min = 0.8
	_nodSmoke.scale_amount_max = 2.2
	var mshPuff: SphereMesh = SphereMesh.new()
	mshPuff.radial_segments = 8
	mshPuff.rings = 4
	var matPuff: StandardMaterial3D = _paint(Color(0.05, 0.05, 0.05, 0.5))
	matPuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mshPuff.material = matPuff
	_nodSmoke.mesh = mshPuff
	_nodSmoke.position = Vector3(0.0, 3.2, 1.5)
	add_child(_nodSmoke)


func _box(vc3Size: Vector3, vc3At: Vector3, matLook: Material, nodUnder: Node3D = nodModel) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	mshBox.material = matLook
	var nodBox: MeshInstance3D = MeshInstance3D.new()
	nodBox.mesh = mshBox
	nodBox.position = vc3At
	nodUnder.add_child(nodBox)


func _paint(colLook: Color) -> StandardMaterial3D:
	var matLook: StandardMaterial3D = StandardMaterial3D.new()
	matLook.albedo_color = colLook
	matLook.roughness = 0.6
	return matLook
