class_name CheckSuppressors
extends CheckClasses
## The two Suppressors, for check_mission.gd ("suppress" for this alone): sticky foam and the snare, the brain jammer and the slow, both at once, the disease cloud, the lightning wand,
## what each costs, who resists, you being held yourself, and magic switched off. On the first floor, with guards put there.

var nodSpells: Spells
var resMagic: MagicSettings


func run() -> void:
	if not _expect(await _land(80.0), "Suppressors: on the roof"):
		return
	await _seconds(3.0)
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	nodSquad = nodWorld.nodSquad
	nodAbilities = nodSquad.nodAbilities
	nodSpells = nodWorld.nodSpells
	resMagic = MagicSettings.shared()
	for nodGuard: CorpGuard in mission().dicGuards.get(0, []):
		nodGuard.queue_free()
	mission().dicGuards[0] = []
	TeamClass.pick(0, "suppressor")
	TeamClass.pick(1, "magic_suppressor")
	nodSquad.apply_classes()
	Spells.caster_list(TeamClass.of("suppressor")).reset()
	Spells.caster_list(TeamClass.of("magic_suppressor")).reset()
	await _go_to_floor(1)
	await _check_you()
	nodSquad.bolLoose = false
	_still_team(true) # Or they down the guards this is tried on.
	await _check_tech()
	await _check_magic()
	await _check_shots()
	_still_team(false)
	_check_resisting()
	await _check_magic_off()
	_clear_floor()
	TeamClass.reset()
	nodSquad.apply_classes()


func _still_team(bolStill: bool) -> void:
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.set_physics_process(not bolStill)


## A spot for you and one for a guard with open floor round it: a patch there is a whole one.
func _open_pair(fltFar: float) -> Array[Vector3]:
	var arrBest: Array[Vector3] = _pair(fltFar)
	var fltMost: float = -1.0
	for intI: int in range(12):
		var arrAt: Array[Vector3] = _pair(fltFar)
		var fltOpen: float = float(int(nodWorld.nodFight.is_clear(arrAt[0] + Vector3.UP * 0.2, arrAt[1] + Vector3.UP * 0.2))) * 4.0
		for intJ: int in range(8):
			var vc3Round: Vector3 = arrAt[1] + Vector3.RIGHT.rotated(Vector3.UP, TAU * float(intJ) / 8.0) * 2.5
			fltOpen += float(int(nodWorld.nodFight.is_clear(arrAt[1] + Vector3.UP * 0.5, vc3Round + Vector3.UP * 0.5)))
		if fltOpen > fltMost:
			fltMost = fltOpen
			arrBest = arrAt
	return arrBest


## The fastest it goes on its way to somewhere else on the floor, for a second and a half.
func _pace_of(nodGuard: CorpGuard, vc3From: Vector3, vc3To: Vector3) -> float:
	nodGuard.put_at(vc3From, 0.0)
	nodGuard.velocity = Vector3.ZERO
	nodGuard.set_physics_process(true)
	var fltMost: Array[float] = [0.0]
	await _until(func() -> bool:
		nodGuard.go_to(vc3To)
		fltMost[0] = maxf(fltMost[0], Vector2(nodGuard.velocity.x, nodGuard.velocity.z).length())
		return false, 1.0)
	nodGuard.set_physics_process(false)
	return fltMost[0]


## The same effects on you.
func _check_you() -> void:
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var fltUsual: float = nodWorld.nodPlayer.nodWalker.fltWalkSpeed
	nodYou.objHinders.put(Hindrance.Kind.SNARE, 0.6, 1.0)
	await _seconds(0.1)
	_expect(absf(nodWorld.nodPlayer.nodWalker.fltWalkSpeed - fltUsual * 0.4) < 0.05, "Snared yourself, you walk at %.1f m/s instead of %.1f" % [nodWorld.nodPlayer.nodWalker.fltWalkSpeed, fltUsual])
	nodYou.objHinders.put(Hindrance.Kind.SLOW, 0.5, 9.0)
	nodRifle.intRounds = 1
	nodRifle.reload()
	var fltTook: float = await _until(func() -> bool: return not nodRifle.is_reloading(), 8.0)
	_expect(absf(fltTook - nodRifle.resSettings.fltReloadSeconds * 2.0) < 0.1, "Slowed, you take %.1f s to load" % fltTook)
	_expect(is_equal_approx(nodWorld.nodPlayer.nodWalker.fltWalkSpeed, fltUsual), "And the snare is over")
	nodYou.objHinders.clear()


func _check_tech() -> void:
	var arrAt: Array[Vector3] = _open_pair(7.0)
	if not await _be(0):
		return
	_expect(nodSpells.has_key() and not nodSpells.is_caster(1) and nodSpells.nodCasterDial.objList.arrChoices.size() == 3, "In the tech Suppressor: the shockwave, foam and the jammer, and no mana")
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1], false)
	nodGuard.set_physics_process(false)
	var vc3Far: Vector3 = arrAt[0]
	nodGuard.put_at(arrAt[1], 0.0)
	await _look_at(nodGuard.nodBody)
	nodCheck.set("bolSlowed", true)
	nodCheck.call("_press", "drow_ability", true)
	await _seconds(0.6)
	_expect(nodSpells.bolPoints and nodSpells.nodReach.visible and nodSpells.vc3Spot.distance_to(arrAt[1]) < 0.6, "Held: a ring round the guard's feet, where the foam will go")
	nodCheck.call("_press", "drow_ability", false)
	await _seconds(1.2)
	nodCheck.set("bolSlowed", false)
	var objHinders: Hindrance = nodGuard.nodBody.objHinders
	_expect(nodSpells.arrCans[1] == resMagic.intCans - 1 and absf(objHinders.legs() - 0.35) < 0.01 and objHinders.wits() >= 1.0, "Foam: one can less, and it holds the guard")
	_expect(nodGuard.bolAlert, "It heard it land")
	var fltHeld: float = await _pace_of(nodGuard, arrAt[1], vc3Far)
	_expect(fltHeld < nodGuard.resFighter.fltWalk * 0.45 and fltHeld > 0.2, "On its guard it gets through the foam at %.1f m/s, where it walks at %.1f" % [fltHeld, nodGuard.resFighter.fltWalk])
	nodWorld.nodOrigin._shift(300, -200)
	await _seconds(0.3)
	_expect(nodSpells.arrFields.any(func(nodField: SnareField) -> bool: return nodField.holds(nodGuard.global_position)), "It stays there when the floating origin moves")
	nodCheck.call("_tap", "drow_ability") # So that the next has to be another.
	nodAbilities.arrWait[0] = 0.0
	# Your own team walks through.
	var nodMate: TeamMate = nodSquad.arrMates[1]
	nodMate.put_at(nodGuard.global_position, 0.0)
	await _seconds(0.3)
	_expect(nodMate.nodBody.objHinders.legs() >= 1.0, "It doesn't hold your own team")
	# The jammer, on top of that.
	await _dial("drow_ability", 2)
	await _seconds(0.5)
	_expect(nodSpells.arrJams[1] > 0.0 and absf(objHinders.wits() - 0.5) < 0.01 and objHinders.legs() < 1.0, "The brain jammer as well: it is held and slowed")
	_expect(nodSpells.nodMarks.multimesh.visible_instance_count == 1, "A ring over its head shows it")
	nodSpells.cast(Spells.Kind.JAMMER)
	_expect(nodSpells.intCasts < 0 and nodSpells.strNote.contains("more"), "Not again yet: %s" % nodSpells.strNote)
	await _be(DreamWalk.HOME)
	_expect(nodSpells.arrJams[1] > 0.0, "You leave: it goes on")
	var fltTook: float = await _until(func() -> bool: return objHinders.wits() >= 1.0, 12.0)
	_expect(fltTook > 5.0 and fltTook < 9.0 and nodSpells.arrJamWait[1] > 10.0, "Until it is over after %.1f s, and it has to charge" % fltTook)
	fltTook = await _until(func() -> bool: return objHinders.legs() >= 1.0, 14.0)
	_expect(fltTook > 1.0 and fltTook < 13.0, "The foam is gone too, %.1f s later" % fltTook)
	_clear_floor()


func _check_magic() -> void:
	var arrAt: Array[Vector3] = _open_pair(7.0)
	if not await _be(1):
		return
	nodSpells.arrMana.fill(100.0)
	_expect(nodSpells.is_caster(2) and nodRifle.objGun.strKey == "lightning_wand" and nodRifle.objHold.bolOneHand, "In the magic Suppressor: mana, and a lightning wand in one hand")
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	await _look_at(nodGuard.nodBody)
	await _pull()
	await _seconds(0.1)
	_expect(nodGuard.fltStun > 1.5 and nodGuard.nodBody.share() < 1.0, "The wand stuns a guard for %.1f s" % nodGuard.fltStun)
	nodGuard.fltStun = 0.0
	nodGuard.nodBody.fltHealth = 100.0
	var objHinders: Hindrance = nodGuard.nodBody.objHinders
	await _dial("drow_ability", 1)
	await _seconds(0.8)
	await _look_at(nodGuard.nodBody)
	await _dial("drow_ability", 2)
	await _seconds(0.5)
	_expect(objHinders.legs() < 0.4 and objHinders.wits() < 0.6, "Snare and slow: both at once")
	_expect(nodSpells.arrMana[2] > 48.0 and nodSpells.arrMana[2] < 65.0 and nodSpells.arrMana[0] >= 100.0, "For half of their mana, and none of yours: %.0f left" % nodSpells.arrMana[2])
	nodSpells.arrMana[2] = 10.0
	nodSpells.cast(Spells.Kind.SNARE)
	_expect(nodSpells.intCasts < 0 and nodSpells.strNote.contains("mana"), "Too little: %s" % nodSpells.strNote)
	_clear_floor()
	# The disease.
	arrAt = _open_pair(7.0)
	_place_you(arrAt[0], arrAt[1])
	nodGuard = _foe(arrAt[0], arrAt[1], false)
	nodGuard.set_physics_process(false)
	nodSpells.arrMana[2] = 100.0
	await _look_at(nodGuard.nodBody)
	await _dial("drow_ability", 3)
	# It finds the walls on another thread, which goes by the clock on the wall: with the game's running ahead, and the city still being made on the others, that can look like long.
	await _until(func() -> bool: return nodSpells.arrLobs.all(func(nodLob: Lob) -> bool: return nodLob.is_idle()) and nodSpells.intCasts < 0, 60.0)
	var fltTook: float = await _until(func() -> bool: return nodGrenades.is_in_disease(nodGuard.nodBody.eye()), 8.0)
	_expect(fltTook < 5.0, "A disease cloud is round a guard %.1f s after it came out" % fltTook)
	_expect(not nodGrenades.is_in_tear_gas(nodGuard.nodBody.eye()), "It is no tear gas")
	var nodMate: TeamMate = nodSquad.arrMates[0]
	nodMate.put_at(nodGuard.global_position, 0.0)
	nodMate.nodBody.fltHealth = nodMate.nodBody.fltMost
	nodGuard.set_physics_process(true)
	nodGuard.stun(3.0) # So that it stays in it.
	nodGuard.nodBody.fltHealth = 100.0
	await _seconds(2.5)
	var fltIn: float = nodGuard.nodBody.fltHealth
	_expect(fltIn < 95.0 and fltIn > 60.0 and nodGuard.fltSick > 3.0, "It has %.0f health after 2.5 s" % fltIn)
	_expect(nodMate.nodBody.share() >= 1.0, "Your own team takes nothing from it")
	for nodCloud: GasCloud in nodGrenades.dicClouds[Grenades.Kind.DISEASE]:
		nodCloud.clear_all()
	await _seconds(resMagic.fltClings + 1.0)
	var fltAfter: float = nodGuard.nodBody.fltHealth
	await _seconds(2.0)
	_expect(fltAfter < fltIn - 15.0 and is_equal_approx(nodGuard.nodBody.fltHealth, fltAfter), "Out of it, it loses %.0f more, and then no more" % (fltIn - fltAfter))
	_clear_floor()
	await _be(DreamWalk.HOME)


## How many shots a guard gets off at you, as it is and slowed.
func _check_shots() -> void:
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var arrShots: Array[int] = [0, 0]
	var arrFirst: Array[float] = [0.0, 0.0]
	for intI: int in range(8): # Four of each: how long one takes is chance, and two were too few.
		var intWhich: int = intI % 2
		var arrAt: Array[Vector3] = _pair(9.0)
		var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
		nodGuard.fltCoverWait = INF
		if intWhich == 1:
			nodGuard.nodBody.objHinders.put(Hindrance.Kind.SLOW, 0.5, 20.0)
		var intBefore: int = arrShots[intWhich]
		var cbShot: Callable = func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void: arrShots[intWhich] += int(nodBy == nodGuard.nodBody)
		nodWorld.nodCombat.flew.connect(cbShot)
		nodGuard.hear(nodYou, nodYou.eye())
		arrFirst[intWhich] += await _until(func() -> bool: return arrShots[intWhich] > intBefore, 6.0)
		await _seconds(7.0)
		nodWorld.nodCombat.flew.disconnect(cbShot)
		_clear_floor()
	_expect(arrFirst[1] > arrFirst[0] * 1.4, "Slowed, a guard's first shot comes after %.1f s instead of %.1f" % [arrFirst[1] * 0.25, arrFirst[0] * 0.25])
	_expect(float(arrShots[1]) < float(arrShots[0]) * 0.75 and arrShots[1] > 0, "And it shoots less: %d rounds instead of %d" % [arrShots[1], arrShots[0]])


## For bosses, later.
func _check_resisting() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1], false)
	var objHinders: Hindrance = nodGuard.nodBody.objHinders
	objHinders.arrResists = [1.0, 0.5]
	nodGuard.resFighter = nodGuard.resFighter.duplicate() as FighterSettings
	nodGuard.resFighter.fltResistsStun = 1.0
	nodGuard.stun(5.0)
	_expect(not objHinders.put(Hindrance.Kind.SNARE, 0.65, 2.0) and objHinders.legs() >= 1.0 and nodGuard.fltStun <= 0.0, "Somebody who resists is neither snared nor stunned")
	objHinders.put(Hindrance.Kind.SLOW, 0.5, 2.0)
	_expect(is_equal_approx(objHinders.wits(), 0.75), "Or only half slowed")
	objHinders.clear()
	objHinders.fltResistsJammer = 1.0
	_expect(not objHinders.jam(0.5, 2.0) and objHinders.put(Hindrance.Kind.SLOW, 0.5, 2.0), "Or proof against the jammer alone")
	_clear_floor()


func _check_magic_off() -> void:
	resMagic.bolOn = false
	for nodMate: TeamMate in nodSquad.arrMates: # The guards shot at them too.
		nodMate.nodBody.get_up(1.0)
	if await _be(0):
		_expect(nodSpells.has_key(), "Magic off: the tech Suppressor has their things")
	if await _be(1):
		nodCheck.call("_tap", "drow_ability")
		await _seconds(0.1)
		_expect(not nodSpells.has_key() and nodAbilities.arrWait[1] > 30.0, "And the magic one only their shockwave")
	await _be(DreamWalk.HOME)
	resMagic.bolOn = true
	nodSpells.refill()
	_expect(nodSpells.arrCans[1] == resMagic.intCans and nodSpells.arrJamWait[1] <= 0.0 and nodSpells.arrFields.all(func(nodField: SnareField) -> bool: return nodField.is_idle()), "For another go everything is back, and nothing is left on the floor")
