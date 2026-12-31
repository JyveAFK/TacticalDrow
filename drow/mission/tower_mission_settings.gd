class_name TowerMissionSettings
extends Resource
## How hard the way down is. Edit drow/mission/mission.tres in the Inspector.

## Chosen on the title: the quiet way in or storming the roof. AS_SET: as bolQuiet says (opening the world in the editor, F6).
enum Way { AS_SET, QUIET, LOUD }

static var enmAsked: Way = Way.AS_SET
## The building chosen on the title: the wide one (WidePlan) or the Tower. Each has a file of these settings.
static var bolWideAsked: bool = true
## Kept here: a file nobody holds is read again, and what was changed in it is lost.
static var dicHeld: Dictionary[String, TowerMissionSettings] = {}

const STR_TOWER: String = "res://drow/mission/mission.tres"
const STR_WIDE: String = "res://drow/mission/wide.tres"

## The wide building: hand-made rooms, a lift and long stairs on the way down. Off: the Tower.
@export var bolWide: bool = false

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
## Seconds at the computer, and down before it is over when nobody gets you up.
@export var fltTakes: float = 3.5
@export var fltBleeds: float = 25.0
## Seconds in the air, on the way out, until it is over.
@export var fltLeaves: float = 5.0
## Only the autopilot flies the gunship: you can't take the pilot's seat.
@export var bolAutopilotOnly: bool = false


static func chosen() -> TowerMissionSettings:
	var strFile: String = STR_WIDE if bolWideAsked else STR_TOWER
	if not dicHeld.has(strFile):
		dicHeld[strFile] = load(strFile) as TowerMissionSettings
	return dicHeld[strFile]


func is_quiet() -> bool:
	return bolQuiet if enmAsked == Way.AS_SET else enmAsked == Way.QUIET


## How many guards a floor has.
func guards_on(intLevel: int) -> int:
	var arrMany: Array[int] = arrQuietGuards if is_quiet() else arrGuards
	return arrMany[mini(intLevel, arrMany.size() - 1)]
