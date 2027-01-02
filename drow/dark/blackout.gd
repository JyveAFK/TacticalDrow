class_name Blackout
extends Node
## What guards do about the dark, a part of TowerMission: they switch their torches on, and one goes to the fuse box to put the lights on again; if that one is stopped, the next
## goes a while later. Time only counts while you are on that floor. Also who of them has heat goggles, and you taking a pair off one who is down.

const FLT_EVERY: float = 0.25
## Darker than this, 0 to 1, they want their torch.
const FLT_DIM: float = 0.45

var nodMission: TowerMission
var nodTower: Tower
var nodLights: TowerLights
var resDark: DarkSettings = DarkSettings.shared()
var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
## You have a pair: for everybody of yours, until the mission is over.
var bolGoggles: bool = false
## By floor: seconds until somebody sets out. Who is on the way, or null.
var dicSetsOut: Dictionary[int, float] = {}
var nodMender: CorpGuard
var fltWait: float = 0.0
## For the checks.
var intMended: int = 0


func setup(nodNewMission: TowerMission) -> void:
	name = "Blackout"
	nodMission = nodNewMission
	nodTower = nodMission.nodTower
	nodLights = nodTower.nodLights
	objRandom.seed = nodLights.objRandom.seed
	nodMission.nodFight.nodCombat.flew.connect(nodLights.on_shot)
	nodLights.broke.connect(func(vc3At: Vector3) -> void: nodMission.nodFight.nodCombat.smash(vc3At))
	nodLights.went_out.connect(func(intLevel: int) -> void:
		dicSetsOut[intLevel] = resDark.fltMendsAfter
		if intLevel == nodMission.intHere:
			nodMission.note("Lights out. %s: night sight" % GameSettings.prompt_text("drow_sight")))
	nodLights.came_on.connect(func(intLevel: int) -> void:
		if nodMender != null and is_instance_valid(nodMender) and nodMender.intLevel == intLevel:
			_call_off())


## Some of those who have just been put on a floor get goggles.
func outfit(arrNew: Array[CorpGuard]) -> void:
	var bolAny: bool = false
	for nodGuard: CorpGuard in arrNew:
		if objRandom.randf() < resDark.fltGoggles:
			nodGuard.wear_goggles()
			bolAny = true
	if not bolAny and resDark.fltGoggles > 0.0 and arrNew.size() >= resDark.intSureFrom:
		arrNew[objRandom.randi_range(0, arrNew.size() - 1)].wear_goggles()


func _guards() -> Array[CorpGuard]:
	var arrOut: Array[CorpGuard] = []
	for nodGuard: CorpGuard in nodMission.dicGuards.get(nodMission.intHere, []):
		if not nodGuard.nodBody.bolDown:
			arrOut.append(nodGuard)
	return arrOut


func _physics_process(fltDelta: float) -> void:
	if nodMission.enmStage == TowerMission.Stage.WAITING or nodMission.is_over():
		return
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	var fltSince: float = FLT_EVERY - fltWait
	fltWait = FLT_EVERY
	var arrHere: Array[CorpGuard] = _guards()
	_mind_torches(arrHere)
	_mind_lights(arrHere, fltSince)
	_mind_goggles()


func _mind_torches(arrHere: Array[CorpGuard]) -> void:
	var vc3Eye: Vector3 = nodTower.nodCamera.global_position
	for nodGuard: CorpGuard in arrHere:
		var bolWants: bool = not nodGuard.bolGoggles and nodLights.light_at(nodGuard.nodBody.chest()) < FLT_DIM
		if nodGuard.nodTorch == null:
			if not bolWants:
				continue
			nodGuard.nodTorch = GuardTorch.new()
			nodGuard.nodTorch.setup(nodGuard, nodLights)
			nodGuard.add_child(nodGuard.nodTorch)
		nodGuard.nodTorch.want(bolWants)
	var arrOn: Array[GuardTorch] = nodLights.arrTorches.filter(func(nodTorch: GuardTorch) -> bool: return nodTorch.bolOn)
	arrOn.sort_custom(func(nodA: GuardTorch, nodB: GuardTorch) -> bool: return nodA.global_position.distance_squared_to(vc3Eye) < nodB.global_position.distance_squared_to(vc3Eye))
	for intI: int in range(arrOn.size()):
		arrOn[intI].bolBright = intI < resDark.intTorches


func _call_off() -> void:
	if nodMender != null and is_instance_valid(nodMender):
		nodMender.vc3Mends = Vector3.INF
	nodMender = null


func _mind_lights(arrHere: Array[CorpGuard], fltSince: float) -> void:
	var intLevel: int = nodMission.intHere
	if nodMender != null:
		if not is_instance_valid(nodMender) or nodMender.nodBody.bolDown or nodMender.intLevel != intLevel or nodMender.bolHunts or nodMender.nodFoe != null and nodMender.bolSees:
			_call_off()
			dicSetsOut[intLevel] = resDark.fltNextAfter
		elif nodMender.fltMending >= resDark.fltMends:
			intMended += 1
			_call_off()
			nodLights.mend(intLevel)
		return
	if not nodLights.is_dark(intLevel):
		return
	dicSetsOut[intLevel] = dicSetsOut.get(intLevel, resDark.fltMendsAfter) - fltSince
	var vc3Box: Vector3 = nodLights.box_at(intLevel)
	if dicSetsOut[intLevel] > 0.0 or vc3Box == Vector3.INF:
		return
	dicSetsOut[intLevel] = 2.0 # Nobody can now: ask again.
	arrHere.sort_custom(func(nodA: CorpGuard, nodB: CorpGuard) -> bool: return nodA.global_position.distance_squared_to(vc3Box) < nodB.global_position.distance_squared_to(vc3Box))
	for nodGuard: CorpGuard in arrHere:
		if not nodGuard.bolHunts and (nodGuard.nodFoe == null or not nodGuard.bolSees) and not nodGuard.is_hindered() and nodMission.nodNav.walk(nodGuard.global_position, vc3Box, 150.0) < INF:
			nodMender = nodGuard
			nodGuard.fltMending = 0.0
			nodGuard.vc3Mends = vc3Box
			return


## Yours now, once you are beside one who wore them.
func _mind_goggles() -> void:
	if bolGoggles:
		return
	for nodGuard: CorpGuard in nodMission.dicGuards.get(nodMission.intHere, []):
		if nodGuard.bolGoggles and nodGuard.nodBody.bolDown and nodGuard.global_position.distance_to(nodMission.nodPlayer.nodWalker.global_position) < resDark.fltTakesGoggles:
			bolGoggles = true
			nodGuard.lose_goggles()
			nodMission.nodDone.play()
			nodMission.note("Heat goggles: press %s until they are on. They see through smoke" % GameSettings.prompt_text("drow_sight"))
			return
