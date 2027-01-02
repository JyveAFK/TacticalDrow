class_name CampaignPlan
extends Resource
## A campaign: several missions (CampaignJob), one after the other, in the same building, against one clan. Everything about them is in the file, for the Inspector; how far you are is in
## Campaign. Another job, such as the boss at the end: one more in arrJobs.

## What it is saved as.
@export var strKey: String = ""
## Whose building it is.
@export var resClan: ClanLore
## What all its jobs start from; each then changes what it wants to.
@export var resSettings: TowerMissionSettings
@export var arrJobs: Array[CampaignJob] = []
## Once all of it is done.
@export_multiline var strEnd: String = ""
