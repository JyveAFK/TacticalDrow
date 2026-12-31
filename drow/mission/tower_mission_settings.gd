class_name TowerMissionSettings
extends Resource
## How hard the way down is. Edit drow/mission/mission.tres in the Inspector.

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
