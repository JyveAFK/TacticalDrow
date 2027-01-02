class_name PaceSettings
extends Resource
## How fast you move, on foot: the numbers behind the sliders on the setup screen (Tab, "Movement"). The game's own are in drow/player/pace.tres; what you
## change with the sliders is kept in user://drow_pace.cfg, and only what differs, so that better numbers in the game reach you too.

const STR_USUAL: String = "res://drow/player/pace.tres"

## Metres a second. Aiming: with the rifle; lighter guns let you go a little faster, heavier ones slower. Crouched and aiming it is the slower of the two.
@export var fltWalk: float = 2.4
@export var fltRun: float = 5.0
@export var fltCrouch: float = 1.6
@export var fltAim: float = 1.4
## Seconds from standing to your full walk, and from that to standing.
@export var fltStart: float = 0.25
@export var fltStop: float = 0.15
## Seconds you can run when rested, and seconds from nothing left to rested.
@export var fltStamina: float = 6.0
@export var fltRecover: float = 9.0
## How lightly the elves of the team move: 0 as everybody else does, 1 like a cat. Only how they look, not how fast they are; each class has its share of it
## (FighterSettings.fltGrace).
@export var fltGrace: float = 0.7

@export_group("Not on the sliders")
## Out of breath until this much of it is back, 0 to 1.
@export_range(0.1, 1.0) var fltCaught: float = 0.45
## How far your aim wanders when you are out of breath, degrees.
@export var fltShakeDeg: float = 0.8


## One slider: which number, what it is called, from where to where.
class Dial:
	extends RefCounted
	var strKey: String = ""
	var strName: String = ""
	var strHint: String = ""
	var fltLeast: float = 0.0
	var fltMost: float = 1.0
	var strUnit: String = ""

	func _init(strNewKey: String, strNewName: String, strNewHint: String, fltNewLeast: float, fltNewMost: float, strNewUnit: String) -> void:
		strKey = strNewKey
		strName = strNewName
		strHint = strNewHint
		fltLeast = fltNewLeast
		fltMost = fltNewMost
		strUnit = strNewUnit


const STR_GROUP: String = "pace"
const FLT_STEP: float = 0.05

## Where your own are kept. The checks use another file, not to touch yours.
static var strPath: String = "user://drow_pace.cfg"
static var resShared: PaceSettings


## The ones in use, yours where you have changed them.
static func shared() -> PaceSettings:
	if resShared == null:
		resShared = (load(STR_USUAL) as PaceSettings).duplicate() as PaceSettings
		resShared.load_own()
	return resShared


## What there is a slider for.
static func dials() -> Array[Dial]:
	return [
		Dial.new("fltWalk", "Walking", "The team keeps to it too", 1.0, 5.0, "m/s"),
		Dial.new("fltRun", "Running", "Shift, while your stamina lasts", 2.5, 9.0, "m/s"),
		Dial.new("fltCrouch", "Crouched", "Guards on their rounds stroll at 1.3", 0.5, 4.0, "m/s"),
		Dial.new("fltAim", "Aiming", "With the rifle", 0.5, 4.0, "m/s"),
		Dial.new("fltStart", "Getting going", "From standing to your full walk", 0.05, 1.0, "s"),
		Dial.new("fltStop", "Stopping", "From your full walk to standing", 0.05, 1.0, "s"),
		Dial.new("fltStamina", "Stamina", "How long you can run when rested", 1.0, 30.0, "s"),
		Dial.new("fltRecover", "Recovering", "From out of breath to rested", 1.0, 30.0, "s"),
		Dial.new("fltGrace", "Grace", "How lightly your elves step; 0: as guards do", 0.0, 1.0, ""),
	]


## As the game comes.
func reset() -> void:
	var resUsual: PaceSettings = load(STR_USUAL) as PaceSettings
	for objDial: Dial in dials():
		set(objDial.strKey, resUsual.get(objDial.strKey))


func load_own() -> void:
	read_own(self, dials(), strPath, STR_GROUP)


func save_own() -> void:
	changed_from(load(STR_USUAL) as PaceSettings, self, dials(), STR_GROUP).save(strPath)


## Puts what was saved in a file into resInto, within what the sliders allow. For MagicSettings too.
static func read_own(resInto: Resource, arrDials: Array[Dial], strFrom: String, strGroup: String) -> void:
	var objFile: ConfigFile = ConfigFile.new()
	if objFile.load(strFrom) != OK:
		return
	for objDial: Dial in arrDials:
		if not objFile.has_section_key(strGroup, objDial.strKey):
			continue
		var varOwn: Variant = objFile.get_value(strGroup, objDial.strKey)
		if varOwn is float or varOwn is int:
			resInto.set(objDial.strKey, clampf(float(varOwn), objDial.fltLeast, objDial.fltMost))


## A file, still to be saved, with what is not as the game comes.
static func changed_from(resUsual: Resource, resOwn: Resource, arrDials: Array[Dial], strGroup: String) -> ConfigFile:
	var objFile: ConfigFile = ConfigFile.new()
	for objDial: Dial in arrDials:
		var fltOwn: float = resOwn.get(objDial.strKey)
		if not is_equal_approx(fltOwn, float(resUsual.get(objDial.strKey))):
			objFile.set_value(strGroup, objDial.strKey, fltOwn)
	return objFile
