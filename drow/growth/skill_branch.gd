class_name SkillBranch
extends Resource
## One way to play a class: its skills, the first open at once, each further one after so many points in this branch (GrowthBook.arrOpens).

@export var strName: String = ""
@export_multiline var strHint: String = ""
@export var arrSkills: Array[Skill] = []
