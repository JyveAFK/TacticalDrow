class_name CheckPace
extends CheckQuiet
## How you move, for check_mission.gd ("pace" for this alone): each speed as its slider says, getting going and stopping, running until you are out of breath,
## the shaking aim, catching your breath, the boost for later, the team keeping to your pace, and the sliders themselves. On the roof, without guards.

const FLT_NEAR_ENOUGH: float = 0.12

var nodPlayer: DrowPlayer
var objPace: PlayerPace
var resPace: PaceSettings
## Two spots with nothing between: back and forth.
var arrAt: Array[Vector3] = []
var bolBack: bool = false
var fltFastest: float = 0.0
var fltMates: float = 0.0
## The most all of them may do.
var fltMayRun: float = 0.0


func run() -> void:
	nodWorld.nodPlayer.bolCrouch = true # As coming home into a crouching body leaves you.
	if not _expect(await _land(80.0), "Movement: on the roof"):
		return
	_expect(not nodWorld.nodPlayer.bolCrouch, "A new go starts on your feet, however the last one ended")
	await _seconds(3.0)
	nodPlayer = nodWorld.nodPlayer
	objPace = nodPlayer.objPace
	resPace = objPace.resPace
	var bolPlain: bool = true
	for nodGuard: CorpGuard in mission().dicGuards.get(0, []):
		bolPlain = bolPlain and nodGuard.nodPerson.fltGrace == 0.0
		nodGuard.queue_free()
	_expect(bolPlain and nodWorld.nodSquad.arrMates.all(func(nodMate: TeamMate) -> bool: return nodMate.nodPerson.fltGrace > 0.2), "The team steps lightly, the guards as they did")
	mission().dicGuards[0] = []
	nodWorld.nodSquad.order(Squad.Order.FOLLOW)
	arrAt = _pair(6.0)
	_place_you(arrAt[0], arrAt[1])
	await _seconds(7.0) # Until the team is calm.
	await _check_speeds()
	await _check_breath()
	await _check_team_pace()
	await _check_sliders()
	nodCheck.call("_let_go")


## Forward, back and forth between the two spots, for so long; notes the fastest you and the team go.
func _go(fltLong: float) -> void:
	fltFastest = 0.0
	fltMates = 0.0
	fltMayRun = 0.0
	Input.action_press("move_forward")
	for intI: int in range(ceili(fltLong * 60.0)):
		_step()
		await nodCheck.get_tree().physics_frame


func _step() -> void:
	var vc3Here: Vector3 = nodPlayer.nodWalker.global_position
	var vc3To: Vector3 = arrAt[0] if bolBack else arrAt[1]
	if Vector2(vc3To.x - vc3Here.x, vc3To.z - vc3Here.z).length() < 0.8:
		bolBack = not bolBack
		vc3To = arrAt[0] if bolBack else arrAt[1]
	nodPlayer.fltCamYaw = atan2(vc3Here.x - vc3To.x, vc3Here.z - vc3To.z)
	fltFastest = maxf(fltFastest, nodPlayer.nodWalker.fltSpeed)
	for nodMate: TeamMate in nodWorld.nodSquad.arrMates:
		fltMates = maxf(fltMates, nodMate.fltSpeed)
	fltMayRun = maxf(fltMayRun, nodWorld.nodSquad.arrMates.reduce(func(fltLeast: float, nodMate: TeamMate) -> float: return minf(fltLeast, nodMate.fltRunSpeed), INF))


func _stop() -> void:
	for strKey: String in ["move_forward", "move_fast", "drow_aim", "drow_duck"] as Array[String]:
		Input.action_release(strKey)
	await _seconds(0.5)


func _is_about(fltWant: float, strWhat: String) -> void:
	_expect(absf(fltFastest - fltWant) < FLT_NEAR_ENOUGH, "%s: %.2f m/s, wanted %.2f" % [strWhat, fltFastest, fltWant])


func _check_speeds() -> void:
	Input.action_press("move_forward")
	var fltTook: float = await _until(func() -> bool: return nodPlayer.nodWalker.fltSpeed > resPace.fltWalk * 0.98, 2.0)
	_expect(absf(fltTook - resPace.fltStart) < 0.08, "At your full walk after %.2f s" % fltTook)
	await _go(1.5)
	_is_about(resPace.fltWalk, "Walking")
	_expect(not nodPlayer.is_running(), "That is no running")
	Input.action_release("move_forward")
	fltTook = await _until(func() -> bool: return nodPlayer.nodWalker.fltSpeed < 0.05, 2.0)
	_expect(absf(fltTook - resPace.fltStop) < 0.08, "Standing after %.2f s" % fltTook)
	Input.action_press("drow_aim")
	await _seconds(0.5)
	await _go(1.5)
	_is_about(resPace.fltAim, "Aiming")
	Input.action_press("move_fast")
	await _go(0.5)
	_expect(fltFastest < resPace.fltWalk, "No running while you aim")
	await _stop()
	Input.action_press("drow_duck")
	await _seconds(0.5)
	await _go(1.5)
	_is_about(resPace.fltCrouch, "Crouched")
	await _stop()
	objPace.fltBoost = 1.5
	await _go(1.5)
	_is_about(resPace.fltWalk * 1.5, "Walking, one and a half times as fast for a while")
	objPace.fltBoost = 1.0
	await _stop()


func _check_breath() -> void:
	objPace.rest()
	Input.action_press("move_fast")
	var intLong: int = 0
	fltFastest = 0.0
	Input.action_press("move_forward")
	while not objPace.bolWinded and intLong < 60 * 20:
		_step()
		intLong += 1
		await nodCheck.get_tree().physics_frame
	_is_about(resPace.fltRun, "Running")
	_expect(absf(float(intLong) / 60.0 - resPace.fltStamina) < 0.3, "Out of breath after %.1f s" % (float(intLong) / 60.0))
	await _go(0.5)
	await _go(1.0)
	_is_about(resPace.fltWalk, "Out of breath, with the key held")
	_expect(objPace.fltShake > 0.5, "Your aim shakes")
	nodCheck.call("_press", "move_forward", false)
	var fltMost: float = 0.0
	for intI: int in range(60):
		await nodCheck.get_tree().process_frame
		var vc3Aimed: Vector3 = Basis.from_euler(Vector3(nodPlayer.fltCamPitch, nodPlayer.fltCamYaw, 0.0)) * Vector3.FORWARD
		fltMost = maxf(fltMost, rad_to_deg((-nodPlayer.nodCamera.global_basis.z).angle_to(vc3Aimed)))
	_expect(fltMost > 0.15 and fltMost < resPace.fltShakeDeg * 1.5, "By up to %.2f degrees" % fltMost)
	await _until(func() -> bool: return not objPace.bolWinded, 20.0)
	await _go(0.5)
	_expect(not nodPlayer.nodWalker.bolRun, "You have caught it again, but the key still counts from before")
	Input.action_release("move_fast")
	await _seconds(0.1)
	Input.action_press("move_fast")
	await _go(1.0)
	_is_about(resPace.fltRun, "Pressed anew, you run")
	_expect(objPace.fltShake <= 0.0, "And your aim is steady")
	await _stop()
	await _until(func() -> bool: return objPace.fltStamina >= 1.0, 20.0)
	_expect(objPace.fltStamina >= 1.0, "Rested")


func _check_team_pace() -> void:
	await _seconds(3.0)
	await _go(6.0)
	_expect(fltMates <= resPace.fltWalk * Squad.FLT_BRISK + 0.15, "You walk, and the team doesn't run: %.2f m/s at most" % fltMates)
	Input.action_press("move_fast")
	await _go(1.0)
	_expect(is_equal_approx(fltMayRun, resPace.fltRun * Squad.FLT_RUNS), "You run, and they may too: %.1f m/s" % fltMayRun)
	await _stop()


## By the sliders on the screen itself; kept and read again; and back as it came.
func _check_sliders() -> void:
	var nodKeys: KeysScreen = nodWorld.nodKeys
	nodCheck.call("_tap", "drow_setup")
	for intI: int in range(5):
		await nodCheck.get_tree().process_frame
	nodKeys._turn_to(KeysScreen.Page.MOVEMENT)
	var arrSliders: Array[Node] = nodKeys.nodLists.find_children("*", "HSlider", true, false)
	if not _expect(nodKeys.visible and arrSliders.size() == PaceSettings.dials().size(), "Tab, Movement: %d sliders" % arrSliders.size()):
		return
	_expect((nodKeys.nodPages.get_child(1) as Button).button_pressed and not (nodKeys.nodPages.get_child(0) as Button).button_pressed, "Its button is lit, and only that")
	(arrSliders[0] as HSlider).value = 3.1
	nodCheck.call("_tap", "drow_setup")
	for intI: int in range(5):
		await nodCheck.get_tree().process_frame
	await _go(1.5)
	_is_about(3.1, "The first slider moved, you walk")
	await _stop()
	(arrSliders[-1] as HSlider).value = 0.0
	await _seconds(0.1)
	_expect(nodWorld.nodSquad.arrMates.all(func(nodMate: TeamMate) -> bool: return nodMate.nodPerson.fltGrace == 0.0), "Grace at 0, and the team steps as the guards do")
	resPace.fltWalk = 1.0
	resPace.load_own()
	_expect(is_equal_approx(resPace.fltWalk, 3.1), "It is kept")
	nodKeys._reset()
	resPace.load_own()
	_expect(is_equal_approx(resPace.fltWalk, (load(PaceSettings.STR_USUAL) as PaceSettings).fltWalk), "As it came: %.1f m/s again" % resPace.fltWalk)
	nodKeys._turn_to(KeysScreen.Page.KEYS)
	DirAccess.remove_absolute(PaceSettings.strPath)
