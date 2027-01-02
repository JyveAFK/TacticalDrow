class_name Necromancy
extends Node3D
## What the necromancer does with the fallen: raising one to keep, raising everybody in the room for a while, tapping the living, and taking pets back in. A child of the Squad; the pets themselves are
## the mate's PetPack. The spells are on the same key and dial as all others (Spells, which has their costs and the mana); raising the room is the class's skill (ClassAbilities). Numbers: MagicSettings.
##
## Limits, so that one pet kept going is the sensible way and a crowd a thing of the moment: each that lasts costs mana, more with every second, until a magic tap sets that back; taps are shared, and give much
## less to each the more there are (arrTapShares); a crowd takes all the mana there is, drops after half a minute and gets nothing from taps; and each needs a body.
##
## With nobody in them, the necromancer runs it: keeps one going, taps whoever they fight, sends their pets in to be shot at once mana runs low, and takes them back in when all has been calm for a while.

const ARR_CALLED: Array[String] = ["Harlan", "Moss", "Pryce", "Okafor", "Denny", "Vance", "Lindqvist", "Brandt", "Sato", "Keller", "Adeyemi", "Ruiz", "Halloran", "Novak", "Teague", "Ivers"]
const COL_DEATH: Color = Color(0.3, 1.0, 0.55)
const COL_LIFE: Color = Color(1.0, 0.25, 0.35)
const COL_MAGIC: Color = Color(0.55, 0.4, 1.0)
## Whoever you look at this nearly, radians; a body also when it lies this near to your feet, metres, wherever you look.
const FLT_TAPS_AT: float = 0.3
const FLT_RAISES_AT: float = 0.5
const FLT_AT_FEET: float = 2.5
## Somebody who only just fell lies still first, seconds.
const FLT_COLD: float = 1.3
const FLT_FLOOR: float = 2.5
## Those of a crowd shoot worse, by this much, degrees.
const FLT_CLUMSY: float = 1.5
## Dead, they are slower: metres a second.
const FLT_WALK: float = 2.6
const FLT_RUN: float = 4.3
## A tap is seen for so long, seconds.
const FLT_BEAM: float = 0.45
const INT_BEAMS: int = 6
const INT_PUFFS: int = 8
const FLT_THINKS: float = 0.4
## By itself: it takes your last order for its own once its pets are this far off, metres; and raises somebody only as long as the fight has been over for no longer than this, seconds.
const FLT_ORDER_FAR: float = 25.0
const FLT_STILL_ON: float = 8.0


## One of a crowd on its way up.
class Rising:
	extends RefCounted
	var nodGuard: CorpGuard
	var intMate: int = 0
	var fltWait: float = 0.0
	var fltLasts: float = 0.0
	var fltHealth: float = 1.0


## Light from one to another, for a moment.
class Beam:
	extends RefCounted
	var nodBolt: ArcBolt = ArcBolt.new()
	var nodFrom: HitBody
	var nodTo: HitBody
	var fltLeft: float = 0.0
	var colBeam: Color = Color.WHITE


var nodSquad: Squad
var resMagic: MagicSettings = MagicSettings.shared()
## By mate: the body a raise is about, and whom a tap is.
var arrBody: Array[CorpGuard] = [null, null, null]
var arrTapped: Array[HitBody] = [null, null, null]
var arrRising: Array[Rising] = []
var arrBeams: Array[Beam] = []
var arrPuffs: Array[GPUParticles3D] = []
var intPuff: int = 0
var nodRite: ArcBolt = ArcBolt.new()
var nodRing: PulseRing = PulseRing.new()
var nodSound: AudioStreamPlayer3D
var fltThink: float = 0.0
## How many it has raised since the mission began, for the next one's name.
var intRaised: int = 0


func setup(nodNewSquad: Squad) -> void:
	name = "Necromancy"
	nodSquad = nodNewSquad
	add_child(nodRite)
	add_child(nodRing)
	for intI: int in range(INT_BEAMS):
		arrBeams.append(Beam.new())
		add_child(arrBeams[-1].nodBolt)
	for intI: int in range(INT_PUFFS):
		var nodPuff: GPUParticles3D = Blast._bits(16, 0.8, Vector2(0.3, 1.4), Vector2(0.3, 0.8), [Color(0.05, 0.3, 0.14, 0.7), Color(0.1, 0.5, 0.25, 0.0)], false, 0.5)
		nodPuff.top_level = true
		add_child(nodPuff)
		arrPuffs.append(nodPuff)
	nodSound = AudioStreamPlayer3D.new()
	nodSound.bus = &"Effects"
	nodSound.unit_size = 7.0
	nodSound.max_distance = 60.0
	nodSound.max_polyphony = 4
	nodSound.top_level = true
	add_child(nodSound)


func clear() -> void:
	for nodPack: PetPack in nodSquad.arrPacks:
		nodPack.clear()
	arrRising.clear()
	arrBody.fill(null)
	arrTapped.fill(null)
	for objBeam: Beam in arrBeams:
		objBeam.fltLeft = 0.0
		objBeam.nodBolt.hide()
	for nodPuff: GPUParticles3D in arrPuffs:
		nodPuff.emitting = false
	nodRite.hide()
	nodRing.hide()
	intRaised = 0


func shift(vc3Offset: Vector3) -> void:
	nodRing.global_position -= vc3Offset
	nodSound.global_position -= vc3Offset
	for nodPuff: GPUParticles3D in arrPuffs:
		nodPuff.global_position -= vc3Offset


## Whether this mate can raise anybody.
func is_one(intMate: int) -> bool:
	return nodSquad.arrMates[intMate].resClass.arrTricks.has("raise")


func body_of(intMate: int) -> HitBody:
	return nodSquad.nodDream.body_of(intMate)


func _boosts(intMate: int) -> Boosts:
	return body_of(intMate).objBoosts


# ---------------------------------------------------------------- what there is to be had

## Whether somebody can be raised.
func _is_body(nodGuard: CorpGuard) -> bool:
	return nodGuard.nodBody.bolDown and not nodGuard.bolRaised and nodGuard.process_mode != Node.PROCESS_MODE_DISABLED \
			and nodGuard.nodBody.fltSinceHurt > FLT_COLD and nodGuard.nodBody.fltMost <= resMagic.fltRaisesUpTo


## The fallen within fltFar on the same floor, nearest first.
func bodies_near(vc3At: Vector3, fltFar: float) -> Array[CorpGuard]:
	var arrOut: Array[CorpGuard] = []
	for nodBot: Fighter in nodSquad.nodFight.arrBots:
		var nodGuard: CorpGuard = nodBot as CorpGuard
		if nodGuard != null and _is_body(nodGuard) and nodGuard.global_position.distance_to(vc3At) < fltFar and absf(nodGuard.global_position.y - vc3At.y) < FLT_FLOOR \
				and not arrRising.any(func(objOne: Rising) -> bool: return objOne.nodGuard == nodGuard):
			arrOut.append(nodGuard)
	arrOut.sort_custom(func(nodA: CorpGuard, nodB: CorpGuard) -> bool: return nodA.global_position.distance_squared_to(vc3At) < nodB.global_position.distance_squared_to(vc3At))
	return arrOut


## The one you look at, or else the one at your feet.
func _body_looked_at(nodOwner: HitBody) -> CorpGuard:
	var nodCamera: Camera3D = nodSquad.nodPlayer.nodCamera
	var nodOut: CorpGuard = null
	var fltBest: float = FLT_RAISES_AT
	for nodGuard: CorpGuard in bodies_near(nodOwner.global_position, resMagic.fltRaiseFar):
		var vc3Lies: Vector3 = nodGuard.global_position + Vector3.UP * 0.3
		var fltAway: float = (vc3Lies - nodCamera.global_position).angle_to(-nodCamera.global_basis.z)
		if fltAway < fltBest and nodSquad.nodFight.is_clear(nodCamera.global_position, vc3Lies):
			fltBest = fltAway
			nodOut = nodGuard
	if nodOut == null:
		var arrFeet: Array[CorpGuard] = bodies_near(nodOwner.global_position, FLT_AT_FEET)
		nodOut = arrFeet[0] if not arrFeet.is_empty() else null
	return nodOut


func _can_tap(nodWho: HitBody, nodBy: HitBody, bolMagic: bool) -> bool:
	return not nodWho.bolDown and not nodWho.bolAbsent and (nodWho.fltMagic > 0.0 if bolMagic else nodWho.bolLiving) and nodWho.chest().distance_to(nodBy.eye()) < resMagic.fltTapFar \
			and nodSquad.nodFight.can_see(nodBy.eye(), nodWho)


func _tap_looked_at(nodOwner: HitBody, bolMagic: bool) -> HitBody:
	var nodCamera: Camera3D = nodSquad.nodPlayer.nodCamera
	var nodOut: HitBody = null
	var fltBest: float = FLT_TAPS_AT
	for nodWho: HitBody in nodSquad.nodFight.foes_of(HitBody.Party.TEAM):
		var fltAway: float = (nodWho.chest() - nodCamera.global_position).angle_to(-nodCamera.global_basis.z)
		if fltAway < fltBest and _can_tap(nodWho, nodOwner, bolMagic):
			fltBest = fltAway
			nodOut = nodWho
	return nodOut


## You are about to cast one of these: whom it is for is settled now. Returns why it can't be, or nothing.
func aim(intMate: int, enmKind: Spells.Kind) -> String:
	var nodOwner: HitBody = body_of(intMate)
	var nodPack: PetPack = nodSquad.arrPacks[intMate]
	match enmKind:
		Spells.Kind.RAISE:
			if nodPack.lasting().size() >= resMagic.intPetsMost:
				return "You can't keep more than %d" % resMagic.intPetsMost
			arrBody[intMate] = _body_looked_at(nodOwner)
			return "" if arrBody[intMate] != null else "Nobody fallen near enough"
		Spells.Kind.LIFE_TAP, Spells.Kind.MAGIC_TAP:
			arrTapped[intMate] = _tap_looked_at(nodOwner, enmKind == Spells.Kind.MAGIC_TAP)
			if arrTapped[intMate] == null:
				if _tap_looked_at(nodOwner, enmKind != Spells.Kind.MAGIC_TAP) == null:
					return "Nobody near enough to tap"
				return "No magic left in anybody there" if enmKind == Spells.Kind.MAGIC_TAP else "No life in there to tap"
		Spells.Kind.ABSORB:
			return "" if not nodPack.is_empty() else "You have no pets"
	return ""


## Seconds to raise one.
func rite_seconds(intMate: int) -> float:
	return resMagic.fltRaiseTakes * _boosts(intMate).less(&"rite")


## Whether raising that one can go on: they are still near, and nobody else has taken it.
func can_go_on(intMate: int) -> bool:
	return is_instance_valid(arrBody[intMate]) and _is_body(arrBody[intMate]) and arrBody[intMate].global_position.distance_to(body_of(intMate).global_position) < resMagic.fltRaiseFar + 1.0


# ---------------------------------------------------------------- what it does

## It is cast, and paid for (Spells).
func let_go(intMate: int, enmKind: Spells.Kind) -> void:
	match enmKind:
		Spells.Kind.RAISE:
			if can_go_on(intMate):
				var nodPet: Pet = raise(intMate, arrBody[intMate], resMagic.fltRaisedHealth * _boosts(intMate).more(&"pets"), INF)
				_say("%s is on their feet again" % nodPet.strCalled, intMate)
		Spells.Kind.LIFE_TAP:
			if is_instance_valid(arrTapped[intMate]) and _can_tap(arrTapped[intMate], body_of(intMate), false):
				_tap_life(intMate, arrTapped[intMate])
		Spells.Kind.MAGIC_TAP:
			if is_instance_valid(arrTapped[intMate]) and _can_tap(arrTapped[intMate], body_of(intMate), true):
				_tap_magic(intMate, arrTapped[intMate])
		Spells.Kind.ABSORB:
			_absorb(intMate)


func _say(strWhat: String, intMate: int) -> void:
	if intMate == nodSquad.nodDream.intIn:
		nodSquad.nodSpells._note(strWhat, true)


## Makes a pet of somebody who has fallen: with their own gun, and as good with it as they were. fltHealth: a share of what they had. fltLasts: seconds, or INF.
func raise(intMate: int, nodGuard: CorpGuard, fltHealth: float, fltLasts: float) -> Pet:
	var nodPack: PetPack = nodSquad.arrPacks[intMate]
	var vc3At: Vector3 = nodGuard.global_position
	var fltYaw: float = nodGuard.fltHeading
	var resPet: FighterSettings = nodGuard.resFighter.duplicate() as FighterSettings
	resPet.fltHealth = nodGuard.resFighter.fltHealth * fltHealth
	resPet.resPlates = null
	resPet.fltRestores = 0.0
	resPet.fltWalk = FLT_WALK
	resPet.fltRun = FLT_RUN
	resPet.fltSeesAsideAlert = 180.0
	if fltLasts < INF:
		resPet.fltFirst += FLT_CLUMSY
		resPet.fltBest += FLT_CLUMSY
	var nodPet: Pet = Pet.new()
	nodPet.setup_pet(nodPack, resPet, nodGuard.give_body())
	if fltLasts == INF:
		nodPet.strCalled = ARR_CALLED[intRaised % ARR_CALLED.size()]
		intRaised += 1
	nodPet.name = nodPet.strCalled if nodPet.strCalled != "" else "Pet"
	nodPet.fltLasts = fltLasts
	nodPet.fltLastsAll = fltLasts
	nodPack.add_child(nodPet, true)
	nodPet.get_up_at(vc3At, fltYaw)
	nodPack.take_in(nodPet)
	_puff(vc3At)
	if fltLasts == INF or arrRising.size() % 3 == 0:
		_sound("raise", vc3At)
	return nodPet


## The class's skill: everybody who lies within fltFar metres at once, for all the mana there is. Returns why it can't be, or nothing.
func why_no_room(intMate: int, fltFar: float) -> String:
	if bodies_near(body_of(intMate).global_position, fltFar).is_empty():
		return "Nobody fallen near enough"
	return "Not enough mana to raise anybody" if room_for(intMate) <= 0 else ""


## How many the mana is enough for.
func room_for(intMate: int) -> int:
	if not resMagic.bolOn:
		return resMagic.intRoomMost
	return mini(floori(nodSquad.nodSpells.arrMana[intMate + 1] / maxf(resMagic.fltRoomEach, 0.1)), resMagic.intRoomMost)


func raise_room(intMate: int, fltFar: float, fltLasts: float) -> void:
	var vc3Here: Vector3 = body_of(intMate).global_position
	var arrAll: Array[CorpGuard] = bodies_near(vc3Here, fltFar).slice(0, room_for(intMate))
	for intI: int in range(arrAll.size()): # One after the other: it looks better, and no frame has to do it all.
		var objOne: Rising = Rising.new()
		objOne.nodGuard = arrAll[intI]
		objOne.intMate = intMate
		objOne.fltWait = resMagic.fltRoomEvery * float(intI)
		objOne.fltLasts = fltLasts
		objOne.fltHealth = resMagic.fltRoomHealth * _boosts(intMate).more(&"much")
		arrRising.append(objOne)
	if resMagic.bolOn:
		nodSquad.nodSpells.arrMana[intMate + 1] = 0.0
	nodRing.send(vc3Here, fltFar, COL_DEATH)


## What a tap gives each of so many, 0 to 1.
func share_of(intMany: int) -> float:
	return 0.0 if intMany <= 0 else clampf(resMagic.arrTapShares[mini(intMany, resMagic.arrTapShares.size()) - 1] * 0.01, 0.0, 1.0)


func _hurt(nodWho: HitBody, nodBy: HitBody, fltMuch: float) -> void:
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = fltMuch
	objHit.bolInside = true # No armour keeps it out.
	objHit.nodBy = nodBy
	objHit.vc3At = nodWho.chest()
	objHit.vc3Way = nodWho.chest().direction_to(nodBy.chest()) # Towards whoever pulls.
	nodWho.take_hit(objHit)
	nodSquad.bolLoose = true
	if nodBy == nodSquad.nodPlayer.nodBody:
		nodSquad.nodPlayer.nodRifle.landed.emit(objHit)


## Their life, for the necromancer's body and that of each pet. What those cost stays as it is.
func _tap_life(intMate: int, nodWho: HitBody) -> void:
	var nodOwner: HitBody = body_of(intMate)
	var fltMore: float = _boosts(intMate).more(&"taps")
	var arrPets: Array[Pet] = nodSquad.arrPacks[intMate].lasting()
	nodOwner.heal(resMagic.fltLifeTapHeals * fltMore)
	for nodPet: Pet in arrPets:
		nodPet.nodBody.heal(nodPet.nodBody.fltMost * share_of(arrPets.size()) * fltMore)
		_beam(nodOwner, nodPet.nodBody, COL_LIFE)
	_beam(nodWho, nodOwner, COL_LIFE)
	_sound("tap", nodWho.global_position)
	_hurt(nodWho, nodOwner, resMagic.fltLifeTapTakes * fltMore)


## The magic in them, all of it: mana, and each pet costs as little again as at first, or nearer to that when several share it.
func _tap_magic(intMate: int, nodWho: HitBody) -> void:
	var nodOwner: HitBody = body_of(intMate)
	var fltMore: float = _boosts(intMate).more(&"taps")
	var arrPets: Array[Pet] = nodSquad.arrPacks[intMate].lasting()
	var fltBack: float = minf(share_of(arrPets.size()) / maxf(share_of(1), 0.01) * fltMore, 1.0)
	for nodPet: Pet in arrPets:
		nodPet.fltTired *= 1.0 - fltBack
		nodPet.fltStarved = 0.0
		_beam(nodOwner, nodPet.nodBody, COL_MAGIC)
	_give_mana(intMate, resMagic.fltMagicTapGives * nodWho.fltMagic * fltMore)
	nodWho.fltMagic = 0.0
	_beam(nodWho, nodOwner, COL_MAGIC)
	_sound("tap", nodWho.global_position)
	_hurt(nodWho, nodOwner, resMagic.fltMagicTapHurts)


func _give_mana(intMate: int, fltMuch: float) -> void:
	var nodSpells: Spells = nodSquad.nodSpells
	nodSpells.arrMana[intMate + 1] = minf(nodSpells.arrMana[intMate + 1] + fltMuch, nodSpells.pool(intMate + 1))


## All of them, for what is still in them.
func _absorb(intMate: int) -> void:
	var fltGives: float = 0.0
	for nodPet: Pet in nodSquad.arrPacks[intMate].arrPets.duplicate():
		fltGives += (resMagic.fltAbsorbGives if nodPet.fltLasts == INF else resMagic.fltAbsorbGivesRoom) * nodPet.nodBody.share()
		_beam(nodPet.nodBody, body_of(intMate), COL_DEATH)
		_puff(nodPet.global_position)
		nodPet.drop()
	_give_mana(intMate, fltGives)
	_sound("absorb", body_of(intMate).global_position)
	_say("%d mana back" % roundi(fltGives), intMate)


# ---------------------------------------------------------------- keeping them going

## What one that lasts costs now, mana a second.
func cost_of(nodPet: Pet) -> float:
	return (resMagic.fltKeep + resMagic.fltKeepRises * nodPet.fltTired / 60.0) / 60.0 * _boosts(nodPet.nodPack.intMate).less(&"pet_keep")


## All of them together, and what comes back by itself: with more of the first, the mana goes down.
func cost_of_all(intMate: int) -> float:
	var fltOut: float = 0.0
	for nodPet: Pet in nodSquad.arrPacks[intMate].lasting():
		fltOut += cost_of(nodPet)
	return fltOut


func comes_back(intMate: int) -> float:
	return nodSquad.nodSpells.pool(intMate + 1) * _boosts(intMate).more(&"refill") / maxf(resMagic.fltRefill, 0.1)


## How fresh one is: 1 as it was raised, 0 when it costs half as much again as comes back, or a crowd's time is over.
func freshness(nodPet: Pet) -> float:
	if nodPet.fltLasts < INF:
		return nodPet.fltLasts / maxf(nodPet.fltLastsAll, 0.1)
	var fltLeast: float = resMagic.fltKeep / 60.0
	return 1.0 - clampf((cost_of(nodPet) - fltLeast) / maxf(comes_back(nodPet.nodPack.intMate) * 1.5 - fltLeast, 0.1), 0.0, 1.0)


func _physics_process(fltDelta: float) -> void:
	if nodSquad.arrMates.is_empty() or nodSquad.nodSpells == null:
		return
	_raise_next(fltDelta)
	for intI: int in range(nodSquad.arrMates.size()):
		if not nodSquad.arrPacks[intI].is_empty():
			_keep(intI, fltDelta)
	fltThink -= fltDelta
	if fltThink > 0.0 or nodSquad.bolSeated or not resMagic.bolTeamCasts:
		return
	fltThink = FLT_THINKS
	for intI: int in range(nodSquad.arrMates.size()):
		if is_one(intI) and intI != nodSquad.nodDream.intIn and not nodSquad.arrPacks[intI].is_empty():
			_run_by_itself(intI)


func _raise_next(fltDelta: float) -> void:
	for objOne: Rising in arrRising.duplicate():
		objOne.fltWait -= fltDelta
		if objOne.fltWait > 0.0:
			continue
		arrRising.erase(objOne)
		if is_instance_valid(objOne.nodGuard) and _is_body(objOne.nodGuard):
			raise(objOne.intMate, objOne.nodGuard, objOne.fltHealth, objOne.fltLasts)


func _keep(intMate: int, fltDelta: float) -> void:
	var nodPack: PetPack = nodSquad.arrPacks[intMate]
	if not is_one(intMate): # Another class now.
		nodPack.drop_all()
		return
	var arrMana: Array[float] = nodSquad.nodSpells.arrMana
	var bolCares: bool = not body_of(intMate).bolDown and resMagic.bolOn
	for nodPet: Pet in nodPack.arrPets.duplicate():
		if nodPet.fltLasts < INF:
			nodPet.fltLasts = maxf(nodPet.fltLasts - fltDelta, 0.0)
		else:
			nodPet.fltTired += fltDelta
			var fltCosts: float = cost_of(nodPet) * fltDelta
			var fltPays: float = minf(fltCosts, arrMana[intMate + 1]) if bolCares else 0.0
			arrMana[intMate + 1] -= fltPays
			var fltLacks: float = 1.0 - fltPays / maxf(fltCosts, 0.00001) if fltCosts > 0.0 or not bolCares else 0.0
			nodPet.fltStarved = nodPet.fltStarved + fltDelta * fltLacks if fltLacks > 0.01 else maxf(nodPet.fltStarved - fltDelta, 0.0)
		nodPet.glow(freshness(nodPet) * (1.0 - clampf(nodPet.fltStarved / maxf(resMagic.fltStarves, 0.1), 0.0, 1.0)))
		if nodPet.fltLasts <= 0.0 or nodPet.fltStarved > resMagic.fltStarves:
			_puff(nodPet.global_position)
			nodPet.drop()


# ---------------------------------------------------------------- by itself

## Nobody is in them: what it casts now, or -1 (Spells._consider()). Whom it is for is settled with it.
func consider(intMate: int) -> int:
	var nodMate: TeamMate = nodSquad.arrMates[intMate]
	var nodPack: PetPack = nodSquad.arrPacks[intMate]
	var arrPets: Array[Pet] = nodPack.lasting()
	var fltMana: float = nodSquad.nodSpells.arrMana[intMate + 1]
	if nodSquad.bolLoose and nodMate.bolAlert and nodMate.bolSees and nodMate.nodFoe != null and nodMate.fltSeen > nodMate.resFighter.fltReacts:
		arrTapped[intMate] = nodMate.nodFoe
		var bolLow: bool = fltMana < nodSquad.nodSpells.pool(intMate + 1) * 0.5
		if (bolLow or cost_of_all(intMate) > comes_back(intMate) * 0.8) and _can_tap(nodMate.nodFoe, nodMate.nodBody, true):
			return Spells.Kind.MAGIC_TAP
		if fltMana > resMagic.fltLifeTapCost and (nodMate.nodBody.share() < 0.6 or arrPets.any(func(nodPet: Pet) -> bool: return nodPet.nodBody.share() < 0.5)) and _can_tap(nodMate.nodFoe, nodMate.nodBody, false):
			return Spells.Kind.LIFE_TAP
	if nodSquad.fltQuiet < FLT_STILL_ON and nodSquad.bolLoose and nodPack.is_empty() and arrRising.is_empty() and not nodMate.bolSees and fltMana > resMagic.fltRaiseCost + resMagic.fltLifeTapCost:
		var arrAll: Array[CorpGuard] = bodies_near(nodMate.global_position, resMagic.fltRaiseFar - 1.0)
		if not arrAll.is_empty():
			arrBody[intMate] = arrAll[0]
			return Spells.Kind.RAISE
	if not nodPack.is_empty() and nodSquad.fltQuiet > resMagic.fltCalmFor and not nodPack.bolYours and fltMana < nodSquad.nodSpells.pool(intMate + 1) * 0.95:
		return Spells.Kind.ABSORB
	return -1


## Where they look while they cast it.
func aimed_at(intMate: int, enmKind: Spells.Kind) -> Vector3:
	match enmKind:
		Spells.Kind.RAISE:
			return arrBody[intMate].global_position
		Spells.Kind.LIFE_TAP, Spells.Kind.MAGIC_TAP:
			return arrTapped[intMate].chest()
	return nodSquad.arrPacks[intMate].arrPets[0].global_position


## Their own orders: with them, and once mana runs low, or from the start with a crowd that hasn't long, at whoever is there. What you last told them holds until then, or until they are far off.
func _run_by_itself(intMate: int) -> void:
	var nodPack: PetPack = nodSquad.arrPacks[intMate]
	var nodOwner: HitBody = body_of(intMate)
	if nodOwner.bolDown:
		return
	var nodFoe: HitBody = nodSquad.nodFight.nearest_known(HitBody.Party.TEAM, nodOwner.global_position)
	var bolSpent: bool = nodSquad.nodSpells.arrMana[intMate + 1] < nodSquad.nodSpells.pool(intMate + 1) * resMagic.fltSendsUnder or nodPack.lasting().is_empty()
	if nodFoe != null and bolSpent and nodSquad.bolLoose:
		var vc3At: Vector3 = nodSquad.nodFight.last_seen(HitBody.Party.TEAM, nodFoe)
		if nodPack.enmOrder != PetPack.Order.ATTACK or nodPack.vc3Point.distance_to(vc3At) > PetPack.FLT_GOES_FOR * 0.5:
			nodPack.order(PetPack.Order.ATTACK, vc3At)
		return
	if nodPack.enmOrder == PetPack.Order.FOLLOW:
		return
	if not nodPack.bolYours or nodPack.arrPets[0].global_position.distance_to(nodOwner.global_position) > FLT_ORDER_FAR:
		nodPack.order(PetPack.Order.FOLLOW)


# ---------------------------------------------------------------- what you see and hear of it

func _sound(strSound: String, vc3At: Vector3) -> void:
	nodSound.global_position = vc3At + Vector3.UP
	nodSound.stream = load("res://drow/sound/%s.wav" % strSound) as AudioStream
	nodSound.pitch_scale = randf_range(0.93, 1.07)
	nodSound.play()


func _puff(vc3At: Vector3) -> void:
	intPuff = (intPuff + 1) % arrPuffs.size()
	arrPuffs[intPuff].global_position = vc3At + Vector3.UP * 0.5
	arrPuffs[intPuff].restart()


func _beam(nodFrom: HitBody, nodTo: HitBody, colBeam: Color) -> void:
	var objOut: Beam = arrBeams[0]
	for objBeam: Beam in arrBeams:
		if objBeam.fltLeft < objOut.fltLeft:
			objOut = objBeam
	objOut.nodFrom = nodFrom
	objOut.nodTo = nodTo
	objOut.colBeam = colBeam
	objOut.fltLeft = FLT_BEAM


## Where a beam goes to or from: your own is at your free hand.
func _end_of(nodBody: HitBody) -> Vector3:
	if nodBody == nodSquad.nodPlayer.nodBody:
		return nodSquad.nodPlayer.nodCamera.global_transform * nodSquad.nodPlayer.nodRifle.nodArms.palm()
	return ClassAbilities._middle(nodBody)


func _process(fltDelta: float) -> void:
	for objBeam: Beam in arrBeams:
		objBeam.fltLeft = maxf(objBeam.fltLeft - fltDelta, 0.0)
		if objBeam.fltLeft <= 0.0 or not is_instance_valid(objBeam.nodFrom) or not is_instance_valid(objBeam.nodTo):
			objBeam.nodBolt.hide()
			continue
		objBeam.nodBolt.draw_to(_end_of(objBeam.nodFrom), _end_of(objBeam.nodTo), objBeam.colBeam * (objBeam.fltLeft / FLT_BEAM), 0.07, 0.018)
	nodRite.hide()
	for intI: int in range(nodSquad.arrMates.size()):
		if nodSquad.nodSpells.is_raising(intI) and can_go_on(intI):
			nodRite.draw_to(_end_of(body_of(intI)), arrBody[intI].global_position + Vector3.UP * 0.3, COL_DEATH * (0.4 + 0.4 * nodSquad.nodSpells.raised_share(intI)), 0.1, 0.014)
