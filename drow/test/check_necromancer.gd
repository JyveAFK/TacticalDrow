class_name CheckNecromancer
extends CheckClasses
## The necromancer and their pets, for check_mission.gd ("necro" for this alone): raising one and the room, what keeping them costs and how that rises, both taps and how they are shared, the orders,
## pets in a fight, taking them back in, what a necromancer does without you, and nothing being left of it afterwards. On the first floor, with guards put there.

var nodSpells: Spells
var resMagic: MagicSettings
var nodNecro: Necromancy
var nodPack: PetPack


func run() -> void:
	if not _expect(await _land(80.0), "Necromancer: on the roof"):
		return
	await _seconds(3.0)
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	nodSquad = nodWorld.nodSquad
	nodAbilities = nodSquad.nodAbilities
	nodSpells = nodWorld.nodSpells
	resMagic = MagicSettings.shared()
	nodNecro = nodSquad.nodNecromancy
	nodPack = nodSquad.arrPacks[0]
	for nodGuard: CorpGuard in mission().dicGuards.get(0, []):
		nodGuard.queue_free()
	mission().dicGuards[0] = []
	TeamClass.pick(0, "necromancer")
	nodSquad.apply_classes()
	Spells.caster_list(TeamClass.of("necromancer")).reset()
	PetPack.orders_list().reset()
	await _go_to_floor(1)
	for nodMate: TeamMate in nodSquad.arrMates: # Or they down the guards this is tried on.
		nodMate.set_physics_process(false)
	await _check_raising()
	await _check_orders()
	await _check_keeping()
	await _check_taps()
	await _check_boosts()
	await _check_attack()
	await _check_room()
	await _check_without_you()
	await _check_gone()
	for nodMate: TeamMate in nodSquad.arrMates:
		nodMate.set_physics_process(true)
	_clear_floor()
	TeamClass.reset()
	nodSquad.apply_classes()


## You stay in them as long as it takes, and nobody shoots your own body meanwhile.
func _seconds(fltLong: float) -> void:
	for intI: int in range(ceili(fltLong * 60.0)):
		_rest()
		await nodWorld.get_tree().physics_frame


func _until(cbTrue: Callable, fltMost: float) -> float:
	var fltTook: float = 0.0
	while not bool(cbTrue.call()) and fltTook < fltMost:
		_rest()
		await nodWorld.get_tree().physics_frame
		fltTook += 1.0 / 60.0
	return fltTook


func _rest() -> void:
	if nodSquad != null:
		nodSquad.nodDream.arrRest.fill(1.0)
		if nodSquad.nodDream.is_out():
			nodSquad.nodDream.home_body().fltHealth = nodSquad.nodDream.home_body().fltMost


## Somebody who fell there a while ago.
func _fallen(vc3At: Vector3) -> CorpGuard:
	var nodGuard: CorpGuard = _guard(vc3At, vc3At + Vector3.RIGHT)
	nodGuard.nodBody.take_hit(_hit(1000.0))
	nodGuard.nodBody.fltSinceHurt = 10.0
	return nodGuard


func _full() -> void:
	nodSpells.arrMana[1] = nodSpells.pool(1)


## One that lasts, without the time it takes.
func _pet_at(vc3At: Vector3) -> Pet:
	var nodPet: Pet = nodNecro.raise(0, _fallen(vc3At), resMagic.fltRaisedHealth, INF)
	await _until(func() -> bool: return not nodPet.bolLies and not nodPet.nodPerson.is_rising(), 3.0)
	return nodPet


func _drop_them() -> void:
	nodPack.drop_all()
	await _seconds(0.2)


func _check_raising() -> void:
	var arrAt: Array[Vector3] = _pair(4.0)
	if not await _be(0):
		return
	_place_you(arrAt[0], arrAt[1])
	_full()
	_expect(nodSpells.is_caster(1) and nodSpells.nodCasterDial.objList.arrChoices.size() == 5 and nodSpells.nodCasterDial.objList.arrChoices[0].intWhich == Spells.Kind.RAISE, "In the necromancer: five things on the key, raising one is the tap")
	_expect(nodSquad.nodDial.objList == Squad.orders_list(), "Without pets the orders' key is the team's")
	nodSpells.cast(Spells.Kind.RAISE)
	_expect(nodSpells.intCasts < 0 and nodSpells.strNote.contains("Nobody"), "No body: %s" % nodSpells.strNote)
	nodAbilities.use()
	_expect(nodAbilities.arrWait[0] <= 0.0 and nodAbilities.strNote.contains("Nobody"), "Nor for the room, and that skill stays ready")
	var nodGuard: CorpGuard = _fallen(arrAt[1])
	await _look_at(nodGuard.nodBody)
	await _dial("drow_ability", 0)
	await _seconds(1.0)
	_expect(nodSpells.is_raising(0) and nodPack.is_empty() and nodNecro.nodRite.visible, "It takes a while")
	_place_you(arrAt[0] + (arrAt[0] - arrAt[1]) * 1.2, arrAt[1])
	await _seconds(0.2)
	_expect(nodSpells.intCasts < 0 and nodSpells.mana() > 90.0 and not nodGuard.bolRaised, "You go off: nothing comes of it, and it costs nothing")
	_place_you(arrAt[0], arrAt[1])
	await _look_at(nodGuard.nodBody)
	await _dial("drow_ability", 0)
	var fltTook: float = await _until(func() -> bool: return not nodPack.is_empty(), 6.0)
	_expect(absf(fltTook - resMagic.fltRaiseTakes) < 0.3 and nodSpells.mana() < 65.0, "After %.1f s one gets up, for %.0f mana" % [fltTook, resMagic.fltRaiseCost])
	if nodPack.is_empty():
		return
	var nodPet: Pet = nodPack.arrPets[0]
	await _until(func() -> bool: return not nodPet.bolLies and nodPet.nodPerson.fltRises < 0.0, 4.0)
	_expect(nodPet.strCalled != "" and is_equal_approx(nodPet.nodBody.fltMost, 150.0) and not nodPet.bolLies and nodPet.nodPerson.fltRises < 0.0 and nodPet.resFighter.resRifle == nodGuard.resFighter.resRifle,
			"%s is on their feet, with %.0f health and their own rifle" % [nodPet.strCalled, nodPet.nodBody.fltMost])
	_expect(nodGuard.bolRaised and nodNecro.bodies_near(arrAt[1], 9.0).is_empty(), "There is no body left to raise")
	mission()._rest(1, true)
	mission()._rest(1, false)
	_expect(not nodGuard.visible and nodGuard.process_mode == Node.PROCESS_MODE_DISABLED, "Nor once the floor has been gone and is back")
	_expect(nodSquad.nodDial.objList == PetPack.orders_list(), "With a pet the orders' key is theirs")


func _check_orders() -> void:
	if nodPack.is_empty():
		return
	var nodPet: Pet = nodPack.arrPets[0]
	var arrAt: Array[Vector3] = _pair(9.0)
	_place_you(arrAt[0], arrAt[1])
	nodPet.put_at(arrAt[0], 0.0)
	_full()
	await _seconds(0.1) # Until you are where you were put.
	var vc3To: Vector3 = arrAt[1] + Vector3.UP * 0.05 - nodWorld.nodPlayer.nodCamera.global_position
	nodWorld.nodPlayer.fltCamPitch = atan2(vc3To.y, Vector2(vc3To.x, vc3To.z).length())
	await _seconds(0.2)
	nodCheck.set("bolSlowed", true)
	await _dial("drow_orders", 2)
	nodCheck.set("bolSlowed", false)
	_expect(nodPack.enmOrder == PetPack.Order.MOVE and nodPack.nodMarker.visible and nodSquad.enmOrder == Squad.Order.HOLD, "Move there: the pet's order, not the team's")
	var fltTook: float = await _until(func() -> bool: return nodPet.global_position.distance_to(nodPack.vc3Point) < 0.9, 10.0)
	_expect(fltTook < 9.0, "It is there after %.1f s" % fltTook)
	await _dial("drow_orders", 0)
	fltTook = await _until(func() -> bool: return nodPet.global_position.distance_to(arrAt[0]) < 4.0, 10.0)
	_expect(nodPack.enmOrder == PetPack.Order.FOLLOW and fltTook < 9.0, "Follow me: with you after %.1f s" % fltTook)
	await _dial("drow_orders", 3)
	var vc3Was: Vector3 = nodPet.global_position
	_place_you(arrAt[1], arrAt[0])
	await _seconds(3.0)
	_expect(nodPack.enmOrder == PetPack.Order.WAIT and nodPet.global_position.distance_to(vc3Was) < 1.5, "Wait here: it stays while you go")
	await _dial("drow_orders", 4)
	_expect(nodSquad.enmOrder == Squad.Order.FOLLOW and nodPack.enmOrder == PetPack.Order.WAIT, "Further on the same key are the team's")
	nodSquad.order(Squad.Order.HOLD, arrAt[0])
	nodWorld.nodOrigin._shift(300, -200)
	await _seconds(1.0)
	_expect(nodPet.global_position.distance_to(nodWorld.nodPlayer.nodWalker.global_position) < 11.0 and nodPack.arrPets.size() == 1, "The floating origin moves, and it with you")
	nodPack.order(PetPack.Order.FOLLOW)
	var vc3Up: Vector3 = nodWorld.nodTower.pad().origin
	nodPet.put_at(nodWorld.nodNav.nearest(vc3Up), 0.0)
	nodPack.arrPets[0].global_position += Vector3.UP * 12.0
	fltTook = await _until(func() -> bool: return nodPack.intFetched > 0, 8.0)
	_expect(fltTook < 8.0 and nodPet.global_position.distance_to(nodWorld.nodPlayer.nodWalker.global_position) < 15.0, "Floors away it turns up behind you")


func _check_keeping() -> void:
	if nodPack.is_empty():
		return
	var nodPet: Pet = nodPack.arrPets[0]
	_full()
	nodPet.fltTired = 0.0
	var fltFirst: float = nodNecro.cost_of(nodPet)
	nodPet.fltTired = 120.0
	var fltLater: float = nodNecro.cost_of(nodPet)
	_expect(fltFirst > 1.0 and fltLater > fltFirst * 2.5 and fltFirst < nodNecro.comes_back(0) and fltLater > nodNecro.comes_back(0), "It costs %.1f mana a second, two minutes later %.1f; %.1f come back" % [fltFirst, fltLater, nodNecro.comes_back(0)])
	await _seconds(4.0)
	_expect(nodSpells.arrMana[1] < nodSpells.pool(1) - 2.0, "So the mana goes down: %.0f" % nodSpells.arrMana[1])
	nodSpells.arrMana[1] = 0.0
	nodPet.fltTired = 600.0
	var fltTook: float = await _until(func() -> bool: return nodPack.is_empty(), 15.0)
	_expect(fltTook > resMagic.fltStarves - 0.5 and fltTook < resMagic.fltStarves * 1.6, "Out of mana it drops after %.1f s" % fltTook)
	_expect(nodSquad.nodDial.objList == Squad.orders_list() or await _until(func() -> bool: return nodSquad.nodDial.objList == Squad.orders_list(), 0.2) < 0.2, "And the key is the team's again")
	await _seconds(Pet.FLT_LIES + 0.5)
	_expect(not is_instance_valid(nodPet), "Nothing of it is left")


func _check_taps() -> void:
	var arrAt: Array[Vector3] = _open_floor(7.0)
	_place_you(arrAt[0], arrAt[1])
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var nodOne: Pet = await _pet_at(arrAt[0])
	nodOne.set_physics_process(false)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	nodCheck.set("bolSafe", false)
	nodYou.fltHealth = 50.0
	nodYou.fltSinceHurt = 0.0
	nodOne.nodBody.fltHealth = 20.0
	nodOne.fltTired = 100.0
	_full()
	await _look_at(nodGuard.nodBody)
	await _dial("drow_ability", 1)
	await _seconds(0.3)
	_expect(absf(nodOne.nodBody.fltHealth - 20.0 - 150.0 * 0.65) < 1.0 and nodOne.fltTired > 100.0, "Life tap, one pet: %.0f%% of its health, and what it costs goes on rising" % ((nodOne.nodBody.fltHealth - 20.0) / 1.5))
	_expect(nodYou.fltHealth > 78.0 and absf(nodGuard.nodBody.fltHealth - 55.0) < 1.0, "%.0f health for you, out of a guard" % (nodYou.fltHealth - 50.0))
	nodSpells.arrMana[1] = 30.0
	await _look_at(nodGuard.nodBody)
	await _dial("drow_ability", 2)
	await _seconds(0.2)
	_expect(nodOne.fltTired < 1.0 and nodSpells.arrMana[1] > 50.0 and nodGuard.nodBody.fltMagic <= 0.0, "Magic tap: what it costs is as at first, and you have %.0f mana" % nodSpells.arrMana[1])
	await _seconds(0.8) # The hand is back on the gun.
	nodSpells.cast(Spells.Kind.MAGIC_TAP)
	_expect(nodSpells.intCasts < 0 and nodSpells.strNote.contains("No magic left"), "Once from each: %s" % nodSpells.strNote)
	nodGuard.nodBody.bolLiving = false
	await _seconds(0.8)
	nodSpells.cast(Spells.Kind.LIFE_TAP)
	_expect(nodSpells.intCasts < 0 and nodSpells.strNote == "Nobody near enough to tap", "Nor is there anything in a machine")
	nodGuard.nodBody.bolLiving = true
	# Two share it.
	var nodTwo: Pet = await _pet_at(arrAt[0])
	nodTwo.set_physics_process(false)
	nodGuard.nodBody.fltHealth = 100.0
	nodGuard.nodBody.fltMagic = 1.0
	for nodPet: Pet in nodPack.arrPets:
		nodPet.nodBody.fltHealth = 20.0
		nodPet.fltTired = 100.0
	_full()
	nodSpells.cast(Spells.Kind.LIFE_TAP)
	await _seconds(0.5)
	nodSpells.cast(Spells.Kind.MAGIC_TAP)
	await _seconds(0.5)
	_expect(absf(nodOne.nodBody.fltHealth - 57.5) < 1.0 and absf(nodTwo.nodBody.fltHealth - 57.5) < 1.0, "Two pets: only %.0f%% each" % ((nodOne.nodBody.fltHealth - 20.0) / 1.5))
	_expect(nodOne.fltTired > 55.0 and nodOne.fltTired < 70.0, "And what they cost goes back by only some of it")
	# And taking them back in.
	nodSpells.arrMana[1] = 10.0
	nodOne.nodBody.fltHealth = 150.0
	nodSpells.cast(Spells.Kind.ABSORB)
	await _seconds(0.3)
	_expect(nodPack.is_empty() and nodSpells.arrMana[1] > 40.0 and nodSpells.arrMana[1] < 65.0, "Re-absorbed: no pets, and %.0f mana" % nodSpells.arrMana[1])
	nodCheck.set("bolSafe", true)
	_clear_floor()


## As _pair(), the best of a few for having nothing low in between.
func _open_floor(fltFar: float) -> Array[Vector3]:
	var arrOut: Array[Vector3] = _pair(fltFar)
	for intI: int in range(12):
		if nodWorld.nodFight.is_clear(arrOut[0] + Vector3.UP * 0.2, arrOut[1] + Vector3.UP * 0.2):
			break
		arrOut = _pair(fltFar)
	return arrOut


## What the skills and the ritual give, as the files have them.
func _check_boosts() -> void:
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var arrAt: Array[Vector3] = _pair(4.0)
	var fltRite: float = nodNecro.rite_seconds(0)
	var objWas: Boosts = nodYou.objBoosts
	var nodPet: Pet = await _pet_at(arrAt[0])
	nodPet.fltTired = 0.0
	var fltCosts: float = nodNecro.cost_of(nodPet)
	nodYou.objBoosts = Boosts.new()
	nodYou.objBoosts.add({&"pets": 0.1, &"pet_keep": 0.25, &"rite": 0.25})
	nodPet.fltTired = 0.0
	_expect(is_equal_approx(nodNecro.cost_of(nodPet), fltCosts / 1.25) and is_equal_approx(nodNecro.rite_seconds(0), fltRite / 1.25), "With skills for it, one costs less and is raised sooner")
	_full()
	_place_you(arrAt[0], arrAt[1])
	await _seconds(0.1)
	var nodGuard: CorpGuard = _fallen(arrAt[1])
	await _look_at(nodGuard.nodBody)
	nodSpells.cast(Spells.Kind.RAISE)
	await _until(func() -> bool: return nodPack.arrPets.size() > 1, 6.0)
	_expect(nodPack.arrPets.size() == 2 and is_equal_approx(nodPack.arrPets[-1].nodBody.fltMost, 165.0), "And has more health")
	nodYou.objBoosts = objWas
	await _drop_them()


## Sent at a guard, alone.
func _check_attack() -> void:
	var arrAt: Array[Vector3] = _open_floor(11.0)
	_place_you(arrAt[0], arrAt[1])
	_full()
	var nodPet: Pet = await _pet_at(arrAt[0])
	nodPet.nodBody.fltMost = 1000.0
	nodPet.nodBody.fltHealth = 1000.0
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodWorld.nodPlayer.nodBody.bolAbsent = true # Only the pet is there to be shot at.
	nodPack.order(PetPack.Order.ATTACK, arrAt[1])
	var arrNearest: Array[float] = [INF]
	var arrAtIt: Array[bool] = [false]
	var fltTook: float = await _until(func() -> bool:
		if nodPack.enmOrder == PetPack.Order.FOLLOW: # The guard went elsewhere: you send it on.
			nodPack.order(PetPack.Order.ATTACK, nodGuard.global_position)
		arrAtIt[0] = arrAtIt[0] or nodGuard.nodFoe == nodPet.nodBody and nodGuard.intRounds < nodGuard.resFighter.resRifle.intMagazine
		arrNearest[0] = minf(arrNearest[0], nodPet.global_position.distance_to(nodGuard.global_position))
		return nodGuard.nodBody.bolDown, 40.0)
	_expect(fltTook < 40.0 and arrNearest[0] < 9.0, "Attack there: it walks at the guard, to %.0f m, who is down after %.1f s" % [arrNearest[0], fltTook])
	_expect(arrAtIt[0], "The guard shot at it and not at you: %.0f damage" % (1000.0 - nodPet.nodBody.fltHealth))
	fltTook = await _until(func() -> bool: return nodPack.enmOrder == PetPack.Order.FOLLOW, 15.0)
	_expect(fltTook < 15.0, "With nobody left there it comes back to you")
	nodWorld.nodPlayer.nodBody.bolAbsent = false
	await _drop_them()
	_clear_floor()


func _check_room() -> void:
	var arrAt: Array[Vector3] = _open_floor(5.0)
	_place_you(arrAt[0], arrAt[1])
	for intI: int in range(6):
		_fallen(nodWorld.nodNav.nearest(arrAt[1] + Vector3(1.6, 0.0, 0.0).rotated(Vector3.UP, TAU * float(intI) / 6.0)))
	await _seconds(0.2)
	nodSpells.arrMana[1] = resMagic.fltRoomEach * 4.5
	nodAbilities.arrWait[0] = 0.0
	await _dial("drow_ability", 3)
	await _seconds(1.5)
	_expect(nodPack.arrPets.size() == 4 and nodPack.lasting().is_empty(), "Raise the room: mana for %d of the six" % nodPack.arrPets.size())
	_expect(nodSpells.arrMana[1] < 8.0 and nodAbilities.arrWait[0] > 30.0, "It took all of it, and has to come back")
	_expect(nodPack.arrPets.all(func(nodPet: Pet) -> bool: return is_equal_approx(nodPet.nodBody.fltMost, 60.0)), "They are weak")
	nodSpells.arrMana[1] = 20.0
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.set_physics_process(false)
	for nodPet: Pet in nodPack.arrPets:
		nodPet.nodBody.fltHealth = 30.0
		nodPet.set_physics_process(false)
	await _look_at(nodGuard.nodBody)
	nodSpells.cast(Spells.Kind.LIFE_TAP)
	await _seconds(0.5)
	_expect(nodPack.arrPets.all(func(nodPet: Pet) -> bool: return nodPet.nodBody.fltHealth <= 30.0), "A tap gives them nothing")
	_clear_floor()
	for nodPet: Pet in nodPack.arrPets:
		nodPet.set_physics_process(true)
	var fltTook: float = await _until(func() -> bool: return nodPack.is_empty(), 40.0)
	_expect(fltTook > 22.0 and fltTook < 31.0, "%.0f s later they drop, all of them" % fltTook)


## You are home, and the necromancer goes on.
func _check_without_you() -> void:
	nodSquad.order(Squad.Order.HOLD, nodWorld.nodPlayer.nodWalker.global_position)
	var arrAt: Array[Vector3] = _open_floor(9.0)
	_place_you(arrAt[0], arrAt[1])
	await _be(DreamWalk.HOME)
	_hide()
	var nodMate: TeamMate = nodSquad.arrMates[0]
	nodMate.put_at(arrAt[0], 0.0)
	nodMate.nodBody.fltMost = 2000.0
	nodMate.nodBody.fltHealth = 2000.0
	nodSquad.order(Squad.Order.HOLD, arrAt[0])
	nodMate.set_physics_process(true)
	_full()
	# A fight goes on, out of sight, and somebody has fallen.
	_fallen(nodWorld.nodNav.nearest(arrAt[0].lerp(arrAt[1], 0.2)))
	nodSquad.bolLoose = true
	nodSquad.fltQuiet = 0.0
	var fltTook: float = await _until(func() -> bool:
		nodSquad.bolLoose = true
		nodSquad.fltQuiet = 0.0
		return not nodPack.is_empty(), 15.0)
	_expect(fltTook > resMagic.fltRaiseTakes - 0.5 and fltTook < 12.0, "Without you, the necromancer has raised one after %.1f s" % fltTook)
	if nodPack.is_empty():
		return
	var nodPet: Pet = nodPack.arrPets[0]
	nodPet.nodBody.fltMost = 2000.0
	nodPet.nodBody.fltHealth = 2000.0
	await _seconds(1.5)
	_expect(nodPack.enmOrder == PetPack.Order.FOLLOW and nodPet.global_position.distance_to(nodMate.global_position) < 6.0, "It keeps them company")
	var nodGuard: CorpGuard = _guard(arrAt[1], arrAt[0])
	nodGuard.nodBody.fltMost = 3000.0
	nodGuard.nodBody.fltHealth = 3000.0
	nodGuard.nodBody.fltMagic = 1.0
	nodGuard.set_physics_process(false)
	nodPet.fltTired = 90.0
	nodSpells.arrMana[1] = 30.0
	fltTook = await _until(func() -> bool:
		_stay(nodMate, arrAt[0], nodGuard)
		return nodPack.enmOrder == PetPack.Order.ATTACK, 8.0)
	_expect(fltTook < 8.0, "Low on mana it is sent in, to be shot at")
	fltTook = await _until(func() -> bool:
		_stay(nodMate, arrAt[0], nodGuard)
		return nodGuard.nodBody.fltMagic <= 0.0, 15.0)
	_expect(fltTook < 15.0 and nodPet.fltTired < 30.0, "And the necromancer taps the guard's magic")
	nodMate.nodBody.fltHealth = 700.0
	nodMate.nodBody.fltSinceHurt = 0.0
	_full()
	var fltWas: float = nodGuard.nodBody.fltHealth
	fltTook = await _until(func() -> bool:
		_stay(nodMate, arrAt[0], nodGuard)
		return nodMate.nodBody.fltHealth > 725.0, 8.0)
	_expect(fltTook < 8.0 and nodGuard.nodBody.fltHealth < fltWas, "Hurt, they tap its life")
	_clear_floor()
	nodWorld.nodFight.forget_all()
	nodSpells.arrMana[1] = 50.0
	nodPet.fltTired = 120.0
	fltTook = await _until(func() -> bool: return nodPack.is_empty(), resMagic.fltCalmFor + 15.0)
	_expect(fltTook > 8.0 and fltTook < resMagic.fltCalmFor + 10.0, "All calm for %.0f s: the pet is taken back in" % fltTook)
	nodMate.nodBody.fltMost = nodMate.resClass.resFighter.fltHealth
	nodMate.nodBody.fltHealth = nodMate.nodBody.fltMost
	nodMate.set_physics_process(false)


## The fight goes on, and they stand where they see who is there.
func _stay(nodMate: TeamMate, vc3At: Vector3, nodGuard: CorpGuard) -> void:
	nodSquad.bolLoose = true
	nodSquad.fltQuiet = 0.0
	if not nodWorld.nodFight.can_see(nodMate.nodBody.eye(), nodGuard.nodBody):
		nodMate.put_at(vc3At, 0.0)
	nodWorld.nodFight.report(HitBody.Party.TEAM, nodGuard.nodBody, nodGuard.global_position)


## They go down, change class, or start over.
func _check_gone() -> void:
	var arrAt: Array[Vector3] = _pair(5.0)
	var nodMate: TeamMate = nodSquad.arrMates[0]
	nodMate.put_at(arrAt[0], 0.0)
	_full()
	await _pet_at(arrAt[1])
	nodMate.nodBody.take_hit(_hit(5000.0))
	await _seconds(0.5)
	_expect(nodPack.bolDeaf and not nodPack.is_empty(), "The necromancer goes down: the pet stands there")
	var fltTook: float = await _until(func() -> bool: return nodPack.is_empty() or not nodMate.nodBody.bolDown, 10.0)
	_expect(nodPack.is_empty() and fltTook < 7.0, "And drops, %.1f s later" % fltTook)
	nodMate.nodBody.get_up(1.0)
	await _pet_at(arrAt[1])
	TeamClass.pick(0, "heavy")
	nodSquad.apply_classes()
	await _seconds(0.3)
	_expect(nodPack.is_empty(), "As a heavy they have none")
	TeamClass.pick(0, "necromancer")
	nodSquad.apply_classes()
	await _pet_at(arrAt[1])
	nodNecro.clear()
	await _seconds(0.2)
	_expect(nodPack.is_empty() and not nodPack.get_children().any(func(nodChild: Node) -> bool: return nodChild is Pet), "Starting over: nothing is left of them")
