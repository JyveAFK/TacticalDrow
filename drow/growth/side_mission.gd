class_name SideMission
extends Resource
## A chain of finds for one class, and the side mission at its end: half of something lies in a side room of any mission of the campaign and helps a little; what is written with it goes into the journal and
## tells whose building the rest is in. That mission is a smaller raid, never needed. The rest makes the half into the whole. All of them are in GrowthBook.arrSides.

## What it is saved as: never change it once players have it.
@export var strKey: String = ""
## Whose it is: a class as in TeamClass.DIC_ALL, or you. It helps whoever is of that class.
@export var strFor: String = ""

@export_group("The half")
@export var strHalf: String = ""
@export var dicHalf: Dictionary[StringName, float] = {}
## For the journal: what is with it, and where that leads.
@export_multiline var strLead: String = ""

@export_group("The whole")
@export var strWhole: String = ""
## With the whole this counts, and not dicHalf any more.
@export var dicWhole: Dictionary[StringName, float] = {}
## What each adds to the power of whoever it helps.
@export var fltHalfPower: float = 0.5
@export var fltWholePower: float = 2.0

@export_group("The mission")
@export var strTitle: String = ""
@export_multiline var strWords: String = ""
@export_multiline var strDone: String = ""
@export var resClan: ClanLore
## As CampaignJob.intLevel.
@export var intLevel: int = 11
## What it starts from, and anything that is different, by its name in TowerMissionSettings.
@export var resSettings: TowerMissionSettings
@export var dicSettings: Dictionary[StringName, Variant] = {}
