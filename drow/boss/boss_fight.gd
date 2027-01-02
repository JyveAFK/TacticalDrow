class_name BossFight
extends Node
## The fight on the lowest floor of a raid that has a boss (TowerMissionSettings.resBoss), a part of TowerMission: puts the Chairman, a few guards and the wall sockets there, wakes it once
## you are in the hall, says what helps, and lets you take its gear when it is down. Then you choose: your clan gets it, or you keep it (BossSpoils).
##
## Lost after you got this far, you start on the floor above it, not on the roof; so you do from the start with TowerMissionSettings.bolNearBoss.

## It wakes when you are this far from where you came in, metres, or are seen.
const FLT_WAKES_IN: float = 6.5
const FLT_NO_GUARDS: float = 13.0
const FLT_SAYS: float = 4.5
## On the floor above you start this near the stairs, metres.
const FLT_STARTS: float = 7.0

## You have been in the hall since you last began from the roof.
static var bolReached: bool = false

var nodMission: TowerMission
var nodTower: Tower
var resBoss: BossSettings
var nodChairman: Chairman
var arrSockets: Array[WallSocket] = []
## What it says now, and for how much longer, seconds.
var strSays: String = ""
var bolSohl: bool = false
var fltSays: float = 0.0
var bolToldPlates: bool = false
var bolToldVents: bool = false
var bolToldSocket: bool = false
var bolChoosing: bool = false
var enmChosen: BossSpoils.Choice = BossSpoils.Choice.NONE


func setup(nodNewMission: TowerMission) -> void:
	name = "BossFight"
	nodMission = nodNewMission
	nodTower = nodMission.nodTower
	resBoss = nodMission.resSettings.resBoss
	var intLevel: int = level()
	for trnAt: Transform3D in (nodTower.objPlan as DungeonPlan).arrSockets:
		var nodSocket: WallSocket = WallSocket.new()
		nodTower.add_child(nodSocket) # So it moves with the floating origin.
		nodSocket.setup(trnAt, resBoss.fltSocketHealth, Tower.ARR_RENDER_LAYERS[intLevel % 2])
		nodSocket.visible = nodTower.is_floor_ready(intLevel)
		arrSockets.append(nodSocket)
	nodTower.nodFloors.made.connect(func(intMade: int) -> void: _show_sockets(intMade == intLevel or arrSockets[0].visible))
	nodTower.nodFloors.dropped.connect(func(intGone: int) -> void: _show_sockets(intGone != intLevel and arrSockets[0].visible))
	if starts_near():
		nodTower.nodFloors.arrAlso = [intLevel - 1, intLevel]


func _show_sockets(bolShown: bool) -> void:
	for nodSocket: WallSocket in arrSockets:
		nodSocket.visible = bolShown


func level() -> int:
	return nodMission.resSettings.intFloors


# ---------------------------------------------------------------- starting on the floor above

func starts_near() -> bool:
	return bolReached or nodMission.resSettings.bolNearBoss


## Near the stairs down to the hall.
func start_spot() -> Vector3:
	for intI: int in range(40):
		var vc3At: Vector3 = nodTower.random_spot(level() - 1, nodTower.stairs_top(level() - 1), FLT_STARTS)
		if vc3At != Vector3.INF and vc3At.distance_to(nodTower.stairs_top(level() - 1)) > 2.5 and nodMission.nodNav.walk(vc3At, nodTower.stairs_top(level() - 1), FLT_STARTS * 2.0) < INF:
			return vc3At
	return nodTower.stairs_top(level() - 1)


## Nobody is on that floor any more, and all its doors are open.
func begin_near() -> void:
	nodTower.nodFloors.arrAlso = []
	for objDoor: TowerPlan.Door in nodTower.objPlan.arrLevels[level() - 1].arrDoors:
		if objDoor.enmLock != TowerPlan.Lock.NONE:
			nodTower.unlock(level() - 1, objDoor)
	nodMission.nodExplore.objKnown.tell(level() - 1)
	nodMission.note("%s is on the floor below" % resBoss.title())


# ---------------------------------------------------------------- the hall

## Instead of the floor's usual guards.
func fill() -> void:
	nodChairman = Chairman.new()
	nodChairman.setup_chairman(nodTower, level(), nodMission.nodFight, nodMission.nodNav, resBoss)
	nodMission.add_child(nodChairman)
	var objPlan: DungeonPlan = nodTower.objPlan as DungeonPlan
	nodChairman.put_at(nodTower.to_global(objPlan.vc3Boss), nodTower.global_rotation.y + objPlan.fltBossYaw)
	nodChairman.arrSockets = arrSockets
	nodChairman.nodBody.downed.connect(func(_objHit: ShotHit) -> void: nodMission.intKilled += 1)
	nodMission.dicGuards[level()] = [nodChairman]
	nodMission._put(level(), resBoss.intGuards, nodTower.stairs_foot(level() - 1), FLT_NO_GUARDS, 100.0)
	nodChairman.spoke.connect(_on_spoke)
	nodChairman.woke.connect(_on_woke)
	nodChairman.stepped.connect(_on_stepped)
	nodChairman.vent_broke.connect(func() -> void:
		if nodChairman.vent_share(0) + nodChairman.vent_share(1) > 0.0:
			nodMission.note("One vent broken. One to go"))
	nodChairman.interrupted.connect(func() -> void: nodMission.note("It had to let go"))


func is_on() -> bool:
	return nodChairman != null and not nodChairman.bolSleeps and not is_beaten()


func is_beaten() -> bool:
	return nodChairman != null and nodChairman.nodBody.bolDown


func tick(fltDelta: float) -> void:
	fltSays = maxf(fltSays - fltDelta, 0.0)
	if nodChairman == null or nodMission.intHere != level():
		return
	if is_beaten():
		nodTower.objPlan.vc3Goal = nodTower.to_local(nodChairman.global_position)
		return
	if nodChairman.bolSleeps:
		for nodWho: HitBody in nodMission.nodFight.foes_of(HitBody.Party.GUARDS):
			var vc3At: Vector3 = nodTower.to_local(nodWho.global_position)
			if absf(vc3At.y - nodTower.objPlan.height_of(level())) < 0.5 and nodWho.global_position.distance_to(nodTower.stairs_foot(level() - 1)) > FLT_WAKES_IN:
				nodChairman.wake()
				return
		return
	if nodChairman.are_vents_open() and not bolToldVents:
		bolToldVents = true
		nodMission.note("It has to cool: get behind it and hit the vents, or burn it")
	if nodChairman.enmDoes == Chairman.Does.TO_SOCKET and not bolToldSocket:
		bolToldSocket = true
		nodMission.note("It is going to recharge: shoot the socket out, or stun it")


func _on_woke() -> void:
	bolReached = true
	for nodGuard: CorpGuard in nodMission.dicGuards[level()]:
		if nodGuard != nodChairman:
			nodMission._send(nodGuard)


func _on_stepped(enmNew: Chairman.Step) -> void:
	nodMission.note("It is broken open: everything hurts it now, and foam and arcs hold it" if enmNew == Chairman.Step.OPEN else "It runs at whoever hurt it most. A heavy standing fast can hold it")


func _on_spoke(strLine: String, bolOther: bool) -> void:
	strSays = strLine
	bolSohl = bolOther
	fltSays = FLT_SAYS


## Your shot did nothing: why, once. True: it was the boss you hit.
func tell_plates(objHit: ShotHit) -> bool:
	if nodChairman == null or objHit.objStruck != nodChairman.nodBody:
		return false
	if not bolToldPlates:
		bolToldPlates = true
		nodMission.note("Nothing gets through. After each long burst it has to open the vents on its back")
	return true


## Where it goes to recharge, or Vector3.INF.
func marked() -> Vector3:
	if is_on() and nodChairman.enmDoes in [Chairman.Does.TO_SOCKET, Chairman.Does.CHARGES]:
		return nodChairman.nodSocket.middle()
	return Vector3.INF


func task() -> String:
	if is_beaten():
		return "Take %s" % resBoss.strGear
	if not is_on():
		return "%s   ·   find %s" % [nodMission._floor_name(), resBoss.strName]
	match nodChairman.enmStep:
		Chairman.Step.ARMOURED:
			return "Get behind it: the vents are open" if nodChairman.are_vents_open() else "Stay out of its fire until it has to cool"
		Chairman.Step.OPEN:
			return "Keep it off the sockets" if nodChairman.enmDoes in [Chairman.Does.TO_SOCKET, Chairman.Does.CHARGES] else "Bring it down"
	return "Hold it, and finish it"


# ---------------------------------------------------------------- what becomes of the gear

## In the gunship, on the way out: the mission waits for you.
func ask() -> void:
	if enmChosen == BossSpoils.Choice.NONE:
		bolChoosing = true


func choose(enmNew: BossSpoils.Choice) -> void:
	enmChosen = enmNew
	bolChoosing = false
	BossSpoils.choose(enmNew)
