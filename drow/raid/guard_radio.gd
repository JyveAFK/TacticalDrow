class_name GuardRadio
extends Node
## A guard's radio, a part of RaidExplore: once you have one you hear, until the mission is over, who on your floor is on the move and where to, a line now and then, and your
## map shows it (RaidOverlay). Who stands still says nothing.

## Only ways longer than this are worth a word, metres.
const FLT_FAR: float = 5.0
## Between two lines, and how long one stays, seconds.
const FLT_EVERY: float = 9.0
const FLT_STAYS: float = 4.5

var nodMission: TowerMission
var objPlan: DungeonPlan
var bolOn: bool = false
var strSays: String = ""
var fltSays: float = 0.0
var fltWait: float = 0.0
## Whoever was spoken of last, so that it is somebody else's turn.
var nodLast: CorpGuard
var nodCrackle: AudioStreamPlayer


func setup(nodNewMission: TowerMission, objNewPlan: DungeonPlan) -> void:
	name = "GuardRadio"
	nodMission = nodNewMission
	objPlan = objNewPlan
	nodCrackle = nodMission._sound("res://drow/sound/radio.wav", -12.0)


## Everybody on your floor who is on the way somewhere, if you can hear them.
func movers() -> Array[CorpGuard]:
	var arrOut: Array[CorpGuard] = []
	if not bolOn:
		return arrOut
	for nodGuard: CorpGuard in nodMission.dicGuards.get(nodMission.intHere, []):
		if not nodGuard.nodBody.bolDown and nodGuard.bolGoing and nodGuard.global_position.distance_to(nodGuard.vc3Goal) > FLT_FAR:
			arrOut.append(nodGuard)
	return arrOut


func tick(fltDelta: float) -> void:
	fltSays = maxf(fltSays - fltDelta, 0.0)
	fltWait -= fltDelta
	if not bolOn or fltWait > 0.0:
		return
	var vc3You: Vector3 = nodMission.nodPlayer.nodWalker.global_position
	var nodBest: CorpGuard = null
	var fltBest: float = INF
	for nodGuard: CorpGuard in movers():
		var fltFar: float = nodGuard.vc3Goal.distance_to(vc3You) + (100.0 if is_same(nodGuard, nodLast) else 0.0)
		if fltFar < fltBest:
			fltBest = fltFar
			nodBest = nodGuard
	if nodBest == null:
		return
	nodLast = nodBest
	fltWait = FLT_EVERY
	fltSays = FLT_STAYS
	strSays = "one of them is heading for %s, %d m from you" % [place(nodBest.vc3Goal), roundi(nodBest.vc3Goal.distance_to(vc3You))]
	nodCrackle.play()


## What a spot on your floor is called.
func place(vc3At: Vector3) -> String:
	var intArea: int = objPlan.area_at(nodMission.intHere, nodMission.nodTower.to_local(vc3At))
	if intArea < 0:
		return "somewhere"
	var objArea: TowerPlan.Area = objPlan.arrLevels[nodMission.intHere].arrAreas[intArea]
	match objArea.enmWhat:
		TowerPlan.AreaKind.ROOM:
			return "the room \"%s\"" % objArea.strName
		TowerPlan.AreaKind.WAY:
			return "the stairs"
		TowerPlan.AreaKind.CORE:
			return "the lift"
	return "the corridor"
