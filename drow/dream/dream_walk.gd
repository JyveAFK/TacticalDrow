class_name DreamWalk
extends Node
## Dreamwalking: you leave your body for a team mate's, see through their eyes and fight as them, while your own masked body fights on as one of the team.
## Each lets you stay for a while, then pushes you out, and has to rest. A child of the Squad.
##
## How it works: you are always the DrowPlayer. Jumping swaps its place, health and magazine with the TeamMate's, who puts on the mask: that is your body
## now. So whatever minds you (the mission, the lift, the guards, the team's orders) minds whoever you are in. For the same reason, ask here for whose
## body is whose: home_body(), body_of(), name_of().
##
## If your body goes down you stay out, handed on from mate to mate, until somebody gets it up. With everybody down it is lost (TowerMission).

## You went into a mate (its number), or home (HOME). bolPushed: not by your own choice.
signal walked(intTo: int, bolPushed: bool)

const HOME: int = -1
## On the dial, before the mates by number: whoever next() says.
const INT_BEST: int = -1
## next() goes to whoever you look at this nearly, radians.
const FLT_LOOKED_AT: float = 0.35
const FLT_NOTE: float = 3.0
const COL_DREAM: Color = Color(0.68, 0.35, 1.0)

var resSettings: DreamSettings = load("res://drow/dream/dream.tres") as DreamSettings
var nodSquad: Squad
var nodPlayer: DrowPlayer
## Whom you are in: a number in Squad.arrMates, or HOME.
var intIn: int = HOME
## How rested each is, 0 to 1: how much longer you may stay.
var arrRest: Array[float] = []
## Not now: the mission is over, or the lift is on its way (TowerMission).
var bolBarred: bool = false
## Where to at the next tick, or -2.
var intWanted: int = -2
## Your view on its way: what is left of it, 1 to 0, and from how far off it comes.
var fltFlight: float = 0.0
var vc3FlownFrom: Vector3 = Vector3.ZERO
var vc2TurnedFrom: Vector2 = Vector2.ZERO
var strNote: String = ""
var fltNote: float = 0.0
var nodSound: AudioStreamPlayer
## The key for it: a tap goes wherever next() says; hold and scroll to pick one.
var nodDial: KeyDial = KeyDial.new()


func setup(nodNewSquad: Squad) -> void:
	name = "DreamWalk"
	nodSquad = nodNewSquad
	nodPlayer = nodSquad.nodPlayer
	nodSound = AudioStreamPlayer.new()
	nodSound.stream = load("res://drow/sound/dream.wav") as AudioStream
	nodSound.bus = &"Effects"
	nodSound.volume_db = -6.0
	add_child(nodSound)
	nodDial.name = "DreamDial"
	nodDial.setup(dream_list(), func() -> bool: return is_ready() and fltFlight <= 0.0)
	nodDial.chosen.connect(func(objChoice: DialList.Choice) -> void: _pick(objChoice.intWhich))
	add_child(nodDial)
	_rest_all()


## What is on the key, as the game comes.
static func dream_list() -> DialList:
	var arrAll: Array[DialList.Choice] = [DialList.Choice.new(INT_BEST, "best", "Best, or home", "Into whoever you look at, or who sees a guard, or is most rested. And back to your body.")]
	for intI: int in range(Squad.INT_MATES):
		arrAll.append(DialList.Choice.new(intI, "mate_%d" % (intI + 1), Squad.ARR_NAMES[intI], "Into %s, wherever they are." % Squad.ARR_NAMES[intI]))
	return DialList.shared("dream", "Dreamwalk", "drow_dream", arrAll)


func _rest_all() -> void:
	arrRest.resize(Squad.INT_MATES)
	arrRest.fill(1.0)


## Everybody in their own body, and rested. Before the team is taken away.
func clear() -> void:
	come_home()
	_rest_all()
	intWanted = -2
	fltNote = 0.0
	_end_flight()


# ---------------------------------------------------------------- whose body is whose

func is_out() -> bool:
	return intIn != HOME


## Your own body, whoever is in it.
func home_body() -> HitBody:
	return nodSquad.arrMates[intIn].nodBody if is_out() else nodPlayer.nodBody


## A mate's own body: the one you walk about in, if you are in it.
func body_of(intI: int) -> HitBody:
	return nodPlayer.nodBody if intI == intIn else nodSquad.arrMates[intI].nodBody


## Who somebody of the team is to you, for the screen.
func name_of(nodMate: TeamMate) -> String:
	return "your body" if is_out() and nodSquad.arrMates[intIn] == nodMate else String(nodMate.name)


## Seconds until you are pushed out of whoever you are in.
func time_left() -> float:
	return arrRest[intIn] * resSettings.fltStay if is_out() else INF


## 0 to 1 while you are about to be pushed out.
func push() -> float:
	return clampf(1.0 - time_left() / resSettings.fltWarns, 0.0, 1.0) if is_out() else 0.0


# ---------------------------------------------------------------- where to

## Whether you can leave the body you are in: out in the world with the team (all of it: nobody left behind by a lift), in no seat. Also when it is down.
func is_ready() -> bool:
	return resSettings.bolOn and not bolBarred and not nodSquad.is_any_behind() and nodSquad.bolOut and not nodSquad.bolSeated and nodPlayer.is_afoot()


func can_enter(intI: int) -> bool:
	return intI != intIn and _can_hold(intI) and arrRest[intI] >= resSettings.fltLeast


func _can_hold(intI: int) -> bool:
	var nodMate: TeamMate = nodSquad.arrMates[intI]
	return not body_of(intI).bolDown and not nodMate.bolSwimming and not nodMate.bolClimbing


## Where a tap takes you: home; or, from there, into whoever you look at, or else whoever sees a guard, or is most rested. -2: nowhere.
func next() -> int:
	if is_out():
		return HOME if not home_body().bolDown else _best(true)
	return _best(true)


func _best(bolRested: bool) -> int:
	var vc3Eye: Vector3 = nodPlayer.nodCamera.global_position
	var vc3Ahead: Vector3 = -nodPlayer.nodCamera.global_basis.z
	var intOut: int = -2
	var fltBest: float = INF
	for intI: int in range(nodSquad.arrMates.size()):
		if intI == intIn or not (can_enter(intI) if bolRested else _can_hold(intI)):
			continue
		var fltAway: float = (body_of(intI).chest() - vc3Eye).angle_to(vc3Ahead)
		var fltCost: float = fltAway if fltAway < FLT_LOOKED_AT else 10.0 - arrRest[intI] - (0.5 if nodSquad.arrMates[intI].bolSees else 0.0)
		if fltCost < fltBest:
			fltBest = fltCost
			intOut = intI
	return intOut


## From the dial: a mate by number (the one you are in: home), or the best.
func _pick(intWhich: int) -> void:
	if intWhich != INT_BEST:
		go(HOME if intWhich == intIn else intWhich)
	elif next() == -2:
		_note("Nobody can take you in now")
	else:
		go(next())


## Into a mate, or home, at the next tick, if that is possible; or says why not.
func go(intTo: int) -> void:
	if not is_ready():
		return
	if intTo == HOME:
		if is_out() and home_body().bolDown:
			_note("Your body is down: get it up first")
			return
	elif not _can_hold(intTo):
		_note("%s is down" % nodSquad.arrMates[intTo].name)
		return
	elif not can_enter(intTo):
		_note("%s has to rest first" % nodSquad.arrMates[intTo].name)
		return
	intWanted = intTo


func _note(strNew: String) -> void:
	strNote = strNew
	fltNote = FLT_NOTE


# ---------------------------------------------------------------- each tick

func _physics_process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)
	if not is_ready() or nodSquad.arrMates.is_empty():
		intWanted = -2
		return
	for intI: int in range(arrRest.size()):
		arrRest[intI] = clampf(arrRest[intI] + fltDelta * (-1.0 / resSettings.fltStay if intI == intIn else 1.0 / resSettings.fltRests), 0.0, 1.0)
	if intWanted != -2:
		_walk(intWanted, false)
		intWanted = -2
	elif is_out() and (nodPlayer.nodBody.bolDown or arrRest[intIn] <= 0.0):
		_be_pushed()


## Out of this one: home, or, while your body is down, into the next. With nowhere to go you stay.
func _be_pushed() -> void:
	var strWho: String = nodSquad.arrMates[intIn].name
	var strWhy: String = "%s went down" % strWho if nodPlayer.nodBody.bolDown else "%s pushed you out" % strWho
	if not home_body().bolDown:
		_walk(HOME, true)
		_note(strWhy)
		return
	var intTo: int = _best(false)
	if intTo == -2:
		return
	arrRest[intTo] = maxf(arrRest[intTo], resSettings.fltHandedOn)
	_walk(intTo, true)
	_note("%s, and your body is down: you are in %s" % [strWhy, nodSquad.arrMates[intTo].name])


## Home at once, whatever goes on there: when all get into the gunship.
func come_home() -> void:
	if is_out():
		_walk(HOME, true)
		_end_flight()


func _walk(intTo: int, bolPushed: bool) -> void:
	if intTo == intIn:
		return
	var vc3Eye: Vector3 = nodPlayer.nodCamera.global_position
	var vc2Look: Vector2 = Vector2(nodPlayer.fltCamYaw, nodPlayer.fltCamPitch) + nodPlayer.vc2LookOff
	# By way of home: only ever two bodies are swapped, yours and one other.
	if is_out():
		_swap(nodSquad.arrMates[intIn], false)
	if intTo != HOME:
		_swap(nodSquad.arrMates[intTo], true)
	intIn = intTo
	nodSquad.minds_new_you()
	nodPlayer.nodRifle.nodArms.set_line(Squad.ARR_LINES[intIn] if is_out() else RifleModel.COL_LINE)
	vc3FlownFrom = vc3Eye - nodPlayer.nodBody.eye()
	vc2TurnedFrom = Vector2(angle_difference(nodPlayer.fltCamYaw, vc2Look.x), vc2Look.y - nodPlayer.fltCamPitch)
	fltFlight = 1.0
	_fly()
	nodSound.pitch_scale = 0.75 if bolPushed else (0.92 if intIn == HOME else 1.0)
	nodSound.play()
	walked.emit(intIn, bolPushed)


## You and a mate change places. bolMasked: it is your body from now on, or its own again.
func _swap(nodMate: TeamMate, bolMasked: bool) -> void:
	var nodWalker: WalkController = nodPlayer.nodWalker
	var trnYou: Transform3D = Transform3D(Basis(Vector3.UP, nodPlayer.fltCamYaw), nodWalker.global_position)
	var trnMate: Transform3D = Transform3D(Basis(Vector3.UP, nodMate.fltHeading), nodMate.global_position)
	var vc3YourSpeed: Vector3 = nodWalker.velocity
	var vc3MateSpeed: Vector3 = nodMate.velocity
	# Where the mate looks, which is where you will: at whom it fights, or straight ahead.
	var vc2Look: Vector2 = Vector2(nodMate.fltHeading, 0.0)
	if nodMate.bolSees and is_instance_valid(nodMate.nodFoe):
		var vc3To: Vector3 = nodMate.nodFoe.chest() - nodMate.nodBody.eye()
		vc2Look = Vector2(atan2(-vc3To.x, -vc3To.z), atan2(vc3To.y, Vector2(vc3To.x, vc3To.z).length()))
	nodPlayer.nodBody.swap_with(nodMate.nodBody)
	nodPlayer.nodRifle.swap_with(nodMate, bolMasked)
	nodSquad.nodFight.swap(nodPlayer.nodBody, nodMate.nodBody)
	var bolYouLow: bool = nodPlayer.bolCrouch
	nodPlayer.take_body(trnMate, vc3MateSpeed, vc2Look, nodMate.bolCrouch)
	nodMate.take_body(trnYou, vc3YourSpeed, bolYouLow, bolMasked)


# ---------------------------------------------------------------- your view

func _process(fltDelta: float) -> void:
	if fltFlight <= 0.0:
		return
	fltFlight -= fltDelta / maxf(resSettings.fltFlight, 0.01)
	if fltFlight <= 0.0:
		_end_flight()
	else:
		_fly()


## The camera is still on its way: from where you were to the eyes you see through now.
func _fly() -> void:
	var fltLeft: float = 1.0 - smoothstep(0.0, 1.0, 1.0 - fltFlight)
	nodPlayer.vc3EyeOff = vc3FlownFrom * fltLeft
	nodPlayer.vc2LookOff = vc2TurnedFrom * fltLeft
	nodPlayer.bolBetween = true


func _end_flight() -> void:
	fltFlight = 0.0
	nodPlayer.vc3EyeOff = Vector3.ZERO
	nodPlayer.vc2LookOff = Vector2.ZERO
	nodPlayer.bolBetween = false
