class_name TeamClass
extends Resource
## What a team mate is trained for: the two guns they have, how they fight by themselves, what their body can take, and the one thing only they can do,
## which is yours while you are in them (ClassAbilities). Edit heavy.tres, scout.tres, healer.tres, suppressor.tres (tech), magic_suppressor.tres and necromancer.tres beside this in the Inspector.
## Another class: a file like those and a line in DIC_ALL; a new ability: also a name in Ability and what it does in ClassAbilities.
##
## Which mate has which class is picked on the title or on Tab ("Team", KeysScreen) and kept in user://drow_team.cfg.

enum Ability { STAND_FAST, VANISH, HEAL_ALL, SHOCKWAVE, RAISE_ROOM }

const DIC_ALL: Dictionary[String, String] = {
	"heavy": "res://drow/classes/heavy.tres",
	"scout": "res://drow/classes/scout.tres",
	"healer": "res://drow/classes/healer.tres",
	"suppressor": "res://drow/classes/suppressor.tres",
	"magic_suppressor": "res://drow/classes/magic_suppressor.tres",
	"necromancer": "res://drow/classes/necromancer.tres",
}
const STR_GROUP: String = "team"

@export var strName: String = ""
@export var strHint: String = ""
## Beside their health, where there is little room; empty: strName.
@export var strShort: String = ""
## Its name in model_characters.cfg, for the body shapes set in the Characters tab.
@export var strBody: String = ""
@export var colLook: Color = Color.WHITE
## The names of its guns (Rifle.DIC_GUNS and DIC_CLASS_GUNS): the first is the one they fight with.
@export var arrGuns: Array[String] = []
## How they fight by themselves, with their health and their own version of the first gun.
@export var resFighter: FighterSettings

@export_group("Body")
## This share of each hit's damage is felt; guards and cameras take this many times as long to notice them; they get somebody up this many times as fast.
@export var fltFeels: float = 1.0
@export var fltHides: float = 1.0
@export var fltHelps: float = 1.0

@export_group("Ability")
## While you are in them, one of the ways to see is electronics, through walls (NightSight).
@export var bolSensesTech: bool = false
## They have mana (Spells). And what is on the key besides their skill, in this order: spells, or what the tech Suppressor carries (Spells._choices()). The skill comes first, or where "skill" is.
@export var bolCasts: bool = false
@export var arrTricks: Array[String] = []
## What the order of those is saved as: never change it once players have it.
@export var strDial: String = ""
@export var enmAbility: Ability = Ability.STAND_FAST
@export var strAbility: String = ""
@export var strAbilityHint: String = ""
@export_file("*.wav") var strSound: String = ""
## Seconds it lasts (0: done at once), and seconds from using it until it can be used again.
@export var fltLasts: float = 0.0
@export var fltCools: float = 30.0
## How far it reaches, metres; and how much of it: the health it gives, the seconds it stuns for, or the share of damage that is still felt.
@export var fltReach: float = 0.0
@export var fltMuch: float = 0.0

## Where your picks are kept. The checks use another file, not to touch yours.
static var strPath: String = "user://drow_team.cfg"
## By mate; filled the first time somebody asks.
static var arrPicked: Array[String] = []


static func of(strKey: String) -> TeamClass:
	return load(DIC_ALL[strKey]) as TeamClass


## What you get without picking: one of each, as far as there are mates.
static func usual(intMate: int) -> String:
	return DIC_ALL.keys()[intMate % DIC_ALL.size()]


static func key_of(intMate: int) -> String:
	if arrPicked.is_empty():
		var objFile: ConfigFile = ConfigFile.new()
		objFile.load(strPath)
		for intI: int in range(Squad.INT_MATES):
			var strKey: String = str(objFile.get_value(STR_GROUP, Squad.ARR_NAMES[intI], usual(intI)))
			arrPicked.append(strKey if DIC_ALL.has(strKey) else usual(intI))
	return arrPicked[intMate]


static func picked(intMate: int) -> TeamClass:
	return of(key_of(intMate))


static func pick(intMate: int, strKey: String) -> void:
	key_of(intMate) # So that all of them are there.
	arrPicked[intMate] = strKey
	var objFile: ConfigFile = ConfigFile.new()
	for intI: int in range(Squad.INT_MATES):
		objFile.set_value(STR_GROUP, Squad.ARR_NAMES[intI], arrPicked[intI])
	objFile.save(strPath)


static func reset() -> void:
	for intI: int in range(Squad.INT_MATES):
		pick(intI, usual(intI))


## The names of its guns, for the screen.
func guns_text() -> String:
	var pckNames: PackedStringArray = PackedStringArray()
	for strKey: String in arrGuns:
		pckNames.append(Rifle.settings_of(strKey).strName)
	return ", ".join(pckNames)
