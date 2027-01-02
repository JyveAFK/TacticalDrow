class_name TowerMission
extends Node3D
## One mission in the Tower: round the roof on the gunship (GunshipRide), clear the roof, fight your way down floor by floor, take what is in the vault, which unlocks the lift; up again, and out
## on the gunship. In the raid you have to find your way down (RaidExplore), and guards on floors that are not there sleep until those are again. Or the quiet way in: an empty roof, and guards who don't know you are there (QuietWay). Puts the guards on each floor as you get near it, says what to do next, and decides when it is won or lost.

signal ended(bolWon: bool)

enum Stage { WAITING, ARRIVING, DOWN, LIFT, RIDING, TOP, LEAVING, WON, LOST }

## Guards don't start nearer to where you come in than this, metres.
const FLT_NEAR: float = 9.0
const FLT_NEAR_QUIET: float = 12.0
const FLT_GOAL_NEAR: float = 2.2
## More of them come up to the roof this long after you are off, seconds.
const FLT_LATE_AFTER: float = 5.0
## The guards on the roof know you are coming when the gunship is this near, metres.
const FLT_HEARD: float = 75.0
## The guards who come after you once you have it, seconds later.
const FLT_CHASE_AFTER: float = 1.5
## Won: the gunship flies on while the picture fades to black for this long, seconds.
const FLT_FADES: float = 4.5
## Whoever gets outside by this much, or has been falling for this long and this deep, is put back where they last stood: metres, seconds, metres.
const FLT_OUTSIDE: float = 0.6
const FLT_FALLS_LONG: float = 0.8
const FLT_FALLS_DEEP: float = 5.0
const FLT_NOTE: float = 4.0
## The second of two veterans stands this near the first, metres, if that can be had in so many tries.
const FLT_BESIDE: float = 3.0
const INT_BESIDE: int = 12
## Indoors you see guards on other floors only with you this near the stairs, or with them this near, metres. Looked at this often, seconds.
const FLT_SEES_STAIRS: float = 16.0
const FLT_ON_STAIRS: float = 8.0
const FLT_SEEN_EVERY: float = 0.1

var resSettings: TowerMissionSettings
var nodTower: Tower
var nodPlayer: DrowPlayer
var nodSquad: Squad
var nodFight: Fight
var nodNav: NavTiles
var nodRide: GunshipRide
## The quiet way in, or null: you storm the roof.
var nodQuiet: QuietWay
## The raid's map, key cards and finds, or null: another building.
var nodExplore: RaidExplore
## The boss on the lowest floor, or null: the data is there.
var nodBoss: BossFight
## What the guards do in the dark, and the goggles.
var nodBlackout: Blackout
## What the Suppressors among them put down.
var nodHolds: GuardHolds
var enmStage: Stage = Stage.WAITING
## The guards by floor. Freed ones are taken out.
var dicGuards: Dictionary[int, Array] = {}
## The floor you are on, the lowest you have been on, and the lowest that has its guards.
var intHere: int = 0
var intLowest: int = 0
var intFilled: int = -1
## How far you are with the computer, or with leaving: 0 to 1.
var fltDone: float = 0.0
var fltDownFor: float = 0.0
var fltSince: float = 0.0
var bolChased: bool = false
var bolWarned: bool = false
var bolLate: bool = false
var intKilled: int = 0
## The button you could hold now, or null, and whether you do.
var nodButton: HoldButton
var bolHolds: bool = false
## The screens you use: the cameras' switches by floor, and the data's.
var dicSwitches: Dictionary[int, UseScreen] = {}
var nodVault: UseScreen
## For the end: what comes of it, if anything, and what firing does then.
var strAfter: String = ""
## And what you bring home from it (Growth).
var strGains: String = ""
var strAgain: String = "Fire to go again"
## Something to tell you, for a moment.
var strNote: String = ""
var bolToldPlates: bool = false
var fltNote: float = 0.0
var fltSeenWait: float = 0.0
## The last good place each of you stood at, in the Tower, and for how long they have had nothing under their feet, seconds.
var dicStood: Dictionary[WalkController, Vector3] = {}
var dicAloft: Dictionary[WalkController, float] = {}
var nodAlarm: AudioStreamPlayer
var nodDone: AudioStreamPlayer


func setup(resNewSettings: TowerMissionSettings, nodNewTower: Tower, nodNewPlayer: DrowPlayer, nodNewSquad: Squad, nodNewFight: Fight, nodNewNav: NavTiles) -> void:
	resSettings = resNewSettings
	nodTower = nodNewTower
	nodPlayer = nodNewPlayer
	nodSquad = nodNewSquad
	nodFight = nodNewFight
	nodNav = nodNewNav
	nodTower.nodLift.cbRiders = _riders
	nodTower.nodLift.left.connect(_on_lift_left)
	nodTower.nodLift.arrived.connect(_on_lift_arrived)
	for intLevel: int in nodTower.dicLifts:
		var nodDown: TowerLift = nodTower.dicLifts[intLevel]
		nodDown.cbRiders = _riders_from.bind(intLevel)
		nodDown.left.connect(_bar_dreams.bind(true))
		nodDown.stayed.connect(_bar_dreams.bind(false))
		nodDown.arrived.connect(_on_down_arrived.bind(nodDown))
	nodTower.nodDoors.cbWho = nodFight.spots.bind(null)
	nodFight.cbBarred = nodTower.is_in_lift
	nodRide = GunshipRide.new()
	nodRide.name = "GunshipRide"
	add_child(nodRide)
	nodRide.setup(nodTower, nodPlayer, nodSquad)
	nodRide.bolLocked = resSettings.bolAutopilotOnly
	nodRide.set_down.connect(_on_set_down)
	nodRide.lost.connect(_end.bind(false))
	nodRide.picked_up.connect(_on_picked_up)
	nodPlayer.nodRifle.landed.connect(_on_landed)
	if nodFight.nodGrenades != null:
		nodFight.nodGrenades.cbWash = nodRide.wash_at
	nodAlarm = _sound("res://drow/sound/alarm.wav", -14.0)
	nodDone = _sound("res://drow/sound/done.wav", -4.0)
	nodHolds = GuardHolds.new()
	add_child(nodHolds)
	nodHolds.setup(self)
	nodBlackout = Blackout.new()
	add_child(nodBlackout)
	nodBlackout.setup(self)
	if nodTower.objPlan.bolQuiet:
		nodQuiet = QuietWay.new()
		add_child(nodQuiet)
		nodQuiet.setup(self)
	nodSquad.bolSneaks = nodQuiet != null
	_make_screens()
	if resSettings.fltLampsOut > 0.0:
		nodTower.nodLights.wreck(resSettings.fltLampsOut)
	if nodTower.nodFloors != null:
		nodExplore = RaidExplore.new()
		add_child(nodExplore)
		nodExplore.setup(self)
		nodTower.nodFloors.cbTeam = _riders
		nodTower.nodFloors.made.connect(_rest.bind(false))
		nodTower.nodFloors.dropped.connect(_rest.bind(true))
		if resSettings.resBoss != null:
			nodBoss = BossFight.new()
			add_child(nodBoss)
			nodBoss.setup(self)


## What you use here, each with a screen that says so. Without cameras their switch is off from the start.
func _make_screens() -> void:
	for intLevel: int in range(nodTower.objPlan.arrLevels.size()):
		for objDisplay: TowerPlan.Display in nodTower.objPlan.arrLevels[intLevel].arrDisplays:
			var nodScreen: UseScreen = UseScreen.new()
			nodTower.add_child(nodScreen) # So it moves with the floating origin.
			nodScreen.setup(objDisplay, Tower.ARR_RENDER_LAYERS[intLevel % 2])
			nodScreen.visible = nodTower.is_floor_ready(intLevel)
			if TowerPlan.ARR_GOALS.has(objDisplay.enmWhat):
				if intLevel == nodTower.objPlan.last():
					nodVault = nodScreen
					nodScreen.wake()
				elif intLevel < nodTower.objPlan.last(): # An earlier job's.
					nodScreen.spend()
			else:
				dicSwitches[intLevel] = nodScreen
				if nodQuiet != null and not nodTower.objPlan.arrLevels[intLevel].arrEyes.is_empty():
					if resSettings.bolCamerasOut:
						nodScreen.spend()
					else:
						nodScreen.wake()
			if nodTower.nodFloors != null: # Its floors come and go.
				nodTower.nodFloors.made.connect(func(intMade: int) -> void: nodScreen.visible = nodScreen.visible or intMade == intLevel)
				nodTower.nodFloors.dropped.connect(func(intGone: int) -> void: nodScreen.visible = nodScreen.visible and intGone != intLevel)


## The first time body armour stops you: what to do about it.
func _on_landed(objHit: ShotHit) -> void:
	if objHit.enmResult == ShotHit.Result.PLATES and not bolToldPlates and not (nodBoss != null and nodBoss.tell_plates(objHit)):
		bolToldPlates = true
		note("Body armour: aim for the head, or crack it with a grenade or a heavy gun")


func note(strNew: String) -> void:
	strNote = strNew
	fltNote = FLT_NOTE


func _sound(strPath: String, fltLoud: float) -> AudioStreamPlayer:
	var nodOut: AudioStreamPlayer = AudioStreamPlayer.new()
	nodOut.stream = load(strPath) as AudioStream
	nodOut.bus = &"Effects"
	nodOut.volume_db = fltLoud
	add_child(nodOut)
	return nodOut


func shift(vc3Offset: Vector3) -> void:
	for intLevel: int in dicGuards:
		for nodGuard: CorpGuard in dicGuards[intLevel]:
			nodGuard.shift(vc3Offset)
	nodHolds.shift(vc3Offset)
	nodRide.shift(vc3Offset)


## From the start. The lift is a new one each time (DrowWorld makes the Tower again).
func begin() -> void:
	clear()
	BossSpoils.hand_out(nodPlayer.nodRifle, nodFight.nodGrenades)
	if nodBoss != null and nodBoss.starts_near():
		_begin_low()
		return
	enmStage = Stage.ARRIVING
	nodSquad.nodDream.bolBarred = false
	_fill(0)
	nodRide.bring()


## On the floor above the boss: all that is over it is behind you.
func _begin_low() -> void:
	enmStage = Stage.DOWN
	nodSquad.nodDream.bolBarred = false
	intHere = resSettings.intFloors - 1
	intLowest = intHere
	intFilled = intHere
	bolLate = true
	nodBoss.begin_near()


## Where you are put first.
func start_spot() -> Vector3:
	return nodBoss.start_spot() if nodBoss != null and nodBoss.starts_near() else nodTower.pad().origin


func clear() -> void:
	nodRide.clear()
	if nodExplore != null:
		nodExplore.clear()
	for intLevel: int in dicGuards:
		for nodGuard: CorpGuard in dicGuards[intLevel]:
			nodGuard.queue_free()
	dicGuards.clear()
	nodHolds.clear()
	nodFight.forget_all()
	nodSquad.nodBoards = null
	nodButton = null
	bolHolds = false
	enmStage = Stage.WAITING
	intHere = 0
	intLowest = 0
	intFilled = -1
	intKilled = 0
	fltDone = 0.0
	fltDownFor = 0.0
	fltSince = 0.0
	fltNote = 0.0
	dicStood.clear()
	dicAloft.clear()
	bolChased = false
	bolWarned = false
	bolLate = false


func is_over() -> bool:
	return enmStage == Stage.WON or enmStage == Stage.LOST


## How dark the picture is after you have won: 0 to 1.
func dark() -> float:
	return clampf(fltSince / FLT_FADES, 0.0, 1.0) if enmStage == Stage.WON else 0.0


# ---------------------------------------------------------------- guards

func _fill(intLevel: int) -> void:
	intFilled = maxi(intFilled, intLevel)
	if nodBoss != null and intLevel == nodBoss.level():
		nodBoss.fill()
		return
	var intMany: int = resSettings.guards_on(intLevel)
	# On the roof you land in the middle of the pad; on the others you come down the stairs.
	var vc3Way: Vector3 = nodTower.pad().origin if intLevel == 0 else nodTower.stairs_foot(intLevel - 1)
	for nodGuard: CorpGuard in _put(intLevel, intMany, vc3Way, FLT_NEAR if nodQuiet == null else FLT_NEAR_QUIET, 100.0):
		if nodQuiet != null:
			nodQuiet.mind(nodGuard)


## Puts guards on a floor, between fltLeast and fltMost from vc3From. Returns them.
func _put(intLevel: int, intMany: int, vc3From: Vector3, fltLeast: float, fltMost: float) -> Array[CorpGuard]:
	var arrOut: Array[CorpGuard] = []
	var arrAt: Array[Vector3] = []
	var arrKinds: Array[CorpGuard.Kind] = resSettings.kinds_for(intMany)
	var arrWear: Array[bool] = resSettings.armoured_of(intMany)
	var intTries: int = 0
	var intLast: int = 0
	while arrOut.size() < intMany and intTries < intMany * 30:
		intTries += 1
		var enmKind: CorpGuard.Kind = arrKinds[arrOut.size()]
		# The second of two veterans stands beside the first, or if there is no room, where there is.
		var nodFirst: CorpGuard = arrOut[-1] if enmKind == CorpGuard.Kind.VETERAN and not arrOut.is_empty() and arrOut[-1].nodPartner == null else null
		var bolBeside: bool = nodFirst != null and intTries < intLast + INT_BESIDE
		var vc3At: Vector3 = nodTower.random_spot(intLevel) if fltMost > 50.0 else nodTower.random_spot(intLevel, vc3From, fltMost)
		if bolBeside:
			vc3At = nodTower.random_spot(intLevel, arrAt[-1], FLT_BESIDE)
		if vc3At == Vector3.INF or vc3At.distance_to(vc3From) < fltLeast or vc3At.distance_to(vc3From) > fltMost:
			continue
		var bolFree: bool = true
		for vc3Other: Vector3 in arrAt:
			bolFree = bolFree and vc3Other.distance_to(vc3At) > (2.5 if fltMost > 50.0 and not bolBeside else 1.1)
		if not bolFree or (bolBeside and nodNav.walk(arrAt[-1], vc3At, FLT_BESIDE * 1.5) == INF):
			continue
		intLast = intTries
		arrAt.append(vc3At)
		var nodGuard: CorpGuard = GuardSuppressor.make(enmKind)
		nodGuard.setup_guard(nodTower, intLevel, nodFight, nodNav, enmKind)
		if arrWear[arrOut.size()]:
			nodGuard.wear_plates(load(CorpGuard.STR_PLATES) as PlateSettings)
		if nodFirst != null:
			nodFirst.pair_with(nodGuard)
		add_child(nodGuard)
		nodGuard.put_at(vc3At, randf() * TAU)
		nodGuard.nodBody.downed.connect(func(_objHit: ShotHit) -> void: intKilled += 1)
		if not dicGuards.has(intLevel):
			dicGuards[intLevel] = []
		dicGuards[intLevel].append(nodGuard)
		arrOut.append(nodGuard)
	if intLevel > 0:
		nodBlackout.outfit(arrOut)
	return arrOut


## How many are still up on a floor.
func left_on(intLevel: int) -> int:
	var intOut: int = 0
	for nodGuard: CorpGuard in dicGuards.get(intLevel, []):
		if not nodGuard.nodBody.bolDown:
			intOut += 1
	return intOut


## Everybody on a floor of the raid that goes, standing or fallen, stays as they are until it is back.
func _rest(intLevel: int, bolRests: bool) -> void:
	for nodGuard: CorpGuard in dicGuards.get(intLevel, []):
		if nodGuard.bolRaised:
			continue
		nodGuard.process_mode = Node.PROCESS_MODE_DISABLED if bolRests else Node.PROCESS_MODE_INHERIT
		nodGuard.visible = not bolRests
		nodGuard.nodBody.bolAbsent = bolRests


## Takes away the guards of floors you won't see again.
func _forget_above(intLevel: int) -> void:
	if nodExplore != null:
		return
	for intOther: int in dicGuards.keys():
		if intOther < intLevel - 1:
			for nodGuard: CorpGuard in dicGuards[intOther]:
				nodGuard.queue_free()
			dicGuards.erase(intOther)


# ---------------------------------------------------------------- each tick

func _process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)
	fltSeenWait -= fltDelta
	if fltSeenWait <= 0.0:
		fltSeenWait = FLT_SEEN_EVERY
		_show_guards()


## Guards on other floors than yours are not drawn where you couldn't see them anyway: nothing else leaves out what is behind floors and walls. Only their figures (Fighter.nodPerson) are
## hidden; they go on as ever.
func _show_guards() -> void:
	if not nodTower.is_inside_tree() or not nodTower.nodCamera.is_inside_tree(): # Starting over: the Tower goes at once, this a moment later.
		return
	var vc3Eye: Vector3 = nodTower.nodCamera.global_position
	var intEye: int = nodTower.level_of(vc3Eye)
	nodRide.show_shadow(intEye <= 0)
	var bolAll: bool = intEye <= 0 or _is_by_stairs(vc3Eye, intEye, FLT_SEES_STAIRS)
	for intLevel: int in dicGuards:
		for nodGuard: CorpGuard in dicGuards[intLevel]:
			if nodGuard.nodPerson == null:
				continue
			var vc3At: Vector3 = nodGuard.global_position
			nodGuard.nodPerson.visible = bolAll or nodTower.level_of(vc3At) in [-1, intEye] or _is_by_stairs(vc3At, intEye, FLT_ON_STAIRS)


## Whether a spot is this near the stairs up or down from a floor.
func _is_by_stairs(vc3At: Vector3, intLevel: int, fltNear: float) -> bool:
	for intFrom: int in range(maxi(intLevel - 1, 0), mini(intLevel + 1, nodTower.objPlan.intFloors)):
		if minf(vc3At.distance_to(nodTower.stairs_top(intFrom)), vc3At.distance_to(nodTower.stairs_foot(intFrom))) < fltNear:
			return true
	return false


func _physics_process(fltDelta: float) -> void:
	if enmStage == Stage.WAITING or is_over():
		nodButton = null
		if enmStage == Stage.WON:
			fltSince += fltDelta
			nodRide.go_dark(dark())
		return
	if not nodPlayer.is_afoot():
		dicStood.erase(nodPlayer.nodWalker) # Flying over the city: where you come down is where you want to be.
		return
	fltSince += fltDelta
	nodRide.bolRoofClear = left_on(0) == 0
	if enmStage == Stage.ARRIVING:
		_warn_roof()
		return
	if enmStage == Stage.LEAVING:
		if nodBoss != null:
			nodBoss.ask()
		if fltSince > resSettings.fltLeaves and (nodBoss == null or not nodBoss.bolChoosing):
			_end(true)
		return
	_watch_you(fltDelta)
	if is_over():
		return
	_mind_falls(fltDelta)
	var intNow: int = nodTower.level_of(nodPlayer.nodWalker.global_position)
	if intNow >= 0:
		intHere = intNow
	_use_buttons(fltDelta)
	_mind_lifts()
	if nodQuiet != null and enmStage in [Stage.DOWN, Stage.LIFT]:
		nodQuiet.tick(fltDelta)
	if nodExplore != null and enmStage in [Stage.DOWN, Stage.LIFT]:
		nodExplore.tick(fltDelta)
	if nodBoss != null and enmStage in [Stage.DOWN, Stage.LIFT]:
		nodBoss.tick(fltDelta)
	match enmStage:
		Stage.DOWN:
			if intHere == 0 and Input.is_action_just_pressed("drow_call"):
				nodRide.call_or_send()
			if nodQuiet == null:
				_send_late()
			nodPlayer.bolRooted = nodQuiet != null and nodQuiet.bolShuts
			_go_down(fltDelta)
		Stage.LIFT:
			nodPlayer.bolRooted = nodQuiet != null and nodQuiet.bolShuts
			# Nobody comes if nobody knows.
			if nodQuiet == null or nodQuiet.bolAlarm:
				if not bolChased and fltSince > FLT_CHASE_AFTER:
					bolChased = true
					_chase()
				_ring_alarm()
		Stage.RIDING:
			if nodTower.nodLift.enmPhase == TowerLift.Phase.OPEN: # You slipped out again.
				enmStage = Stage.LIFT
				nodSquad.nodDream.bolBarred = false
		Stage.TOP:
			if is_expected():
				_ring_alarm()


## Nobody is lost by falling out of the building, whatever hole there may be: they are back where they last stood in it.
func _mind_falls(fltDelta: float) -> void:
	if nodSquad.bolSeated: # In the gunship.
		dicStood.clear()
		return
	for nodWho: WalkController in _riders():
		if (nodWho == nodPlayer.nodWalker and (nodPlayer.bolSeated or nodPlayer.bolBetween)) or (nodWho is TeamMate and (nodWho as TeamMate).bolLeftBehind):
			dicStood.erase(nodWho)
			continue
		var vc3Here: Vector3 = nodTower.to_local(nodWho.global_position)
		var vc2Half: Vector2 = nodTower.objPlan.size_of(nodTower.objPlan.level_at(vc3Here.y)) * 0.5
		var fltOut: float = maxf(absf(vc3Here.x) - vc2Half.x, absf(vc3Here.z) - vc2Half.y)
		if nodWho.is_on_floor():
			dicAloft[nodWho] = 0.0
			if fltOut < -TowerPlan.FLT_WALL:
				dicStood[nodWho] = vc3Here
				continue
		else:
			dicAloft[nodWho] = dicAloft.get(nodWho, 0.0) + fltDelta
		if not dicStood.has(nodWho):
			continue
		if fltOut > FLT_OUTSIDE or (dicAloft[nodWho] > FLT_FALLS_LONG and vc3Here.y < dicStood[nodWho].y - FLT_FALLS_DEEP):
			_put_back(nodWho)


func _put_back(nodWho: WalkController) -> void:
	dicAloft[nodWho] = 0.0
	var vc3Back: Vector3 = nodTower.to_global(dicStood[nodWho])
	push_warning("[TowerMission] Somebody fell out of the building near %s, floor %d" % [dicStood[nodWho].snappedf(0.1), nodTower.objPlan.level_at(dicStood[nodWho].y)])
	if nodWho is Bot:
		(nodWho as Bot).put_at(vc3Back, nodWho.fltHeading)
		return
	nodWho.teleport(Transform3D(Basis(Vector3.UP, nodWho.fltHeading), vc3Back))
	note("You fell: back to where you last stood")


## Holding the use key at a button (HoldButton), pressed while it was in reach: one that was for something else doesn't count. A guard to be taken down comes first.
func _use_buttons(fltDelta: float) -> void:
	var nodWas: HoldButton = nodButton
	nodButton = HoldButton.nearest(nodPlayer) if nodQuiet == null or nodQuiet.in_reach() == null else null
	if nodWas != nodButton:
		bolHolds = false
		if is_instance_valid(nodWas):
			nodWas.let_go()
	if nodButton == null:
		return
	if Input.is_action_just_pressed("move_use"):
		bolHolds = true
	if not Input.is_action_pressed("move_use"):
		bolHolds = false
		nodButton.let_go()
	if bolHolds and nodButton.hold(fltDelta):
		bolHolds = false # Once for each time you press it.


## Whether they wait for you on the roof: always, but when you got in and out without an alarm.
func is_expected() -> bool:
	return nodQuiet == null or nodQuiet.intAlarms > 0


## They hear it coming, and look up.
func _warn_roof() -> void:
	if bolWarned or nodRide.nodShip == null or nodRide.nodShip.global_position.distance_to(nodTower.pad().origin) > FLT_HEARD:
		return
	bolWarned = true
	for nodGuard: CorpGuard in dicGuards.get(0, []):
		nodGuard.alarm()


func _on_set_down() -> void:
	enmStage = Stage.DOWN
	fltSince = 0.0


## They heard you land: more come up.
func _send_late() -> void:
	if bolLate or fltSince < FLT_LATE_AFTER or intHere != 0:
		return
	bolLate = true
	for nodGuard: CorpGuard in _put(0, resSettings.intLate, nodTower.stairs_top(0), 0.0, 8.0):
		_send(nodGuard)


## Home, or up again for another round if you haven't got it yet.
func _on_picked_up() -> void:
	if enmStage != Stage.TOP:
		enmStage = Stage.ARRIVING
		return
	enmStage = Stage.LEAVING
	fltSince = 0.0
	nodAlarm.stop()


func _go_down(fltDelta: float) -> void:
	if intHere > intLowest:
		intLowest = intHere
		_forget_above(intLowest)
	if intLowest + 1 > intFilled and intFilled < nodTower.objPlan.last() and nodTower.is_floor_ready(intFilled + 1):
		_fill(intFilled + 1)
	if intHere != nodTower.objPlan.last():
		return
	var bolAt: bool = is_at_goal() and nodPlayer.can_shoot() and Input.is_action_pressed("move_use")
	nodPlayer.bolRooted = nodPlayer.bolRooted or bolAt
	fltDone = clampf(fltDone + (fltDelta / resSettings.fltTakes if bolAt else -fltDelta), 0.0, 1.0)
	if nodVault != null:
		nodVault.work(fltDone)
	if fltDone < 1.0:
		return
	nodPlayer.bolRooted = false
	fltDone = 0.0
	fltSince = 0.0
	enmStage = Stage.LIFT
	nodDone.play()
	if nodVault != null:
		nodVault.done()
	if resSettings.bolCutsLights:
		nodTower.cut_lights(intHere)
	nodTower.nodLift.unlock()
	if nodTower.nodFloors != null:
		nodTower.nodFloors.arrAlso = [0, 1]


func is_at_goal() -> bool:
	return enmStage == Stage.DOWN and (nodBoss == null or nodBoss.is_beaten()) and nodPlayer.nodWalker.global_position.distance_to(nodTower.goal()) < FLT_GOAL_NEAR


## You are down: somebody has to get you up before it is too late.
func _watch_you(fltDelta: float) -> void:
	if not nodPlayer.nodBody.bolDown:
		fltDownFor = 0.0
		return
	fltDownFor += fltDelta
	if fltDownFor > (resSettings.fltBleeds if nodSquad.standing() > 0 else 2.0):
		_end(false)


func _chase() -> void:
	for nodGuard: CorpGuard in _put(nodTower.objPlan.last(), resSettings.intChase, nodTower.stairs_foot(nodTower.objPlan.last() - 1), 0.0, 8.0):
		_send(nodGuard)


func _send(nodGuard: CorpGuard) -> void:
	nodGuard.bolHunts = true
	nodGuard.alarm()
	nodFight.report(HitBody.Party.GUARDS, nodPlayer.nodBody, nodPlayer.nodWalker.global_position)


func _ring_alarm() -> void:
	if not nodAlarm.playing:
		nodAlarm.play()


# ---------------------------------------------------------------- the lift

func _riders() -> Array[WalkController]:
	var arrOut: Array[WalkController] = []
	if nodPlayer.is_afoot():
		arrOut.append(nodPlayer.nodWalker)
		for nodMate: TeamMate in nodSquad.arrMates:
			arrOut.append(nodMate)
	return arrOut


## Of a lift part of the way down: only while you are on its floor.
func _riders_from(intLevel: int) -> Array[WalkController]:
	var arrOut: Array[WalkController] = []
	if intHere == intLevel and enmStage == Stage.DOWN:
		arrOut = _riders()
	return arrOut


## The lift you are at, if any: the team gets in with you.
func _mind_lifts() -> void:
	var nodNow: TowerLift = lift_here()
	nodSquad.nodBoards = nodNow
	if nodNow != null and nodNow.is_called() and not nodSquad.is_with_you():
		nodSquad.order(nodSquad.enmBefore)


## The one that is taking you and the team in, or on its way with you, or null.
func lift_here() -> TowerLift:
	if nodTower.nodLift.is_boarding():
		return nodTower.nodLift
	for intLevel: int in nodTower.dicLifts:
		if nodTower.dicLifts[intLevel].is_boarding():
			return nodTower.dicLifts[intLevel]
	return null


## In the lift, what it waits for; or nothing.
func lift_text() -> String:
	var nodNow: TowerLift = lift_here()
	if nodNow == null:
		return ""
	if nodNow.enmPhase == TowerLift.Phase.OPEN:
		return "The button is beside the doors"
	if nodNow.enmPhase != TowerLift.Phase.WAITING:
		return ""
	var arrNames: PackedStringArray = PackedStringArray()
	for nodWho: WalkController in nodNow.arrMissing:
		arrNames.append(nodSquad.nodDream.name_of(nodWho as TeamMate))
	return "Waiting for %s" % " and ".join(arrNames) if not arrNames.is_empty() else "Get in"


func _bar_dreams(bolBarred: bool) -> void:
	nodSquad.nodDream.bolBarred = bolBarred


func _on_down_arrived(nodBy: TowerLift) -> void:
	_bar_dreams(false)
	_get_out(nodBy)


## Out of the lift, each from where they stand in it. Whoever it left behind comes after you.
func _get_out(nodBy: TowerLift) -> void:
	nodSquad.nodBoards = null
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.forget_goal()
		nodMate.drop_cover()
		if not nodBy.arrAboard.has(nodMate):
			nodSquad.leave_behind(nodMate)


func _on_lift_left() -> void:
	enmStage = Stage.RIDING
	nodSquad.nodDream.bolBarred = true # Whoever you jumped into may be outside, and the lift would wait for you again.


func _on_lift_arrived() -> void:
	enmStage = Stage.TOP
	nodSquad.nodDream.bolBarred = false
	fltDone = 0.0
	intHere = 0
	nodRide.fetch()
	nodFight.forget_all()
	nodSquad.order(nodSquad.enmBefore)
	_get_out(nodTower.nodLift)
	for nodMate: TeamMate in nodSquad.arrMates:
		if not nodMate.bolLeftBehind:
			nodMate.nodBody.get_up(0.7)
	for intLevel: int in dicGuards:
		for nodGuard: CorpGuard in dicGuards[intLevel]:
			nodGuard.queue_free()
	dicGuards.clear()
	if not is_expected():
		return
	for nodGuard: CorpGuard in _put(0, resSettings.intTopGuards, nodTower.nodLift.way_out(), 11.0, 100.0):
		_send(nodGuard)


func _end(bolWon: bool) -> void:
	if bolWon:
		BossFight.bolReached = false
	enmStage = Stage.WON if bolWon else Stage.LOST
	fltSince = 0.0
	nodAlarm.stop()
	nodSquad.nodDream.bolBarred = true
	nodPlayer.bolRooted = not bolWon
	ended.emit(bolWon)


# ---------------------------------------------------------------- what to do next

## In a few words, for the top of the screen.
func task() -> String:
	var intLeft: int = left_on(intHere)
	var strGuards: String = "1 guard left" if intLeft == 1 else "%d guards left" % intLeft
	if nodQuiet != null and enmStage == Stage.DOWN and not (nodBoss != null and intHere == nodBoss.level()):
		return _quiet_task(intLeft)
	match enmStage:
		Stage.ARRIVING:
			if left_on(0) == 0:
				return "The roof is clear: land" if nodQuiet == null else "Nobody on the roof: set down"
			return "Clear the roof   ·   %s" % strGuards
		Stage.DOWN:
			if nodBoss != null and intHere == nodBoss.level():
				return nodBoss.task()
			var strFloor: String = "Roof" if intHere == 0 else _floor_name()
			if nodExplore != null and intHere > 0:
				return "%s   ·   %s   ·   %s" % [strFloor, "clear" if intLeft == 0 else strGuards, nodExplore.quest()]
			if intHere == nodTower.objPlan.last():
				return "%s   ·   %s" % [strFloor, resSettings.take() if intLeft == 0 else "%s, then %s" % [strGuards, resSettings.take()]]
			if resSettings.bolWide: # Too big to look for the last of them.
				return "%s   ·   %s   ·   %s" % [strFloor, "clear" if intLeft == 0 else strGuards, _way_name()]
			return "%s   ·   %s" % [strFloor, "clear, go down the stairs" if intLeft == 0 else strGuards]
		Stage.LIFT:
			return "%s. Get to the lift" % resSettings.strHave
		Stage.RIDING:
			return "Going up"
		Stage.TOP:
			return "Get aboard" if nodRide.is_landed() else "The gunship is coming" + (". Hold the roof" if is_expected() else "")
		Stage.LEAVING:
			return "Everybody is out"
	return ""


func _floor_name() -> String:
	return "Floor %d of %d: %s" % [nodTower.storey_of(intHere), nodTower.storey_of(nodTower.objPlan.last()), nodTower.name_of(intHere).to_lower()]


func _way_name() -> String:
	var intDown: int = nodTower.storey_of(intHere + 1) - nodTower.storey_of(intHere)
	match nodTower.kind_down(intHere):
		TowerPlan.Way.LIFT:
			return "take the lift, %d floors down" % intDown
		TowerPlan.Way.LONG_STAIRS:
			return "take the long stairs, %d floors down" % intDown
	return "get to the stairs"


func _quiet_task(intLeft: int) -> String:
	if intHere == 0:
		return "Nobody knows you are here. Go down the stairs"
	var strFloor: String = _floor_name()
	var strGuards: String = "floor clear" if intLeft == 0 else ("1 guard" if intLeft == 1 else "%d guards" % intLeft)
	if nodExplore != null:
		return "%s   ·   %s   ·   %s" % [strFloor, strGuards, nodExplore.quest()]
	return "%s   ·   %s   ·   %s" % [strFloor, strGuards, resSettings.take() if intHere == nodTower.objPlan.last() else _way_name()]


## Where that is, or Vector3.INF for nowhere in particular.
func target() -> Vector3:
	match enmStage:
		Stage.ARRIVING:
			return nodTower.pad().origin + Vector3.UP * 1.0 if nodRide.is_pilot() else Vector3.INF
		Stage.DOWN:
			if nodBoss != null and intHere == nodBoss.level():
				return nodTower.goal() + Vector3.UP * 0.6 if nodBoss.is_beaten() else Vector3.INF
			if nodExplore != null and intHere > 0:
				var vc3Next: Vector3 = nodExplore.target()
				return vc3Next + Vector3.UP * 1.2 if vc3Next != Vector3.INF else vc3Next
			if intHere == nodTower.objPlan.last():
				return nodTower.goal() + Vector3.UP * 1.2
			return nodTower.way_down(intHere) + Vector3.UP * 1.2 if left_on(intHere) == 0 or nodQuiet != null or resSettings.bolWide and intHere > 0 else Vector3.INF
		Stage.LIFT:
			return nodTower.nodLift.entrance() + Vector3.UP * 1.4
		Stage.TOP:
			return nodTower.pad().origin + Vector3.UP * 1.0
	return Vector3.INF
