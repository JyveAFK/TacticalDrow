class_name CheckWeapons
extends CheckQuiet
## Guns and grenades, for check_mission.gd ("weapons" for this alone): the dial, going from one dial to another, each gun firing and loading, who hears a silenced one, carrying two others,
## a team mate's guns while you are in them (the rest about classes: check_classes.gd), and what each grenade does to guards, to what anybody sees and to you. On the first floor, with guards put there.

var nodRifle: Rifle
var nodGrenades: Grenades


func run() -> void:
	if not _expect(await _land(80.0), "Weapons: on the roof"):
		return
	await _seconds(3.0)
	nodRifle = nodWorld.nodPlayer.nodRifle
	nodGrenades = nodWorld.nodGrenades
	await _check_wash()
	nodRifle.nodDial.objList.reset()
	nodGrenades.nodDial.objList.reset()
	for nodGuard: CorpGuard in mission().dicGuards.get(0, []):
		nodGuard.queue_free()
	mission().dicGuards[0] = []
	await _check_dial()
	await _check_each()
	await _check_body()
	await _check_left()
	await _go_to_floor(1)
	await _check_hearing()
	await _check_throw()
	await _check_switch()
	await _check_explosive()
	await _check_flash()
	await _check_smoke()
	await _check_tear()
	await _check_end()
	nodRifle.nodDial.objList.reset()


# ---------------------------------------------------------------- the gunship's wind

## How long tear gas let out there can be felt somewhere near, seconds.
func _gas_lasts(vc3At: Vector3) -> float:
	_lay(Grenades.Kind.TEAR, vc3At)
	var intFelt: int = 0
	var intNot: int = 0
	while intFelt < 60 * 30 and intNot < 60 * (4 if intFelt == 0 else 1):
		await _seconds(1.0 / 60.0)
		if nodGrenades.is_in_tear_gas(vc3At + Vector3.UP * 1.2):
			intFelt += 1
			intNot = 0
		else:
			intNot += 1
	return float(intFelt) / 60.0


func _check_wash() -> void:
	var nodRide: GunshipRide = mission().nodRide
	await _until(func() -> bool: return nodRide.enmPhase == GunshipRide.Phase.AROUND, 30.0)
	nodRide.call_or_send()
	if not _expect(await _until(func() -> bool: return nodRide.enmPhase == GunshipRide.Phase.WAITING, 90.0) < 90.0, "Called, the gunship stands on the roof"):
		return
	var vc3At: Vector3 = Vector3.INF
	while vc3At == Vector3.INF or nodRide.wash_at(vc3At) <= 0.0: # Not in the stairs' hut.
		vc3At = nodWorld.nodTower.random_spot(0, nodWorld.nodTower.pad().origin, 14.0)
	_expect(nodRide.wash_at(nodWorld.nodTower.stairs_foot(0)) <= 0.0, "Its blades blow on the roof, not on the floor under it")
	var fltLasts: float = await _gas_lasts(vc3At)
	_expect(fltLasts < 1.0, "Tear gas beside it is gone after %.1f s" % fltLasts)
	nodRide.call_or_send()
	await _until(func() -> bool: return nodRide.enmPhase == GunshipRide.Phase.AROUND and nodRide.wash_at(vc3At) <= 0.0, 30.0)
	fltLasts = await _gas_lasts(vc3At)
	_expect(fltLasts > 8.0, "Once it has flown off it stays for %.1f s" % fltLasts)


# ---------------------------------------------------------------- guns

## Left-handed: what you see of it is the other way round, and it shoots where it did.
func _check_left() -> void:
	var nodCamera: Camera3D = nodWorld.nodPlayer.nodCamera
	var bolWas: bool = GameSettings.bolLeftHanded
	var arrGrips: Array[Vector3] = []
	for bolLeft: bool in [false, true] as Array[bool]:
		GameSettings.bolLeftHanded = bolLeft
		await _seconds(1.0)
		arrGrips.append(nodCamera.to_local(nodRifle.global_position))
		_expect((-nodRifle.global_basis.z).angle_to(-nodCamera.global_basis.z) < 0.05 and (nodRifle.nodArms.basis.determinant() < 0.0) == bolLeft, "%s-handed it points ahead" % ("Left" if bolLeft else "Right"))
	_expect((arrGrips[0] * Rifle.VC3_MIRROR).distance_to(arrGrips[1]) < 0.02 and arrGrips[1].x < -0.05, "Left-handed the gun is on the other side")
	GameSettings.bolLeftHanded = bolWas



## A tap (intTo 0), or press and hold, and then so many more with the wheel.
func _dial(strAction: String, intTo: int) -> void:
	nodCheck.call("_press", strAction, true)
	if intTo > 0:
		await _seconds(0.5)
	for intI: int in range(intTo - 1):
		for bolPressed: bool in [true, false] as Array[bool]:
			var evWheel: InputEventMouseButton = InputEventMouseButton.new()
			evWheel.button_index = MOUSE_BUTTON_WHEEL_UP
			evWheel.pressed = bolPressed
			Input.parse_input_event(evWheel)
		await _seconds(0.1)
	nodCheck.call("_press", strAction, false)
	await _seconds(0.1)


func _check_dial() -> void:
	_expect(nodRifle.objGun.strKey == "rifle" and nodRifle.arrGuns.size() == 2, "You start with the rifle in your hands and one more")
	nodRifle.intRounds = 11
	await _dial("drow_weapons", 1)
	_expect(nodRifle.objNext != null, "Press and hold: the other one is coming")
	await _seconds(1.0)
	_expect(nodRifle.objGun.strKey == "silenced_pistol" and nodRifle.objNext == null and nodRifle.intRounds == 12, "It is the silenced pistol")
	await _dial("drow_weapons", 0)
	await _seconds(1.0)
	_expect(nodRifle.objGun.strKey == "rifle" and nodRifle.intRounds == 11, "A tap: the rifle again, with what was in it")


## Every gun, carried one after another: one pull, held, emptied and loaded.
func _check_each() -> void:
	nodWorld.nodPlayer.fltCamPitch = 0.6
	for strKey: String in Rifle.DIC_GUNS:
		nodRifle.nodDial.objList.arrange(PackedStringArray([strKey]))
		await _dial("drow_weapons", 0) # What was in your hands stays there if you still carry it.
		await _seconds(1.2)
		if not _expect(nodRifle.objGun.strKey == strKey and nodRifle.arrGuns.size() == 2, "First on the list, you carry the %s" % nodRifle.resSettings.strName.to_lower()):
			continue
		var resGun: RifleSettings = nodRifle.resSettings
		nodRifle.intRounds = resGun.intMagazine
		var intFlew: Array[int] = [0]
		var cbFlew: Callable = func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void: intFlew[0] += int(nodBy == nodRifle.nodBody)
		nodWorld.nodCombat.flew.connect(cbFlew)
		Input.action_press("drow_fire")
		await _seconds(1.0)
		Input.action_release("drow_fire")
		nodWorld.nodCombat.flew.disconnect(cbFlew)
		var intShot: int = resGun.intMagazine - nodRifle.intRounds
		var intWant: int = mini(roundi(resGun.fltRoundsPerMinute / 60.0), resGun.intMagazine) if resGun.bolAutomatic else 1
		_expect(absi(intShot - intWant) <= (1 if resGun.bolAutomatic else 0) and intFlew[0] >= intShot, "Fire held for a second: %d shots" % intShot)
		await _seconds(1.0)
		nodRifle.intRounds = resGun.intMagazine - 2
		Input.action_press("drow_reload")
		await _seconds(0.1)
		Input.action_release("drow_reload")
		var fltTook: float = await _until(func() -> bool: return not nodRifle.is_reloading(), 8.0)
		_expect(nodRifle.intRounds == resGun.intMagazine and absf(fltTook + 0.1 - resGun.fltReloadSeconds * (2.0 if resGun.bolSingly else 1.0)) < 0.15, "Full again after %.1f s" % fltTook)
	nodRifle.nodDial.objList.reset()
	nodRifle.refill()
	nodWorld.nodPlayer.fltCamPitch = 0.0
	await _seconds(0.5)


func _check_body() -> void:
	var nodDream: DreamWalk = nodWorld.nodSquad.nodDream
	nodRifle.intRounds = 9
	nodDream.arrRest.fill(1.0)
	await _dial("drow_dream", 2)
	await _seconds(0.5)
	_expect(nodDream.intIn == 1 and nodRifle.bolBorrowed and nodRifle.objGun.strKey == "burst_rifle" and nodRifle.intRounds != 9, "Q held and scrolled: in the second mate, a scout, with their burst rifle")
	await _dial("drow_weapons", 1)
	await _dial("drow_grenades", 0)
	await _seconds(0.7)
	_expect(nodRifle.objGun.strKey == "crossbow" and nodRifle.bolBorrowed and nodGrenades.arrLeft[0] == nodGrenades.resSettings.intEach, "The same key: their crossbow. Your grenades are on your own body")
	await _dial("drow_dream", 0)
	await _seconds(0.6)
	_expect(not nodDream.is_out() and not nodRifle.bolBorrowed and nodRifle.intRounds == 9, "Q tapped: home, and your own rifle as you left it")


func _check_hearing() -> void:
	var arrAt: Array[Vector3] = _pair(12.0, false)
	var nodGuard: CorpGuard = _guard(arrAt[1], arrAt[1] * 2.0 - arrAt[0])
	_place_you(arrAt[0], arrAt[0] * 2.0 - arrAt[1])
	nodWorld.nodSquad.bolLoose = false
	await _dial("drow_weapons", 1)
	await _seconds(1.0)
	await nodCheck.call("_fire_once")
	await _seconds(0.3)
	_expect(nodRifle.intRounds == 11 and nodGuard.is_unaware() and not nodWorld.nodSquad.bolLoose, "At 12 m a guard doesn't hear the silenced pistol, and your team holds its fire")
	await _dial("drow_weapons", 0)
	await _seconds(1.0)
	await nodCheck.call("_fire_once")
	await _seconds(0.3)
	_expect(nodGuard.bolAlert and nodRifle.intRounds == 8, "The rifle it does hear")
	_clear_floor()
	await _seconds(1.0)


# ---------------------------------------------------------------- grenades

## A guard that knows of you, over there, looking at you or away; and you here, looking at the spot before its feet.
func _foe(vc3You: Vector3, vc3At: Vector3, bolFaces: bool = true) -> CorpGuard:
	var nodGuard: CorpGuard = _guard(vc3At, vc3You if bolFaces else vc3At * 2.0 - vc3You)
	_place_you(vc3You, vc3At)
	nodWorld.nodPlayer.fltCamPitch = -0.25
	return nodGuard


## Lays one down there as if it had been thrown, with so long to go.
func _lay(enmKind: Grenades.Kind, vc3At: Vector3) -> Grenade:
	var nodNew: Grenade = Grenade.new()
	nodNew.make(enmKind, nodGrenades, nodGrenades._cloud_for(enmKind, vc3At) if nodGrenades.dicClouds.has(enmKind) else null)
	nodNew.fltFuse = 0.3
	nodGrenades.add_child(nodNew)
	nodNew.global_position = vc3At + Vector3.UP * 0.1
	nodNew.launch(Vector3.ZERO)
	return nodNew


## Thrown by the key, tapped and held: it goes where the dots say.
func _check_throw() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	_place_you(arrAt[0], arrAt[1])
	nodWorld.nodPlayer.fltCamPitch = -0.1
	await _seconds(0.3)
	nodCheck.set("bolSlowed", true)
	nodCheck.call("_press", "drow_grenades", true)
	await _seconds(0.6)
	_expect(nodGrenades.nodDial.is_pointing() and nodGrenades.nodDots.visible and nodGrenades.vc3Lands != Vector3.INF and Engine.time_scale < 0.5 and nodRifle.bolHandAway,
		"Press and hold: you see where it goes, in slow motion")
	nodCheck.call("_tap", "drow_aim")
	await _seconds(0.1)
	nodCheck.call("_press", "drow_grenades", false)
	await _seconds(1.5)
	_expect(nodGrenades.arrLeft[Grenades.Kind.SMOKE] == nodGrenades.resSettings.intEach and not nodRifle.bolHandAway, "Aiming puts it back")
	nodCheck.set("bolSlowed", false)
	var vc3Lands: Vector3 = nodGrenades.way(nodGrenades._hand(), nodGrenades._speed())[-1]
	await _dial("drow_grenades", 0)
	var nodOne: Array[Grenade] = [null]
	await _until(func() -> bool:
		for nodThing: Node in nodGrenades.get_children():
			if nodThing is Grenade:
				nodOne[0] = nodThing as Grenade
		return nodOne[0] != null, 1.0)
	if not _expect(nodOne[0] != null and nodGrenades.arrLeft[0] == nodGrenades.resSettings.intEach - 1, "A tap throws an explosive one"):
		return
	var fltNear: Array[float] = [INF]
	await _until(func() -> bool:
		if is_instance_valid(nodOne[0]):
			fltNear[0] = minf(fltNear[0], nodOne[0].global_position.distance_to(vc3Lands))
		return not is_instance_valid(nodOne[0]), 4.0)
	_expect(fltNear[0] < 0.35, "It goes where the dots said, within %.2f m, and blows up" % fltNear[0])
	_expect(nodRifle.is_free() and nodRifle.nodArms.fltDrawn <= 0.0, "And both hands are on the rifle again")
	await _dial("drow_grenades", 0)
	await _seconds(3.5)
	await _dial("drow_grenades", 0)
	await _seconds(0.3)
	_expect(nodGrenades.arrLeft[0] == 0 and nodGrenades.fltNote > 0.0 and nodGrenades.intThrow < 0, "Two, and then there are none left")


func _pad(intButton: JoyButton, bolPressed: bool) -> void:
	var evPad: InputEventJoypadButton = InputEventJoypadButton.new()
	evPad.button_index = intButton
	evPad.pressed = bolPressed
	Input.parse_input_event(evPad)


## From dial to dial with the keys still down: only the last one counts.
func _check_switch() -> void:
	var nodSquad: Squad = nodWorld.nodSquad
	var nodSpells: Spells = nodWorld.nodSpells
	var enmOrderWas: Squad.Order = nodSquad.enmOrder
	var arrLeftWas: Array[int] = nodGrenades.arrLeft.duplicate()
	var strGunWas: String = nodRifle.objGun.strKey
	nodCheck.set("bolSlowed", true)
	nodCheck.call("_press", "drow_weapons", true)
	await _seconds(0.5)
	nodCheck.call("_press", "drow_orders", true)
	await _seconds(0.05)
	_expect(KeyDial.nodHeld == nodSquad.nodDial and nodSquad.nodDial.bolOpen and nodSquad.nodDial.intAt == 0 and not nodRifle.nodDial.bolOpen, "Another number while one is held: its menu is up at once, on the tap")
	await _seconds(0.5)
	_expect(nodSquad.nodDial.intAt == 1, "And goes on to the press and hold")
	nodCheck.call("_press", "drow_weapons", false)
	await _seconds(0.1)
	_expect(KeyDial.nodHeld == nodSquad.nodDial and nodRifle.objNext == null and nodRifle.objGun.strKey == strGunWas, "Letting go of the first does nothing")
	nodCheck.call("_press", "drow_grenades", true)
	await _seconds(1.0)
	_expect(nodGrenades.nodDial.is_pointing() and nodRifle.bolHandAway and not nodSquad.nodDial.is_pointing() and is_equal_approx(Engine.time_scale, KeyDial.FLT_SLOW), "On to the grenades: one is in your hand, and time stays slow")
	nodCheck.call("_press", "drow_weapons", true)
	await _seconds(0.6)
	nodCheck.call("_press", "drow_orders", false)
	nodCheck.call("_press", "drow_grenades", false)
	await _seconds(0.1)
	_expect(KeyDial.nodHeld == nodRifle.nodDial and nodRifle.nodDial.intAt == 1 and is_equal_approx(Engine.time_scale, 1.0), "Back to the weapons from there, and time goes on as before")
	nodCheck.call("_press", "drow_weapons", false)
	await _seconds(1.5)
	_expect(nodRifle.objGun.strKey != strGunWas and nodGrenades.arrLeft == arrLeftWas and nodSquad.enmOrder == enmOrderWas, "The other gun comes up, and nothing was thrown or ordered on the way")
	await _dial("drow_weapons", 0)
	await _seconds(1.0)
	nodCheck.call("_press", "drow_grenades", true)
	await _seconds(0.8)
	nodCheck.call("_tap", "drow_weapons")
	await _seconds(0.1)
	_expect(nodRifle.objNext == null and KeyDial.nodHeld == null, "A tap on the way is a tap: the gun you have already")
	nodCheck.call("_press", "drow_grenades", false)
	await _seconds(0.5)
	nodSpells.refill()
	nodCheck.call("_press", "drow_grenades", true)
	await _seconds(0.8)
	nodCheck.call("_tap", "drow_ability")
	await _seconds(0.1)
	_expect(nodSpells.intCasts == nodSpells.nodDial.objList.on_key()[0].intWhich and nodGrenades.arrLeft == arrLeftWas, "With a grenade in hand, a tap on 3 casts, and the grenade is put back")
	nodCheck.call("_press", "drow_grenades", false)
	await _seconds(1.5)
	# The pad's left shoulder is the dreamwalk's key too, but turns the dial that is held.
	_pad(JOY_BUTTON_DPAD_LEFT, true)
	await _seconds(0.5)
	_pad(JOY_BUTTON_DPAD_UP, true)
	_pad(JOY_BUTTON_DPAD_LEFT, false)
	await _seconds(0.05)
	_pad(JOY_BUTTON_LEFT_SHOULDER, true)
	_pad(JOY_BUTTON_LEFT_SHOULDER, false)
	await _seconds(0.5)
	_expect(KeyDial.nodHeld == nodSquad.nodDial and nodSquad.nodDial.intAt == 1, "The pad goes from dial to dial too, and its shoulder turns the one it is on")
	for bolPressed: bool in [true, false] as Array[bool]:
		var evKey: InputEventKey = InputEventKey.new()
		evKey.physical_keycode = KEY_Q
		evKey.pressed = bolPressed
		Input.parse_input_event(evKey)
		if bolPressed:
			await _seconds(0.5)
			_expect(KeyDial.nodHeld == nodSquad.nodDream.nodDial, "Q goes to the team mates")
			nodCheck.call("_tap", "drow_aim")
			await _seconds(0.1)
	_pad(JOY_BUTTON_DPAD_UP, false)
	await _seconds(0.3)
	_expect(KeyDial.nodHeld == null and nodSquad.nodDream.intIn == DreamWalk.HOME and nodSquad.enmOrder == enmOrderWas and is_equal_approx(Engine.time_scale, 1.0), "Aiming calls it all off")
	nodCheck.set("bolSlowed", false)


func _check_explosive() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	var nodNear: CorpGuard = _foe(arrAt[0], arrAt[1])
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	await _seconds(0.2)
	_lay(Grenades.Kind.EXPLOSIVE, nodNear.global_position + nodNear.global_basis.x * 0.5)
	await _seconds(0.6)
	_expect(nodNear.nodBody.bolDown and nodYou.fltSinceHurt > 0.6, "Beside a guard it puts them down, and not you 9 m off")
	var fltWas: float = nodCheck.get("fltHurt")
	_lay(Grenades.Kind.EXPLOSIVE, arrAt[0] + arrAt[0].direction_to(arrAt[1]) * 1.5)
	await _seconds(0.6)
	_expect(float(nodCheck.get("fltHurt")) - fltWas > 30.0, "Beside you it hurts: %.0f" % (float(nodCheck.get("fltHurt")) - fltWas))
	# A floor in between.
	_clear_floor()
	var nodUnder: CorpGuard = _foe(arrAt[0], arrAt[1])
	_lay(Grenades.Kind.EXPLOSIVE, arrAt[1] + Vector3.UP * 4.6)
	await _seconds(0.35)
	_expect(nodUnder.nodBody.share() > 0.99, "Nothing comes through a floor")
	_clear_floor()
	await _seconds(0.5)


func _check_flash() -> void:
	var arrAt: Array[Vector3] = _pair(8.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	nodGuard.hear(nodYou, nodYou.eye())
	await _until(func() -> bool: return nodGuard.bolSees, 3.0)
	_expect(nodGuard.bolSees, "A guard has you in sight")
	_lay(Grenades.Kind.FLASH, arrAt[1].lerp(arrAt[0], 0.3) + Vector3.UP * 1.2) # Over the tables, that would hide it.
	await _until(func() -> bool: return nodGuard.fltBlind > 0.0, 1.0)
	_expect(nodGuard.fltBlind > 2.0 and nodGrenades.fltWhite > 0.4, "The flash blinds it for %.1f s, and your screen is white as you looked" % nodGuard.fltBlind)
	var intShots: Array[int] = [0]
	var cbShot: Callable = func(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void: intShots[0] += int(nodBy == nodGuard.nodBody)
	nodWorld.nodCombat.flew.connect(cbShot)
	await _seconds(0.1)
	var bolSaw: bool = nodGuard.bolSees
	var fltTook: float = await _until(func() -> bool: return nodGuard.fltBlind <= 0.0, 8.0)
	_expect(not bolSaw and intShots[0] == 0 and nodGrenades.fltWhite <= 0.0, "For those %.1f s it doesn't shoot, and you see again before it does" % fltTook)
	# It fights, or goes to cover and waits for you there, as a careful one does: for longer than anybody wants to wait here.
	var vc3Was: Vector3 = nodGuard.global_position
	var cbActs: Callable = func() -> bool: return nodGuard.bolSees or intShots[0] > 0 or nodGuard.global_position.distance_to(vc3Was) > 1.5
	await _until(cbActs, 10.0)
	_expect(nodGuard.bolAlert and bool(cbActs.call()), "Then it goes on")
	nodWorld.nodCombat.flew.disconnect(cbShot)
	_clear_floor()
	await _seconds(0.5)


func _check_smoke() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.process_mode = Node.PROCESS_MODE_DISABLED
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	await _seconds(0.2)
	_expect(nodWorld.nodFight.can_see(nodGuard.nodBody.eye(), nodYou), "You and a guard see each other")
	var nodOne: Grenade = _lay(Grenades.Kind.SMOKE, arrAt[0].lerp(arrAt[1], 0.5))
	var fltTook: float = await _until(func() -> bool: return not nodWorld.nodFight.can_see(nodGuard.nodBody.eye(), nodYou), 8.0)
	_expect(fltTook < 5.0, "Smoke in between: not any more, after %.1f s" % fltTook)
	# The floating origin moves while it stands.
	nodWorld.nodOrigin._shift(300, -200)
	await _seconds(0.1)
	_expect(not nodWorld.nodFight.can_see(nodGuard.nodBody.eye(), nodYou) and is_instance_valid(nodOne), "It stays there when the floating origin moves")
	fltTook += await _until(func() -> bool: return nodWorld.nodFight.can_see(nodGuard.nodBody.eye(), nodYou), 40.0)
	_expect(fltTook > 8.0 and fltTook < 35.0, "Gone again after %.0f s" % fltTook)
	_clear_floor()


func _check_tear() -> void:
	var arrAt: Array[Vector3] = _pair(9.0)
	_place_you(arrAt[0], arrAt[1])
	var nodYou: HitBody = nodWorld.nodPlayer.nodBody
	_lay(Grenades.Kind.TEAR, arrAt[1])
	# Well past the spot, not just up to it: a guard at the very edge is in it one moment and out the next.
	await _until(func() -> bool: return nodGrenades.dicClouds[Grenades.Kind.TEAR].any(func(nodCloud: GasCloud) -> bool: return nodCloud.get_gas_depth(arrAt[1] + Vector3.UP * 1.7) > 0.7), 8.0)
	var nodGuard: CorpGuard = _foe(arrAt[0], arrAt[1])
	nodGuard.nodBody.fltRestores = 0.0
	nodGuard.hear(nodYou, nodYou.eye())
	var fltTook: float = await _until(func() -> bool: return nodGuard.bolChokes, 8.0)
	_expect(nodGuard.bolChokes, "Tear gas: the guard chokes after %.1f s" % fltTook)
	_expect(nodGrenades.is_in_tear_gas(nodGuard.nodBody.eye()), "It is in the gas")
	var fltOut: float = await _until(func() -> bool: return nodGuard.nodBody.bolDown or not nodGrenades.is_in_tear_gas(nodGuard.nodBody.eye()), 20.0)
	_expect(not nodGuard.nodBody.bolDown and nodGuard.nodBody.share() < 1.0 and fltOut < 16.0,
			"It leaves the gas after %.1f s, %.1f m from there, with %.0f%% of its health" % [fltOut, nodGuard.global_position.distance_to(arrAt[1]), nodGuard.nodBody.share() * 100.0])
	_clear_floor()


## Another go: everything is back, and nothing is left in the air.
func _check_end() -> void:
	_lay(Grenades.Kind.SMOKE, nodWorld.nodPlayer.nodWalker.global_position)
	await _seconds(2.0)
	nodRifle.intRounds = 3
	_expect(await _land(80.0), "Another go")
	var bolClear: bool = true
	for enmKind: Grenades.Kind in nodGrenades.dicClouds:
		for nodCloud: GasCloud in nodGrenades.dicClouds[enmKind]:
			bolClear = bolClear and nodCloud.is_idle()
	_expect(bolClear and nodGrenades.arrLeft.min() == nodGrenades.resSettings.intEach and nodRifle.intRounds == nodRifle.resSettings.intMagazine, "All grenades and rounds are back, the air is clear")
