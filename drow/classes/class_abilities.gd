class_name ClassAbilities
extends Node3D
## The one thing each class can do (TeamClass), on one key while you are in a team mate: standing fast, vanishing, healing all round, a shockwave, raising everybody who has fallen (Necromancy). By
## themselves the mates don't use them: that is what you jump into them for. Afterwards it has to come back, for each mate by themselves, also while you are
## elsewhere. What goes on goes on without you. In your own body, and in who casts, the key is a dial with spells on it (Spells), the skill among them. Also here: healing somebody with the free hand (RifleSettings.fltHeals). A child of the Squad.

signal used(intMate: int)

const FLT_NOTE: float = 2.5
## Somebody who has vanished: only their outline glimmers.
const COL_GHOST: Color = Color(0.5, 0.35, 1.0, 0.07)
## Where a part's own look waits meanwhile.
const STR_LOOK: StringName = &"drow_look"
const FLT_FLOOR: float = 2.5
## Somebody who was down is up again with this share of their health.
const FLT_UP_WITH: float = 0.5
## How far a shockwave is heard, metres.
const FLT_HEARD: float = 25.0
## With the free hand you heal whoever you look at this nearly; the one you have already, a little further off. Radians.
const FLT_MENDS_AT: float = 0.2
const FLT_MENDS_STILL: float = 0.45

var nodSquad: Squad
var nodPlayer: DrowPlayer
## By mate: seconds it still goes on, and until it can be used again.
var arrLeft: Array[float] = []
var arrWait: Array[float] = []
var strNote: String = ""
var fltNote: float = 0.0
var nodSound: AudioStreamPlayer
var nodRing: PulseRing = PulseRing.new()
static var matGhost: StandardMaterial3D
var nodBeam: ArcBolt = ArcBolt.new()
## By mate: whether their person is shown clear; and whether your own arms are.
var arrClear: Array[bool] = []
var bolArmsClear: bool = false


func setup(nodNewSquad: Squad) -> void:
	name = "ClassAbilities"
	nodSquad = nodNewSquad
	nodPlayer = nodSquad.nodPlayer
	nodSquad.nodFight.nodCombat.flew.connect(_on_flew)
	nodSound = AudioStreamPlayer.new()
	nodSound.bus = &"Effects"
	add_child(nodSound)
	add_child(nodBeam)
	add_child(nodRing)
	_ready_all()


func _ready_all() -> void:
	arrLeft.resize(Squad.INT_MATES)
	arrLeft.fill(0.0)
	arrWait.resize(Squad.INT_MATES)
	arrWait.fill(0.0)
	arrClear.resize(Squad.INT_MATES)
	arrClear.fill(false)


## Everything ready, and nobody anything but themselves. Once you are in your own body, before the team is taken away.
func clear() -> void:
	_ready_all()
	_make_plain(nodPlayer.nodBody)
	nodPlayer.nodRifle.bolUnbound = false
	_show_arms(false)
	nodBeam.hide()
	nodRing.hide()
	fltNote = 0.0


func shift(vc3Offset: Vector3) -> void:
	nodRing.position -= vc3Offset


# ---------------------------------------------------------------- asking

func class_of(intI: int) -> TeamClass:
	return nodSquad.arrMates[intI].resClass


## It is going on now.
func is_on(intI: int, enmWhich: TeamClass.Ability) -> bool:
	return arrLeft[intI] > 0.0 and class_of(intI).enmAbility == enmWhich


## 0: just used, 1: ready.
func share(intI: int) -> float:
	return 1.0 - clampf(arrWait[intI] / maxf(cools(intI), 0.1), 0.0, 1.0)


## Seconds until they can again, for these people: what they have gained counts (Boosts).
func cools(intI: int) -> float:
	return class_of(intI).fltCools * nodSquad.nodDream.body_of(intI).objBoosts.less(&"cools")


func _reach(intI: int) -> float:
	return class_of(intI).fltReach * nodSquad.nodDream.body_of(intI).objBoosts.more(&"reach")


# ---------------------------------------------------------------- the key

func _unhandled_input(evInput: InputEvent) -> void:
	if nodSquad.nodSpells != null and nodSquad.nodSpells.has_key(): # On its dial there, or only spells.
		return
	if evInput.is_action_pressed("drow_ability") and not evInput.is_echo() and nodSquad.is_ready():
		get_viewport().set_input_as_handled()
		use()


## That of whoever you are in, or says why not.
func use() -> void:
	var intIn: int = nodSquad.nodDream.intIn
	if intIn == DreamWalk.HOME:
		_note("Skills are your team mates': jump into one with %s" % GameSettings.prompt_text("drow_dream").get_slice(",", 0))
		return
	var resClass: TeamClass = class_of(intIn)
	if arrWait[intIn] > 0.0:
		_note("%s: %d s more" % [resClass.strAbility, ceili(arrWait[intIn])])
		return
	if resClass.enmAbility == TeamClass.Ability.RAISE_ROOM:
		var strWhy: String = nodSquad.nodNecromancy.why_no_room(intIn, _reach(intIn))
		if strWhy != "":
			_note(strWhy)
			return
	arrWait[intIn] = cools(intIn)
	arrLeft[intIn] = resClass.fltLasts * nodPlayer.nodBody.objBoosts.more(&"lasts")
	nodSound.stream = load(resClass.strSound) as AudioStream
	nodSound.play()
	match resClass.enmAbility:
		TeamClass.Ability.HEAL_ALL:
			_heal_all(resClass, _reach(intIn))
		TeamClass.Ability.SHOCKWAVE:
			_shock(resClass, _reach(intIn))
		TeamClass.Ability.RAISE_ROOM:
			nodSquad.nodNecromancy.raise_room(intIn, _reach(intIn), arrLeft[intIn])
	_mindbodies()
	used.emit(intIn)


func _note(strNew: String) -> void:
	strNote = strNew
	fltNote = FLT_NOTE


## Yours first, whoever is in it, and then the others'.
func bodies() -> Array[HitBody]:
	var arrOut: Array[HitBody] = [nodSquad.nodDream.home_body()]
	for intI: int in range(nodSquad.arrMates.size()):
		arrOut.append(nodSquad.nodDream.body_of(intI))
	return arrOut


func _heal_all(resClass: TeamClass, fltReach: float) -> void:
	var vc3Here: Vector3 = nodPlayer.nodBody.global_position
	nodRing.send(vc3Here, fltReach, resClass.colLook)
	for nodBody: HitBody in bodies():
		if nodBody.global_position.distance_to(vc3Here) > fltReach or absf(nodBody.global_position.y - vc3Here.y) > FLT_FLOOR:
			continue
		if nodBody.bolDown:
			nodBody.get_up(FLT_UP_WITH)
		else:
			nodBody.heal(resClass.fltMuch * nodPlayer.nodBody.objBoosts.more(&"much"))


## Every guard it reaches with no wall in between.
func _shock(resClass: TeamClass, fltReach: float) -> void:
	var vc3Here: Vector3 = nodPlayer.nodBody.chest()
	nodRing.send(nodPlayer.nodBody.global_position, fltReach, resClass.colLook)
	nodSquad.bolLoose = true
	for nodBot: Fighter in nodSquad.nodFight.arrBots:
		if nodBot.nodBody.enmSide == HitBody.Party.TEAM or nodBot.nodBody.bolDown or nodBot.nodBody.chest().distance_to(vc3Here) > fltReach:
			continue
		if nodSquad.nodFight.is_clear(vc3Here, nodBot.nodBody.chest()) or nodSquad.nodFight.is_clear(nodPlayer.nodBody.eye(), nodBot.nodBody.eye()):
			nodBot.stun(resClass.fltMuch * nodPlayer.nodBody.objBoosts.more(&"much"))
			nodSquad.nodFight.nodCombat.bolt(vc3Here, nodBot.nodBody.chest(), resClass.colLook)
	nodSquad.nodFight.noise(nodPlayer.nodBody, vc3Here, FLT_HEARD)


## A shot gives somebody away who has vanished.
func _on_flew(_vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, _fltLoud: float) -> void:
	if nodBy == null or not nodBy.bolUnseen:
		return
	nodBy.bolUnseen = false
	for intI: int in range(nodSquad.arrMates.size()):
		if nodSquad.nodDream.body_of(intI) == nodBy:
			arrLeft[intI] = 0.0


# ---------------------------------------------------------------- each tick

func _physics_process(fltDelta: float) -> void:
	fltNote = maxf(fltNote - fltDelta, 0.0)
	if nodSquad.arrMates.is_empty():
		return
	for intI: int in range(nodSquad.arrMates.size()):
		arrLeft[intI] = maxf(arrLeft[intI] - fltDelta, 0.0) if not nodSquad.nodDream.body_of(intI).bolDown else 0.0
		arrWait[intI] = maxf(arrWait[intI] - fltDelta, 0.0)
	_mindbodies()
	_mend(fltDelta)


## What each body is like now: its class's, or changed by what is going on.
func _mindbodies() -> void:
	_make_plain(nodSquad.nodDream.home_body())
	for intI: int in range(nodSquad.arrMates.size()):
		var resClass: TeamClass = class_of(intI)
		var nodBody: HitBody = nodSquad.nodDream.body_of(intI)
		var objBoosts: Boosts = nodBody.objBoosts
		nodBody.fltFeels = resClass.fltFeels * objBoosts.less(&"hardy") * (resClass.fltMuch * objBoosts.less(&"much") if is_on(intI, TeamClass.Ability.STAND_FAST) else 1.0)
		nodBody.fltHides = resClass.fltHides * objBoosts.more(&"hides")
		nodBody.fltHelps = resClass.fltHelps * objBoosts.more(&"helps")
		nodBody.bolUnseen = is_on(intI, TeamClass.Ability.VANISH)
	var intIn: int = nodSquad.nodDream.intIn
	nodPlayer.nodRifle.bolUnbound = intIn != DreamWalk.HOME and is_on(intIn, TeamClass.Ability.STAND_FAST)


## No class: only what they have gained.
static func _make_plain(nodBody: HitBody) -> void:
	nodBody.fltFeels = nodBody.objBoosts.less(&"hardy")
	nodBody.fltHides = nodBody.objBoosts.more(&"hides")
	nodBody.fltHelps = nodBody.objBoosts.more(&"helps")
	nodBody.bolUnseen = false


## With the free hand: health for whoever you look at, or up again.
func _mend(fltDelta: float) -> void:
	var nodRifle: Rifle = nodPlayer.nodRifle
	if not nodRifle.bolMends:
		return
	nodRifle.nodMends = _whom_to_mend(nodRifle)
	if nodRifle.nodMends == null:
		return
	if nodRifle.nodMends.bolDown:
		nodRifle.nodMends.help(fltDelta / Squad.FLT_HELP_SECONDS)
	else:
		nodRifle.nodMends.heal(nodRifle.resSettings.fltHeals * fltDelta)


func _whom_to_mend(nodRifle: Rifle) -> HitBody:
	var vc3Eye: Vector3 = nodPlayer.nodCamera.global_position
	var vc3Ahead: Vector3 = -nodPlayer.nodCamera.global_basis.z
	var nodBest: HitBody = null
	var fltBest: float = INF
	for nodBody: HitBody in bodies():
		var vc3Off: Vector3 = _middle(nodBody) - vc3Eye
		if nodBody == nodPlayer.nodBody or nodBody.share() >= 1.0 or vc3Off.length() > nodRifle.resSettings.fltHealsFar:
			continue
		var fltAway: float = vc3Off.angle_to(vc3Ahead)
		if fltAway < (FLT_MENDS_STILL if nodBody == nodRifle.nodMends else FLT_MENDS_AT) and fltAway < fltBest and nodSquad.nodFight.is_clear(vc3Eye, _middle(nodBody)):
			fltBest = fltAway
			nodBest = nodBody
	return nodBest


static func _middle(nodBody: HitBody) -> Vector3:
	return nodBody.global_position + Vector3.UP * 0.35 if nodBody.bolDown else nodBody.chest()


# ---------------------------------------------------------------- what you see of it

func _process(_fltDelta: float) -> void:
	var nodRifle: Rifle = nodPlayer.nodRifle
	if nodRifle != null and is_instance_valid(nodRifle.nodMends) and nodRifle.nodArms.fltMends > 0.6:
		nodBeam.draw_to(nodPlayer.nodCamera.global_transform * nodRifle.nodArms.palm(), _middle(nodRifle.nodMends), RifleModel.COL_HEAL * 0.6, 0.03, 0.012)
	else:
		nodBeam.hide()
	if nodSquad.arrMates.is_empty():
		return
	for intI: int in range(nodSquad.arrMates.size()):
		var bolClear: bool = is_on(intI, TeamClass.Ability.VANISH) and intI != nodSquad.nodDream.intIn
		if bolClear != arrClear[intI]:
			arrClear[intI] = bolClear
			_see_through(nodSquad.arrMates[intI], bolClear)
	var bolYou: bool = nodSquad.nodDream.is_out() and is_on(nodSquad.nodDream.intIn, TeamClass.Ability.VANISH)
	if bolYou or bolArmsClear: # Each frame: another gun may have come up.
		_show_arms(bolYou)


func _show_arms(bolClear: bool) -> void:
	bolArmsClear = bolClear
	if nodPlayer.nodRifle != null:
		_see_through(nodPlayer.nodRifle.nodModel, bolClear)
		_see_through(nodPlayer.nodRifle.nodArms, bolClear)


static func _see_through(nodOf: Node, bolClear: bool) -> void:
	for nodPart: Node in nodOf.find_children("*", "MeshInstance3D", true, false):
		var nodMesh: MeshInstance3D = nodPart as MeshInstance3D
		if bolClear and not nodMesh.has_meta(STR_LOOK):
			nodMesh.set_meta(STR_LOOK, [nodMesh.material_override, nodMesh.cast_shadow])
			nodMesh.material_override = _ghost()
			nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif not bolClear and nodMesh.has_meta(STR_LOOK):
			var arrLook: Array = nodMesh.get_meta(STR_LOOK)
			nodMesh.material_override = arrLook[0] as Material
			nodMesh.cast_shadow = arrLook[1] as GeometryInstance3D.ShadowCastingSetting
			nodMesh.remove_meta(STR_LOOK)


static func _ghost() -> StandardMaterial3D:
	if matGhost == null:
		matGhost = StandardMaterial3D.new()
		matGhost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		matGhost.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		matGhost.albedo_color = COL_GHOST
		matGhost.rim_enabled = true
		matGhost.rim = 1.0
		matGhost.rim_tint = 1.0
		matGhost.emission_enabled = true
		matGhost.emission = Color(COL_GHOST, 1.0)
		matGhost.emission_energy_multiplier = 0.25
	return matGhost
