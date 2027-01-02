class_name QuietWay
extends Node
## The quiet way in, a part of TowerMission (made only with TowerMissionSettings.bolQuiet): nobody knows you are there until you let them. The cameras and
## their switch, taking guards down from behind, and the alarm: what sets it off, who comes, when it is over. How the guards notice you is CorpGuard's.

signal rang

## What the floor knows: nothing, wonders about something, knows but hasn't told the building yet, alarm.
enum Mood { CALM, WONDERS, KNOWN, ALARM }

const FLT_SWITCH_NEAR: float = 1.3
const FLT_BLOW: float = 1000.0

var resQuiet: QuietSettings = load("res://drow/quiet/quiet.tres") as QuietSettings
var nodMission: TowerMission
var nodTower: Tower
var nodPlayer: DrowPlayer
var arrCameras: Array[SecurityCamera] = []
var bolAlarm: bool = false
## Seconds since anybody on your floor last knew of you.
var fltCalm: float = 0.0
## How far you are with the switch, 0 to 1, and whether you hold it now.
var fltShut: float = 0.0
var bolShuts: bool = false
## The floors where more have come up already.
var arrCame: Array[int] = []
## For the end: how often the alarm went, whether anybody ever knew of you, and how many you took down from behind.
var intAlarms: int = 0
var bolKnown: bool = false
var intTaken: int = 0
var nodWonder: AudioStreamPlayer
var nodLearn: AudioStreamPlayer


func setup(nodNewMission: TowerMission) -> void:
	name = "QuietWay"
	nodMission = nodNewMission
	nodTower = nodMission.nodTower
	nodPlayer = nodMission.nodPlayer
	nodWonder = nodMission._sound("res://drow/sound/wonder.wav", -10.0)
	nodLearn = nodMission._sound("res://drow/sound/learn.wav", -6.0)
	for intLevel: int in range(nodTower.objPlan.arrLevels.size()):
		for objEye: TowerPlan.Eye in nodTower.objPlan.arrLevels[intLevel].arrEyes:
			var nodCamera: SecurityCamera = SecurityCamera.new()
			nodCamera.setup(objEye, intLevel, Tower.ARR_RENDER_LAYERS[intLevel % 2], resQuiet, nodMission.nodFight, nodPlayer)
			nodTower.add_child(nodCamera) # So it moves with the floating origin.
			nodCamera.spotted.connect(ring)
			arrCameras.append(nodCamera)
			if nodMission.resSettings.bolCamerasOut:
				nodCamera.turn_off()
			_show_camera(nodCamera, nodTower.is_floor_ready(intLevel))
	if nodTower.nodFloors != null: # Its floors come and go.
		nodTower.nodFloors.made.connect(_show_cameras.bind(true))
		nodTower.nodFloors.dropped.connect(_show_cameras.bind(false))


func _show_cameras(intLevel: int, bolThere: bool) -> void:
	for nodCamera: SecurityCamera in arrCameras:
		if nodCamera.intLevel == intLevel:
			_show_camera(nodCamera, bolThere)


static func _show_camera(nodCamera: SecurityCamera, bolThere: bool) -> void:
	nodCamera.visible = bolThere
	nodCamera.process_mode = Node.PROCESS_MODE_INHERIT if bolThere else Node.PROCESS_MODE_DISABLED


## A guard who doesn't know of you yet. Those the alarm brings do.
func mind(nodGuard: CorpGuard) -> void:
	nodGuard.keep_watch(resQuiet, nodPlayer)
	nodGuard.wondered.connect(nodWonder.play)
	nodGuard.learned.connect(_on_learned)


func _on_learned() -> void:
	bolKnown = true
	if not nodLearn.playing:
		nodLearn.play()


# ---------------------------------------------------------------- asking

func mood() -> Mood:
	if bolAlarm:
		return Mood.ALARM
	var enmOut: Mood = Mood.CALM
	for nodGuard: CorpGuard in _guards_here():
		if nodGuard.bolAlert:
			return Mood.KNOWN
		if nodGuard.vc3Odd != Vector3.INF:
			enmOut = Mood.WONDERS
	return enmOut


## Whether any of those who wonder saw something; or else they only heard you.
func is_glimpsed() -> bool:
	return _guards_here().any(func(nodGuard: CorpGuard) -> bool: return nodGuard.vc3Odd != Vector3.INF and nodGuard.bolSaw)


## Seconds until somebody who knows of you raises the alarm, or INF.
func time_to_alarm() -> float:
	var fltOut: float = INF
	if not bolAlarm:
		for nodGuard: CorpGuard in _guards_here():
			if nodGuard.bolAlert and nodGuard.fltKnown > 0.0:
				fltOut = minf(fltOut, maxf(resQuiet.fltRadio - nodGuard.fltKnown, 0.0))
	return fltOut


## Whether a camera on your floor is still on.
func is_watched() -> bool:
	for nodCamera: SecurityCamera in arrCameras:
		if nodCamera.intLevel == nodMission.intHere and nodCamera.bolOn:
			return true
	return false


## Where the switch is, if there is anything to switch off; else Vector3.INF.
func switch_now() -> Vector3:
	return nodTower.switch_at(nodMission.intHere) if is_watched() else Vector3.INF


func is_at_switch() -> bool:
	return is_watched() and nodPlayer.nodWalker.global_position.distance_to(switch_now()) < FLT_SWITCH_NEAR


## Whom you could take down from behind now, or null.
func in_reach() -> CorpGuard:
	if not nodPlayer.can_shoot() or nodPlayer.bolSeated or nodPlayer.bolBetween:
		return null
	var vc3Look: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, nodPlayer.fltCamYaw)
	for nodGuard: CorpGuard in _guards_here():
		if nodGuard.is_open_to(nodPlayer.nodWalker.global_position, vc3Look) and nodMission.nodFight.is_clear(nodPlayer.nodBody.eye(), nodGuard.nodBody.chest()):
			return nodGuard
	return null


## Everybody still up on your floor.
func _guards_here() -> Array[CorpGuard]:
	var arrOut: Array[CorpGuard] = []
	for nodGuard: CorpGuard in nodMission.dicGuards.get(nodMission.intHere, []):
		if not nodGuard.nodBody.bolDown:
			arrOut.append(nodGuard)
	return arrOut


# ---------------------------------------------------------------- each tick, from TowerMission

func tick(fltDelta: float) -> void:
	for nodCamera: SecurityCamera in arrCameras:
		nodCamera.bolWatched = nodCamera.intLevel == nodMission.intHere
	_mind_alarm(fltDelta)
	if Input.is_action_just_pressed("move_use"):
		_take_down(in_reach())
	var nodScreen: UseScreen = nodMission.dicSwitches.get(nodMission.intHere)
	if nodScreen != null and not is_watched():
		nodScreen.done() # Or they were all shot.
	bolShuts = is_at_switch() and nodPlayer.can_shoot() and Input.is_action_pressed("move_use")
	fltShut = clampf(fltShut + (fltDelta / resQuiet.fltShuts if bolShuts else -fltDelta), 0.0, 1.0)
	if nodScreen != null:
		nodScreen.work(fltShut)
	if fltShut >= 1.0:
		fltShut = 0.0
		bolShuts = false
		shut_cameras(nodMission.intHere)
		nodMission.nodDone.play()
		nodMission.note("Cameras off")


func shut_cameras(intLevel: int) -> void:
	for nodCamera: SecurityCamera in arrCameras:
		if nodCamera.intLevel == intLevel:
			nodCamera.turn_off()


## With the butt of the rifle. Nobody hears it, but they may find who lies there.
func _take_down(nodGuard: CorpGuard) -> void:
	if nodGuard == null:
		return
	intTaken += 1
	nodPlayer.nodRifle.fltShove = -0.3
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = FLT_BLOW
	objHit.bolInside = true # Under the helmet.
	objHit.vc3Way = nodPlayer.nodWalker.global_position.direction_to(nodGuard.global_position)
	nodGuard.nodBody.take_hit(objHit)
	nodMission.nodFight.nodCombat.thump(nodGuard.nodBody.global_position + Vector3.UP * 1.5)


func _mind_alarm(fltDelta: float) -> void:
	var bolAny: bool = false
	for nodGuard: CorpGuard in _guards_here():
		if not nodGuard.bolAlert:
			continue
		bolAny = true
		if not bolAlarm and nodGuard.fltKnown > resQuiet.fltRadio:
			ring()
	fltCalm = 0.0 if bolAny else fltCalm + fltDelta
	if bolAlarm and fltCalm > resQuiet.fltStops:
		bolAlarm = false
		nodMission.nodAlarm.stop()
	if bolAlarm:
		nodMission._ring_alarm()


## The whole floor comes for you, and some from the next.
func ring() -> void:
	if bolAlarm or nodMission.is_over():
		return
	bolAlarm = true
	bolKnown = true
	intAlarms += 1
	fltCalm = 0.0
	var intLevel: int = nodMission.intHere
	for nodGuard: CorpGuard in _guards_here():
		nodMission._send(nodGuard)
	if not arrCame.has(intLevel):
		arrCame.append(intLevel)
		for nodGuard: CorpGuard in nodMission._put(intLevel, resQuiet.intComes, _way_up(intLevel), 0.0, 8.0):
			mind(nodGuard) # They too calm down in the end.
			nodMission._send(nodGuard)
	rang.emit()


## The stairs they come by: whichever are further from you; in the raid the way down may still be behind a locked door.
func _way_up(intLevel: int) -> Vector3:
	var vc3You: Vector3 = nodPlayer.nodWalker.global_position
	var vc3Out: Vector3 = nodTower.stairs_top(0) if intLevel == 0 else nodTower.stairs_foot(intLevel - 1)
	var bolShut: bool = nodMission.nodExplore != null and nodMission.nodExplore.objKnown.shut_door(intLevel) != null
	if intLevel > 0 and intLevel < nodTower.objPlan.last() and not bolShut and nodTower.stairs_top(intLevel).distance_to(vc3You) > vc3Out.distance_to(vc3You):
		vc3Out = nodTower.stairs_top(intLevel)
	return vc3Out
