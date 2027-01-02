class_name GrowthBook
extends Resource
## All there is to gain between missions, and the numbers behind it, for the Inspector: drow/growth/growth.tres. The skills are in files of their own (SkillTree).

const STR_FILE: String = "res://drow/growth/growth.tres"

@export var arrGear: Array[GearPiece] = []
## Spells you can learn for your own body, by their names in Spells. CampaignJob.bolTeaches says after which job.
@export var arrSpells: Array[String] = ["snare", "slow", "disease"]
@export var arrSides: Array[SideMission] = []

@export_group("What a mission brings")
## Skill points for each of you, and how many pieces of gear there are to choose one from.
@export var intPoints: int = 1
@export var intChoices: int = 3
## Halves that lie about in one mission, at most.
@export var intHalves: int = 2
## Pieces each of you can have on.
@export var intSlots: int = 2
## Points a branch needs before its first skill opens, its second, and so on.
@export var arrOpens: Array[int] = [0, 1, 3]

@export_group("Power")
## Somebody with nothing gained yet, and what a skill point and a learned spell add.
@export var fltPlain: float = 10.0
@export var fltPoint: float = 1.0
@export var fltSpell: float = 1.0
## Of the team's lead over the mission's level, or what it lacks, enemies follow this share, and this many levels at most.
@export_range(0.0, 1.0, 0.01) var fltFollows: float = 0.3333
@export var fltMostLevels: float = 3.0
## For each of those levels, so many more of them, as a share of all, are veterans, and so many wear armour. Never more of them, and never more health.
@export var fltTougher: float = 0.08
## At least this share is left as it was: ordinary guards, and guards without armour.
@export var fltOrdinary: float = 0.3
## The briefing calls a lead of so much easy, and a lack of so much hard.
@export var fltEasy: float = 1.5
@export var fltHard: float = 1.0


static func shared() -> GrowthBook:
	return load(STR_FILE) as GrowthBook
