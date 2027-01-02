class_name CheckHolds
extends CheckSuppressors
## The guards' own Suppressors, for check_mission.gd ("holds" for this alone): a mage's snare and slow on you and the team, getting out of the ring, breaking the spell, the thorns that wither with the mage,
## a necromancer's tap that empties one, the tech one's foam and brain jammer, jumping out of a body that is held, and how many of them there are. On the first floor, with guards put there.

var nodHolds: GuardHolds
var resHold: HoldSettings = HoldSettings.shared()


func run() -> void:
	if not _expect(await _land(80.0), "Enemy Suppressors: on the roof"):
		return
	await _seconds(3.0)
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	nodSquad = nodWorld.nodSquad
	nodAbilities = nodSquad.nodAbilities
	nodSpells = nodWorld.nodSpells
	resMagic = MagicSettings.shared()
	nodHolds = mission().nodHolds
	TeamClass.pick(0, "necromancer")
	nodSquad.apply_classes()
	await _go_to_floor(1)
	nodSquad.bolLoose = false
	_still_team(true)
	await _check_snare()
	await _check_ways_out()
	await _check_slow()
	await _check_tapped()
	await _check_foam()
	await _check_jammer()
	_still_team(false)
	_check_shares()
	_clear_floor()
	nodHolds.clear()
	_expect(nodHolds.arrFields.all(func(nodField: SnareField) -> bool: return nodField.is_idle()) and nodHolds.is_free(), "For another go nothing of theirs is left")
	nodWorld.nodPlayer.nodBody.objHinders.clear()
	TeamClass.reset()
	nodSquad.apply_classes()


## One who knows of you, in the open, and stays there. You are across from it.
func _one(enmKind: CorpGuard.Kind, arrAt: Array[Vector3]) -> GuardSuppressor:
	_clear_floor()
	nodHolds.clear()
	nodWorld.nodPlayer.nodBody.objHinders.clear()
	_place_you(arrAt[0], arrAt[1])
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var nodOut: GuardSuppressor = GuardSuppressor.make(enmKind) as GuardSuppressor
	nodOut.setup_guard(nodWorld.nodTower, mission().intHere, nodWorld.nodFight, nodWorld.nodNav, enmKind)
	mission().add_child(nodOut)
	var vc3Way: Vector3 = arrAt[0] - arrAt[1]
	nodOut.put_at(arrAt[1], atan2(-vc3Way.x, -vc3Way.z))
	nodOut.fltCoverWait = INF
	mission().dicGuards[mission().intHere].append(nodOut)
	nodOut.hear(nodYou, nodYou.eye())
	return nodOut


## How long until it does that, seconds, of which only those count in which it sees you: it may step behind something on its way.
func _begins(nodGuard: GuardSuppressor, enmTrick: GuardSuppressor.Trick) -> float:
	var fltHidden: Array[float] = [0.0]
	var fltAll: float = await _until(func() -> bool:
		if not nodGuard.bolSees:
			fltHidden[0] += nodWorld.get_physics_process_delta_time()
		return nodGuard.enmTrick == enmTrick, 20.0)
	return 99.0 if nodGuard.enmTrick != enmTrick else fltAll - fltHidden[0]


func _you() -> HitBody:
	return nodWorld.nodPlayer.nodBody


func _check_snare() -> void:
	var nodWalker: WalkController = nodWorld.nodPlayer.nodWalker
	var fltUsual: float = nodWalker.fltWalkSpeed
	var nodMage: GuardSuppressor = _one(CorpGuard.Kind.MAGE, _open_pair(9.0))
	_you().objHinders.put(Hindrance.Kind.SLOW, 0.1, 6.0) # So that it has to be the snare.
	var fltTook: float = await _begins(nodMage, GuardSuppressor.Trick.SNARE)
	_expect(fltTook < 6.0 and nodHolds.threat_to(_you().global_position) == nodMage, "A mage's hand comes up after %.1f s, with a ring round your feet" % fltTook)
	_expect(nodHolds.bolToldMage and mission().strNote.contains("mage"), "You are told: %s" % mission().strNote)
	var intRounds: int = nodMage.intRounds
	fltTook = await _until(func() -> bool: return nodMage.enmTrick == GuardSuppressor.Trick.NONE, 4.0)
	var bolHeldFire: bool = nodMage.intRounds == intRounds
	fltTook += await _until(func() -> bool: return _you().objHinders.is_on(Hindrance.Kind.SNARE), 4.0)
	_expect(fltTook > 1.0 and fltTook < 2.5 and bolHeldFire, "You stand there: %.1f s later you are snared, and it didn't shoot meanwhile" % fltTook)
	await _seconds(0.2)
	_expect(absf(nodWalker.fltWalkSpeed - fltUsual * (1.0 - resHold.fltSnareBy * 0.01)) < 0.05, "You walk at %.1f m/s instead of %.1f" % [nodWalker.fltWalkSpeed, fltUsual])
	_expect(nodMage.fltMana < resHold.fltMana - resHold.fltSnareCost + 10.0, "It has %.0f mana left" % nodMage.fltMana)
	var nodMate: TeamMate = nodSquad.arrMates[1]
	nodMate.put_at(_you().global_position, 0.0)
	nodMage.put_at(_you().global_position, 0.0)
	await _seconds(0.3)
	_expect(nodMate.nodBody.objHinders.legs() < 0.5 and nodMage.nodBody.objHinders.legs() >= 1.0, "The thorns hold a team mate too, and not a guard")
	_expect(nodMate.spot_cost(_you().global_position, _you().global_position + Vector3.FORWARD * 9.0) == INF, "A mate looks for no cover in them")
	nodWorld.nodOrigin._shift(300, -200)
	await _seconds(0.3)
	_expect(nodHolds.is_held(_you().global_position), "They stay there when the floating origin moves")
	# Out of the body that is held.
	nodMate.put_at(nodWorld.nodTower.stairs_foot(0), 0.0)
	await _seconds(0.6)
	if await _be(1):
		_expect(_you().objHinders.legs() >= 1.0 and nodSquad.nodDream.home_body().objHinders.legs() < 0.5, "You jump into a mate who stands clear: you are free, and your own body is still held")
	await _be(DreamWalk.HOME)
	nodMate.put_at(nodSquad.arrMates[0].global_position, 0.0) # Up the stairs, out of the way, or the next guards go for it instead of you.
	nodMage.nodBody.take_hit(_hit(500.0))
	fltTook = await _until(func() -> bool: return not _you().objHinders.is_on(Hindrance.Kind.SNARE), 4.0)
	_expect(fltTook < 1.9, "The mage goes down: the thorns are gone %.1f s later" % fltTook)
	_expect(not nodMage.nodGlow.visible, "And no hand glows")


func _check_ways_out() -> void:
	var arrAt: Array[Vector3] = _open_pair(9.0)
	var nodMage: GuardSuppressor = _one(CorpGuard.Kind.MAGE, arrAt)
	_you().objHinders.put(Hindrance.Kind.SLOW, 0.1, 8.0)
	await _begins(nodMage, GuardSuppressor.Trick.SNARE)
	_place_you(nodWorld.nodNav.nearest(arrAt[0] + (arrAt[0] - arrAt[1]).normalized() * 0.1 + (arrAt[1] - arrAt[0]).normalized() * 5.0), arrAt[1])
	await _seconds(2.6)
	_expect(nodHolds.is_held(arrAt[0]) and not _you().objHinders.is_on(Hindrance.Kind.SNARE), "You get out of the ring: it comes up where you were, and doesn't hold you")
	nodMage = _one(CorpGuard.Kind.MAGE, arrAt)
	await _until(func() -> bool: return nodMage.enmTrick != GuardSuppressor.Trick.NONE, 12.0)
	await _seconds(0.4)
	nodMage.nodBody.take_hit(_hit(10.0))
	_expect(nodMage.enmTrick == GuardSuppressor.Trick.NONE and nodHolds.threat_to(_you().global_position) == null, "You hit it while the hand is up: the ring is gone")
	await _seconds(2.0)
	_expect(not nodHolds.is_held(_you().global_position) and _you().objHinders.wits() >= 1.0 and nodMage.enmTrick == GuardSuppressor.Trick.NONE and nodMage.fltMana >= resHold.fltMana - 1.0, "Nothing comes of it, and nothing new for a while")
	nodMage = _one(CorpGuard.Kind.MAGE, arrAt)
	await _until(func() -> bool: return nodMage.enmTrick != GuardSuppressor.Trick.NONE, 12.0)
	nodMage.dazzle(2.0)
	await _seconds(0.1)
	_expect(nodMage.enmTrick == GuardSuppressor.Trick.NONE, "A flashbang breaks it too")


func _check_slow() -> void:
	var nodMage: GuardSuppressor = _one(CorpGuard.Kind.MAGE, _open_pair(9.0))
	_you().objHinders.put(Hindrance.Kind.SNARE, 0.1, 6.0)
	await _begins(nodMage, GuardSuppressor.Trick.SLOW)
	await _until(func() -> bool: return _you().objHinders.is_on(Hindrance.Kind.SLOW), 4.0)
	_expect(absf(_you().objHinders.wits() - (1.0 - resHold.fltSlowBy * 0.01)) < 0.01, "A slow: you load and shoot at %.0f%%" % (_you().objHinders.wits() * 100.0))
	nodMage.process_mode = Node.PROCESS_MODE_DISABLED
	var fltTook: float = await _until(func() -> bool: return not _you().objHinders.is_on(Hindrance.Kind.SLOW), 12.0)
	_expect(absf(fltTook - resHold.fltSlowLasts) < 0.2, "For %.1f s" % fltTook)


## A necromancer takes the magic in one.
func _check_tapped() -> void:
	var nodMage: GuardSuppressor = _one(CorpGuard.Kind.MAGE, _open_pair(9.0))
	nodSpells.arrMana[1] = 10.0
	await _until(func() -> bool: return nodMage.enmTrick != GuardSuppressor.Trick.NONE, 12.0)
	nodSquad.nodNecromancy._tap_magic(0, nodMage.nodBody)
	await _seconds(0.1)
	_expect(nodSpells.arrMana[1] >= 9.0 + resMagic.fltMagicTapGives and nodMage.bolEmpty and nodMage.enmTrick == GuardSuppressor.Trick.NONE, "A necromancer taps the magic in a mage: %.0f mana, twice an ordinary guard's, and the spell breaks" % nodSpells.arrMana[1])
	var bolCast: Array[bool] = [false]
	await _until(func() -> bool:
		bolCast[0] = bolCast[0] or nodMage.enmTrick != GuardSuppressor.Trick.NONE
		return bolCast[0], 10.0)
	_expect(not bolCast[0] and nodMage.fltMana <= 0.0 and nodMage.intRounds < nodMage.resFighter.resRifle.intMagazine, "It never casts again, and still has its pistol")
	_expect(is_equal_approx(nodMage.nodPerson.objHold.fltMuzzle, RifleModel.hold_of(RifleSettings.Look.PISTOL).fltMuzzle), "Which is what it holds")


func _check_foam() -> void:
	var nodTech: GuardSuppressor = _one(CorpGuard.Kind.TECH, _open_pair(12.0))
	var fltTook: float = await _begins(nodTech, GuardSuppressor.Trick.FOAM)
	await _until(func() -> bool: return _you().objHinders.is_on(Hindrance.Kind.SNARE), 4.0)
	_expect(fltTook < 6.0 and absf(_you().objHinders.legs() - 0.45) < 0.01 and nodTech.intCans == resHold.intCans - 1, "The tech one throws foam after %.1f s: you are held, and it has %d can left" % [fltTook, nodTech.intCans])
	nodTech.nodBody.take_hit(_hit(500.0))
	await _seconds(2.5)
	_expect(nodHolds.is_held(_you().global_position), "It goes down: the foam stays")
	fltTook = await _until(func() -> bool: return not nodHolds.is_held(_you().global_position), 14.0)
	_expect(fltTook < resHold.fltFoamLasts, "Until it is gone by itself")


func _check_jammer() -> void:
	var arrAt: Array[Vector3] = _open_pair(6.0)
	var nodTech: GuardSuppressor = _one(CorpGuard.Kind.TECH, arrAt)
	nodTech.intCans = 0
	var fltTook: float = await _until(func() -> bool: return nodTech.is_jamming(), 6.0)
	_expect(fltTook > resHold.fltJamWarms and fltTook < 4.0, "Its brain jammer whines and starts after %.1f s" % fltTook)
	await _seconds(0.1)
	_expect(absf(_you().objHinders.wits() - 0.6) < 0.01 and nodHolds.jammer_at(_you()) == nodTech and nodHolds.bolToldJammer, "You are slowed near it, and told: %s" % mission().strNote)
	nodTech.put_at(arrAt[1], nodTech.rotation.y) # It has come nearer.
	var nodWall: StaticBody3D = _wall(arrAt[0].lerp(arrAt[1], 0.5), arrAt[1])
	nodTech.fltJam = 5.0
	await _seconds(0.7)
	_expect(nodTech.is_jamming() and not nodTech.bolSees and _you().objHinders.wits() < 1.0, "With a wall between you, still")
	nodWall.queue_free()
	_hide()
	await _until(func() -> bool: return not nodHolds.is_round(_you(), nodTech.global_position, resHold.fltJamReach) and _you().objHinders.wits() >= 1.0, 1.0)
	_expect(nodHolds.is_round(_you(), nodTech.global_position, resHold.fltJamReach) or _you().objHinders.wits() >= 1.0, "Further off than it reaches, no more")
	_place_you(arrAt[0], arrAt[1])
	nodTech.fltJam = 3.0
	await _seconds(0.2)
	nodTech.set_physics_process(true)
	nodTech.stun(1.0)
	await _seconds(0.6)
	_expect(not nodTech.is_jamming() and nodTech.fltJamWait > 15.0 and _you().objHinders.wits() >= 1.0, "A stun puts it out, and it has to charge")


func _check_shares() -> void:
	var resSettings: TowerMissionSettings = mission().resSettings
	var arrWas: Array[float] = [resSettings.fltMages, resSettings.fltTechs, resSettings.fltVeterans]
	_expect(arrWas[0] == 0.0 and arrWas[1] == 0.0, "A mission by itself has none of them")
	resSettings.fltMages = 0.16
	resSettings.fltTechs = 0.08
	resSettings.fltVeterans = 0.35
	var arrMany: Array[int] = [0, 0, 0, 0, 0]
	var intMost: int = 0
	var intLeast: int = 9
	var bolPairs: bool = true
	for intI: int in range(300):
		var arrKinds: Array[CorpGuard.Kind] = resSettings.kinds_for(9)
		for enmKind: CorpGuard.Kind in arrKinds:
			arrMany[enmKind] += 1
		intMost = maxi(intMost, arrKinds.count(CorpGuard.Kind.MAGE) + arrKinds.count(CorpGuard.Kind.TECH))
		intLeast = mini(intLeast, arrKinds.count(CorpGuard.Kind.SECURITY))
		bolPairs = bolPairs and arrKinds.size() == 9 and arrKinds.count(CorpGuard.Kind.VETERAN) % 2 == 0 and arrKinds.rfind(CorpGuard.Kind.VETERAN) == arrKinds.count(CorpGuard.Kind.VETERAN) - 1
	resSettings.fltMages = arrWas[0]
	resSettings.fltTechs = arrWas[1]
	resSettings.fltVeterans = arrWas[2]
	_expect(intMost == resHold.intMost and intLeast >= 3 and bolPairs, "With them, on a floor of 9: %.1f mages and %.1f tech ones, %d at most, %d ordinary guards at least" % [arrMany[3] / 300.0, arrMany[4] / 300.0, intMost, intLeast])
