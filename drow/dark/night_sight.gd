class_name NightSight
extends Node3D
## How you see: with your eyes as they are, or on one key, in turn, with what whoever you are in has. Every elf has night sight: dim, cool, not far, and a shot, a fire bolt or a lamp
## dazzles it. Heat goggles, once you have taken a pair off a guard (Blackout): who is warm stands out, also through smoke, and nothing dazzles them. And electronics, for a class that
## senses them (TeamClass.bolSensesTech): cameras, locked doors and the like, through walls. Sensing life is a spell (Spells). What glows is Senses' business, the tint SightView's.
##
## Also how black the dark is: the world's ambient light and how much colour there is are this node's own; nothing else may set them.

enum Mode { EYES, NIGHT, HEAT, TECH }

const ARR_NAMES: Array[String] = ["Your eyes", "Night sight", "Heat goggles", "Electronics"]
const COL_NIGHT: Color = Color(0.5, 0.66, 1.0)
## By Mode: how many times as bright the ambient light is, in the dark and with the lamps on; and how much colour is left.
const ARR_DARK: Array[float] = [1.0, 4.6, 2.4, 1.6]
const ARR_LIT: Array[float] = [1.0, 2.2, 1.2, 1.0]
const ARR_COLOUR: Array[float] = [1.0, 0.3, 0.6, 0.7]
## Its own light, for what ambient light leaves flat.
const FLT_OWN_LIGHT: float = 1.3
## From one way of seeing to another, and into the dark, a second.
const FLT_CHANGES: float = 4.0
const FLT_GETS_DARK: float = 2.5
## Night sight where the lamps are on: as dazzled as this. What dazzles it otherwise, 0 to 1: your own shot, somebody else's within FLT_FLASH_FAR metres in view, a fire bolt, an explosion,
## a flashbang, and a torch in your face a second.
const FLT_LAMPS: float = 0.3
const FLT_OWN_SHOT: float = 0.22
const FLT_SHOT: float = 0.3
const FLT_FLASH_FAR: float = 20.0
const FLT_BLAST: float = 0.9
const FLT_TORCH: float = 1.6
const FLT_TORCH_MOST: float = 0.45
const FLT_MOST: float = 0.7

var nodPlayer: DrowPlayer
var nodSquad: Squad
var nodSpells: Spells
var nodGrenades: Grenades
var resEnv: Environment
var resDark: DarkSettings = DarkSettings.shared()
var nodMission: TowerMission
var nodSenses: Senses = Senses.new()
var nodLight: OmniLight3D
var nodSound: AudioStreamPlayer
## The ambient light as the time of night has it.
var fltUsual: float = 0.35
var enmMode: Mode = Mode.EYES
## How far each way of seeing has come in, 0 to 1; and how dark it is here, 0 to 1.
var arrIn: Array[float] = [1.0, 0.0, 0.0, 0.0]
var fltGloom: float = 0.0
var fltDazzle: float = 0.0


func setup(nodNewPlayer: DrowPlayer, nodNewSquad: Squad, nodNewSpells: Spells, nodNewGrenades: Grenades, resNewEnv: Environment) -> void:
	nodPlayer = nodNewPlayer
	nodSquad = nodNewSquad
	nodSpells = nodNewSpells
	nodGrenades = nodNewGrenades
	resEnv = resNewEnv
	fltUsual = resEnv.ambient_light_energy
	resEnv.adjustment_enabled = true # All the time, or the picture would be worked out anew the first time.
	add_child(nodSenses)
	nodLight = OmniLight3D.new()
	nodLight.light_color = COL_NIGHT
	nodLight.light_specular = 0.1
	nodLight.omni_attenuation = 0.9
	nodLight.visible = false
	nodPlayer.nodCamera.add_child(nodLight)
	nodSound = AudioStreamPlayer.new()
	nodSound.bus = &"Effects"
	nodSound.volume_db = -8.0
	add_child(nodSound)
	nodSquad.nodFight.nodCombat.flew.connect(_on_flew)
	nodGrenades.went_off.connect(_on_grenade)


## Another mission, or null: none.
func follow(nodNewMission: TowerMission) -> void:
	nodMission = nodNewMission
	nodSenses.nodMission = nodNewMission
	nodSenses.refresh()
	look_with(Mode.EYES)
	fltDazzle = 0.0
	nodSpells.fltLife = 0.0


# ---------------------------------------------------------------- which

func has(enmWhich: Mode) -> bool:
	match enmWhich:
		Mode.HEAT:
			return nodMission != null and nodMission.nodBlackout.bolGoggles
		Mode.TECH:
			return nodSquad.nodDream.is_out() and nodSquad.nodAbilities.class_of(nodSquad.nodDream.intIn).bolSensesTech
	return true


## What the key gives next.
func next() -> Mode:
	for intI: int in range(1, Mode.size()):
		var enmTry: Mode = (enmMode + intI) % Mode.size() as Mode
		if has(enmTry):
			return enmTry
	return Mode.EYES


func look_with(enmNew: Mode) -> void:
	if enmNew == enmMode:
		return
	enmMode = enmNew
	for arrClouds: Array in nodGrenades.dicClouds.values():
		for nodCloud: GasCloud in arrClouds:
			nodCloud.see_through(enmMode == Mode.HEAT)
	nodSound.stream = load("res://drow/sound/%s.wav" % ("sight_on" if enmMode != Mode.EYES else "sight_off")) as AudioStream
	nodSound.play()


func _unhandled_input(evInput: InputEvent) -> void:
	if evInput.is_action_pressed("drow_sight") and not evInput.is_echo() and nodMission != null and nodPlayer.is_afoot():
		get_viewport().set_input_as_handled()
		look_with(next())


# ---------------------------------------------------------------- what dazzles

func _dazzle(fltBy: float, fltMost: float = FLT_MOST) -> void:
	if enmMode == Mode.NIGHT:
		fltDazzle = maxf(fltDazzle, minf(fltDazzle + fltBy, fltMost))


func _sees(vc3At: Vector3) -> bool:
	var nodCamera: Camera3D = nodPlayer.nodCamera
	var vc3Off: Vector3 = vc3At - nodCamera.global_position
	return vc3Off.length() < FLT_FLASH_FAR and (-nodCamera.global_basis.z).angle_to(vc3Off) < 0.9 and nodSquad.nodFight.is_clear(nodCamera.global_position, vc3At)


func _on_flew(vc3From: Vector3, _vc3To: Vector3, nodBy: HitBody, fltLoud: float) -> void:
	if enmMode != Mode.NIGHT or fltLoud <= RifleSettings.FLT_QUIET:
		return
	if nodBy == nodPlayer.nodBody:
		_dazzle(FLT_OWN_SHOT)
	elif _sees(vc3From):
		_dazzle(FLT_SHOT)


func _on_grenade(enmKind: Grenades.Kind, vc3At: Vector3) -> void:
	if enmMode == Mode.NIGHT and (enmKind == Grenades.Kind.FLASH or enmKind == Grenades.Kind.EXPLOSIVE) and _sees(vc3At + Vector3.UP * 0.3):
		fltDazzle = 1.0 if enmKind == Grenades.Kind.FLASH else maxf(fltDazzle, FLT_BLAST)


func _mind_torches(fltDelta: float) -> void:
	if enmMode != Mode.NIGHT or nodMission == null:
		return
	var vc3Eye: Vector3 = nodPlayer.nodCamera.global_position
	for nodTorch: GuardTorch in nodMission.nodTower.nodLights.arrTorches:
		if nodTorch.bolOn and (-nodPlayer.nodCamera.global_basis.z).angle_to(nodTorch.global_position - vc3Eye) < 0.7 and nodTorch.shines_on(vc3Eye):
			_dazzle(FLT_TORCH * fltDelta, FLT_TORCH_MOST)
			return


# ---------------------------------------------------------------- each frame

## How well lit it is where you are, for your eyes: out of doors at night it is neither.
func _lit() -> float:
	if nodMission == null:
		return 0.0
	var vc3At: Vector3 = nodPlayer.nodCamera.global_position
	return nodMission.nodTower.nodLights.light_at(vc3At) if nodMission.nodTower.level_of(vc3At) > 0 else 0.0


func _is_dark() -> bool:
	return nodMission != null and nodMission.nodTower.is_dark(nodMission.nodTower.level_of(nodPlayer.nodCamera.global_position))


func _process(fltDelta: float) -> void:
	if not has(enmMode) or nodMission != null and nodMission.is_over():
		look_with(Mode.EYES)
	for intI: int in range(arrIn.size()):
		arrIn[intI] = move_toward(arrIn[intI], 1.0 if intI == enmMode else 0.0, fltDelta * FLT_CHANGES)
	fltGloom = move_toward(fltGloom, 1.0 if _is_dark() else 0.0, fltDelta * FLT_GETS_DARK)
	_mind_torches(fltDelta)
	var fltRest: float = FLT_LAMPS * _lit() if enmMode == Mode.NIGHT else 0.0
	fltDazzle = move_toward(fltDazzle, fltRest, fltDelta * resDark.fltRecovers)
	var fltBright: float = 0.0
	var fltColour: float = 0.0
	for intI: int in range(arrIn.size()):
		var fltWith: float = ARR_DARK[intI] * (resDark.fltGloom if intI == Mode.EYES else resDark.fltNight)
		fltBright += arrIn[intI] * lerpf(ARR_LIT[intI], fltWith, fltGloom)
		fltColour += arrIn[intI] * ARR_COLOUR[intI]
	var fltAll: float = maxf(arrIn[0] + arrIn[1] + arrIn[2] + arrIn[3], 0.01)
	resEnv.ambient_light_energy = fltUsual * fltBright / fltAll
	resEnv.adjustment_saturation = fltColour / fltAll
	nodLight.omni_range = resDark.fltNightFar
	nodLight.light_energy = FLT_OWN_LIGHT * resDark.fltNight * (arrIn[Mode.NIGHT] + 0.5 * arrIn[Mode.HEAT]) * (1.0 - fltDazzle * 0.7)
	nodLight.visible = nodLight.light_energy > 0.01
	nodSenses.bolHeat = enmMode == Mode.HEAT
	nodSenses.bolTech = enmMode == Mode.TECH
	nodSenses.bolLife = nodSpells.is_sensing()


# ---------------------------------------------------------------- what they see of you

enum Seen { LIT, DARK, TORCH, FLASH }

## Whether the dark hides you from guards without goggles.
func seen() -> Seen:
	var vc3You: Vector3 = nodPlayer.nodBody.chest()
	var nodLights: TowerLights = nodMission.nodTower.nodLights
	if nodLights.light_at(vc3You) > Blackout.FLT_DIM:
		return Seen.LIT
	if nodPlayer.nodBody.fltFlash > 0.0:
		return Seen.FLASH
	return Seen.TORCH if nodLights.is_torchlit(nodPlayer.nodBody) else Seen.DARK
