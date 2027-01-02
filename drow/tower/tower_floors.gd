class_name TowerFloors
extends Node3D
## The raid's floors, made one by one as you get near them, a part of Tower: the one you are on and the ones over and under it are there, the others are only a plan
## (DungeonPlan). What takes long (what you see, and the walkable map) is worked out on another thread, once, and kept; what has to be put in the scene is put there bit by
## bit. So a floor you come back to is as you left it: doors you unlocked are open, and TowerMission keeps the guards.

## It is all there, also on the walkable map, or about to go.
signal made(intLevel: int)
signal dropped(intLevel: int)

enum Step { NONE, THINKING, PLACING, MAPPING, READY }

const FLT_EVERY: float = 0.2
## Solid things put in the scene in one frame: while you play, and behind the loading cover.
const INT_PARTS: int = 60
const INT_PARTS_LOADING: int = 1000
## This near the foot of the stairs you came by, the floor over the one they come from stays: you see it if you go back up. Metres.
const FLT_STAIRS_NEAR: float = 16.0


class Storey:
	extends RefCounted
	var enmStep: Step = Step.NONE
	var intTask: int = -1
	# Worked out once.
	var mshAll: ArrayMesh
	var resMap: NavigationMesh
	var arrGates: Array[TowerPlan.Door] = []
	# In the scene.
	var nodAll: Node3D
	var intPart: int = 0
	var nodRegion: NavigationRegion3D
	var dicLinks: Dictionary[TowerPlan.Door, NavigationLink3D] = {}


var nodTower: Tower
var objPlan: DungeonPlan
var arrStoreys: Array[Storey] = []
## The floor you were last on, and floors to have ready as well (the roof, before the lift goes there).
var intHere: int = 0
var arrAlso: Array[int] = []
## func() -> Array[WalkController]: the team; no floor goes while one of them is on it.
var cbTeam: Callable = Callable()
var fltWait: float = 0.0
## For the checks: the longest a floor took to think out and the longest one frame's share of putting it there, ms.
var fltThought: float = 0.0
var fltPlaced: float = 0.0
var mtxTimes: Mutex = Mutex.new()


func setup(nodNewTower: Tower) -> void:
	name = "Floors"
	nodTower = nodNewTower
	objPlan = nodTower.objPlan as DungeonPlan
	for objLevel: TowerPlan.Level in objPlan.arrLevels:
		arrStoreys.append(Storey.new())
	SheetParts.material() # Made here, not on the other thread.


func _exit_tree() -> void:
	for objStorey: Storey in arrStoreys:
		if objStorey.intTask >= 0:
			WorkerThreadPool.wait_for_task_completion(objStorey.intTask)
			objStorey.intTask = -1


func is_ready(intLevel: int) -> bool:
	return arrStoreys[intLevel].enmStep == Step.READY


## Whether you can stand on it: solid, but maybe not on the walkable map yet.
func is_solid(intLevel: int) -> bool:
	return arrStoreys[intLevel].enmStep >= Step.MAPPING


## Which floors there should be now.
func wanted() -> Array[int]:
	var arrOut: Array[int] = []
	arrOut.assign(range(maxi(intHere - 1, 0), mini(intHere + 2, objPlan.last() + 1)))
	# Starting over, you are still where the last go ended: without the roof and the floor under it there would be no new one (Tower._is_on_map()).
	for intAlso: int in arrAlso + ([] as Array[int] if nodTower.bolNavReady else [0, 1] as Array[int]):
		if not arrOut.has(intAlso):
			arrOut.append(intAlso)
	return arrOut


## Those that stay though they are not needed any more.
func _is_kept(intLevel: int) -> bool:
	if intLevel == intHere - 2 and objPlan.arrLinks[intHere - 1].enmWay != TowerPlan.Way.LIFT \
			and nodTower.nodCamera.global_position.distance_to(nodTower.stairs_foot(intHere - 1)) < FLT_STAIRS_NEAR:
		return true
	if cbTeam.is_valid():
		for nodWho: WalkController in cbTeam.call() as Array[WalkController]:
			if nodTower.level_of(nodWho.global_position) == intLevel:
				return true
	return false


func _process(fltDelta: float) -> void:
	fltWait -= fltDelta
	if fltWait <= 0.0:
		fltWait = FLT_EVERY
		_look_round()
	for intLevel: int in range(arrStoreys.size()): # One thing a frame.
		if _go_on(intLevel, INT_PARTS if nodTower.bolNavReady else INT_PARTS_LOADING):
			return


func _physics_process(_fltDelta: float) -> void:
	# Quicker than it could be made: then it is made at once, or you would fall.
	var intNow: int = nodTower.level_of(nodTower.nodCamera.global_position)
	if intNow >= 0 and not is_solid(intNow) and nodTower.bolNavReady:
		push_warning("[TowerFloors] Floor %d is made in a hurry" % intNow)
		_begin(intNow)
		while not is_solid(intNow):
			if arrStoreys[intNow].intTask >= 0:
				WorkerThreadPool.wait_for_task_completion(arrStoreys[intNow].intTask)
				arrStoreys[intNow].intTask = -1
			_go_on(intNow, INT_PARTS_LOADING)


func _look_round() -> void:
	var intNow: int = nodTower.level_of(nodTower.nodCamera.global_position)
	if intNow >= 0:
		intHere = intNow
	var arrWanted: Array[int] = wanted()
	for intLevel: int in range(arrStoreys.size()):
		if arrWanted.has(intLevel):
			_begin(intLevel)
		elif arrStoreys[intLevel].enmStep >= Step.PLACING and not _is_kept(intLevel):
			_drop(intLevel)


func _begin(intLevel: int) -> void:
	var objStorey: Storey = arrStoreys[intLevel]
	if objStorey.enmStep != Step.NONE:
		return
	objStorey.enmStep = Step.THINKING
	if objStorey.resMap == null:
		objStorey.arrGates = WideMap.locked_doors(objPlan, intLevel)
		objStorey.intTask = WorkerThreadPool.add_task(_think.bind(objStorey, intLevel), true, "A floor of the raid")


## On another thread.
func _think(objStorey: Storey, intLevel: int) -> void:
	var intFrom: int = Time.get_ticks_usec()
	objStorey.mshAll = TowerMesh.make(objPlan, intLevel, nodTower.arrLooks)
	objStorey.resMap = WideMap.bake_floor(objPlan, intLevel)
	mtxTimes.lock()
	fltThought = maxf(fltThought, float(Time.get_ticks_usec() - intFrom) / 1000.0)
	mtxTimes.unlock()


## A step further with a floor, if there is one to take now. intMany: how many solid things at most.
func _go_on(intLevel: int, intMany: int) -> bool:
	var objStorey: Storey = arrStoreys[intLevel]
	var intFrom: int = Time.get_ticks_usec()
	match objStorey.enmStep:
		Step.THINKING:
			if objStorey.intTask >= 0:
				if not WorkerThreadPool.is_task_completed(objStorey.intTask):
					return false
				WorkerThreadPool.wait_for_task_completion(objStorey.intTask)
				objStorey.intTask = -1
			objStorey.enmStep = Step.PLACING
			objStorey.intPart = 0
			objStorey.nodAll = Node3D.new()
			objStorey.nodAll.name = "Floor%d" % intLevel
			add_child(objStorey.nodAll)
			var nodMesh: MeshInstance3D = Tower._show_mesh(objPlan.arrLevels[intLevel], objStorey.mshAll, Tower.ARR_RENDER_LAYERS[intLevel % 2])
			objStorey.nodAll.add_child(nodMesh)
			nodTower.nodLights.take_floor(intLevel, nodMesh)
			nodTower._hang_lamps(intLevel, objStorey.nodAll)
		Step.PLACING:
			_place(objStorey, objPlan.arrLevels[intLevel].arrParts, intMany)
			if objStorey.intPart >= objPlan.arrLevels[intLevel].arrParts.size():
				nodTower.nodDoors.make_floor(intLevel)
				nodTower.hang_fans(intLevel, objStorey.nodAll)
				_put_map(objStorey)
				objStorey.enmStep = Step.MAPPING
		Step.MAPPING:
			var vc3In: Vector3 = nodTower.pad().origin if intLevel == 0 else nodTower.stairs_foot(intLevel - 1)
			if NavigationServer3D.map_get_closest_point_owner(get_world_3d().navigation_map, vc3In) != objStorey.nodRegion.get_rid():
				return false
			objStorey.enmStep = Step.READY
			made.emit(intLevel)
		_:
			return false
	if nodTower.bolNavReady:
		fltPlaced = maxf(fltPlaced, float(Time.get_ticks_usec() - intFrom) / 1000.0)
	return true


## The next solid things, in bodies of their own: a body gets slower with every one that is added to it later.
func _place(objStorey: Storey, arrParts: Array[TowerPlan.Part], intMany: int) -> void:
	var nodSolid: StaticBody3D = StaticBody3D.new()
	var nodGlass: StaticBody3D = StaticBody3D.new()
	nodGlass.collision_layer = Tower.INT_GLASS_LAYER
	var intLeft: int = intMany
	while intLeft > 0 and objStorey.intPart < arrParts.size():
		var objPart: TowerPlan.Part = arrParts[objStorey.intPart]
		objStorey.intPart += 1
		if objPart.bolSolid:
			intLeft -= 1
			Tower._add_shape(nodGlass if Tower.is_glass(objPart) else nodSolid, objPart)
	for nodBody: StaticBody3D in [nodSolid, nodGlass] as Array[StaticBody3D]:
		nodBody.collision_mask = 0
		if nodBody.get_child_count() > 0:
			objStorey.nodAll.add_child(nodBody)
		else:
			nodBody.free()


func _put_map(objStorey: Storey) -> void:
	objStorey.nodRegion = NavigationRegion3D.new()
	objStorey.nodRegion.navigation_mesh = objStorey.resMap
	objStorey.nodAll.add_child(objStorey.nodRegion)
	for objDoor: TowerPlan.Door in objStorey.arrGates:
		if objDoor.enmLock == TowerPlan.Lock.NONE:
			_open_way(objStorey, objDoor)
			continue
		var nodLink: NavigationLink3D = Tower.make_join(WideMap.gate(objDoor))
		nodLink.navigation_layers = Tower.INT_LOCKED_WAY
		objStorey.nodAll.add_child(nodLink)
		objStorey.dicLinks[objDoor] = nodLink


## The door is open now: everybody may take that way.
func open_gate(intLevel: int, objDoor: TowerPlan.Door) -> void:
	var objStorey: Storey = arrStoreys[intLevel]
	if objStorey.dicLinks.has(objDoor):
		objStorey.dicLinks[objDoor].queue_free()
		objStorey.dicLinks.erase(objDoor)
		_open_way(objStorey, objDoor)


func _open_way(objStorey: Storey, objDoor: TowerPlan.Door) -> void:
	var nodWay: NavigationRegion3D = NavigationRegion3D.new()
	nodWay.navigation_mesh = WideMap.gate_map(objDoor)
	objStorey.nodAll.add_child(nodWay)
	for pckJoin: PackedVector3Array in WideMap.gate_joins(objDoor):
		objStorey.nodAll.add_child(Tower.make_join(pckJoin))


func _drop(intLevel: int) -> void:
	var objStorey: Storey = arrStoreys[intLevel]
	dropped.emit(intLevel)
	objStorey.enmStep = Step.NONE
	objStorey.nodAll.queue_free()
	objStorey.nodAll = null
	objStorey.nodRegion = null
	objStorey.dicLinks.clear()
	nodTower.dicLamps.erase(intLevel)
	nodTower.nodDoors.drop_floor(intLevel)
