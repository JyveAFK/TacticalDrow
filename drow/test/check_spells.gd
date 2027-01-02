class_name CheckSpells
extends CheckClasses
## Magic, for check_mission.gd ("magic" for this alone): mana going and coming back, the fire bolt, the healing pulse and the blink from their key, in your own body and in
## the healer's, with their skill beside them; the healer casting by themselves; the sliders; and magic switched off. On the first floor, with guards put there.

var nodSpells: Spells
var resMagic: MagicSettings


func run() -> void:
	if not _expect(await _land(80.0), "Magic: on the roof"):
		return
	await _seconds(3.0)
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	nodSquad = nodWorld.nodSquad
	nodAbilities = nodSquad.nodAbilities
	nodSpells = nodWorld.nodSpells
	resMagic = MagicSettings.shared()
	resMagic.bolTeamCasts = false # Until it is their turn.
	nodSpells.nodDial.objList.reset()
	nodSpells.nodCasterDial.objList.reset()
	nodRifle.nodDial.objList.reset()
	for nodGuard: CorpGuard in mission().dicGuards.get(0, []):
		nodGuard.queue_free()
	mission().dicGuards[0] = []
	await _go_to_floor(1)
	await _check_bolt()
	await _check_mana()
	await _check_blink()
	await _check_fooled()
	await _check_pulse()
	await _check_healer_key()
	await _check_by_themselves()
	await _check_page()
	await _check_off()
	_clear_floor()
	resMagic.reset()


func _full() -> void:
	nodSpells.arrMana.fill(MagicSettings.FLT_POOL)


func _check_bolt() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	var vc3Beside: Vector3 = _past(arrAt)
	for intI: int in range(40): # With room for another behind them, and no wall in between: that keeps the fire off.
		if vc3Beside.distance_to(arrAt[1]) > 0.9 and vc3Beside.distance_to(arrAt[1]) < 1.5 and nodWorld.nodFight.is_clear(arrAt[1] + Vector3.UP * 1.2, vc3Beside + Vector3.UP * 1.2):
			break
		arrAt = _pair(9.0)
		vc3Beside = _past(arrAt)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	var nodBeside: CorpGuard = _guard(vc3Beside, arrAt[0])
	nodBeside.set_physics_process(false)
	_full()
	await _look_at(nodGuard.nodBody)
	await _dial("drow_ability", 0)
	_expect(nodRifle.bolCasts and nodRifle.is_hand_away(), "A tap casts the fire bolt: the left hand leaves the rifle")
	var fltTook: float = await _until(func() -> bool: return nodGuard.nodBody.bolDown, 2.0)
	_expect(nodGuard.nodBody.bolDown and fltTook < 0.8, "It puts a guard down 9 m off after %.2f s" % fltTook)
	_expect(nodBeside.nodBody.share() < 1.0 and not nodBeside.nodBody.bolDown, "The one beside them is burnt: %.0f left" % nodBeside.nodBody.fltHealth)
	_expect(absf(nodSpells.arrMana[0] - 75.0) < 4.0, "It took its mana: %.0f left" % nodSpells.arrMana[0])
	await _seconds(0.4)
	_expect(nodRifle.is_free() and nodRifle.nodArms.fltCasts <= 0.0, "And both hands are on the rifle again")
	_clear_floor()
	# One of your own in the way.
	var nodMate: TeamMate = nodSquad.arrMates[0]
	nodMate.put_at(arrAt[1], 0.0)
	nodMate.process_mode = Node.PROCESS_MODE_DISABLED
	await _look_at(nodMate.nodBody)
	nodSpells.cast(Spells.Kind.BOLT)
	await _seconds(1.5)
	_expect(nodMate.nodBody.share() >= 1.0, "It goes past your own team and leaves them unharmed")
	nodMate.process_mode = Node.PROCESS_MODE_INHERIT


## A spot 1.2 m past the second of two, seen from the first, or the nearest to it where somebody can stand.
func _past(arrAt: Array[Vector3]) -> Vector3:
	return nodWorld.nodNav.nearest(arrAt[1] + (arrAt[1] - arrAt[0]).normalized() * 1.2)


func _check_mana() -> void:
	nodSpells.arrMana[0] = 10.0
	await _seconds(3.0)
	_expect(absf(nodSpells.arrMana[0] - 20.0) < 0.5, "In 3 s 10 mana comes back")
	nodSpells.arrMana[0] = 5.0
	nodSpells.cast(Spells.Kind.BOLT)
	_expect(nodSpells.intCasts < 0 and nodSpells.fltNote > 0.0, "Too little: %s" % nodSpells.strNote)
	nodSpells.bolRush = true
	await _seconds(2.1)
	_expect(nodSpells.arrMana[0] >= MagicSettings.FLT_POOL, "Once a mission is over it is full in 2 s")
	nodSpells.bolRush = false


func _check_blink() -> void:
	var nodPlayer: DrowPlayer = nodWorld.nodPlayer
	var arrAt: Array[Vector3] = _pair(7.0)
	for intI: int in range(40): # Nothing low in the way either: looking down onto a table there is nowhere to go.
		if nodWorld.nodFight.is_clear(arrAt[0] + Vector3.UP * 0.15, arrAt[1] + Vector3.UP * 0.15):
			break
		arrAt = _pair(7.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.queue_free()
	mission().dicGuards[mission().intHere] = []
	_full()
	nodPlayer.fltCamPitch = -atan2(DrowPlayer.FLT_EYE, 6.0)
	await _seconds(0.3)
	nodCheck.set("bolSlowed", true)
	nodCheck.call("_press", "drow_ability", true)
	await _seconds(0.6)
	_expect(nodSpells.bolPoints and nodSpells.nodSpot.visible and Engine.time_scale < 0.5, "Press and hold: a ring where the blink takes you, in slow motion")
	var vc3To: Vector3 = nodSpells.vc3Spot
	nodCheck.call("_press", "drow_ability", false)
	await _seconds(0.6)
	nodCheck.set("bolSlowed", false)
	var vc3Now: Vector3 = nodPlayer.nodWalker.global_position
	_expect(vc3Now.distance_to(vc3To) < 0.4 and vc3Now.distance_to(arrAt[0]) > 3.0, "You are there, %.1f m on" % vc3Now.distance_to(arrAt[0]))
	_expect(nodPlayer.vc3EyeOff == Vector3.ZERO and nodSpells.fltFlight <= 0.0, "And so are your eyes")
	_expect(absf(nodSpells.arrMana[0] - 75.0) < 6.0, "It took its mana: %.0f left" % nodSpells.arrMana[0])
	# All over the floor, in every direction: never into a wall, out of the building or to where you can't walk.
	var intLevel: int = mission().intHere
	var intFound: int = 0
	var intBad: int = 0
	for intI: int in range(60):
		var vc3From: Vector3 = nodWorld.nodTower.random_spot(intLevel)
		if vc3From == Vector3.INF:
			continue
		_place_you(vc3From, vc3From + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
		nodPlayer.fltCamPitch = randf_range(-0.7, 0.3)
		await _seconds(0.05)
		var vc3Spot: Vector3 = nodSpells.find_spot()
		if vc3Spot == Vector3.INF:
			continue
		intFound += 1
		_place_you(vc3Spot, vc3From)
		await _seconds(0.1) # Standing there, you don't fall or get pushed aside.
		if nodPlayer.nodWalker.global_position.distance_to(vc3Spot) > 0.3 or nodWorld.nodNav.walk(vc3Spot, vc3From, Spells.FLT_ON_FOOT) == INF or not nodWorld.nodFight.is_clear(vc3Spot + Vector3.UP * 0.3, vc3Spot + Vector3.UP * 1.8):
			intBad += 1
		if mission().intHere != intLevel: # It went down the stairs: nobody there is to mind you, or to come into the next part.
			_clear_floor()
	_place_you(arrAt[0], arrAt[1])
	await _seconds(0.1)
	nodWorld.nodFight.forget_all()
	_expect(mission().intHere == intLevel, "You are back on the floor you were on")
	_expect(intFound > 20 and intBad == 0, "60 looks about: %d spots to blink to, %d of them bad" % [intFound, intBad])


## A blink to behind a guard who has you in sight: it stares at where you were, then looks about and finds you. A shot from there brings it round sooner, but not at
## once. Without a blink it watches longer. The team still sees all round.
func _check_fooled() -> void:
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var bolWasLoose: bool = nodSquad.bolLoose
	nodSquad.bolLoose = false
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.nodBody.bolAbsent = true
		nodMate.process_mode = Node.PROCESS_MODE_DISABLED # Nor do they shoot at the guard.
	for enmKind: CorpGuard.Kind in [CorpGuard.Kind.SECURITY, CorpGuard.Kind.VETERAN] as Array[CorpGuard.Kind]:
		var strWho: String = "Security" if enmKind == CorpGuard.Kind.SECURITY else "A veteran"
		var fltStares: float = (load(CorpGuard.DIC_KINDS[enmKind]) as FighterSettings).fltFooledFor
		var fltLeast: float = INF
		var fltMost: float = 0.0
		var fltOffMost: float = 0.0
		for intTry: int in range(4):
			var nodGuard: CorpGuard = await _watched_by(enmKind)
			var vc3Was: Vector3 = nodYou.global_position
			nodSpells._blink(_behind(nodGuard))
			var arrOff: Array[float] = [0.0, 0.0]
			var fltTook: float = await _until(func() -> bool:
				arrOff[1] += 1.0 / 60.0
				if arrOff[1] < fltStares - 0.1:
					arrOff[0] = maxf(arrOff[0], _off(nodGuard, vc3Was))
				return nodGuard.bolSees, 12.0)
			fltLeast = minf(fltLeast, fltTook)
			fltMost = maxf(fltMost, fltTook)
			fltOffMost = maxf(fltOffMost, arrOff[0])
			_clear_floor()
			await _seconds(0.2)
		_expect(fltLeast >= fltStares and fltMost < 8.0, "%s finds you behind them %.1f to %.1f s after a blink" % [strWho, fltLeast, fltMost])
		_expect(fltOffMost < 35.0, "Until then it looks at where you were, %.0f degrees off at most" % fltOffMost)
		var nodShotAt: CorpGuard = await _watched_by(enmKind)
		nodSpells._blink(_behind(nodShotAt))
		await _seconds(0.3)
		_expect(not nodShotAt.bolSees, "It hasn't seen you")
		nodShotAt.hear(nodYou, nodYou.eye())
		var fltTurn: float = await _until(func() -> bool: return _off(nodShotAt, nodYou.global_position) < 15.0, 4.0)
		_expect(fltTurn > 0.3 and fltTurn < 0.9 and not nodShotAt.is_fooled_by(nodYou), "A shot from behind: it is round after %.2f s" % fltTurn)
		_clear_floor()
		await _seconds(0.2)
		var nodWatches: CorpGuard = await _watched_by(enmKind)
		_place_you(_behind(nodWatches), nodWatches.global_position)
		await _seconds(0.25) # Until it has looked again.
		var fltFound: float = await _until(func() -> bool: return nodWatches.bolSees, 15.0)
		_expect(fltFound > nodWatches.resFighter.fltWatches - 0.3 and fltFound < 14.0, "Behind them without a blink: found after %.1f s" % fltFound)
		_clear_floor()
		await _seconds(0.2)
	var nodLooks: TeamMate = nodSquad.arrMates[0]
	for intTry: int in range(8): # Anew if something low is in between.
		_clear_floor()
		await _seconds(0.1)
		var nodFront: CorpGuard = await _watched_by(CorpGuard.Kind.SECURITY)
		var vc3Away: Vector3 = _behind(nodFront) - nodFront.global_position
		nodLooks.put_at(_behind(nodFront), atan2(-vc3Away.x, -vc3Away.z)) # Its back to it.
		if nodWorld.nodFight.can_see(nodLooks.nodBody.eye(), nodFront.nodBody):
			break
	nodSquad.bolLoose = true # It may have been told to hold its fire meanwhile.
	nodLooks.alarm()
	nodLooks._look(0.16)
	_expect(nodLooks.bolSees, "Your team still sees all round")
	_clear_floor()
	nodSquad.bolLoose = bolWasLoose
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.nodBody.bolAbsent = false
		nodMate.process_mode = Node.PROCESS_MODE_INHERIT
	await _seconds(0.2)


## One who has you in sight, with room behind it.
func _watched_by(enmKind: CorpGuard.Kind) -> CorpGuard:
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var nodGuard: CorpGuard = null
	for intTry: int in range(30):
		var arrAt: Array[Vector3] = _pair(7.0)
		_place_you(arrAt[0], arrAt[1])
		nodGuard = CorpGuard.new()
		nodGuard.setup_guard(nodWorld.nodTower, mission().intHere, nodWorld.nodFight, nodWorld.nodNav, enmKind)
		mission().add_child(nodGuard)
		mission().dicGuards[mission().intHere].append(nodGuard)
		var vc3Way: Vector3 = arrAt[0] - arrAt[1]
		nodGuard.put_at(arrAt[1], atan2(-vc3Way.x, -vc3Way.z))
		nodGuard.resFighter = nodGuard.resFighter.duplicate() as FighterSettings
		nodGuard.resFighter.fltReacts = 100.0 # It only looks.
		nodGuard.fltCoverWait = 100.0
		nodGuard.hear(nodYou, nodYou.eye())
		await _until(func() -> bool: return nodGuard.bolSees, 1.0)
		if nodGuard.bolSees and _behind(nodGuard) != Vector3.INF:
			return nodGuard
		_clear_floor()
		await _seconds(0.1)
	_expect(false, "A guard with room behind it")
	return nodGuard


## A spot 3 m behind it, in the open; INF: none.
func _behind(nodGuard: CorpGuard) -> Vector3:
	var vc3Want: Vector3 = nodGuard.global_position + nodGuard.global_basis.z * 3.0
	var vc3At: Vector3 = nodWorld.nodNav.nearest(vc3Want)
	if vc3At.distance_to(vc3Want) > 0.5 or not nodWorld.nodFight.is_clear(nodGuard.nodBody.eye(), vc3At + Vector3.UP * 1.2):
		return Vector3.INF
	return vc3At


## How far from a spot it looks, degrees.
func _off(nodGuard: CorpGuard, vc3At: Vector3) -> float:
	var vc3Way: Vector3 = vc3At - nodGuard.global_position
	return rad_to_deg(absf(angle_difference(nodGuard.fltHeading, atan2(-vc3Way.x, -vc3Way.z))))


func _check_pulse() -> void:
	var arrAt: Array[Vector3] = _pair(5.0)
	_place_you(arrAt[0], arrAt[1])
	var nodHurt: TeamMate = nodSquad.arrMates[0]
	var nodFallen: TeamMate = nodSquad.arrMates[1]
	nodHurt.put_at(arrAt[1], 0.0)
	nodFallen.put_at(arrAt[0].lerp(arrAt[1], 0.5), 0.0)
	nodHurt.process_mode = Node.PROCESS_MODE_DISABLED
	nodFallen.process_mode = Node.PROCESS_MODE_DISABLED
	await _seconds(0.2)
	nodHurt.nodBody.fltHealth = 40.0
	nodFallen.nodBody.fltHealth = 1.0
	nodFallen.nodBody.take_hit(_hit(500.0))
	_full()
	await _dial("drow_ability", 2)
	await _seconds(0.3)
	_expect(absf(nodHurt.nodBody.fltHealth - 40.0 - resMagic.fltPulseHeals) < 1.0 and nodFallen.nodBody.bolDown, "Hold and scroll, the pulse: a mate 5 m off has %.0f health more; whoever is down stays down" % resMagic.fltPulseHeals)
	nodFallen.nodBody.get_up(1.0)
	nodHurt.nodBody.fltHealth = nodHurt.nodBody.fltMost
	nodHurt.process_mode = Node.PROCESS_MODE_INHERIT
	nodFallen.process_mode = Node.PROCESS_MODE_INHERIT


## In the healer: the skill is the tap still, and the spells come out of their own mana. In the heavy there is only the skill.
func _check_healer_key() -> void:
	var vc3Home: Vector3 = nodWorld.nodPlayer.nodWalker.global_position
	if not await _be(2):
		return
	_full()
	await _dial("drow_ability", 0)
	_expect(nodAbilities.arrWait[2] > 30.0 and nodSpells.arrMana[2 + 1] >= MagicSettings.FLT_POOL, "In the healer a tap is their healing wave, without mana")
	await _dial("drow_ability", 1)
	await _seconds(0.5)
	_expect(nodSpells.arrMana[3] < 70.0 and nodSpells.arrMana[0] >= MagicSettings.FLT_POOL, "Held, the pulse, from their mana and not yours")
	nodWorld.nodPlayer.fltCamPitch = 0.5
	nodRifle.intRounds = nodRifle.resSettings.intMagazine
	Input.action_press("drow_fire")
	await _seconds(0.1)
	nodSpells.cast(Spells.Kind.BOLT)
	var intWas: int = nodRifle.intRounds
	await _seconds(0.25)
	_expect(nodSpells.intCasts == Spells.Kind.BOLT and nodRifle.intRounds < intWas, "With the one-handed SMG they shoot while they cast")
	Input.action_release("drow_fire")
	if await _be(0):
		_expect(nodSpells.dial() == null, "The heavy has no spells")
		nodCheck.call("_tap", "drow_ability")
		await _seconds(0.1)
		_expect(nodAbilities.arrLeft[0] > 0.0, "And their skill on the key as before")
	await _be(DreamWalk.HOME)
	_place_you(vc3Home, vc3Home + Vector3.FORWARD) # Your body went up to where the team holds meanwhile.
	await _seconds(0.1)


func _check_by_themselves() -> void:
	resMagic.bolTeamCasts = true
	nodSquad.bolLoose = true
	var nodHealer: TeamMate = nodSquad.arrMates[2]
	var arrAt: Array[Vector3] = _pair(9.0)
	_full()
	nodSpells.arrBoltWait.fill(0.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	nodGuard.nodBody.fltMost = 1000.0
	nodGuard.nodBody.fltHealth = 1000.0
	_hide()
	for nodBolt: FireBolt in nodSpells.arrBolts:
		nodBolt.clear()
	var fltTook: float = await _sent_at(nodHealer, nodGuard, arrAt[0], func() -> bool: return nodSpells.arrBolts.any(func(nodBolt: FireBolt) -> bool: return nodBolt.bolFlies and nodBolt.nodBy == nodHealer.nodBody), 12.0)
	_expect(fltTook < 12.0, "The healer throws fire at a guard by themselves, after %.1f s" % fltTook)
	_expect(nodSpells.arrMana[3] >= resMagic.fltPulseCost and nodSpells.arrMana[3] < 90.0, "And keeps enough for a pulse: %.0f left" % nodSpells.arrMana[3])
	_clear_floor()
	nodSpells.arrMana[3] = 90.0
	nodSpells.arrRests.fill(0.0)
	var nodHurt: HitBody = nodSquad.arrMates[0].nodBody
	nodSquad.arrMates[0].put_at(nodWorld.nodNav.nearest(nodHealer.global_position + Vector3(1.0, 0.0, 1.0)), 0.0)
	await _seconds(0.1)
	nodHurt.fltHealth = 30.0
	nodHurt.fltSinceHurt = 0.0
	fltTook = await _until(func() -> bool: return nodHurt.fltHealth > 30.0 + resMagic.fltPulseHeals - 1.0, 4.0)
	_expect(fltTook < 2.0, "Somebody beside them is badly hurt: a pulse after %.1f s" % fltTook)
	resMagic.bolTeamCasts = false


func _check_page() -> void:
	var enmWas: KeysScreen.Page = KeysScreen.enmPage
	KeysScreen.enmPage = KeysScreen.Page.MAGIC
	var nodKeys: KeysScreen = KeysScreen.new()
	nodWorld.add_child(nodKeys)
	nodKeys.open()
	await _seconds(0.1)
	var arrSliders: Array[Node] = nodKeys.nodLists.find_children("*", "HSlider", true, false)
	_expect(arrSliders.size() == MagicSettings.dials().size() and nodKeys.nodLists.find_children("*", "CheckBox", true, false).size() == 2, "Tab has a page with %d sliders for it" % arrSliders.size())
	(arrSliders[1] as HSlider).value = 33.0
	MagicSettings.resShared = null # Read again from the file.
	_expect(is_equal_approx(resMagic.fltBoltCost, 33.0) and is_equal_approx(MagicSettings.shared().fltBoltCost, 33.0), "What you set there counts at once, and is kept")
	MagicSettings.resShared = resMagic
	nodKeys._reset()
	_expect(is_equal_approx(resMagic.fltBoltCost, 25.0), "And back as it came")
	nodKeys.queue_free()
	KeysScreen.enmPage = enmWas


func _check_off() -> void:
	resMagic.bolOn = false
	_full()
	await _dial("drow_ability", 0)
	_expect(nodSpells.intCasts < 0 and nodAbilities.fltNote > 0.0, "Magic off: the key says where the skills are, as before")
	if await _be(2):
		nodCheck.call("_tap", "drow_ability")
		await _seconds(0.1)
		_expect(nodAbilities.arrWait[2] > 30.0, "And the healer has their skill on it")
	await _be(DreamWalk.HOME)
	resMagic.bolOn = true
