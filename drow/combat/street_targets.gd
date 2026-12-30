class_name StreetTargets
extends Node3D
## Shooting targets up the street from a spot, on whichever pavement or kerb has room and can be seen from there.

const INT_MOST: int = 6
const FLT_EYE: float = 1.66
## How far ahead and to the side to try, metres.
const ARR_AHEAD: Array[float] = [10.0, 16.0, 23.0, 31.0, 40.0, 50.0, 62.0, 75.0]
const ARR_ASIDE: Array[float] = [6.5, 5.0, 8.0, 3.5]


func shift(vc3Offset: Vector3) -> void:
	for nodChild: Node in get_children():
		(nodChild as Node3D).position -= vc3Offset


func clear() -> void:
	for nodChild: Node in get_children():
		nodChild.queue_free()


## vc3Feet: where you stand. fltYaw: the way you look. Call from a physics tick. Returns how many it put up.
func put(vc3Feet: Vector3, fltYaw: float) -> int:
	var basLook: Basis = Basis(Vector3.UP, fltYaw)
	var intPut: int = 0
	var fltSide: float = 1.0
	for fltAhead: float in ARR_AHEAD:
		if intPut >= INT_MOST:
			break
		for fltAside: float in ARR_ASIDE:
			if _try(vc3Feet, vc3Feet + basLook * Vector3(fltAside * fltSide, 0.0, -fltAhead)):
				intPut += 1
				break
		fltSide = -fltSide
	return intPut


func _try(vc3Feet: Vector3, vc3At: Vector3) -> bool:
	var dicFloor: Dictionary = _ray(vc3At + Vector3.UP * 2.6, vc3At + Vector3.DOWN * 2.0)
	if dicFloor.is_empty() or (dicFloor["normal"] as Vector3).y < 0.95:
		return false
	var vc3Floor: Vector3 = dicFloor["position"]
	var vc3Chest: Vector3 = vc3Floor + Vector3.UP * 1.2
	if not _ray(vc3Feet + Vector3.UP * FLT_EYE, vc3Chest).is_empty():
		return false
	var shpRoom: SphereShape3D = SphereShape3D.new()
	shpRoom.radius = 0.6
	var prmRoom: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	prmRoom.shape = shpRoom
	prmRoom.transform.origin = vc3Chest
	prmRoom.collision_mask = Combat.INT_SHOT_MASK
	if not get_world_3d().direct_space_state.intersect_shape(prmRoom, 1).is_empty():
		return false
	var nodTarget: ShootingTarget = ShootingTarget.new()
	nodTarget.position = to_local(vc3Floor)
	nodTarget.rotation.y = atan2(vc3Feet.x - vc3Floor.x, vc3Feet.z - vc3Floor.z)
	add_child(nodTarget)
	return true


func _ray(vc3From: Vector3, vc3To: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, Combat.INT_SHOT_MASK))
