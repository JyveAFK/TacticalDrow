class_name CheckGuards
extends CheckQuiet
## How gung-ho the guards are, for check_mission.gd ("guards" for this alone): ordinary security keeps away, walks, calls others over, shoots at where you
## were and falls back once it is hurt; veterans push in turns, never alone, stay near each other and walk together; body armour; a zealot rushes you; and how often they look for cover. On the first floor,
## with guards put there; you stand still and don't shoot.

const ARR_NAMES: Array[String] = ["security", "veteran", "zealot"]
const ARR_TRIED: Array[CorpGuard.Kind] = [CorpGuard.Kind.SECURITY, CorpGuard.Kind.VETERAN, CorpGuard.Kind.ZEALOT]


func run() -> void:
	if not _expect(await _land(80.0), "Guards: on the roof"):
		return
	await _seconds(3.0)
	await _go_to_floor(1)
	nodWorld.nodSquad.bolLoose = false
	await _check_kinds()
	await _check_hurt()
	await _check_pairs()
	await _check_armour()
	await _check_walks()
	_check_mix()
	await _check_help()
	await _check_looks()
	_clear_floor()


## One of a kind that knows of you from the start.
func _foe(enmKind: CorpGuard.Kind, vc3At: Vector3) -> CorpGuard:
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	var nodGuard: CorpGuard = CorpGuard.new()
	nodGuard.setup_guard(nodWorld.nodTower, mission().intHere, nodWorld.nodFight, nodWorld.nodNav, enmKind)
	mission().add_child(nodGuard)
	var vc3Way: Vector3 = nodYou.global_position - vc3At
	nodGuard.put_at(vc3At, atan2(-vc3Way.x, -vc3Way.z))
	mission().dicGuards[mission().intHere].append(nodGuard)
	nodGuard.hear(nodYou, nodYou.eye())
	return nodGuard


func _far(nodGuard: CorpGuard) -> float:
	return nodGuard.global_position.distance_to(nodWorld.nodPlayer.nodWalker.global_position)


## Each alone with you for a while, several times: how near they come, and how fast.
func _check_kinds() -> void:
	var arrNear: Array[float] = [0.0, 0.0, 0.0]
	var arrFast: Array[float] = [0.0, 0.0, 0.0]
	var arrPushed: Array[int] = [0, 0, 0]
	for intTry: int in range(3):
		var arrAt: Array[Vector3] = _pair(13.0)
		for enmKind: CorpGuard.Kind in ARR_TRIED:
			_place_you(arrAt[0], arrAt[1])
			var nodGuard: CorpGuard = _foe(enmKind, arrAt[1])
			var fltNear: float = INF
			for intI: int in range(60 * 14):
				await nodWorld.get_tree().physics_frame
				fltNear = minf(fltNear, _far(nodGuard))
				arrFast[enmKind] = maxf(arrFast[enmKind], Vector2(nodGuard.velocity.x, nodGuard.velocity.z).length())
				arrPushed[enmKind] += int(nodGuard.bolPush)
			arrNear[enmKind] += fltNear / 3.0
			_clear_floor()
			await _seconds(0.2)
	for enmKind: CorpGuard.Kind in ARR_TRIED:
		nodCheck.call("_say", "       %s: as near as %.1f m, as fast as %.1f m/s, pushing %.1f s" % [ARR_NAMES[enmKind], arrNear[enmKind], arrFast[enmKind], arrPushed[enmKind] / 180.0])
	_expect(arrFast[0] < 3.9 and arrFast[2] > 4.2, "Security runs at 3.8 m/s at most, a zealot faster")
	_expect(arrNear[0] > 8.0 and arrNear[2] < arrNear[0] - 3.0, "Security keeps away from you, a zealot comes at you")
	_expect(arrPushed[0] == 0 and arrPushed[1] == 0 and arrPushed[2] > 0, "Alone, only the zealot pushes")


func _check_hurt() -> void:
	for enmKind: CorpGuard.Kind in [CorpGuard.Kind.SECURITY, CorpGuard.Kind.ZEALOT] as Array[CorpGuard.Kind]:
		var fltGone: float = 0.0
		var intFell: int = 0
		var fltFast: Array[float] = [0.0]
		for intTry: int in range(3):
			var arrAt: Array[Vector3] = _pair(9.0)
			_place_you(arrAt[0], arrAt[1])
			var nodGuard: CorpGuard = _foe(enmKind, arrAt[1])
			await _seconds(0.5)
			var fltWas: float = _far(nodGuard)
			var objHit: ShotHit = ShotHit.new()
			objHit.fltDamage = nodGuard.nodBody.fltMost * 0.5
			objHit.vc3Way = Vector3.FORWARD
			nodGuard.nodBody.take_hit(objHit)
			await _seconds(0.1)
			intFell += int(nodGuard.bolFellBack)
			await _until(func() -> bool:
				fltFast[0] = maxf(fltFast[0], Vector2(nodGuard.velocity.x, nodGuard.velocity.z).length())
				return not nodGuard.bolFallsBack, 8.0)
			fltGone += (_far(nodGuard) - fltWas) / 3.0
			_clear_floor()
			await _seconds(0.2)
		if enmKind == CorpGuard.Kind.SECURITY:
			_expect(intFell == 3 and fltGone > 2.0 and fltFast[0] > 3.5 and fltFast[0] < 3.9, "Half its health gone, security falls back: %.1f m further off, at %.1f m/s" % [fltGone, fltFast[0]])
		else:
			_expect(intFell == 0, "A zealot doesn't")


func _check_pairs() -> void:
	var intPushes: int = 0
	var intBoth: int = 0
	var intCovered: int = 0
	var intTicks: int = 0
	var fltApart: float = 0.0
	for intTry: int in range(3):
		var arrAt: Array[Vector3] = _pair(14.0)
		_place_you(arrAt[0], arrAt[1])
		var arrTwo: Array[CorpGuard] = [_foe(CorpGuard.Kind.VETERAN, arrAt[1]), _foe(CorpGuard.Kind.VETERAN, nodWorld.nodNav.nearest(arrAt[1] + Vector3(1.5, 0.0, 1.0)))]
		arrTwo[0].pair_with(arrTwo[1])
		var arrWas: Array[bool] = [false, false]
		for intI: int in range(60 * 30):
			await nodWorld.get_tree().physics_frame
			for intWho: int in range(2):
				intPushes += int(arrTwo[intWho].bolPush and not arrWas[intWho])
				arrWas[intWho] = arrTwo[intWho].bolPush
			intBoth += int(arrWas[0] and arrWas[1])
			fltApart += arrTwo[0].global_position.distance_to(arrTwo[1].global_position) / (60.0 * 30.0 * 3.0)
			if arrWas[0] or arrWas[1]:
				intTicks += 1
				intCovered += int(arrTwo[1 if arrWas[0] else 0].nodCovers == arrTwo[0 if arrWas[0] else 1])
		_clear_floor()
		await _seconds(0.2)
	_expect(intPushes >= 3 and intBoth == 0, "Two veterans push in turns, %d times in 90 s, never both at once" % intPushes)
	_expect(intCovered > intTicks * 0.9, "And the other covers")
	_expect(fltApart < 9.0, "They stay %.1f m from each other" % fltApart)


func _hit(fltDamage: float, intShape: int = 0, fltBreaks: float = 1.0) -> ShotHit:
	var objHit: ShotHit = ShotHit.new()
	objHit.fltDamage = fltDamage
	objHit.fltBreaks = fltBreaks
	objHit.intShape = intShape
	objHit.fltHeadTimes = 3.0
	objHit.vc3Way = Vector3.FORWARD
	return objHit


## One in body armour, standing still.
func _plated(vc3At: Vector3) -> CorpGuard:
	var nodGuard: CorpGuard = _foe(CorpGuard.Kind.SECURITY, vc3At)
	nodGuard.wear_plates(load(CorpGuard.STR_PLATES) as PlateSettings)
	nodGuard.process_mode = Node.PROCESS_MODE_DISABLED
	return nodGuard


## How many such hits it takes until a guard is down.
func _hits_to_down(vc3At: Vector3, bolPlates: bool, resGun: RifleSettings) -> int:
	var nodGuard: CorpGuard = _plated(vc3At) if bolPlates else _foe(CorpGuard.Kind.SECURITY, vc3At)
	var intHits: int = 0
	while not nodGuard.nodBody.bolDown and intHits < 50:
		intHits += 1
		nodGuard.nodBody.take_hit(_hit(resGun.fltDamage, 0, resGun.fltBreaks))
	_clear_floor()
	return intHits


func _check_armour() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	_place_you(arrAt[0], arrAt[1])
	for strGun: String in ["rifle", "mate_rifle", "weapons/smg", "weapons/machine_gun", "weapons/minigun", "weapons/crossbow"] as Array[String]:
		var resGun: RifleSettings = load("res://drow/combat/%s.tres" % strGun) as RifleSettings
		var intBare: int = _hits_to_down(arrAt[1], false, resGun)
		var intWorn: int = _hits_to_down(arrAt[1], true, resGun)
		_expect(intWorn >= intBare and (strGun != "rifle" or intWorn > intBare) and intWorn < intBare * 2 + 2, "%s to the body: %d shots, %d in body armour" % [strGun, intBare, intWorn])
	var nodGuard: CorpGuard = _plated(arrAt[1])
	var nodBody: HitBody = nodGuard.nodBody
	var objFirst: ShotHit = _hit(34.0)
	nodBody.take_hit(objFirst)
	_expect(objFirst.enmResult == ShotHit.Result.PLATES and nodBody.fltHealth > 90.0 and nodGuard.nodPlates != null, "Body armour takes most of a shot, and the mark says so")
	nodBody.take_hit(_hit(34.0))
	var objLast: ShotHit = _hit(34.0)
	nodBody.take_hit(objLast)
	await _seconds(0.1)
	_expect(objLast.enmResult == ShotHit.Result.HURT and nodGuard.nodPlates == null and nodWorld.nodCombat.arrPieces[0].nodMesh.visible, "The third cracks it, and it comes off")
	_expect(is_equal_approx(nodGuard.fltCarry, 1.0) and is_equal_approx(nodGuard.fltWalkSpeed, nodGuard.resFighter.fltWalk), "Without it they are as fast as the others")
	await _seconds(2.0)
	var objPiece: Combat.Piece = nodWorld.nodCombat.arrPieces[0]
	var fltHigh: float = (objPiece.nodMesh.global_transform * objPiece.nodMesh.mesh.get_aabb().get_center()).y - nodGuard.global_position.y
	_expect(objPiece.bolLies and fltHigh > 0.0 and fltHigh < 0.3, "Its pieces lie on the floor, %.2f m up" % fltHigh)
	_clear_floor()
	nodGuard = _plated(arrAt[1])
	nodGuard.nodBody.take_hit(_hit(34.0, HitBody.INT_HEAD))
	_expect(nodGuard.nodBody.bolDown, "One to the head is still enough")
	_clear_floor()
	nodGuard = _plated(arrAt[1])
	nodGuard.nodBody.take_hit(_hit(MagicSettings.shared().fltBoltDamage))
	_expect(not nodGuard.nodBody.bolDown and nodGuard.nodBody.fltPlates <= 0.0, "A fire bolt cracks it, and leaves %.0f health" % nodGuard.nodBody.fltHealth)
	_clear_floor()
	nodGuard = _plated(arrAt[1])
	nodGuard.nodBody.take_hit(_hit(nodWorld.nodFight.nodGrenades.resSettings.fltDamage, 0, nodWorld.nodFight.nodGrenades.resSettings.fltBreaks))
	_expect(nodGuard.nodBody.bolDown, "A grenade beside them is enough")
	_clear_floor()
	nodGuard = _plated(arrAt[1])
	var objGas: ShotHit = _hit(10.0)
	objGas.bolInside = true
	nodGuard.nodBody.take_hit(objGas)
	_expect(is_equal_approx(nodGuard.nodBody.fltHealth, 90.0) and nodGuard.nodBody.fltPlates > 80.0, "Gas goes round it")
	_clear_floor()
	await _seconds(0.2)


## Two veterans who know of nobody: they walk together. Then one goes down, and the other is by itself until it finds another.
func _check_walks() -> void:
	_hide()
	var arrAt: Array[Vector3] = _pair(3.0, true)
	var arrTwo: Array[CorpGuard] = []
	for vc3At: Vector3 in arrAt:
		var nodGuard: CorpGuard = _foe(CorpGuard.Kind.VETERAN, vc3At)
		nodGuard.bolAlert = false
		nodGuard.fltShout = 0.0
		nodGuard.nodFoe = null
		arrTwo.append(nodGuard)
	nodWorld.nodFight.forget_all()
	arrTwo[0].pair_with(arrTwo[1])
	var vc3Far: Vector3 = Vector3.INF
	while vc3Far == Vector3.INF or vc3Far.distance_to(arrAt[0]) < 7.0:
		vc3Far = nodWorld.nodTower.random_spot(mission().intHere, arrAt[0], 12.0)
	arrTwo[0].fltIdle = 1000.0
	arrTwo[0].go_to(vc3Far)
	await _seconds(12.0)
	var fltWent: float = arrTwo[0].global_position.distance_to(arrAt[0])
	var fltApart: float = arrTwo[0].global_position.distance_to(arrTwo[1].global_position)
	if arrTwo[0].bolAlert or arrTwo[1].bolAlert:
		nodCheck.call("_say", "       They noticed you: no walk to look at")
	else:
		_expect(fltWent > 4.0 and fltApart < 3.5, "One veteran walks %.0f m off, the other is %.1f m from it" % [fltWent, fltApart])
	arrTwo[0].nodBody.take_hit(_hit(500.0))
	_expect(arrTwo[1].nodPartner == null, "One down, the other is alone")
	_clear_floor()
	await _seconds(0.2)
	arrTwo.clear()
	arrAt = _pair(4.0)
	for intI: int in range(4):
		arrTwo.append(_foe(CorpGuard.Kind.VETERAN, arrAt[intI % 2] + Vector3.UP * 0.01))
		arrTwo[-1].process_mode = Node.PROCESS_MODE_DISABLED
	arrTwo[0].pair_with(arrTwo[1])
	arrTwo[2].pair_with(arrTwo[3])
	arrTwo[0].nodBody.take_hit(_hit(500.0))
	_expect(arrTwo[1].nodPartner == null and arrTwo[1].fltPushWait >= CorpGuard.FLT_ALONE_WAITS, "It holds back")
	arrTwo[3].nodBody.take_hit(_hit(500.0))
	_expect(arrTwo[1].nodPartner == arrTwo[2] and arrTwo[2].nodPartner == arrTwo[1], "Two who are left make a new pair")
	_clear_floor()


## The mission's shares: veterans by twos, next to each other, and as many in armour.
func _check_mix() -> void:
	var resSettings: TowerMissionSettings = mission().resSettings
	var arrWas: Array[float] = [resSettings.fltVeterans, resSettings.fltArmoured]
	resSettings.fltVeterans = 0.0
	resSettings.fltArmoured = 0.0
	_expect(not resSettings.kinds_for(9).has(CorpGuard.Kind.VETERAN) and not resSettings.armoured_of(9).has(true), "A mission without tougher guards has none")
	var intTried: int = GameSettings.intTryGuards
	GameSettings.intTryGuards = 3
	_expect(resSettings.kinds_for(8).count(CorpGuard.Kind.VETERAN) == 4 and resSettings.armoured_of(8).count(true) == 4, "Unless the Debug tab asks for them")
	GameSettings.intTryGuards = intTried
	resSettings.fltVeterans = 0.5
	resSettings.fltArmoured = 0.5
	var intPairs: int = 0
	var intWear: int = 0
	var intAlone: int = 0
	var fltFar: float = 0.0
	for intTry: int in range(5):
		_clear_floor()
		for nodGuard: CorpGuard in mission()._put(mission().intHere, 8, nodWorld.nodPlayer.nodWalker.global_position, 4.0, 100.0):
			intWear += int(nodGuard.nodPlates != null)
			if nodGuard.enmKind != CorpGuard.Kind.VETERAN:
				continue
			intAlone += int(nodGuard.nodPartner == null)
			if nodGuard.nodPartner != null and not nodGuard.bolSecond:
				intPairs += 1
				fltFar = maxf(fltFar, nodGuard.global_position.distance_to(nodGuard.nodPartner.global_position))
	resSettings.fltVeterans = arrWas[0]
	resSettings.fltArmoured = arrWas[1]
	_expect(intPairs == 10 and intAlone == 0 and intWear == 20, "Half of 40 guards are veterans, in %d pairs at most %.1f m apart, and %d wear armour" % [intPairs, fltFar, intWear])
	_expect(fltFar < 3.5, "Each pair stands together")
	_clear_floor()


## One sees you, the other is round some corner: it comes over. Then you are gone, and they go on shooting at where you were.
func _check_help() -> void:
	var arrAt: Array[Vector3] = []
	var nodOther: CorpGuard = null
	var nodGuard: CorpGuard = null
	var bolCame: Array[bool] = [false]
	for intTry: int in range(5): # Anew if the other came upon you by itself, or is beside the first already: then there is nobody to call.
		_clear_floor()
		await _seconds(0.2)
		arrAt = _pair(9.0)
		_place_you(arrAt[0], arrAt[1])
		var vc3Far: Vector3 = _unseen_from(arrAt[1])
		if not _expect(vc3Far != Vector3.INF, "A spot out of sight"):
			return
		nodOther = _foe(CorpGuard.Kind.SECURITY, vc3Far)
		nodGuard = _foe(CorpGuard.Kind.SECURITY, arrAt[1])
		var bolNeedless: Array[bool] = [false]
		await _until(func() -> bool:
			bolCame[0] = bolCame[0] or nodOther.bolComes
			bolNeedless[0] = nodOther.bolSees or nodOther.global_position.distance_to(nodGuard.global_position) < CorpGuard.VC2_CALLS.x
			return bolCame[0] or bolNeedless[0], 12.0)
		if bolCame[0] or not bolNeedless[0]:
			break
	_expect(bolCame[0], "Security that sees you calls another over")
	var fltFrom: float = nodOther.global_position.distance_to(nodOther.vc3Post)
	await _until(func() -> bool: return not nodOther.bolComes, 15.0)
	var fltTo: float = nodOther.global_position.distance_to(nodOther.vc3Post)
	_expect(fltTo < 12.0 and not nodOther.bolComes, "Who comes, from %.0f m to %.0f m off" % [fltFrom, fltTo])
	var intBlind: Array[int] = [0]
	var cbShot: Callable = func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void:
		intBlind[0] += int((nodBy == nodGuard.nodBody and not nodGuard.bolSees) or (nodBy == nodOther.nodBody and not nodOther.bolSees))
	nodWorld.nodCombat.flew.connect(cbShot)
	for intTry: int in range(6):
		await _until(func() -> bool: return nodGuard._pins() or nodGuard.bolInCover and nodGuard.bolOut and nodGuard.bolSees, 10.0)
		_hide()
		await _seconds(4.0)
		if intBlind[0] > 0:
			break
		_place_you(arrAt[0], arrAt[1])
	nodWorld.nodCombat.flew.disconnect(cbShot)
	_expect(intBlind[0] > 0, "You are gone, and %d shots go to where you were" % intBlind[0])
	_clear_floor()
	await _seconds(0.2)


## Ten of them sent after you, who can't see you: looking for cover costs, so they mustn't all do it all the time.
func _check_looks() -> void:
	_hide()
	for intI: int in range(10):
		var vc3At: Vector3 = Vector3.INF
		while vc3At == Vector3.INF:
			vc3At = nodWorld.nodTower.random_spot(mission().intHere)
		_foe(CorpGuard.Kind.SECURITY, vc3At).bolHunts = true
	var intLooks: int = 0
	var intWas: int = nodWorld.nodFight.intCoverTick
	for intI: int in range(600):
		await nodWorld.get_tree().physics_frame
		intLooks += int(nodWorld.nodFight.intCoverTick != intWas)
		intWas = nodWorld.nodFight.intCoverTick
	_expect(intLooks <= 100, "Ten guards look for cover %.1f times a second between them" % (intLooks / 10.0))


## A spot some way from another, where nobody sees you; INF: none.
func _unseen_from(vc3Here: Vector3) -> Vector3:
	for intI: int in range(3000):
		var vc3Try: Vector3 = nodWorld.nodTower.random_spot(mission().intHere)
		if vc3Try != Vector3.INF and vc3Try.distance_to(vc3Here) > 11.0 and vc3Try.distance_to(vc3Here) < 28.0 \
				and not nodWorld.nodFight.can_see(vc3Try + Vector3.UP * FLT_EYE, nodWorld.nodPlayer.nodBody):
			return vc3Try
	return Vector3.INF
