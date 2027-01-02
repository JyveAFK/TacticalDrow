extends SceneTree
## Lists where two boxes of the Tower with different looks have a face in the same place, both to be seen: those flicker (z-fighting).
## godot --headless --path . -s drow/tools/check_overlaps.gd   It must end in "ALL GOOD".

## Faces nearer together than this count as in the same place, metres.
const FLT_NEAR: float = 0.004
const INT_SEEDS: int = 4
const INT_WIDE_SEEDS: int = 4
const INT_SAMPLES: int = 7


## Look at undersides as well.
var bolUnders: bool = true


class Box:
	extends RefCounted
	var vc3Low: Vector3
	var vc3High: Vector3
	var intLook: int
	var intLevel: int
	var strWhat: String


func _initialize() -> void:
	var dicFound: Dictionary[String, int] = {}
	for intI2: int in range(INT_SEEDS * 2): # Each seed twice: to storm, and for the quiet way in.
		var arrBoxes: Array[Box] = _boxes(TowerPlan.make((intI2 >> 1) + 1, 5, intI2 % 2 == 1))
		_compare_all(arrBoxes, dicFound)
	for intSeed: int in range(1, INT_WIDE_SEEDS + 1): # The wide building, floor by floor, each with the one above; the one below hides what is under its walls.
		var objPlan: WidePlan = WidePlan.build(intSeed, 5, true)
		for intLevel: int in range(objPlan.arrLevels.size()):
			_compare_all(_boxes(objPlan, maxi(intLevel - 1, 0), intLevel + 1), dicFound, intLevel)
	for intSeed: int in range(1, INT_WIDE_SEEDS + 1): # The raid, the same way; inside the skyscraper nobody is ever under a floor.
		bolUnders = false
		var objRaid: DungeonPlan = DungeonPlan.raid(intSeed, 2, 6, true)
		for intLevel: int in range(objRaid.arrLevels.size()):
			_compare_all(_boxes(objRaid, maxi(intLevel - 1, 0), intLevel + 1), dicFound, intLevel)
	var resHall: TowerMissionSettings = load(TowerMissionSettings.STR_BOSS) as TowerMissionSettings
	for intSeed: int in range(1, INT_WIDE_SEEDS + 1): # The boss's hall, and the floor over it.
		_compare_all(_boxes(DungeonPlan.raid(intSeed, resHall.intTopFloors, resHall.intFloors, false, resHall.resBoss), resHall.intFloors - 1), dicFound, resHall.intFloors)
	for strFound: String in dicFound:
		print("%s   (x%d)" % [strFound, dicFound[strFound]])
	print("ALL GOOD" if dicFound.is_empty() else "%d KINDS OF OVERLAP" % dicFound.size())
	quit(0 if dicFound.is_empty() else 1)


## All that is drawn and stands straight; of a leaning part no face can be in the same place as another's.
func _boxes(objPlan: TowerPlan, intFrom: int = 0, intTo: int = 100) -> Array[Box]:
	var arrOut: Array[Box] = []
	for intLevel: int in range(intFrom, mini(intTo + 1, objPlan.arrLevels.size())):
		for objPart: TowerPlan.Part in objPlan.arrLevels[intLevel].arrParts:
			if objPart.intLook < 0 or objPart.fltLean != 0.0:
				continue
			var objBox: Box = Box.new()
			objBox.vc3Low = objPart.vc3At - objPart.vc3Size * 0.5
			objBox.vc3High = objPart.vc3At + objPart.vc3Size * 0.5
			objBox.intLook = objPart.intLook
			objBox.intLevel = intLevel
			objBox.strWhat = "level %d %s %s to %s" % [intLevel, TowerPlan.Look.keys()[objPart.intLook], objBox.vc3Low.snappedf(0.01), objBox.vc3High.snappedf(0.01)]
			arrOut.append(objBox)
	return arrOut


## From left to right, so that only those are compared that can touch.
## intLowest: only pairs of which the lower one is on this floor (-1: all).
func _compare_all(arrBoxes: Array[Box], dicFound: Dictionary[String, int], intLowest: int = -1) -> void:
	arrBoxes.sort_custom(func(objA: Box, objB: Box) -> bool: return objA.vc3Low.x < objB.vc3Low.x)
	for intI: int in range(arrBoxes.size()):
		var objA: Box = arrBoxes[intI]
		for intJ: int in range(intI + 1, arrBoxes.size()):
			var objB: Box = arrBoxes[intJ]
			if objB.vc3Low.x > objA.vc3High.x + FLT_NEAR:
				break
			if intLowest >= 0 and maxi(objA.intLevel, objB.intLevel) != intLowest:
				continue
			if objB.vc3Low.y <= objA.vc3High.y + FLT_NEAR and objB.vc3High.y >= objA.vc3Low.y - FLT_NEAR and objB.vc3Low.z <= objA.vc3High.z + FLT_NEAR and objB.vc3High.z >= objA.vc3Low.z - FLT_NEAR:
				_compare(arrBoxes, objA, objB, dicFound)


func _compare(arrBoxes: Array[Box], objA: Box, objB: Box, dicFound: Dictionary[String, int]) -> void:
	if objA.intLook == objB.intLook:
		return
	var vc3Low: Vector3 = objA.vc3Low.max(objB.vc3Low)
	var vc3High: Vector3 = objA.vc3High.min(objB.vc3High)
	for intAxis: int in range(3):
		var intU: int = (intAxis + 1) % 3
		var intV: int = (intAxis + 2) % 3
		if vc3High[intU] - vc3Low[intU] < 0.005 or vc3High[intV] - vc3Low[intV] < 0.005:
			continue
		for bolUp: bool in [true, false] as Array[bool]:
			if intAxis == Vector3.AXIS_Y and not bolUp and not bolUnders:
				continue
			var fltA: float = objA.vc3High[intAxis] if bolUp else objA.vc3Low[intAxis]
			var fltB: float = objB.vc3High[intAxis] if bolUp else objB.vc3Low[intAxis]
			if absf(fltA - fltB) > FLT_NEAR:
				continue
			var vc3Out: Vector3 = Vector3.ZERO
			vc3Out[intAxis] = 0.008 if bolUp else -0.008
			if _is_seen(arrBoxes, vc3Low, vc3High, intAxis, fltA, vc3Out):
				var strFound: String = "%s face:\n    %s\n    %s" % [("+" if bolUp else "-") + "xyz"[intAxis], objA.strWhat, objB.strWhat]
				dicFound[strFound] = dicFound.get(strFound, 0) + 1


## Whether some spot of the shared bit isn't inside another box.
func _is_seen(arrBoxes: Array[Box], vc3Low: Vector3, vc3High: Vector3, intAxis: int, fltAt: float, vc3Out: Vector3) -> bool:
	for intI: int in range(INT_SAMPLES):
		for intJ: int in range(INT_SAMPLES):
			var vc3At: Vector3 = Vector3.ZERO
			vc3At[intAxis] = fltAt
			vc3At[(intAxis + 1) % 3] = lerpf(vc3Low[(intAxis + 1) % 3], vc3High[(intAxis + 1) % 3], (float(intI) + 0.5) / float(INT_SAMPLES))
			vc3At[(intAxis + 2) % 3] = lerpf(vc3Low[(intAxis + 2) % 3], vc3High[(intAxis + 2) % 3], (float(intJ) + 0.5) / float(INT_SAMPLES))
			vc3At += vc3Out
			var bolIn: bool = false
			for objBox: Box in arrBoxes:
				# A hair bigger, so that a seam between two of them hides too.
				if objBox.intLook != TowerPlan.Look.GLASS and AABB(objBox.vc3Low, objBox.vc3High - objBox.vc3Low).grow(0.001).has_point(vc3At):
					bolIn = true
					break
			if not bolIn:
				return true
	return false
