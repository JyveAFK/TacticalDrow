class_name Skill
extends Resource
## One skill of a branch (SkillBranch): a few ranks, each a point, and each a little more of the same.

## What it is saved as: never change it once players have it.
@export var strKey: String = ""
@export var strName: String = ""
## What one rank gives, by the names in Boosts.
@export var dicGives: Dictionary[StringName, float] = {}
@export_range(1, 5) var intMost: int = 3
