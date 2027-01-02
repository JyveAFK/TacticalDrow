class_name CampaignJob
extends Resource
## One mission of a campaign (CampaignPlan): what you are sent for, on which floor of the building they all share, and what it changes. In words first, for the briefing.

## What it is saved as.
@export var strKey: String = ""
## For the title and the briefing: "the generator".
@export var strTitle: String = ""
@export_multiline var strWords: String = ""
## Once you have done it: what comes of it, a line for the end and for the later briefings.
@export_multiline var strDone: String = ""
## The floor it is on, counted as in TowerMissionSettings.intFloors: further down than the job before. On the lowest it is the vault, whatever enmWhat says.
@export_range(3, 8) var intFloor: int = 6
## What stands there (one of TowerPlan.ARR_GOALS), and what rooms the floor has.
@export var enmWhat: TowerPlan.DisplayKind = TowerPlan.DisplayKind.DATA
@export var enmRooms: TowerRooms.Kind = TowerRooms.Kind.STORES
## How strong a team it is meant for, set by hand: each of you 10 with nothing gained, 1 more for a skill point (Growth.team_power()). Guards follow a team that is stronger or weaker part of the way.
@export_range(1, 60) var intLevel: int = 10
## Once it is done you can learn a spell (GrowthBook.arrSpells).
@export var bolTeaches: bool = false
## Anything in TowerMissionSettings that is different in this job, by its name there: fltVeterans, strTake, resBoss...
@export var dicSettings: Dictionary[StringName, Variant] = {}
## And what is different in every job after it, because you have done this one.
@export var dicLeaves: Dictionary[StringName, Variant] = {}
