class_name Bot
extends WalkController
## Somebody on foot who finds their own way to a place (go_to) over the NavTiles, round corners and parked cars, out of the way of the others and
## of moving traffic. Walking itself is WalkController's; fighting is Fighter's.
##
## Its own physics layer: bullets pass through it (they hit its HitBody) and nobody bumps into it, so nobody gets shut in.

const INT_LAYER: int = 1 << 5
## Close enough to its place, and how far off that has to be before it sets out again, metres.
const FLT_THERE: float = 0.5
const FLT_LEAVE: float = 1.4
## Further off than this it runs, metres.
const FLT_RUN_FROM: float = 5.0
## Near enough to a corner of the way to go for the next.
const FLT_CORNER: float = 0.4
const FLT_NEW_WAY: float = 1.0
## The room it keeps to the others and to you, metres.
const FLT_ROOM: float = 1.0
## It has to get this far in this long, or it is stuck: metres, seconds.
const FLT_GAIN: float = 0.5
const FLT_STUCK: float = 1.2
## It gets out of the way of a car this many seconds off, and doesn't step out before one this many off, at first and once it has waited.
const FLT_CAR_FLEE: float = 1.5
const FLT_CAR_GAP: float = 1.4
const FLT_CAR_SMALL_GAP: float = 0.6
const FLT_PATIENCE: float = 2.5

var nodNav: NavTiles
var nodFight: Fight
var vc3Goal: Vector3 = Vector3.ZERO
var bolHasGoal: bool = false
## Runs all the way, but for the last steps.
var bolHurry: bool = false
## Never runs, however far it is.
var bolStrolls: bool = false
var bolGoing: bool = false
## Which way it looks while it stands, radians; while it walks too if bolAims.
var fltFace: float = 0.0
var bolAims: bool = false
## It turns no faster than this, radians a second.
var fltTurnsMost: float = INF
## It gets along at this share of its speed: less in a snare.
var fltLegs: float = 1.0
## Down, or getting up: it makes room for nobody, minds no cars and doesn't turn.
var bolLies: bool = false
var pckWay: PackedVector3Array = PackedVector3Array()
var intCorner: int = 0
var fltWayAge: float = 0.0
var vc3WayTo: Vector3 = Vector3.INF
var fltLeft: float = 0.0
## Where it was when it last got somewhere.
var vc3GainFrom: Vector3 = Vector3.INF
var fltNoGain: float = 0.0
## How many times in a row it got stuck on the way to this place. The Squad fetches it after a few.
var intStuck: int = 0
var fltSide: float = 0.0
var bolHoldsForCar: bool = false
## Seconds it has been waiting for cars; past FLT_PATIENCE it goes in a smaller gap.
var fltHeld: float = 0.0


## nodLook: its model, facing -z, feet at the origin.
func setup_bot(nodNewFight: Fight, nodNewNav: NavTiles, nodLook: Node3D) -> void:
	nodFight = nodNewFight
	nodNav = nodNewNav
	add_child(nodLook) # Before it is in the tree: WalkController looks for its model then.
	collision_layer = INT_LAYER
	collision_mask = 1 | CarLook.INT_LAYER | Tower.INT_GLASS_LAYER
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON


func shift(vc3Offset: Vector3) -> void:
	super(vc3Offset)
	global_position -= vc3Offset
	vc3Goal -= vc3Offset
	vc3WayTo -= vc3Offset
	vc3GainFrom -= vc3Offset
	for intI: int in range(pckWay.size()):
		pckWay[intI] -= vc3Offset
	reset_physics_interpolation()


func put_at(vc3At: Vector3, fltYaw: float) -> void:
	teleport(Transform3D(Basis(Vector3.UP, fltYaw), vc3At))
	forget_way()
	fltFace = fltYaw
	intStuck = 0


func forget_way() -> void:
	pckWay = PackedVector3Array()
	vc3WayTo = Vector3.INF
	bolGoing = false
	fltNoGain = 0.0
	vc3GainFrom = Vector3.INF


## As if it had never been sent anywhere: after a lift, where it was going is on another floor.
func forget_goal() -> void:
	forget_way()
	bolHasGoal = false


func go_to(vc3Place: Vector3) -> void:
	vc3Goal = vc3Place
	bolHasGoal = true


## The same, and it sets out even if it is nearly there already.
func go_right_to(vc3Place: Vector3) -> void:
	go_to(vc3Place)
	if not bolGoing:
		bolGoing = true
		fltWayAge = INF


func _physics_process(fltDelta: float) -> void:
	if not nodNav.has_tile(global_position):
		return # Nothing known about the ground here: wait to be fetched, rather than fall.
	vc3Move = Vector3.ZERO
	bolRun = false
	bolJump = false
	if bolHasGoal:
		_steer(fltDelta)
	if bolLies:
		fltFace = fltHeading
		bolHoldsForCar = false
	else:
		vc3Move += _keep_apart()
		_mind_cars(fltDelta)
	vc3Move *= fltLegs
	var fltWas: float = fltHeading
	super(fltDelta)
	if bolAims or vc3Move.length() < 0.1:
		fltHeading = lerp_angle(fltWas, fltFace, 1.0 - exp((-9.0 if bolAims else -5.0) * fltDelta))
		rotation = Vector3(0.0, fltHeading, 0.0)
	var fltTurned: float = angle_difference(fltWas, fltHeading)
	if absf(fltTurned) > fltTurnsMost * fltDelta:
		fltHeading = wrapf(fltWas + signf(fltTurned) * fltTurnsMost * fltDelta, -PI, PI)
		rotation = Vector3(0.0, fltHeading, 0.0)


func _steer(fltDelta: float) -> void:
	var fltOff: float = global_position.distance_to(vc3Goal)
	if not bolGoing:
		if fltOff < FLT_LEAVE:
			return
		bolGoing = true
		fltWayAge = INF
	fltWayAge += fltDelta
	if fltWayAge > FLT_NEW_WAY or (vc3WayTo.distance_to(vc3Goal) > 1.0 and fltWayAge > 0.25):
		_find_way()
	if pckWay.is_empty():
		return
	while intCorner < pckWay.size() - 1 and _flat(pckWay[intCorner]).length() < FLT_CORNER:
		intCorner += 1
	var vc3To: Vector3 = _flat(pckWay[intCorner])
	fltLeft = vc3To.length() + NavTiles.length_of(pckWay.slice(intCorner))
	if fltLeft < FLT_THERE:
		bolGoing = false
		intStuck = 0
		fltNoGain = 0.0
		vc3GainFrom = Vector3.INF
		return
	vc3Move = vc3To.normalized() * clampf(fltLeft / 1.2, 0.35, 1.0)
	bolRun = not bolStrolls and fltLeft > (2.0 if bolHurry else FLT_RUN_FROM)
	if fltSide != 0.0: # It was stuck: try going round whatever it is.
		vc3Move = vc3Move.rotated(Vector3.UP, fltSide)
	_watch_gain(fltDelta)


func _flat(vc3At: Vector3) -> Vector3:
	return Vector3(vc3At.x - global_position.x, 0.0, vc3At.z - global_position.z)


func _find_way() -> void:
	fltWayAge = 0.0
	vc3WayTo = vc3Goal
	pckWay = nodNav.path_on(global_position, vc3Goal, pckWay, intCorner)
	intCorner = mini(1, pckWay.size() - 1) # The first is where it stands.


## Not getting anywhere: a jump, then to one side and the other, each for a moment.
func _watch_gain(fltDelta: float) -> void:
	if global_position.distance_to(vc3GainFrom) > FLT_GAIN:
		vc3GainFrom = global_position
		fltSide = 0.0
		fltNoGain = 0.0
		return
	if bolHoldsForCar:
		return
	fltNoGain += fltDelta * fltLegs # In a snare it takes longer, and is not stuck.
	if fltNoGain < FLT_STUCK:
		return
	fltNoGain = 0.0
	intStuck += 1
	bolJump = true
	fltSide = [0.0, 0.9, -0.9][intStuck % 3]
	fltWayAge = INF


## Away from whoever is too close.
func _keep_apart() -> Vector3:
	var vc3Out: Vector3 = Vector3.ZERO
	for vc3Other: Vector3 in nodFight.spots(self):
		var vc3Off: Vector3 = -_flat(vc3Other)
		var fltFar: float = vc3Off.length()
		if fltFar < FLT_ROOM and absf(vc3Other.y - global_position.y) < 1.5:
			vc3Out += (vc3Off / fltFar if fltFar > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, float(get_index()))) * (1.0 - fltFar / FLT_ROOM) * 0.8
	return vc3Out


## Waits at the edge for a car that is coming, and gets out of the way if it is in front of one.
func _mind_cars(fltDelta: float) -> void:
	bolHoldsForCar = false
	if nodNav.is_in_place(global_position):
		return
	var vc3Way: Vector3 = nodFight.car_way(global_position, FLT_CAR_FLEE)
	if vc3Way != Vector3.ZERO:
		vc3Move = vc3Way
		bolRun = true
		return
	if vc3Move.length() < 0.1:
		return
	var vc3Ahead: Vector3 = vc3Move.normalized()
	var fltGap: float = FLT_CAR_GAP if fltHeld < FLT_PATIENCE else FLT_CAR_SMALL_GAP
	if nodFight.car_way(global_position + vc3Ahead * 1.2, fltGap) != Vector3.ZERO or nodFight.car_way(global_position + vc3Ahead * 2.4, fltGap) != Vector3.ZERO:
		vc3Move = Vector3.ZERO
		bolHoldsForCar = true
		fltHeld += fltDelta
	else:
		fltHeld = maxf(fltHeld - fltDelta, 0.0)
