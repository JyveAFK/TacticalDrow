class_name SkillTree
extends Resource
## The skills of a class, or yours: a few branches, each a style. In drow/growth/trees/, each file named as its class is in TeamClass.DIC_ALL, and you.tres for your own body. A new class has a tree as
## soon as there is such a file; another branch is one more in arrBranches, and the screen shows it by itself.

const STR_FILES: String = "res://drow/growth/trees/%s.tres"

@export var arrBranches: Array[SkillBranch] = []


## Null: that class has none yet.
static func of(strClass: String) -> SkillTree:
	var strFile: String = STR_FILES % strClass
	return load(strFile) as SkillTree if ResourceLoader.exists(strFile) else null


func skill(strKey: String) -> Skill:
	for resBranch: SkillBranch in arrBranches:
		for resSkill: Skill in resBranch.arrSkills:
			if resSkill.strKey == strKey:
				return resSkill
	return null
