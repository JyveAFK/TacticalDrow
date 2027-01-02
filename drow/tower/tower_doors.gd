class_name TowerDoors
extends Node3D
## The sliding doors of a Tower (TowerPlan.Level.arrDoors): two leaves each, that slide into the wall for whoever comes near, friend or foe, and shut behind
## them. Shut, nobody sees or shoots through. The walkable map knows nothing of them. Only those on your floor and the next ones move. A locked one (TowerPlan.Lock)
## stays shut and glows red until Tower.unlock(); the light over it is green from then on.

## They open for somebody this near, metres, and stay open this long after, seconds.
const FLT_NEAR: float = 2.3
const FLT_STAYS: float = 0.6
const FLT_SECONDS: float = 0.28
const FLT_EVERY: float = 0.1
const FLT_THICK: float = 0.07
## What keeps the moon out behind them is thinner by this much on either side, metres, so that it throws no shadow on the door itself.
const FLT_SHADE_IN: float = 0.02
## Render layers for what is only there to throw shadows: the leaves as they stand now, for torches (GuardTorch) and not for the moon (DrowWorld), and _shade(), the other way round.
const INT_TORCH_LAYER: int = 1 << 12
const INT_MOON_LAYER: int = 1 << 13


class Pair:
	extends RefCounted
	var nodAt: Node3D
	var objDoor: TowerPlan.Door
	var arrLeaves: Array[AnimatableBody3D] = []
	var arrLooks: Array[MeshInstance3D] = []
	var intLayer: int = 0
	var bolLocked: bool = false
	## The light over it, or null.
	var nodLamp: MeshInstance3D
	## Shut (0) to open (1), and seconds until it shuts.
	var fltOpen: float = 0.0
	var fltStays: float = 0.0


## func() -> PackedVector3Array: where everybody on their feet is, in the world.
var cbWho: Callable = Callable()
## Those of each floor that is there: arrays of Pair.
var dicFloors: Dictionary[int, Array] = {}
var dicNodes: Dictionary[int, Node3D] = {}
## Two leaves for each render layer, and two more for when they are locked.
var dicLeaves: Dictionary[int, Array] = {}
var shpLeaf: BoxShape3D
## What keeps torches from shining through a leaf.
var mshStops: BoxMesh
## The light over a door that is or was locked: as it is, and once it is open.
var mshLampShut: BoxMesh
var mshLampOpen: BoxMesh
var objPlan: TowerPlan
var arrLayers: Array[int] = []
var fltWait: float = 0.0
var intHere: int = -1


func setup(objNewPlan: TowerPlan, arrNewLayers: Array[int]) -> void:
	name = "Doors"
	objPlan = objNewPlan
	arrLayers = arrNewLayers
	var matDoor: StandardMaterial3D = Tower._look(Color(0.3, 0.32, 0.38), 0.55, 0.6)
	var matGlow: StandardMaterial3D = Tower._glow(Color(0.1, 0.75, 1.0), 2.0)
	var matRed: StandardMaterial3D = Tower._glow(Color(1.0, 0.13, 0.08), 3.0)
	for intLayer: int in arrLayers:
		dicLeaves[intLayer] = [_leaf_mesh(matDoor, matGlow, 1.0), _leaf_mesh(matDoor, matGlow, -1.0), _leaf_mesh(matDoor, matRed, 1.0, true), _leaf_mesh(matDoor, matRed, -1.0, true)]
	mshLampShut = BoxMesh.new()
	mshLampShut.size = Vector3(1.4, 0.12, 0.28)
	mshLampShut.material = Tower._glow(Color(1.0, 0.16, 0.1), 2.5)
	mshLampOpen = BoxMesh.new()
	mshLampOpen.size = mshLampShut.size
	mshLampOpen.material = Tower._glow(HoldButton.COL_ON, 1.6)
	shpLeaf = BoxShape3D.new()
	shpLeaf.size = _leaf_size()
	mshStops = BoxMesh.new()
	mshStops.size = _leaf_size() - Vector3(0.0, 0.0, FLT_SHADE_IN * 2.0)


func make_floor(intLevel: int) -> void:
	var nodAll: Node3D = Node3D.new()
	var arrPairs: Array[Pair] = []
	for objDoor: TowerPlan.Door in objPlan.arrLevels[intLevel].arrDoors:
		var objPair: Pair = Pair.new()
		objPair.objDoor = objDoor
		objPair.nodAt = Node3D.new()
		objPair.nodAt.position = objDoor.vc3At
		objPair.nodAt.rotation.y = PI * 0.5 if objDoor.bolAcross else 0.0
		nodAll.add_child(objPair.nodAt)
		objPair.intLayer = arrLayers[intLevel % arrLayers.size()]
		for intI: int in range(2):
			var nodLeaf: AnimatableBody3D = AnimatableBody3D.new()
			nodLeaf.collision_layer = 1
			nodLeaf.collision_mask = 0
			nodLeaf.sync_to_physics = false
			var nodShape: CollisionShape3D = CollisionShape3D.new()
			nodShape.shape = shpLeaf
			nodLeaf.add_child(nodShape)
			var nodMesh: MeshInstance3D = MeshInstance3D.new()
			nodMesh.layers = objPair.intLayer
			nodMesh.visibility_range_end = 70.0
			nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # _shade() does, for all at once.
			nodLeaf.add_child(nodMesh)
			var nodStops: MeshInstance3D = MeshInstance3D.new()
			nodStops.mesh = mshStops
			nodStops.layers = INT_TORCH_LAYER
			nodStops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			nodLeaf.add_child(nodStops)
			objPair.nodAt.add_child(nodLeaf)
			objPair.arrLeaves.append(nodLeaf)
			objPair.arrLooks.append(nodMesh)
		if objDoor.bolLamp:
			objPair.nodLamp = MeshInstance3D.new()
			objPair.nodLamp.position.y = TowerPlan.FLT_DOOR_HIGH + 0.26
			objPair.nodLamp.layers = objPair.intLayer
			objPair.nodLamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			objPair.nodAt.add_child(objPair.nodLamp)
		_show_lock(objPair)
		_put(objPair)
		arrPairs.append(objPair)
	if not arrPairs.is_empty():
		nodAll.add_child(_shade(arrPairs))
	add_child(nodAll)
	dicFloors[intLevel] = arrPairs
	dicNodes[intLevel] = nodAll


## Keeps the moon from shining through the doors of a floor: all of them in one mesh that is only seen in the shadows, shut whether they are or not. Each leaf on its
## own was most of what the moon's shadows cost.
func _shade(arrPairs: Array[Pair]) -> MeshInstance3D:
	var objTool: SurfaceTool = SurfaceTool.new()
	for objPair: Pair in arrPairs:
		var mshShut: BoxMesh = BoxMesh.new()
		mshShut.size = Vector3(objPair.objDoor.fltWide, TowerPlan.FLT_DOOR_HIGH, FLT_THICK - FLT_SHADE_IN * 2.0)
		objTool.append_from(mshShut, 0, objPair.nodAt.transform * Transform3D(Basis.IDENTITY, Vector3.UP * TowerPlan.FLT_DOOR_HIGH * 0.5))
	var nodOut: MeshInstance3D = MeshInstance3D.new()
	nodOut.name = "Shade"
	nodOut.mesh = objTool.commit()
	nodOut.layers = INT_MOON_LAYER
	nodOut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return nodOut


func drop_floor(intLevel: int) -> void:
	if dicNodes.has(intLevel):
		dicNodes[intLevel].queue_free()
	dicNodes.erase(intLevel)
	dicFloors.erase(intLevel)


func _show_lock(objPair: Pair) -> void:
	objPair.bolLocked = objPair.objDoor.enmLock != TowerPlan.Lock.NONE
	for intI: int in range(2):
		objPair.arrLooks[intI].mesh = dicLeaves[objPair.intLayer][intI + (2 if objPair.bolLocked else 0)] as Mesh
	if objPair.nodLamp != null:
		objPair.nodLamp.mesh = mshLampShut if objPair.bolLocked else mshLampOpen


static func _leaf_size() -> Vector3:
	return Vector3(WidePlan.FLT_DOOR_WIDE * 0.5, TowerPlan.FLT_DOOR_HIGH, FLT_THICK)


## One leaf, with a strip of light down the edge where the two meet. fltEdge: which side that is. bolBar: another strip across it.
static func _leaf_mesh(matDoor: StandardMaterial3D, matGlow: Material, fltEdge: float, bolBar: bool = false) -> ArrayMesh:
	var mshOut: ArrayMesh = ArrayMesh.new()
	var mshLeaf: BoxMesh = BoxMesh.new()
	mshLeaf.size = _leaf_size()
	var objLeaf: SheetParts.Builder = SheetParts.Builder.new()
	objLeaf.add(mshLeaf.get_faces(), matDoor.albedo_color, -1, SheetParts.finish_of(matDoor))
	objLeaf.put(mshOut)
	var mshGlow: BoxMesh = BoxMesh.new()
	mshGlow.size = Vector3(0.03, _leaf_size().y - 0.4, FLT_THICK + 0.01)
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.append_from(mshGlow, 0, Transform3D(Basis.IDENTITY, Vector3(fltEdge * (_leaf_size().x * 0.5 - 0.06), 0.0, 0.0)))
	if bolBar:
		var mshBar: BoxMesh = BoxMesh.new()
		mshBar.size = Vector3(_leaf_size().x - 0.1, 0.12, FLT_THICK + 0.02)
		objTool.append_from(mshBar, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	objTool.commit(mshOut)
	mshOut.surface_set_material(1, matGlow)
	return mshOut


static func _put(objPair: Pair) -> void:
	for intI: int in range(2):
		var fltSide: float = -1.0 if intI == 0 else 1.0
		# A little less than all the way, to be seen in the doorway's side.
		objPair.arrLeaves[intI].position = Vector3(fltSide * objPair.objDoor.fltWide * (0.25 + 0.47 * smoothstep(0.0, 1.0, objPair.fltOpen)), TowerPlan.FLT_DOOR_HIGH * 0.5, 0.0)


func _physics_process(fltDelta: float) -> void:
	if dicFloors.is_empty() or not cbWho.is_valid():
		return
	fltWait -= fltDelta
	var bolLook: bool = fltWait <= 0.0
	var arrNear: Array[Vector3] = []
	if bolLook:
		fltWait = FLT_EVERY
		var trnHere: Transform3D = global_transform.affine_inverse()
		for vc3At: Vector3 in cbWho.call() as PackedVector3Array:
			arrNear.append(trnHere * vc3At)
	for intLevel: int in range(maxi(intHere - 1, 0), intHere + 2):
		for objPair: Pair in dicFloors.get(intLevel, []):
			if objPair.bolLocked != (objPair.objDoor.enmLock != TowerPlan.Lock.NONE):
				_show_lock(objPair)
			if objPair.bolLocked:
				continue
			if bolLook and _is_near(objPair, arrNear):
				objPair.fltStays = FLT_STAYS
			objPair.fltStays -= fltDelta
			var fltWant: float = 1.0 if objPair.fltStays > 0.0 else 0.0
			if objPair.fltOpen != fltWant:
				objPair.fltOpen = move_toward(objPair.fltOpen, fltWant, fltDelta / FLT_SECONDS)
				_put(objPair)


static func _is_near(objPair: Pair, arrNear: Array[Vector3]) -> bool:
	var vc3Door: Vector3 = objPair.nodAt.position
	for vc3At: Vector3 in arrNear:
		if absf(vc3At.y - vc3Door.y) < 2.0 and Vector2(vc3At.x - vc3Door.x, vc3At.z - vc3Door.z).length() < FLT_NEAR:
			return true
	return false
