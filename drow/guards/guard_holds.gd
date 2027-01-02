class_name GuardHolds
extends Node3D
## What the guards' Suppressors (GuardSuppressor) have put down: patches of thorns and foam, the ring on the floor that shows where the next will be, the slow and the jammer's waves, with their
## sounds. Part of the mission (TowerMission), and Fight.nodHolds for whoever asks. Who is slowed or snared is in everybody's own Hindrance, as with your team's. Numbers: HoldSettings.

const INT_FIELDS: int = 5
const INT_LOBS: int = 3
const INT_RINGS: int = 3
## The floor may be this far under somebody's feet, metres.
const FLT_UNDER: float = 2.5
## Up and down somebody is still on the same floor, metres.
const FLT_FLOOR: float = 2.5
## The ring on the floor blinks this fast at first and at last, times a second.
const VC2_BLINKS: Vector2 = Vector2(2.0, 7.0)


## Where something is about to be put, by whom.
class Warning:
	extends RefCounted
	var nodBy: GuardSuppressor
	var nodRing: MeshInstance3D
	var matRing: StandardMaterial3D
	var colRing: Color = Color.WHITE
	var fltLeft: float = 0.0


var nodMission: TowerMission
var nodFight: Fight
var resHold: HoldSettings = HoldSettings.shared()
## Until somebody may put down the next, seconds.
var fltWait: float = 0.0
var arrFields: Array[SnareField] = []
## Whose each field is; null: nobody's any more.
var arrBy: Array[GuardSuppressor] = []
var arrLobs: Array[Lob] = []
var arrWarnings: Array[Warning] = []
var arrWaves: Array[PulseRing] = []
var nodSound: AudioStreamPlayer3D
var nodCastSound: AudioStreamPlayer3D
var nodJamSound: AudioStreamPlayer3D
## You have been told once what to do about each.
var bolToldMage: bool = false
var bolToldFoam: bool = false
var bolToldJammer: bool = false


func setup(nodNewMission: TowerMission) -> void:
	name = "GuardHolds"
	nodMission = nodNewMission
	nodFight = nodMission.nodFight
	nodFight.nodHolds = self
	for intI: int in range(INT_FIELDS):
		var nodField: SnareField = SnareField.new()
		nodField.nodFight = nodFight
		add_child(nodField)
		arrFields.append(nodField)
		arrBy.append(null)
	for intI: int in range(INT_LOBS):
		arrLobs.append(Lob.new())
		add_child(arrLobs[-1])
		arrWaves.append(PulseRing.new())
		add_child(arrWaves[-1])
	for intI: int in range(INT_RINGS):
		arrWarnings.append(_make_warning())
	nodSound = _make_sound(8.0)
	nodCastSound = _make_sound(8.0)
	nodJamSound = _make_sound(6.0)


func _make_sound(fltLoud: float) -> AudioStreamPlayer3D:
	var nodOut: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	nodOut.bus = &"Effects"
	nodOut.unit_size = fltLoud
	nodOut.max_distance = 50.0
	nodOut.top_level = true
	add_child(nodOut)
	return nodOut


func _make_warning() -> Warning:
	var objOut: Warning = Warning.new()
	objOut.matRing = StandardMaterial3D.new()
	objOut.matRing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mshRing: TorusMesh = TorusMesh.new()
	mshRing.inner_radius = 0.97
	mshRing.outer_radius = 1.0
	mshRing.rings = 48
	mshRing.ring_segments = 6
	mshRing.material = objOut.matRing
	objOut.nodRing = MeshInstance3D.new()
	objOut.nodRing.mesh = mshRing
	objOut.nodRing.top_level = true
	objOut.nodRing.visible = false
	objOut.nodRing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(objOut.nodRing)
	return objOut


func clear() -> void:
	fltWait = 0.0
	bolToldMage = false
	bolToldFoam = false
	bolToldJammer = false
	arrBy.fill(null)
	for nodField: SnareField in arrFields:
		nodField.clear()
	for nodLob: Lob in arrLobs:
		nodLob.clear()
	for nodWave: PulseRing in arrWaves:
		nodWave.hide()
	for objWarning: Warning in arrWarnings:
		_end_warning(objWarning)
	for nodOne: AudioStreamPlayer3D in [nodSound, nodCastSound, nodJamSound] as Array[AudioStreamPlayer3D]:
		nodOne.stop()


## The floating origin moved everything by -vc3Offset.
func shift(vc3Offset: Vector3) -> void:
	for nodLob: Lob in arrLobs:
		nodLob.shift(vc3Offset)
	for nodThing: Node3D in get_children():
		if not nodThing is Lob:
			nodThing.global_position -= vc3Offset


# ---------------------------------------------------------------- for whoever asks

## Whether one of them may put something down now.
func is_free() -> bool:
	return fltWait <= 0.0


## On the same floor, and that near.
func is_round(nodBody: HitBody, vc3At: Vector3, fltReach: float) -> bool:
	return nodBody.global_position.distance_to(vc3At) < fltReach and absf(nodBody.global_position.y - vc3At.y) < FLT_FLOOR


## The floor somebody stands on, or INF.
func floor_under(nodBody: HitBody) -> Vector3:
	var vc3From: Vector3 = nodBody.global_position + Vector3.UP * 0.5
	var dicFloor: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3From + Vector3.DOWN * FLT_UNDER, SnareField.INT_MASK))
	return dicFloor["position"] as Vector3 if not dicFloor.is_empty() and (dicFloor["normal"] as Vector3).y > 0.7 else Vector3.INF


## Whether whoever of your team stands there is held.
func is_held(vc3At: Vector3) -> bool:
	for nodField: SnareField in arrFields:
		if nodField.holds(vc3At):
			return true
	return false


## Who is about to put something down that would get whoever stands there, or null.
func threat_to(vc3At: Vector3) -> GuardSuppressor:
	for objWarning: Warning in arrWarnings:
		if objWarning.nodRing.visible and is_instance_valid(objWarning.nodBy) and objWarning.nodRing.global_position.distance_to(vc3At) < objWarning.nodBy.reach_of(objWarning.nodBy.enmTrick) + SnareField.FLT_HOLDS:
			return objWarning.nodBy
	return null


## Whose jammer works on whoever stands there, or null.
func jammer_at(nodBody: HitBody) -> GuardSuppressor:
	for nodBot: Fighter in nodFight.arrBots:
		var nodGuard: GuardSuppressor = nodBot as GuardSuppressor
		if nodGuard != null and nodGuard.is_jamming() and not nodGuard.nodBody.bolAbsent and is_round(nodBody, nodGuard.global_position, resHold.fltJamReach):
			return nodGuard
	return null


# ---------------------------------------------------------------- what they do

func warn(nodBy: GuardSuppressor, vc3At: Vector3, fltReach: float, colRing: Color, fltTakes: float) -> void:
	fltWait = maxf(resHold.fltEvery, fltTakes)
	var objUse: Warning = arrWarnings[0]
	for objWarning: Warning in arrWarnings:
		if objWarning.fltLeft < objUse.fltLeft:
			objUse = objWarning
	objUse.nodBy = nodBy
	objUse.colRing = colRing
	objUse.fltLeft = fltTakes
	objUse.nodRing.global_position = vc3At + Vector3.UP * 0.06
	objUse.nodRing.scale = Vector3(fltReach, 1.0, fltReach)
	objUse.nodRing.show()
	_sound_at(nodCastSound, "wand_charge" if nodBy.is_mage() else "pin", nodBy.global_position, 0.8 if nodBy.is_mage() else 1.0)
	if threat_to(_you().global_position) != nodBy:
		return
	if nodBy.is_mage() and not bolToldMage:
		bolToldMage = true
		nodMission.note("A mage: get out of the ring, or hit them while the hand is up and it breaks")
	elif not nodBy.is_mage() and not bolToldFoam:
		bolToldFoam = true
		nodMission.note("Sticky foam: get out of the ring before it lands")


func _end_warning(objWarning: Warning) -> void:
	objWarning.nodBy = null
	objWarning.fltLeft = 0.0
	objWarning.nodRing.hide()


func _you() -> HitBody:
	return nodMission.nodPlayer.nodBody


func put_down(nodBy: GuardSuppressor, enmTrick: GuardSuppressor.Trick, vc3Hand: Vector3, vc3At: Vector3) -> void:
	if enmTrick == GuardSuppressor.Trick.SLOW:
		_forget_warning(nodBy)
		_slow_round(vc3At)
		return
	var nodLob: Lob = arrLobs[0]
	for nodOther: Lob in arrLobs:
		if nodOther.is_idle():
			nodLob = nodOther
	_sound_at(nodSound, "lob", vc3Hand)
	nodLob.go(vc3Hand, vc3At, GuardSuppressor.color_of(enmTrick), func() -> bool: return _lay(nodLob.vc3To, enmTrick == GuardSuppressor.Trick.FOAM, nodBy))


## Something came in between: nothing comes of it.
func broken(nodBy: GuardSuppressor) -> void:
	_forget_warning(nodBy)
	_sound_at(nodCastSound, "fizzle", nodBy.global_position)


func _forget_warning(nodBy: GuardSuppressor) -> void:
	for objWarning: Warning in arrWarnings:
		if objWarning.nodBy == nodBy:
			_end_warning(objWarning)


## Down: a mage's thorns wither. Foam stays.
func gone(nodBy: GuardSuppressor) -> void:
	_forget_warning(nodBy)
	if not nodBy.is_mage():
		return
	for intI: int in range(arrFields.size()):
		if arrBy[intI] == nodBy:
			arrBy[intI] = null
			arrFields[intI].wither()


func _lay(vc3At: Vector3, bolFoam: bool, nodBy: GuardSuppressor) -> bool:
	if not is_instance_valid(nodBy): # The floor it was on is gone, and they with it.
		return true
	_forget_warning(nodBy)
	if nodBy.nodBody.bolDown and not bolFoam:
		return true
	var intUse: int = 0
	for intI: int in range(arrFields.size()): # One that is free, or else the oldest.
		var bolBetter: bool = arrFields[intI].is_idle() and not arrFields[intUse].is_idle()
		if bolBetter or (arrFields[intI].is_idle() == arrFields[intUse].is_idle() and arrFields[intI].fltAge > arrFields[intUse].fltAge):
			intUse = intI
	arrBy[intUse] = nodBy
	if bolFoam:
		arrFields[intUse].lay(vc3At, resHold.fltFoamReach, resHold.fltFoamLasts, resHold.fltFoamBy * 0.01, HitBody.Party.GUARDS, true)
	else:
		arrFields[intUse].lay(vc3At, resHold.fltSnareReach, resHold.fltSnareLasts, resHold.fltSnareBy * 0.01, HitBody.Party.GUARDS, false)
	_sound_at(nodSound, "foam" if bolFoam else "snare", vc3At)
	return true


func _slow_round(vc3At: Vector3) -> void:
	_wave().send(vc3At, resHold.fltSlowReach, Spells.ARR_COLOURS[Spells.Kind.SLOW])
	_sound_at(nodSound, "slow", vc3At)
	for nodBody: HitBody in nodFight.foes_of(HitBody.Party.GUARDS):
		if is_round(nodBody, vc3At, resHold.fltSlowReach) and nodFight.is_clear(vc3At + Vector3.UP * 1.3, nodBody.chest()):
			nodBody.objHinders.put(Hindrance.Kind.SLOW, resHold.fltSlowBy * 0.01, resHold.fltSlowLasts)


func whine(nodBy: GuardSuppressor) -> void:
	_sound_at(nodJamSound, "wand_charge", nodBy.global_position, 1.5)


## Each tick while it is on. bolWave: with a wave to be seen and heard.
func jam(nodBy: GuardSuppressor, bolWave: bool) -> void:
	if bolWave:
		_wave().send(nodBy.global_position, resHold.fltJamReach, Spells.ARR_COLOURS[Spells.Kind.JAMMER] * 0.6)
		_sound_at(nodJamSound, "jammer", nodBy.global_position)
	for nodBody: HitBody in nodFight.foes_of(HitBody.Party.GUARDS):
		if is_round(nodBody, nodBy.global_position, resHold.fltJamReach):
			nodBody.objHinders.jam(resHold.fltJamBy * 0.01, 0.4)
			if nodBody == _you() and not bolToldJammer:
				bolToldJammer = true
				nodMission.note("A brain jammer: get away from it, or drop whoever carries it")


## The one that was sent longest ago.
func _wave() -> PulseRing:
	var nodOut: PulseRing = arrWaves[0]
	for nodWave: PulseRing in arrWaves:
		if nodWave.fltGone > nodOut.fltGone:
			nodOut = nodWave
	return nodOut


func _sound_at(nodWhere: AudioStreamPlayer3D, strSound: String, vc3At: Vector3, fltPitch: float = 1.0) -> void:
	nodWhere.global_position = vc3At + Vector3.UP
	nodWhere.stream = load("res://drow/sound/%s.wav" % strSound) as AudioStream
	nodWhere.pitch_scale = fltPitch * randf_range(0.95, 1.05)
	nodWhere.play()


func _physics_process(fltDelta: float) -> void:
	fltWait = maxf(fltWait - fltDelta, 0.0)


func _process(fltDelta: float) -> void:
	for objWarning: Warning in arrWarnings:
		if not objWarning.nodRing.visible:
			continue
		if not is_instance_valid(objWarning.nodBy):
			_end_warning(objWarning)
			continue
		objWarning.fltLeft -= fltDelta
		var fltShare: float = objWarning.nodBy.trick_share() if objWarning.nodBy.enmTrick != GuardSuppressor.Trick.NONE else 1.0
		var fltBlink: float = 0.5 + 0.5 * sin(TAU * lerpf(VC2_BLINKS.x, VC2_BLINKS.y, fltShare) * fltShare)
		objWarning.matRing.albedo_color = objWarning.colRing * lerpf(0.9, 2.4, fltBlink)
