class_name CheckGuards
extends CheckQuiet
## How gung-ho the guards are, for check_mission.gd ("guards" for this alone): ordinary security keeps away, walks, calls others over, shoots at where you
## were and falls back once it is hurt; veterans push in turns, never alone; a zealot rushes you; and how often they look for cover. On the first floor,
## with guards put there; you stand still and don't shoot.

const ARR_NAMES: Array[String] = ["security", "veteran", "zealot"]


func run() -> void:
	if not _expect(await _land(80.0), "Guards: on the roof"):
		return
	await _seconds(3.0)
	await _go_to_floor(1)
	nodWorld.nodSquad.bolLoose = false
	await _check_kinds()
	await _check_hurt()
	await _check_pairs()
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
		for enmKind: CorpGuard.Kind in CorpGuard.DIC_KINDS:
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
	for enmKind: CorpGuard.Kind in CorpGuard.DIC_KINDS:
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
	for intTry: int in range(3):
		var arrAt: Array[Vector3] = _pair(14.0)
		_place_you(arrAt[0], arrAt[1])
		var arrTwo: Array[CorpGuard] = [_foe(CorpGuard.Kind.VETERAN, arrAt[1]), _foe(CorpGuard.Kind.VETERAN, nodWorld.nodNav.nearest(arrAt[1] + Vector3(1.5, 0.0, 1.0)))]
		var arrWas: Array[bool] = [false, false]
		for intI: int in range(60 * 30):
			await nodWorld.get_tree().physics_frame
			for intWho: int in range(2):
				intPushes += int(arrTwo[intWho].bolPush and not arrWas[intWho])
				arrWas[intWho] = arrTwo[intWho].bolPush
			intBoth += int(arrWas[0] and arrWas[1])
			if arrWas[0] or arrWas[1]:
				intTicks += 1
				intCovered += int(arrTwo[1 if arrWas[0] else 0].nodCovers == arrTwo[0 if arrWas[0] else 1])
		_clear_floor()
		await _seconds(0.2)
	_expect(intPushes >= 3 and intBoth == 0, "Two veterans push in turns, %d times in 90 s, never both at once" % intPushes)
	_expect(intCovered > intTicks * 0.9, "And the other covers")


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
