class_name CheckLift
extends RefCounted
## The lift and its button (HoldButton), for check_wide.gd and check_raid.gd, on the quiet way in: nothing goes by itself, letting go cancels, the team walks in and nobody is
## moved there, it waits for them, and can be sent off without somebody, who then catches up. Also a button whose work takes a while.

## Nobody runs further than this in a tick, metres: more is being moved.
const FLT_JUMP: float = 0.4
const FLT_TAKES: float = 2.0

var nodCheck: Node
var nodWorld: DrowWorld
var nodLift: TowerLift
var nodWalker: WalkController
## The last one is kept from coming.
var nodLast: TeamMate


func _init(nodNewCheck: Node, nodNewWorld: DrowWorld) -> void:
	nodCheck = nodNewCheck
	nodWorld = nodNewWorld


func _expect(bolRight: bool, strWhat: String) -> bool:
	return nodCheck.call("_expect", bolRight, strWhat)


func _seconds(fltLong: float) -> void:
	for intI: int in range(ceili(fltLong * 60.0)):
		await nodWorld.get_tree().physics_frame


func _put_you(vc3Local: Vector3) -> void:
	nodWalker.teleport(Transform3D(Basis.IDENTITY, nodLift.objFrom.nodAt.to_global(vc3Local)))


func _aim(nodButton: HoldButton) -> void:
	nodCheck.call("look_at", nodButton.global_position)


func _hold(fltLong: float) -> void:
	Input.action_press("move_use")
	await _seconds(fltLong)
	Input.action_release("move_use")
	await _seconds(0.05)


func _inside() -> int:
	var intOut: int = 0
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		intOut += int(nodLift.is_inside(nodMate.global_position))
	return intOut


## Down with the whole team; bolWithout: but for one, who is down and has to catch up.
func run(nodNewLift: TowerLift, intTo: int, bolWithout: bool) -> void:
	nodLift = nodNewLift
	nodWalker = nodWorld.nodPlayer.nodWalker
	var nodMission: TowerMission = nodWorld.nodMission
	var nodSquad: Squad = nodWorld.nodSquad
	var nodButton: HoldButton = nodLift.objFrom.nodButton
	for nodGuard: CorpGuard in nodMission.dicGuards.get(nodMission.intHere, []): # Nobody is to disturb this.
		nodGuard.queue_free()
	nodMission.dicGuards[nodMission.intHere] = []
	nodSquad.order(Squad.Order.CLOSE)
	_put_you(Vector3(0.0, 0.05, -4.0))
	nodWorld.nodPlayer.fltCamYaw = nodLift.facing() + PI
	for intI: int in range(nodSquad.arrMates.size()):
		nodSquad.arrMates[intI].put_at(nodLift.objFrom.nodAt.to_global(Vector3(float(intI - 1) * 1.2, 0.05, -4.5)), 0.0)
	await _seconds(1.0)
	_expect(nodButton.fltShare == 0.0 and nodMission.nodButton == null and not nodLift.is_boarding(), "Outside the lift its button is out of reach")
	nodLast = nodSquad.arrMates[2]
	nodLast.process_mode = Node.PROCESS_MODE_DISABLED
	_put_you(Vector3(0.0, 0.05, 0.0))
	_aim(nodButton)
	var fltMost: float = await _watch(4.0)
	_expect(nodLift.enmPhase == TowerLift.Phase.OPEN, "The lift doesn't go by itself")
	_expect(_inside() == 2 and fltMost < FLT_JUMP, "The team walks in with you: %d in, nobody moved by more than %.2f m in a tick" % [_inside(), fltMost])
	await _hold(nodButton.fltSeconds * 0.5)
	_expect(nodButton.fltShare == 0.0 and nodLift.enmPhase == TowerLift.Phase.OPEN, "Letting go of the button cancels it")
	_put_you(Vector3(0.0, 0.05, -4.0))
	await _seconds(2.5)
	_expect(_inside() == 0, "You step out, and so do they")
	_put_you(Vector3(0.0, 0.05, 0.0))
	_aim(nodButton)
	await _seconds(0.1)
	nodSquad.order(Squad.Order.HOLD, nodLift.objFrom.nodAt.to_global(Vector3(0.0, 0.0, -4.0)))
	await _hold(nodButton.fltSeconds + 0.3)
	await _seconds(5.0)
	_expect(nodLift.enmPhase == TowerLift.Phase.WAITING and nodLift.objFrom.fltOpen >= 1.0 and _inside() == 2, "Held, the button calls them in, even those told to hold; %s, doors open" % nodMission.lift_text().to_lower())
	# One more who was slow comes, and it goes.
	nodLast.process_mode = Node.PROCESS_MODE_INHERIT
	if bolWithout: # Or it goes without that one.
		nodLast.process_mode = Node.PROCESS_MODE_DISABLED
		await _hold(nodButton.fltSeconds + 0.3)
		nodLast.process_mode = Node.PROCESS_MODE_INHERIT
		nodLast.nodBody.fltLeast = 0.0
		nodCheck.call("_put_down", nodLast.nodBody)
	var bolAllIn: bool = true
	fltMost = 0.0
	var fltTook: float = 0.0
	while nodLift.enmPhase != TowerLift.Phase.RIDING and fltTook < 15.0:
		fltMost = maxf(fltMost, await _watch(1.0 / 60.0))
		fltTook += 1.0 / 60.0
		if nodLift.enmPhase == TowerLift.Phase.SHUTTING:
			bolAllIn = bolAllIn and _inside() == Squad.INT_MATES
	_expect(nodLift.enmPhase == TowerLift.Phase.RIDING and fltMost < FLT_JUMP and bolAllIn != bolWithout, "It goes %s, after %.1f s; nobody moved by more than %.2f m in a tick" % ["without one who is down" if bolWithout else "once all three are in", fltTook, fltMost])
	while nodMission.intHere != intTo and fltTook < 40.0:
		await nodWorld.get_tree().physics_frame
		fltTook += 1.0 / 60.0
	await _seconds(0.3)
	var intWith: int = _on_floor(intTo)
	_expect(nodMission.intHere == intTo and intWith == (2 if bolWithout else 3), "The lift takes you and %d mates down" % intWith)
	_expect(nodSquad.nodDream.is_ready() != bolWithout, "You can dreamwalk again" if not bolWithout else "No dreamwalking while one is left behind")
	_walk_out()
	while (_on_floor(intTo) < 3 or nodSquad.is_any_behind()) and fltTook < 70.0:
		await nodWorld.get_tree().physics_frame
		fltTook += 1.0 / 60.0
	Input.action_release("move_forward")
	_expect(_on_floor(intTo) == 3 and nodSquad.standing() == 3 and nodSquad.nodDream.is_ready(), "All three are with you and on their feet")
	await _check_slow()


func _walk_out() -> void:
	nodWorld.nodPlayer.fltCamYaw = nodLift.facing()
	nodWalker.teleport(Transform3D(Basis.IDENTITY, nodLift.objTo.nodAt.to_global(Vector3(0.0, 0.05, -3.4))))


func _on_floor(intLevel: int) -> int:
	var intOut: int = 0
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		intOut += int(nodWorld.nodTower.level_of(nodMate.global_position) == intLevel)
	return intOut


## The furthest any of them got in one tick, meanwhile, metres.
func _watch(fltLong: float) -> float:
	var fltOut: float = 0.0
	for intI: int in range(ceili(fltLong * 60.0)):
		var arrWere: Array[Vector3] = []
		for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
			arrWere.append(nodMate.global_position)
		await nodWorld.get_tree().physics_frame
		for intMate: int in range(arrWere.size()):
			fltOut = maxf(fltOut, nodWorld.nodSquad.arrMates[intMate].global_position.distance_to(arrWere[intMate]))
	return fltOut


## A button by itself, as for a blast door that takes its time.
func _check_slow() -> void:
	var nodSlow: HoldButton = HoldButton.new()
	nodSlow.fltTakes = FLT_TAKES
	nodWorld.nodTower.add_child(nodSlow)
	nodSlow.global_transform = Transform3D(Basis(Vector3.UP, nodLift.facing()), nodWalker.global_position + Basis(Vector3.UP, nodLift.facing()) * Vector3(0.0, 1.2, -1.2))
	var arrTold: Array[int] = [0, 0]
	nodSlow.pressed.connect(func() -> void: arrTold[0] += 1)
	nodSlow.finished.connect(func() -> void: arrTold[1] += 1)
	nodWorld.nodPlayer.fltCamYaw = nodLift.facing() + PI
	await _hold(nodSlow.fltSeconds + 0.3)
	_expect(arrTold[0] == 0, "A button you don't look at does nothing")
	_aim(nodSlow)
	await _seconds(0.1)
	await _hold(nodSlow.fltSeconds + 0.3)
	_expect(arrTold == ([1, 0] as Array[int]) and nodSlow.fltLeft > 0.0 and not nodSlow.in_reach(nodWorld.nodPlayer), "Looked at and held, it starts, and can't be held again meanwhile")
	await _seconds(FLT_TAKES)
	_expect(arrTold == ([1, 1] as Array[int]), "After its %.0f s it is done, once" % FLT_TAKES)
	nodSlow.queue_free()
