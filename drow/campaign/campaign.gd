class_name Campaign
extends RefCounted
## How far you are in the campaign (CampaignPlan), kept in user://drow_campaign.cfg: which building it is, how many jobs are done, which locked doors you opened in there, and what you have
## seen of it. Saved when a job is won, never in the middle of one: lose, and you try that job again with all you had won before it.
##
## With bolOn, TowerMissionSettings.chosen() gives the settings of the job that is next, and everything else goes by those. What the team gains on the way, and the side missions: Growth.

const STR_PLAN: String = "res://drow/campaign/varrik_sohl.tres"
## In the file, before the number of a floor.
const STR_SEEN: String = "floor_"

## The checks use another file, not to touch yours.
static var strPath: String = "user://drow_campaign.cfg"
## You are playing it now, not a mission by itself. Chosen on the title.
static var bolOn: bool = false
## Kept: read again, its jobs would be others than those in use.
static var resPlan: CampaignPlan
static var bolLoaded: bool = false
## The building's number; 0: not begun yet.
static var intSeed: int = 0
static var intDone: int = 0
## The doors you opened (DungeonPlan.door_key()), and by floor what you know of it, as in RaidKnown.arrAreas.
static var arrDoors: Array[String] = []
static var dicSeen: Dictionary[int, Array] = {}
## The next job's settings: kept here, so that all who ask get the same.
static var resHeld: TowerMissionSettings


static func shared() -> CampaignPlan:
	if resPlan == null:
		resPlan = load(STR_PLAN) as CampaignPlan
	return resPlan


static func _load() -> void:
	if bolLoaded:
		return
	bolLoaded = true
	_forget()
	var objFile: ConfigFile = ConfigFile.new()
	var strGroup: String = shared().strKey
	if objFile.load(strPath) != OK or not objFile.has_section(strGroup):
		return
	intSeed = int(objFile.get_value(strGroup, "building", 0))
	intDone = clampi(int(objFile.get_value(strGroup, "done", 0)), 0, shared().arrJobs.size())
	arrDoors.assign(Array(objFile.get_value(strGroup, "doors", PackedStringArray()) as PackedStringArray))
	for strKey: String in objFile.get_section_keys(strGroup):
		if strKey.begins_with(STR_SEEN):
			dicSeen[int(strKey.trim_prefix(STR_SEEN))] = Array(objFile.get_value(strGroup, strKey) as PackedInt32Array)


static func _save() -> void:
	var objFile: ConfigFile = ConfigFile.new()
	objFile.load(strPath) # Other campaigns in it stay.
	var strGroup: String = shared().strKey
	if objFile.has_section(strGroup):
		objFile.erase_section(strGroup)
	objFile.set_value(strGroup, "building", intSeed)
	objFile.set_value(strGroup, "done", intDone)
	objFile.set_value(strGroup, "doors", PackedStringArray(arrDoors))
	for intLevel: int in dicSeen:
		objFile.set_value(strGroup, STR_SEEN + str(intLevel), PackedInt32Array(dicSeen[intLevel]))
	if objFile.save(strPath) != OK:
		push_warning("[Campaign] Couldn't save to %s" % strPath)


static func _forget() -> void:
	intSeed = 0
	intDone = 0
	arrDoors = []
	dicSeen = {}
	resHeld = null


## Reads the file again, for the checks.
static func read_again() -> void:
	bolLoaded = false
	_load()


## From the first job, in another building.
static func start_over(intNewSeed: int = 0) -> void:
	bolLoaded = true
	_forget()
	intSeed = intNewSeed if intNewSeed != 0 else randi_range(1, 999999)
	_save()


static func is_begun() -> bool:
	_load()
	return intSeed != 0


static func is_finished() -> bool:
	_load()
	return intDone >= shared().arrJobs.size()


## The next one to do; the last one when all are done.
static func job() -> CampaignJob:
	_load()
	return shared().arrJobs[mini(intDone, shared().arrJobs.size() - 1)]


## "job 2 of 3"
static func progress() -> String:
	return "job %d of %d" % [mini(intDone, shared().arrJobs.size() - 1) + 1, shared().arrJobs.size()]


## What the jobs before this one changed, a line for each.
static func results() -> Array[String]:
	_load()
	var arrOut: Array[String] = []
	for resDone: CampaignJob in shared().arrJobs.slice(0, mini(intDone, shared().arrJobs.size() - 1)):
		arrOut.append(resDone.strDone)
	return arrOut


static func settings() -> TowerMissionSettings:
	if not is_begun():
		start_over()
	var resJob: CampaignJob = job()
	if resHeld == null or resHeld.resJob != resJob:
		resHeld = shared().resSettings.duplicate() as TowerMissionSettings
		resHeld.resJob = resJob
		resHeld.intSeed = intSeed
		for resBefore: CampaignJob in shared().arrJobs.slice(0, shared().arrJobs.find(resJob)):
			change(resHeld, resBefore.dicLeaves)
		change(resHeld, resJob.dicSettings)
	return resHeld


static func change(resWhat: TowerMissionSettings, dicWhat: Dictionary[StringName, Variant]) -> void:
	for strName: StringName in dicWhat:
		if not strName in resWhat:
			push_warning("[Campaign] TowerMissionSettings has no %s" % strName)
			continue
		resWhat.set(strName, dicWhat[strName])


## The building as you left it, for the job these settings are for.
static func plan(resFor: TowerMissionSettings) -> DungeonPlan:
	var arrGoals: Array[DungeonPlan.Goal] = []
	for resOne: CampaignJob in shared().arrJobs:
		var objGoal: DungeonPlan.Goal = DungeonPlan.Goal.new()
		objGoal.intLevel = resOne.intFloor
		objGoal.enmWhat = resOne.enmWhat
		objGoal.enmRooms = resOne.enmRooms
		arrGoals.append(objGoal)
	var objOut: DungeonPlan = DungeonPlan.site(resFor.intSeed, resFor.intTopFloors, resFor.intFloors, resFor.is_quiet(), arrGoals, resFor.resJob.intFloor, shared().resClan, resFor.resBoss)
	objOut.open_doors(arrDoors)
	Growth.hide_halves(objOut, resFor.intSeed)
	return objOut


## A job is won: what you did in there is kept, and the next one is next. Not for one you had done already.
static func win(nodMission: TowerMission) -> void:
	if is_finished() or nodMission.resSettings.resJob != job():
		return
	for strDoor: String in nodMission.nodExplore.arrOpened:
		if not arrDoors.has(strDoor):
			arrDoors.append(strDoor)
	for intLevel: int in range(nodMission.nodExplore.objKnown.arrAreas.size()):
		dicSeen[intLevel] = Array(PackedInt32Array(nodMission.nodExplore.objKnown.arrAreas[intLevel]))
	intDone += 1
	_save()
