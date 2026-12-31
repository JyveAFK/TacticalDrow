class_name TowerDoors
extends Node3D
## The sliding doors of a Tower (TowerPlan.Level.arrDoors): two leaves each, that slide into the wall for whoever comes near, friend or foe, and shut behind
## them. Shut, nobody sees or shoots through. The walkable map knows nothing of them. Only those on your floor and the next ones move.

## They open for somebody this near, metres, and stay open this long after, seconds.
const FLT_NEAR: float = 2.3
const FLT_STAYS: float = 0.6
const FLT_SECONDS: float = 0.28
const FLT_EVERY: float = 0.1
const FLT_THICK: float = 0.07


class Pair:
	extends RefCounted
	var nodAt: Node3D
	var arrLeaves: Array[AnimatableBody3D] = []
	var fltWide: float = 1.8
	## Shut (0) to open (1), and seconds until it shuts.
	var fltOpen: float = 0.0
	var fltStays: float = 0.0


## func() -> PackedVector3Array: where everybody on their feet is, in the world.
var cbWho: Callable = Callable()
var arrFloors: Array[Array] = []
var fltWait: float = 0.0
var intHere: int = -1


func setup(objPlan: TowerPlan, arrLayers: Array[int]) -> void:
	name = "Doors"
	var matDoor: StandardMaterial3D = Tower._look(Color(0.3, 0.32, 0.38), 0.4, 0.6)
	var matGlow: StandardMaterial3D = Tower._glow(Color(0.1, 0.75, 1.0), 2.0)
	var dicLeaves: Dictionary[int, Array] = {}
	for intLayer: int in arrLayers:
		dicLeaves[intLayer] = [_leaf_mesh(matDoor, matGlow, 1.0), _leaf_mesh(matDoor, matGlow, -1.0)]
	var shpLeaf: BoxShape3D = BoxShape3D.new()
	shpLeaf.size = _leaf_size()
	for intLevel: int in range(objPlan.arrLevels.size()):
		var arrPairs: Array[Pair] = []
		for objDoor: TowerPlan.Door in objPlan.arrLevels[intLevel].arrDoors:
			var objPair: Pair = Pair.new()
			objPair.fltWide = objDoor.fltWide
			objPair.nodAt = Node3D.new()
			objPair.nodAt.position = objDoor.vc3At
			objPair.nodAt.rotation.y = PI * 0.5 if objDoor.bolAcross else 0.0
			add_child(objPair.nodAt)
			var intLayer: int = arrLayers[intLevel % arrLayers.size()]
			for intI: int in range(2):
				var nodLeaf: AnimatableBody3D = AnimatableBody3D.new()
				nodLeaf.collision_layer = 1
				nodLeaf.collision_mask = 0
				nodLeaf.sync_to_physics = false
				var nodShape: CollisionShape3D = CollisionShape3D.new()
				nodShape.shape = shpLeaf
				nodLeaf.add_child(nodShape)
				var nodMesh: MeshInstance3D = MeshInstance3D.new()
				nodMesh.mesh = dicLeaves[intLayer][intI] as Mesh
				nodMesh.layers = intLayer
				nodMesh.visibility_range_end = 70.0
				nodLeaf.add_child(nodMesh)
				objPair.nodAt.add_child(nodLeaf)
				objPair.arrLeaves.append(nodLeaf)
			_put(objPair)
			arrPairs.append(objPair)
		arrFloors.append(arrPairs)


static func _leaf_size() -> Vector3:
	return Vector3(WidePlan.FLT_DOOR_WIDE * 0.5, TowerPlan.FLT_DOOR_HIGH, FLT_THICK)


## One leaf, with a strip of light down the edge where the two meet. fltEdge: which side that is.
static func _leaf_mesh(matDoor: Material, matGlow: Material, fltEdge: float) -> ArrayMesh:
	var mshOut: ArrayMesh = ArrayMesh.new()
	var mshLeaf: BoxMesh = BoxMesh.new()
	mshLeaf.size = _leaf_size()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mshLeaf.get_mesh_arrays())
	mshOut.surface_set_material(0, matDoor)
	var mshGlow: BoxMesh = BoxMesh.new()
	mshGlow.size = Vector3(0.03, _leaf_size().y - 0.4, FLT_THICK + 0.01)
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.append_from(mshGlow, 0, Transform3D(Basis.IDENTITY, Vector3(fltEdge * (_leaf_size().x * 0.5 - 0.06), 0.0, 0.0)))
	objTool.commit(mshOut)
	mshOut.surface_set_material(1, matGlow)
	return mshOut


static func _put(objPair: Pair) -> void:
	for intI: int in range(2):
		var fltSide: float = -1.0 if intI == 0 else 1.0
		# A little less than all the way, to be seen in the doorway's side.
		objPair.arrLeaves[intI].position = Vector3(fltSide * objPair.fltWide * (0.25 + 0.47 * smoothstep(0.0, 1.0, objPair.fltOpen)), TowerPlan.FLT_DOOR_HIGH * 0.5, 0.0)


func _physics_process(fltDelta: float) -> void:
	if arrFloors.is_empty() or not cbWho.is_valid():
		return
	fltWait -= fltDelta
	var bolLook: bool = fltWait <= 0.0
	var arrNear: Array[Vector3] = []
	if bolLook:
		fltWait = FLT_EVERY
		var trnHere: Transform3D = global_transform.affine_inverse()
		for vc3At: Vector3 in cbWho.call() as PackedVector3Array:
			arrNear.append(trnHere * vc3At)
	for intLevel: int in range(maxi(intHere - 1, 0), mini(intHere + 2, arrFloors.size())):
		for objPair: Pair in arrFloors[intLevel]:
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
