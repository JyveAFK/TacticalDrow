class_name LagInView
extends RefCounted
## Counts what a camera has in front of it, by whose it is: so many pieces of the people, so many of the rooms. A piece is one surface of one mesh, or
## a whole MultiMesh: about one draw call each, though Godot draws pieces that are alike in one go. Shadows are not in it (LagRecorder's "shadows" is all of them).

const STR_REST: String = "other"

## Whose a node and everything under it is, unless something further down says otherwise.
var dicRoots: Dictionary[Node, String] = {}
## The last whole count.
var dicSeen: Dictionary[String, int] = {}
var _dicKnown: Dictionary[int, String] = {}
var _dicCounted: Dictionary[String, int] = {}
var _pckTodo: PackedInt64Array = PackedInt64Array()
var _intNext: int = 0


## Starts a count of what the camera sees now. Then call step() each frame: a few at a time, so that no frame is long for it.
func start(nodCamera: Camera3D) -> void:
	_dicCounted = {}
	for strName: String in dicRoots.values():
		_dicCounted[strName] = 0
	_dicCounted[STR_REST] = 0
	if _dicKnown.size() > 20000:
		_dicKnown.clear()
	_pckTodo = RenderingServer.instances_cull_convex(nodCamera.get_frustum(), nodCamera.get_world_3d().scenario)
	_intNext = 0


## Goes on counting, no more than so many. True once, when the count is done: dicSeen has it.
func step(nodCamera: Camera3D, intMost: int = 60) -> bool:
	if _pckTodo.is_empty():
		return false
	var vc3Eye: Vector3 = nodCamera.global_position
	var intTo: int = mini(_intNext + intMost, _pckTodo.size())
	for intI: int in range(_intNext, intTo):
		var intId: int = _pckTodo[intI]
		var nodSeen: GeometryInstance3D = instance_from_id(intId) as GeometryInstance3D
		if nodSeen == null or not nodSeen.is_inside_tree() or nodSeen.layers & nodCamera.cull_mask == 0 \
				or nodSeen.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or not nodSeen.is_visible_in_tree():
			continue
		if nodSeen.visibility_range_end > 0.0 or nodSeen.visibility_range_begin > 0.0:
			var fltFar: float = vc3Eye.distance_to(nodSeen.global_transform * nodSeen.get_aabb().get_center())
			if fltFar < nodSeen.visibility_range_begin or (nodSeen.visibility_range_end > 0.0 and fltFar > nodSeen.visibility_range_end):
				continue
		if not _dicKnown.has(intId):
			_dicKnown[intId] = _whose(nodSeen)
		_dicCounted[_dicKnown[intId]] = _dicCounted.get(_dicKnown[intId], 0) + _pieces(nodSeen)
	_intNext = intTo
	if _intNext < _pckTodo.size():
		return false
	_pckTodo = PackedInt64Array()
	dicSeen = _dicCounted
	return true


## Whose things are has changed: dicRoots names them otherwise now.
func forget() -> void:
	_dicKnown.clear()


func _whose(nodOne: Node) -> String:
	while nodOne != null:
		if dicRoots.has(nodOne):
			return dicRoots[nodOne]
		nodOne = nodOne.get_parent()
	return STR_REST


static func _pieces(nodOne: GeometryInstance3D) -> int:
	var mshOne: Mesh = null
	if nodOne is MeshInstance3D:
		mshOne = (nodOne as MeshInstance3D).mesh
	elif nodOne is MultiMeshInstance3D and (nodOne as MultiMeshInstance3D).multimesh != null:
		mshOne = (nodOne as MultiMeshInstance3D).multimesh.mesh
	return mshOne.get_surface_count() if mshOne != null else 1
