class_name MagicSettings
extends Resource
## What magic costs and does, and what the tech Suppressor's foam and jammer do: the numbers behind the sliders on the setup screen (Tab, "Magic"). The game's own are in drow/magic/magic.tres; what you change is
## kept in user://drow_magic.cfg, and only what differs, as with PaceSettings. Read each time they are needed, so the sliders work at once.

const STR_USUAL: String = "res://drow/magic/magic.tres"
const STR_GROUP: String = "magic"
## What a full pool holds.
const FLT_POOL: float = 100.0

## Off: no mana and no spells, and 3 is the classes' skills alone, as before.
@export var bolOn: bool = true
## Whoever of the team casts does so by themselves too, not only with you in them.
@export var bolTeamCasts: bool = true
## Seconds from nothing left to full.
@export var fltRefill: float = 30.0
@export var fltBoltCost: float = 25.0
@export var fltBoltDamage: float = 100.0
@export var fltPulseCost: float = 35.0
## Health for everybody of yours that near, metres. It gets nobody up.
@export var fltPulseHeals: float = 35.0
@export var fltPulseReach: float = 10.0
@export var fltBlinkCost: float = 25.0
@export var fltBlinkFar: float = 10.0

## Sensing life: how long, seconds, and how far, metres.
@export var fltLifeCost: float = 20.0
@export var fltLifeLasts: float = 8.0
@export var fltLifeReach: float = 18.0

## The magic Suppressor's spells.
@export var fltSnareCost: float = 25.0
@export var fltSlowCost: float = 25.0
@export var fltDiseaseCost: float = 35.0
## How much slower they move in a snare or in sticky foam, and how much slower they notice, turn and shoot with a slow or a brain jammer on them, per cent.
@export var fltSnareBy: float = 65.0
@export var fltSlowBy: float = 50.0
## What a disease takes, health a second.
@export var fltSickens: float = 6.0

@export_group("Snare, slow and disease")
## How far off you can put one down, metres. Sticky foam too.
@export var fltPutsFar: float = 18.0
## A patch of thorns or of foam: how far it goes from its middle, metres, how long it lasts, seconds, and how far it is heard, metres.
@export var fltSnareReach: float = 3.5
@export var fltSnareLasts: float = 12.0
@export var fltSnareHeard: float = 7.0
@export var fltSlowReach: float = 5.0
@export var fltSlowLasts: float = 8.0
## Cubic metres; how long it stays, seconds; how far anybody sees in it, metres; and how long it goes on once they are out of it, seconds.
@export var fltDiseaseBig: float = 260.0
@export var fltDiseaseStays: float = 12.0
@export var fltDiseaseSight: float = 7.0
@export var fltClings: float = 5.0

@export_group("The tech Suppressor's")
## Cans of foam for a mission.
@export var intCans: int = 3
## The jammer goes along with whoever switched it on, through walls: how far, metres, how long, and how long from switching it on until it can be again, seconds.
@export var fltJamReach: float = 12.0
@export var fltJamLasts: float = 8.0
@export var fltJamCools: float = 28.0

@export_group("The necromancer's")
## Raising one: how long it takes, seconds, how near the body has to be, metres, and how much health it has, as a share of what it had.
@export var fltRaiseCost: float = 40.0
@export var fltRaiseTakes: float = 3.5
@export var fltRaiseFar: float = 6.0
@export var fltRaisedHealth: float = 1.5
## Whoever had more health than this is not to be raised: bosses. And no more than this many who last.
@export var fltRaisesUpTo: float = 250.0
@export var intPetsMost: int = 4
## To keep one going: mana a minute, and so much more a minute with every minute since it was last tapped for. Not enough mana for so long, seconds, and it drops.
@export var fltKeep: float = 72.0
@export var fltKeepRises: float = 90.0
@export var fltStarves: float = 5.0
## Raising the room takes all the mana there is, and this much for each, for so many at most; their health, as a share of what they had; and so long between two of them, seconds.
@export var fltRoomEach: float = 12.0
@export var intRoomMost: int = 8
@export var fltRoomHealth: float = 0.6
@export var fltRoomEvery: float = 0.22
## Tapping somebody: from how near, metres. Life: what it costs, takes from them and gives the necromancer.
@export var fltTapFar: float = 12.0
@export var fltLifeTapCost: float = 15.0
@export var fltLifeTapTakes: float = 45.0
@export var fltLifeTapHeals: float = 30.0
## Magic: the mana in somebody full of it (FighterSettings.fltMagic), once from each, and what it takes from their health.
@export var fltMagicTapGives: float = 50.0
@export var fltMagicTapHurts: float = 10.0
## What one tap gives each pet, by how many share it, per cent: of its health; and of the first of these, how far its cost goes back.
@export var arrTapShares: Array[float] = [65.0, 25.0, 13.0, 7.0]
## Taking a pet back in: mana for one in full health, and for one of a crowd.
@export var fltAbsorbGives: float = 30.0
@export var fltAbsorbGivesRoom: float = 4.0
## By themselves: pets are sent in to be shot at once there is less mana than this, as a share; and taken back in once nobody has been seen for so long, seconds.
@export var fltSendsUnder: float = 0.35
@export var fltCalmFor: float = 15.0

@export_group("Not on the sliders")
## Once the mission is over it comes back this many times as fast.
@export var fltRush: float = 15.0
## The fire bolt: metres a second; how near it has to pass somebody, metres; round where it hits, everybody this near gets this share of it, less further off.
@export var fltBoltSpeed: float = 30.0
@export var fltBoltThick: float = 0.3
@export var fltBurst: float = 2.2
@export var fltBurstShare: float = 0.6
## How loud casting one is (as RifleSettings.fltLoud), and how far its burst is heard, metres.
@export var fltBoltLoud: float = 0.5
@export var fltBurstHeard: float = 18.0
## By themselves: they send out a pulse once somebody has less than this share of their health, and a bolt at most this often, seconds, never with the
## mana for a pulse.
@export var fltPulseUnder: float = 0.55
@export var vc2BoltEvery: Vector2 = Vector2(5.0, 9.0)

## Where your own are kept. The checks use another file, not to touch yours.
static var strPath: String = "user://drow_magic.cfg"
static var resShared: MagicSettings


## The ones in use, yours where you have changed them.
static func shared() -> MagicSettings:
	if resShared == null:
		resShared = (load(STR_USUAL) as MagicSettings).duplicate() as MagicSettings
		resShared.load_own()
	return resShared


## What there is a slider for.
static func dials() -> Array[PaceSettings.Dial]:
	return [
		PaceSettings.Dial.new("fltRefill", "Mana comes back", "From nothing left to all 100 of it", 2.0, 120.0, "s"),
		PaceSettings.Dial.new("fltBoltCost", "Fire bolt: cost", "", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltBoltDamage", "Fire bolt: damage", "An ordinary guard has 100 health", 10.0, 300.0, ""),
		PaceSettings.Dial.new("fltPulseCost", "Pulse: cost", "", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltPulseHeals", "Pulse: healing", "For each of you that is near", 5.0, 150.0, "health"),
		PaceSettings.Dial.new("fltPulseReach", "Pulse: reach", "", 3.0, 30.0, "m"),
		PaceSettings.Dial.new("fltBlinkCost", "Blink: cost", "", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltBlinkFar", "Blink: how far", "", 3.0, 25.0, "m"),
		PaceSettings.Dial.new("fltLifeCost", "Sense life: cost", "", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltLifeLasts", "Sense life: how long", "", 2.0, 60.0, "s"),
		PaceSettings.Dial.new("fltLifeReach", "Sense life: how far", "Through walls, on your floor", 5.0, 60.0, "m"),
		PaceSettings.Dial.new("fltSnareCost", "Snare: cost", "", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltSnareBy", "Snare: how much", "How much slower they move; sticky foam too", 10.0, 95.0, "%"),
		PaceSettings.Dial.new("fltSlowCost", "Slow: cost", "", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltSlowBy", "Slow: how much", "How much slower they react and shoot; the brain jammer too", 10.0, 95.0, "%"),
		PaceSettings.Dial.new("fltDiseaseCost", "Disease: cost", "", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltSickens", "Disease: damage", "Each second, in the cloud and for 5 s after", 1.0, 40.0, "health"),
		PaceSettings.Dial.new("fltRaiseCost", "Raise one: cost", "The necromancer's", 0.0, 100.0, "mana"),
		PaceSettings.Dial.new("fltKeep", "Pet: what it costs", "Mana a minute, for each that lasts", 0.0, 300.0, "mana"),
		PaceSettings.Dial.new("fltKeepRises", "Pet: how fast that rises", "So much more a minute, with every minute without a magic tap", 0.0, 300.0, "mana"),
		PaceSettings.Dial.new("fltLifeTapTakes", "Life tap: damage", "An ordinary guard has 100 health", 5.0, 150.0, "health"),
	]


## What there is a switch for: its name here, and on the screen.
static func switches() -> Dictionary[String, String]:
	return {"bolOn": "Magic", "bolTeamCasts": "The healer and the necromancer cast by themselves too"}


func cost(enmKind: Spells.Kind) -> float:
	match enmKind:
		Spells.Kind.BOLT:
			return fltBoltCost
		Spells.Kind.PULSE:
			return fltPulseCost
		Spells.Kind.BLINK:
			return fltBlinkCost
		Spells.Kind.LIFE:
			return fltLifeCost
		Spells.Kind.SNARE:
			return fltSnareCost
		Spells.Kind.SLOW:
			return fltSlowCost
		Spells.Kind.DISEASE:
			return fltDiseaseCost
		Spells.Kind.RAISE:
			return fltRaiseCost
		Spells.Kind.LIFE_TAP:
			return fltLifeTapCost
	return 0.0


## As the game comes.
func reset() -> void:
	var resUsual: MagicSettings = load(STR_USUAL) as MagicSettings
	for objDial: PaceSettings.Dial in dials():
		set(objDial.strKey, resUsual.get(objDial.strKey))
	for strKey: String in switches():
		set(strKey, resUsual.get(strKey))


func load_own() -> void:
	PaceSettings.read_own(self, dials(), strPath, STR_GROUP)
	var objFile: ConfigFile = ConfigFile.new()
	if objFile.load(strPath) == OK:
		for strKey: String in switches():
			set(strKey, bool(objFile.get_value(STR_GROUP, strKey, get(strKey))))


func save_own() -> void:
	var resUsual: MagicSettings = load(STR_USUAL) as MagicSettings
	var objFile: ConfigFile = PaceSettings.changed_from(resUsual, self, dials(), STR_GROUP)
	for strKey: String in switches():
		if bool(get(strKey)) != bool(resUsual.get(strKey)):
			objFile.set_value(STR_GROUP, strKey, get(strKey))
	objFile.save(strPath)
