class_name TowerMissionSettings
extends Resource
## How hard the way down is. Edit drow/mission/mission.tres in the Inspector.

## Chosen on the title: the quiet way in or storming the roof. AS_SET: as bolQuiet says (opening the world in the editor, F6).
enum Way { AS_SET, QUIET, LOUD }
## Which building: the raid (DungeonPlan), the wide one (WidePlan), the first tower (TowerPlan), or the boss fight alone, from the floor above it. Each has a file of these settings.
enum Building { RAID, WIDE, TOWER, BOSS }

static var enmAsked: Way = Way.AS_SET
## The building chosen on the title, and for the raid which one: the briefing has shown its map, so it stays the same until you ask for another. 0: any.
static var enmBuilding: Building = Building.RAID
static var intAskedSeed: int = 0
## Kept here: a file nobody holds is read again, and what was changed in it is lost.
static var dicHeld: Dictionary[String, TowerMissionSettings] = {}

const STR_TOWER: String = "res://drow/mission/mission.tres"
const STR_WIDE: String = "res://drow/mission/wide.tres"
const STR_RAID: String = "res://drow/mission/raid.tres"
const STR_BOSS: String = "res://drow/mission/boss.tres"

## The wide building: hand-made rooms, a lift and long stairs on the way down. Off: the Tower.
@export var bolWide: bool = false
## The raid: small floors in a glass top, then a lift into the skyscraper itself and wide floors to explore. Needs bolWide too.
@export var bolRaid: bool = false
## The raid: how many of intFloors are the small ones in the glass top.
@export_range(1, 4) var intTopFloors: int = 2
## The raid: how much of the map you have before you go in. 0: only the building to land on; 0.5: half of it; 1: all but the key cards.
@export_range(0.0, 1.0, 0.05) var fltIntel: float = 0.5
## The raid: health that armour found on the way adds to everybody in the team, until the mission is over.
@export var fltArmour: float = 25.0
## The raid: how much more mana a trinket gives everybody who casts, and how many more of each grenade the armoury holds, for that mission.
@export var fltTrinket: float = 25.0
@export var intMoreGrenades: int = 1
## The raid: a boss in a hall of its own on the lowest floor, instead of the vault (drow/boss/boss_settings.tres). You win by taking its gear. Null: none.
@export var resBoss: BossSettings
## With a boss: you start on the floor above it, which is empty, and not on the roof.
@export var bolNearBoss: bool = false

## The raid: what you are sent for, in a word and as something to do, and what the screen says once it is done, before ". Get to the lift".
@export var strGoal: String = "data"
@export var strTake: String = "take the data"
@export var strHave: String = "You have it"
## Once it is done, the lights on that floor go out.
@export var bolCutsLights: bool = false
## Somebody has been at the building's power: this share of its lamps is dead, and no camera works.
@export_range(0.0, 1.0, 0.05) var fltLampsOut: float = 0.0
@export var bolCamerasOut: bool = false

## The quiet way in: nobody on the roof, guards who don't know you are there, cameras and an alarm (drow/quiet). Off: you storm the roof.
@export var bolQuiet: bool = false
## Guards for the quiet way in, counted as arrGuards.
@export var arrQuietGuards: Array[int] = [0, 3, 3, 3, 4, 4]
## How many floors under the roof; the objective is on the lowest.
@export_range(1, 8) var intFloors: int = 5
## A number that decides what stands where. 0: another one each time the city is loaded.
@export var intSeed: int = 0
## Guards on the roof, on the first floor under it, and so on; the last number counts for any floors after it.
@export var arrGuards: Array[int] = [5, 5, 5, 6, 6, 7]
## Those who come up the stairs to the roof once the gunship has let you off.
@export var intLate: int = 3
## Those who come once you have what you came for: down there, and on the roof when you get back up.
@export var intChase: int = 4
@export var intTopGuards: int = 5
## Tougher guards, as a share of all of them: veterans come and push in pairs, zealots rush you (drow/guards/veteran.tres and zealot.tres).
@export_range(0.0, 1.0, 0.05) var fltVeterans: float = 0.0
@export_range(0.0, 1.0, 0.05) var fltZealots: float = 0.0
## Suppressors among them, who hold you and the team up: mages with a snare and a slow, and tech ones with foam and a brain jammer (drow/guards/mage.tres and tech.tres). Never more than
## HoldSettings.intMost at once.
@export_range(0.0, 1.0, 0.01) var fltMages: float = 0.0
@export_range(0.0, 1.0, 0.01) var fltTechs: float = 0.0
## As a share of all of them, whatever their kind: those in body armour (drow/guards/body_armour.tres).
@export_range(0.0, 1.0, 0.05) var fltArmoured: float = 0.0
## Seconds at the computer, and down before it is over when nobody gets you up.
@export var fltTakes: float = 3.5
@export var fltBleeds: float = 25.0
## Seconds in the air, on the way out, until it is over.
@export var fltLeaves: float = 5.0
## The mission gets down to street level. Off, for those high up on a building: no cars, no walkable map of the streets until you are near the ground, no glow of
## the signs by the road, and only the buildings near you are solid (DrowWorld). The streets look empty then, if you look down.
@export var bolStreets: bool = false
## Only the autopilot flies the gunship: you can't take the pilot's seat.
@export var bolAutopilotOnly: bool = false


## The campaign's job these are the settings for, or null: a mission by itself.
var resJob: CampaignJob
## Or the side mission (Growth), or null.
var resSide: SideMission


## While you play a campaign: its next job's, or the side mission's you chose.
static func chosen() -> TowerMissionSettings:
	if Campaign.bolOn:
		return Growth.settings() if Growth.resSide != null else Campaign.settings()
	var strFile: String = ([STR_RAID, STR_WIDE, STR_TOWER, STR_BOSS] as Array[String])[enmBuilding]
	if not dicHeld.has(strFile):
		dicHeld[strFile] = load(strFile) as TowerMissionSettings
	return dicHeld[strFile]


## The building, from its number.
func plan() -> TowerPlan:
	if resJob != null:
		return Campaign.plan(self)
	if resSide != null:
		return Growth.plan(self)
	if bolRaid:
		return DungeonPlan.raid(raid_seed(), intTopFloors, intFloors, is_quiet(), resBoss)
	var intOne: int = intSeed if intSeed != 0 else randi()
	return WidePlan.build(intOne, intFloors, is_quiet()) if bolWide else TowerPlan.make(intOne, intFloors, is_quiet())


## What you know of it before you go in.
func known(objPlan: DungeonPlan) -> RaidKnown:
	var dicBefore: Dictionary[int, Array] = {}
	return RaidKnown.new(objPlan, fltIntel, goal(), dicBefore if resJob == null else Campaign.dicSeen)


## What you are sent for, in a word, and as something to do. A boss goes before strGoal and strTake.
func goal() -> String:
	return strGoal if resBoss == null else resBoss.strName.trim_prefix("the ")


func take() -> String:
	return strTake if resBoss == null else "take %s" % resBoss.strGear


func goal_name() -> String:
	return goal().left(1).to_upper() + goal().substr(1)


## The raid keeps its building until another_raid().
func raid_seed() -> int:
	if intSeed != 0:
		return intSeed
	if intAskedSeed == 0:
		another_raid()
	return intAskedSeed


static func another_raid() -> void:
	intAskedSeed = randi_range(1, 999999)


## How strong a team it is meant for; 0: a mission by itself, where nobody has gained anything.
func level() -> int:
	if resJob != null:
		return resJob.intLevel
	return resSide.intLevel if resSide != null else 0


func is_quiet() -> bool:
	if bolNearBoss:
		return false
	return bolQuiet if enmAsked == Way.AS_SET else enmAsked == Way.QUIET


## What kinds so many guards are: veterans by twos, next to each other in the list, then zealots, Suppressors, and ordinary security. What a share leaves over goes by chance. Where there are
## Suppressors, they come before veterans: some of the guards stay ordinary (GrowthBook.fltOrdinary).
func kinds_for(intMany: int) -> Array[CorpGuard.Kind]:
	var arrOut: Array[CorpGuard.Kind] = []
	var arrHold: Array[CorpGuard.Kind] = _suppressors(intMany)
	var intRoom: int = intMany - arrHold.size()
	if not arrHold.is_empty():
		intRoom = maxi(intRoom - roundi(intMany * Growth.book().fltOrdinary), 0)
	var intPairs: int = mini(_some(intMany * _veterans() * 0.5), floori(intRoom * 0.5))
	for intI: int in range(intPairs * 2):
		arrOut.append(CorpGuard.Kind.VETERAN)
	for intI: int in range(mini(_some(intMany * fltZealots), intRoom - arrOut.size())):
		arrOut.append(CorpGuard.Kind.ZEALOT)
	arrOut.append_array(arrHold)
	while arrOut.size() < intMany:
		arrOut.append(CorpGuard.Kind.SECURITY)
	return arrOut


## Which of so many guards wear body armour.
func armoured_of(intMany: int) -> Array[bool]:
	var arrOut: Array[bool] = []
	arrOut.resize(intMany)
	var intWear: int = mini(_some(intMany * _armoured()), intMany)
	if intWear > 0:
		for intI: int in range(intWear):
			arrOut[intI] = true
		arrOut.shuffle()
	return arrOut


func _suppressors(intMany: int) -> Array[CorpGuard.Kind]:
	var arrOut: Array[CorpGuard.Kind] = []
	for enmWhich: CorpGuard.Kind in GuardSuppressor.ARR_KINDS:
		for intI: int in range(_some(intMany * _share_of(enmWhich))):
			arrOut.append(enmWhich)
	arrOut.shuffle() # Too many of both: either may be the one left out.
	return arrOut.slice(0, mini(HoldSettings.shared().intMost, intMany))


## They follow how strong the team is too, but only where the mission has any.
func _share_of(enmWhich: CorpGuard.Kind) -> float:
	if GameSettings.bolDebug and GameSettings.intTryGuards == 4:
		return 0.15
	var fltShare: float = fltMages if enmWhich == CorpGuard.Kind.MAGE else fltTechs
	return Growth.tougher(self, fltShare) if fltShare > 0.0 else 0.0


func _veterans() -> float:
	return 0.5 if GameSettings.bolDebug and GameSettings.intTryGuards in [1, 3] else Growth.tougher(self, fltVeterans)


func _armoured() -> float:
	return 0.5 if GameSettings.bolDebug and GameSettings.intTryGuards in [2, 3] else Growth.tougher(self, fltArmoured)


static func _some(fltMany: float) -> int:
	return 0 if fltMany <= 0.0 else floori(fltMany + randf())


## How many guards a floor has.
func guards_on(intLevel: int) -> int:
	var arrMany: Array[int] = arrQuietGuards if is_quiet() else arrGuards
	return arrMany[mini(intLevel, arrMany.size() - 1)]
