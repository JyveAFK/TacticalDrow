class_name CheckClasses
extends CheckWeapons
## The team's classes, for check_mission.gd ("classes" for this alone): what each has and can take, every one of their guns, the four things only they
## can do and how long until they can again, healing with the free hand, and picking other classes. On the first floor, with guards put there.

var nodSquad: Squad
var nodAbilities: ClassAbilities


func run() -> void:
	if not _expect(await _land(80.0), "Classes: on the roof"):
		return
	await _seconds(3.0)
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	nodSquad = nodWorld.nodSquad
	nodAbilities = nodSquad.nodAbilities
	nodRifle.nodDial.objList.reset()
	for nodGuard: CorpGuard in mission().dicGuards.get(0, []):
		nodGuard.queue_free()
	mission().dicGuards[0] = []
	_check_team()
	_say_home()
	await _go_to_floor(1)
	await _check_heavy()
	await _check_scout()
	await _check_healer()
	await _check_suppressor()
	await _check_bots()
	await _check_picks()
	_clear_floor()


## Into this one, rested, with everything ready; and where you are then.
func _be(intI: int) -> bool:
	var nodDream: DreamWalk = nodSquad.nodDream
	nodDream.arrRest.fill(1.0)
	nodAbilities.arrWait.fill(0.0)
	nodAbilities.arrLeft.fill(0.0)
	nodDream.go(intI)
	await _seconds(0.5)
	return _expect(nodDream.intIn == intI, "You are in %s" % (str(nodSquad.arrMates[intI].name) if intI >= 0 else "your own body"))


func _take(strKey: String) -> void:
	nodRifle.take(strKey)
	await _until(func() -> bool: return nodRifle.objNext == null, 3.0)
	_expect(nodRifle.objGun.strKey == strKey, "The %s is in your hands" % nodRifle.resSettings.strName.to_lower())


func _pull(fltLong: float = 0.05) -> void:
	Input.action_press("drow_fire")
	await _seconds(fltLong)
	Input.action_release("drow_fire")


## Looks right at somebody, so much over their chest.
func _look_at(nodBody: HitBody, fltUp: float = 0.0) -> void:
	await _seconds(0.1) # Until you are where you were put.
	var vc3To: Vector3 = (ClassAbilities._middle(nodBody) + Vector3.UP * fltUp) - nodWorld.nodPlayer.nodCamera.global_position
	nodWorld.nodPlayer.fltCamYaw = atan2(-vc3To.x, -vc3To.z)
	nodWorld.nodPlayer.fltCamPitch = atan2(vc3To.y, Vector2(vc3To.x, vc3To.z).length())
	await _seconds(0.1)


func _check_team() -> void:
	var arrWant: Array[String] = ["heavy", "scout", "healer"]
	for intI: int in range(Squad.INT_MATES):
		var nodMate: TeamMate = nodSquad.arrMates[intI]
		_expect(nodMate.resClass == TeamClass.of(arrWant[intI]) and is_equal_approx(nodMate.nodBody.fltMost, nodMate.resClass.resFighter.fltHealth) and nodMate.arrGuns.size() == 2
				and nodMate.resFighter == nodMate.resClass.resFighter, "%s: %s, %.0f health, %s" % [nodMate.name, nodMate.resClass.strName.to_lower(), nodMate.nodBody.fltMost, nodMate.resClass.guns_text()])


func _say_home() -> void:
	nodAbilities.use()
	_expect(nodAbilities.fltNote > 0.0 and nodAbilities.arrWait.max() <= 0.0, "In your own body the key says where the skills are")


func _check_heavy() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	if not await _be(0):
		return
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	_place_you(arrAt[0], arrAt[1])
	nodWorld.nodPlayer.fltCamPitch = 0.3
	await _seconds(0.2)
	_expect(is_equal_approx(nodYou.fltMost, 150.0) and is_equal_approx(nodYou.fltFeels, 0.85) and nodRifle.objGun.strKey == "minigun", "Their health and minigun are yours")
	nodRifle.intRounds = 200
	Input.action_press("drow_fire")
	await _seconds(0.5)
	var intEarly: int = 200 - nodRifle.intRounds
	await _seconds(1.2)
	Input.action_release("drow_fire")
	_expect(intEarly == 0 and absi(200 - nodRifle.intRounds - 25) <= 4, "The barrels turn first, then %d rounds in a second" % (200 - nodRifle.intRounds))
	await _until(func() -> bool: return nodRifle.fltSpin <= 0.0, 3.0)
	# Stand fast: at once, and for nothing.
	nodRifle.intRounds = 50
	nodCheck.call("_tap", "drow_ability")
	await _seconds(0.1)
	var intFlew: Array[int] = [0]
	var cbFlew: Callable = func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void: intFlew[0] += int(nodBy == nodYou)
	nodWorld.nodCombat.flew.connect(cbFlew)
	await _pull(1.0)
	nodWorld.nodCombat.flew.disconnect(cbFlew)
	_expect(nodRifle.bolUnbound and intFlew[0] >= 20 and nodRifle.intRounds == 50, "Stand fast: %d shots in the first second and no round gone" % intFlew[0])
	_expect(absf(nodYou.fltFeels - 0.85 * 0.35) < 0.01, "And a third of each hit is felt")
	nodCheck.call("_tap", "drow_ability")
	await _seconds(0.1)
	_expect(nodAbilities.strNote.contains("more") and nodAbilities.arrWait[0] > 30.0, "Not again yet: %s" % nodAbilities.strNote)
	var fltOver: float = await _until(func() -> bool: return not nodRifle.bolUnbound, 10.0)
	_expect(fltOver < 8.0 and is_equal_approx(nodYou.fltFeels, 0.85), "It is over")
	# The grenade launcher.
	await _take("grenade_launcher")
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	await _look_at(nodGuard.nodBody, 0.1)
	await _pull()
	var fltTook: float = await _until(func() -> bool: return nodGuard.nodBody.bolDown, 2.0)
	_expect(nodGuard.nodBody.bolDown and fltTook < 0.8 and nodRifle.intRounds == 3, "A grenade goes off on a guard after %.2f s" % fltTook)
	_clear_floor()
	nodRifle.objGun.intSpare = 1
	nodRifle.intRounds = 1
	nodRifle.reload()
	await _until(func() -> bool: return not nodRifle.is_reloading(), 5.0)
	var bolTwo: bool = nodRifle.intRounds == 2 and nodRifle.objGun.intSpare == 0
	nodRifle.reload()
	_expect(bolTwo and not nodRifle.is_reloading(), "The last spare one goes in, and then there are none left")
	await _be(DreamWalk.HOME)
	_expect(is_equal_approx(nodWorld.nodPlayer.nodBody.fltFeels, 1.0) and nodRifle.objGun.strKey == "rifle", "At home you are yourself, with your rifle")


func _check_scout() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	if not await _be(1):
		return
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	nodRifle.intRounds = 27
	await _pull()
	await _seconds(0.5)
	_expect(nodRifle.intRounds == 24, "One pull: three rounds")
	await _take("crossbow")
	nodSquad.bolLoose = false
	# It stands with its back to you, and doesn't hear the bolt go past.
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1], false)
	nodWorld.nodPlayer.fltCamPitch = 0.7
	await _seconds(0.1)
	await _pull()
	await _seconds(0.3)
	_expect(nodRifle.intRounds == 0 and nodRifle.is_reloading() and nodGuard.is_unaware(), "A bolt: nobody hears it at 9 m, and the next goes in by itself")
	await _until(func() -> bool: return not nodRifle.is_reloading(), 3.0)
	await _look_at(nodGuard.nodBody)
	await _pull()
	await _seconds(0.2)
	_expect(nodGuard.nodBody.bolDown, "It puts a guard down")
	_clear_floor()
	await _until(func() -> bool: return not nodRifle.is_reloading(), 3.0)
	# Vanish, right before one that looks at you.
	nodCheck.call("_tap", "drow_ability")
	await _seconds(0.1)
	nodGuard = _foe(arrAt[0], arrAt[1])
	await _seconds(3.0)
	_expect(nodYou.bolUnseen and nodGuard.is_unaware() and nodGuard.fltNotice <= 0.0, "Vanished: a guard looks right at you for 3 s and sees nothing")
	nodWorld.nodPlayer.fltCamPitch = 0.7
	await _seconds(0.1)
	await _pull()
	await _seconds(0.1)
	_expect(not nodYou.bolUnseen and nodAbilities.arrLeft[1] <= 0.0, "A shot gives you away")
	var fltTook: float = await _until(func() -> bool: return not nodGuard.is_unaware(), 6.0)
	_expect(fltTook < 6.0, "And it notices you after %.1f s" % fltTook)
	_clear_floor()
	# It goes on without you.
	await _until(func() -> bool: return not nodRifle.is_reloading(), 3.0)
	nodAbilities.arrWait[1] = 0.0
	nodAbilities.use()
	nodSquad.nodDream.go(DreamWalk.HOME)
	await _seconds(0.6)
	_expect(nodSquad.arrMates[1].nodBody.bolUnseen and not nodWorld.nodPlayer.nodBody.bolUnseen and nodAbilities.arrClear[1], "You leave: they stay vanished, you are not")
	await _until(func() -> bool: return nodAbilities.arrLeft[1] <= 0.0, 10.0)
	await _seconds(0.1)
	_expect(not nodSquad.arrMates[1].nodBody.bolUnseen and not nodAbilities.arrClear[1] and nodAbilities.arrWait[1] > 15.0, "Until it is over")


func _check_healer() -> void:
	var arrAt: Array[Vector3] = _pair(5.0)
	if not await _be(2):
		return
	_place_you(arrAt[0], arrAt[1])
	var nodHurt: TeamMate = nodSquad.arrMates[0]
	nodHurt.put_at(arrAt[1], 0.0)
	nodHurt.process_mode = Node.PROCESS_MODE_DISABLED
	nodHurt.nodBody.fltHealth = 40.0
	await _look_at(nodHurt.nodBody)
	Input.action_press("drow_aim")
	await _seconds(1.0)
	var fltGot: float = nodHurt.nodBody.fltHealth - 40.0
	_expect(nodRifle.nodMends == nodHurt.nodBody and fltGot > 15.0 and fltGot < 30.0, "Aimed at a wounded mate, the free hand gives %.0f health in a second" % fltGot)
	var intWas: int = nodRifle.intRounds
	nodWorld.nodPlayer.fltCamPitch += 0.3
	await _pull(0.3)
	_expect(nodRifle.intRounds < intWas and nodRifle.nodMends != null, "And you shoot meanwhile")
	nodHurt.nodBody.fltHealth = 1.0
	nodHurt.nodBody.take_hit(_hit(5.0))
	_expect(nodHurt.nodBody.bolDown, "They go down")
	await _look_at(nodHurt.nodBody)
	var fltTook: float = await _until(func() -> bool: return not nodHurt.nodBody.bolDown, 6.0)
	Input.action_release("drow_aim")
	_expect(fltTook < 4.0, "The same hand gets them up after %.1f s" % fltTook)
	# All round.
	nodHurt.nodBody.fltHealth = 1.0
	nodHurt.nodBody.take_hit(_hit(5.0))
	var nodHome: TeamMate = nodSquad.arrMates[2] # Your own body, without you.
	nodHome.put_at(arrAt[0].lerp(arrAt[1], 0.4), 0.0)
	nodHome.process_mode = Node.PROCESS_MODE_DISABLED
	await _seconds(0.1)
	nodHome.nodBody.fltHealth = 20.0
	nodCheck.call("_tap", "drow_ability")
	await _seconds(0.1)
	_expect(not nodHurt.nodBody.bolDown and absf(nodHome.nodBody.fltHealth - 80.0) < 1.0 and nodAbilities.nodRing.visible, "The healing wave: whoever was down is up, and your own body has 60 more")
	nodHurt.process_mode = Node.PROCESS_MODE_INHERIT
	nodHome.process_mode = Node.PROCESS_MODE_INHERIT
	await _be(DreamWalk.HOME)
	_expect(is_equal_approx(nodSquad.arrMates[2].nodBody.fltHelps, 2.0), "Back in their body the healer gets people up twice as fast")


func _hit(fltDamage: float) -> ShotHit:
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = fltDamage
	return objHit


func _check_suppressor() -> void:
	TeamClass.pick(0, "suppressor")
	nodSquad.nodDream.arrRest.fill(1.0)
	nodSquad.nodDream.go(0)
	await _seconds(0.4)
	nodSquad.apply_classes()
	await _seconds(0.2)
	_expect(not nodSquad.nodDream.is_out() and nodSquad.arrMates[0].resClass == TeamClass.of("suppressor"), "Another class for whoever you are in: you are home first, and they are a suppressor")
	_expect(is_equal_approx(nodSquad.arrMates[0].nodBody.fltMost, 110.0), "With that class's health")
	var arrAt: Array[Vector3] = []
	var vc3Beside: Vector3 = Vector3.INF
	for intTry: int in range(20): # A spark doesn't jump through a wall: a spot behind the first with none in between.
		arrAt = _pair(7.0)
		vc3Beside = nodWorld.nodNav.nearest(arrAt[1] + (arrAt[1] - arrAt[0]).normalized() * 1.5)
		var bolOpen: bool = vc3Beside.distance_to(arrAt[1]) > 0.8 and nodWorld.nodFight.is_clear(arrAt[1] + Vector3.UP, vc3Beside + Vector3.UP)
		if bolOpen:
			break
	if not await _be(0):
		return
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	var nodBeside: CorpGuard = _guard(vc3Beside, arrAt[0])
	await _look_at(nodGuard.nodBody)
	await _pull()
	await _seconds(0.1)
	_expect(nodGuard.fltStun > 1.5 and nodGuard.nodBody.share() < 1.0, "The arc gun stuns a guard for %.1f s" % nodGuard.fltStun)
	_expect(nodBeside.fltStun > 0.5, "It jumps on to the one beside it")
	var intShots: Array[int] = [0]
	var cbShot: Callable = func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void: intShots[0] += int(nodBy == nodGuard.nodBody)
	nodWorld.nodCombat.flew.connect(cbShot)
	await _until(func() -> bool: return nodGuard.fltStun <= 0.0, 5.0)
	nodWorld.nodCombat.flew.disconnect(cbShot)
	_expect(intShots[0] == 0, "It doesn't shoot until then")
	_clear_floor()
	await _seconds(0.2)
	nodGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.hear(nodYou, nodYou.eye())
	await _seconds(0.1)
	nodCheck.call("_tap", "drow_ability")
	await _seconds(0.1)
	_expect(nodGuard.fltStun > 4.5, "The shockwave: stunned for %.1f s" % nodGuard.fltStun)
	_clear_floor()
	await _take("gas_launcher")
	_place_you(arrAt[0], arrAt[1])
	nodWorld.nodPlayer.fltCamPitch = -0.15
	await _seconds(0.1)
	await _pull()
	var vc3Can: Array[Vector3] = [arrAt[1]] # Wherever it rolls.
	var fltTook: float = await _until(func() -> bool:
		for nodThing: Node in nodGrenades.get_children():
			if nodThing is Grenade:
				vc3Can[0] = (nodThing as Grenade).global_position
		return _is_gas_at(vc3Can[0]), 8.0)
	_expect(fltTook < 8.0 and nodRifle.intRounds == 1, "The gas launcher: tear gas over there after %.1f s" % fltTook)
	await _be(DreamWalk.HOME)


## Over a can, or beside that: right against a crate there is no gas straight over it, for that is in the crate.
func _is_gas_at(vc3Can: Vector3) -> bool:
	for vc3Off: Vector3 in [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK] as Array[Vector3]:
		if nodGrenades.is_in_tear_gas(vc3Can + Vector3.UP * 0.8 + vc3Off * 0.7):
			return true
	return false


## Each class by itself, before a guard that can't fight back.
func _check_bots() -> void:
	nodSquad.bolLoose = true
	var nodMate: TeamMate = nodSquad.arrMates[1]
	for strKey: String in TeamClass.DIC_ALL:
		TeamClass.pick(1, strKey)
		nodSquad.apply_classes()
		var arrAt: Array[Vector3] = _pair(8.0)
		var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
		nodGuard.set_physics_process(false)
		nodGuard.nodBody.fltMost = 300.0
		nodGuard.nodBody.fltHealth = 300.0
		_hide()
		var fltTook: float = await _sent_at(nodMate, nodGuard, arrAt[0], func() -> bool: return nodGuard.nodBody.bolDown, 25.0)
		_expect(fltTook < 25.0, "A %s by themselves: 300 health shot away in %.1f s" % [nodMate.resClass.strName.to_lower(), fltTook])
		_clear_floor()
		await _seconds(0.2)


## A mate against a guard who only stands there, from this spot, until cbTrue. It is about what they carry, so they fight from where they stand: running to cover and leaning out of it
## by turns is how they should fight, but how long it takes is anybody's guess. Told to attack, because told to hold on the roof they go back there if they lose sight of it.
func _sent_at(nodMate: TeamMate, nodGuard: CorpGuard, vc3From: Vector3, cbTrue: Callable, fltMost: float) -> float:
	var arrOthers: Array[TeamMate] = nodSquad.arrMates.filter(func(nodOther: TeamMate) -> bool: return nodOther != nodMate)
	for nodOther: TeamMate in arrOthers:
		nodOther.process_mode = Node.PROCESS_MODE_DISABLED
	nodSquad.order(Squad.Order.ATTACK, nodGuard.global_position)
	var vc3Way: Vector3 = nodGuard.global_position - vc3From
	nodMate.put_at(vc3From, atan2(-vc3Way.x, -vc3Way.z))
	nodMate.drop_cover()
	nodMate.fltCoverWait = INF
	nodMate.hear(nodGuard.nodBody, nodGuard.nodBody.eye())
	nodMate.fltLookWait = 0.0
	var fltTook: float = await _until(cbTrue, fltMost)
	nodMate.fltCoverWait = 0.0
	nodSquad.order(Squad.Order.HOLD, nodWorld.nodPlayer.nodWalker.global_position)
	for nodOther: TeamMate in arrOthers:
		nodOther.process_mode = Node.PROCESS_MODE_INHERIT
	return fltTook


func _check_picks() -> void:
	var nodKeys: KeysScreen = KeysScreen.new()
	nodKeys.intOnly = KeysScreen.Page.TEAM
	nodWorld.add_child(nodKeys)
	nodKeys.open()
	await _seconds(0.1)
	_expect(nodKeys.nodLists.get_child_count() == Squad.INT_MATES and not nodKeys.nodPages.visible, "The team's page: one block for each mate")
	nodKeys._pick_class(3, 2)
	await _seconds(0.1)
	TeamClass.arrPicked.clear() # Read again from the file.
	_expect(TeamClass.key_of(2) == "suppressor", "What you pick there is kept")
	nodKeys._reset()
	_expect(TeamClass.key_of(0) == "heavy" and TeamClass.key_of(1) == "scout" and TeamClass.key_of(2) == "healer", "As it came: heavy, scout, healer")
	nodKeys.queue_free()
	nodSquad.apply_classes()
	_expect(nodSquad.nodDream.nodDial.objList.arrUsual.any(func(objChoice: DialList.Choice) -> bool: return objChoice.strNote == "Healer"), "Their classes are on the dial to jump")
