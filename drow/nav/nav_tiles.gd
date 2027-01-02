class_name NavTiles
extends Node3D
## Where bots can walk: a navigation mesh in square tiles round whoever nodAround is, made in the background from the districts' own collision
## as they move, and dropped again behind them. Ask path() and nearest(); has_tile() says whether there is one at a spot yet.
##
## Two steps, both off the main thread: a district's triangles are sorted into tiles once (_sort), then each tile is baked by Godot
## (NavigationServer3D), with a border so that neighbours meet edge to edge. Tiles lie on the world's own grid, and FLT_TILE divides
## CityOrigin.INT_STEP, so the floating origin only moves them. Only the streets and what is within a few floors of them: no roofs higher up, and
## nothing about cars that move.

const FLT_TILE: float = 40.0
## Tiles are made whose middle is within this of nodAround, and dropped this much further off, metres.
const FLT_REACH: float = 100.0
const FLT_SPARE: float = 50.0
const FLT_HIGH_UP: float = 40.0
## Districts further away than this many cells are forgotten.
const INT_CELLS: int = 2
## Tiles being baked at once.
const INT_AT_ONCE: int = 2
const FLT_EVERY: float = 0.1
## A tile's districts are looked up at this many spots across, from this far outside it, metres.
const INT_SPOTS: int = 4
const FLT_ROUND: float = 6.0
## How far under and over the ground a tile looks, metres.
const FLT_UNDER: float = 9.0
const FLT_OVER: float = 14.0

const FLT_CELL: float = 0.25
const FLT_CELL_HIGH: float = 0.1
const FLT_BORDER: float = 1.0
const FLT_RADIUS: float = 0.5
const FLT_HEIGHT: float = 1.8
const FLT_CLIMB: float = 0.4
const FLT_SLOPE: float = 45.0
## path_on(): a new way that is this much longer than the one somebody is on is no better; and how far apart the two may end, metres.
const FLT_LONGER: float = 0.05
const FLT_ENDS: float = 1.0


## A district's triangles by tile (in metres from the tile's corner), and the chunk they came from.
class Sorted:
	extends RefCounted
	var intChunk: int = 0
	var intTask: int = -1
	var arrFaces: Array[PackedVector3Array] = []
	var vc2iFrom: Vector2i = Vector2i.ZERO
	var dicTiles: Dictionary[Vector2i, PackedVector3Array] = {}


var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodAround: Node3D
var dicSorted: Dictionary[Vector2i, Sorted] = {}
var dicTiles: Dictionary[Vector2i, NavigationRegion3D] = {}
## Being baked, and when that began (msec).
var dicBaking: Dictionary[Vector2i, int] = {}
## Which districts each tile near you lies in (_districts_of).
var dicDistricts: Dictionary[Vector2i, Array] = {}
var dicPlaces: Dictionary[NavigationRegion3D, AABB] = {}
## Off: no tiles while you are FLT_HIGH_UP or more over the ground. Every question to the map looks at all of it, so tiles far below make all who ask slower: the guards
## looking for cover took five times as long.
var bolStreets: bool = true
var bolSorting: bool = false
var fltWait: float = 0.0
var bolDebug: bool = false
## For the F4 view and the checks: tiles made so far, and how long they took from start to finish, together and at worst, ms.
var intMade: int = 0
var fltTook: float = 0.0
var fltWorst: float = 0.0
var matDebug: StandardMaterial3D
var objAsk: NavigationPathQueryParameters3D = NavigationPathQueryParameters3D.new()
var objAnswer: NavigationPathQueryResult3D = NavigationPathQueryResult3D.new()


func setup(nodNewOrigin: CityOrigin, nodNewStreamer: CityStreamer, nodNewAround: Node3D) -> void:
	nodOrigin = nodNewOrigin
	nodStreamer = nodNewStreamer
	nodAround = nodNewAround
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


func _ready() -> void:
	var ridMap: RID = get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(ridMap, FLT_CELL)
	NavigationServer3D.map_set_cell_height(ridMap, FLT_CELL_HIGH)


func _exit_tree() -> void:
	for vc2iCell: Vector2i in dicSorted:
		if dicSorted[vc2iCell].intTask >= 0:
			WorkerThreadPool.wait_for_task_completion(dicSorted[vc2iCell].intTask)
			dicSorted[vc2iCell].intTask = -1


func _on_origin_shifted(vc3Offset: Vector3) -> void:
	for vc2iTile: Vector2i in dicTiles:
		dicTiles[vc2iTile].position -= vc3Offset


# ---------------------------------------------------------------- asking

func tile_at(vc3At: Vector3) -> Vector2i:
	return Vector2i(floori(nodOrigin.world_x(vc3At.x) / FLT_TILE), floori(nodOrigin.world_z(vc3At.z) / FLT_TILE))


func has_tile(vc3At: Vector3) -> bool:
	return is_in_place(vc3At) or dicTiles.has(tile_at(vc3At))


## Whether a spot is in one of the places with a map of their own (add_place).
func is_in_place(vc3At: Vector3) -> bool:
	for nodRegion: NavigationRegion3D in dicPlaces:
		if is_instance_valid(nodRegion) and dicPlaces[nodRegion].has_point(nodRegion.to_local(vc3At)):
			return true
	return false


## A place that comes with its own walkable map (Tower), in the box aabbIn of its region. While nodAround is in it, no tiles are made: the
## streets are far below.
func add_place(nodRegion: NavigationRegion3D, aabbIn: AABB) -> void:
	dicPlaces[nodRegion] = aabbIn


func drop_place(nodRegion: NavigationRegion3D) -> void:
	dicPlaces.erase(nodRegion)


## The nearest spot to vc3At that can be walked on.
func nearest(vc3At: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, vc3At)


## The way there, corner by corner. It ends as near as it gets if there is none.
func path(vc3From: Vector3, vc3To: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(get_world_3d().navigation_map, vc3From, vc3To, true)


## The same for somebody on their way there already: pckOn, now going for its corner intCorner. Godot's way isn't always the shortest, and which one it finds changes from step to
## step: halfway along a rack it may send you to one end, and a step later to the other. So they keep to theirs unless the new one is as short, as long as they can still
## get straight to that corner. The first corner is where they stand, as in path().
func path_on(vc3From: Vector3, vc3To: Vector3, pckOn: PackedVector3Array, intCorner: int) -> PackedVector3Array:
	var pckNew: PackedVector3Array = path(vc3From, vc3To)
	if pckNew.is_empty() or intCorner < 1 or intCorner >= pckOn.size() or pckOn[-1].distance_to(pckNew[-1]) > FLT_ENDS:
		return pckNew
	var pckLeft: PackedVector3Array = PackedVector3Array([pckNew[0]])
	pckLeft.append_array(pckOn.slice(intCorner))
	pckLeft[-1] = pckNew[-1]
	if length_of(pckNew) <= length_of(pckLeft) + FLT_LONGER:
		return pckNew
	var fltStraight: float = pckLeft[0].distance_to(pckLeft[1])
	return pckLeft if walk(pckLeft[0], pckLeft[1], fltStraight + FLT_ENDS) <= fltStraight + FLT_LONGER else pckNew


## How far it is to walk between two spots near each other, metres; INF if it is further than fltMost, or there is no way. intLayers: also over ways that
## others don't take (Tower.INT_LOCKED_WAY).
func walk(vc3From: Vector3, vc3To: Vector3, fltMost: float, intLayers: int = 1) -> float:
	var pckWay: PackedVector3Array = way_within(vc3From, vc3To, fltMost, intLayers)
	return INF if pckWay.is_empty() else length_of(pckWay)


## The way itself, as walk() has it: empty if it is further than fltMost, or there is none.
func way_within(vc3From: Vector3, vc3To: Vector3, fltMost: float, intLayers: int = 1) -> PackedVector3Array:
	objAsk.map = get_world_3d().navigation_map
	objAsk.navigation_layers = intLayers
	objAsk.start_position = vc3From
	objAsk.target_position = vc3To
	objAsk.path_search_max_distance = fltMost # Or it would look all over the map for a way that isn't there.
	NavigationServer3D.query_path(objAsk, objAnswer)
	var pckWay: PackedVector3Array = objAnswer.path
	if pckWay.is_empty() or pckWay[pckWay.size() - 1].distance_to(vc3To) > 1.5 or length_of(pckWay) > fltMost:
		return PackedVector3Array()
	return pckWay


static func length_of(pckPath: PackedVector3Array) -> float:
	var fltOut: float = 0.0
	for intI: int in range(1, pckPath.size()):
		fltOut += pckPath[intI - 1].distance_to(pckPath[intI])
	return fltOut


# ---------------------------------------------------------------- making

func _process(fltDelta: float) -> void:
	fltWait -= fltDelta
	if fltWait > 0.0 or nodAround == null:
		return
	fltWait = FLT_EVERY
	var vc2At: Vector2 = Vector2(nodOrigin.world_x(nodAround.global_position.x), nodOrigin.world_z(nodAround.global_position.z))
	if not bolStreets and nodAround.global_position.y - CityGen.ground_height(vc2At.x, vc2At.y) > FLT_HIGH_UP:
		for vc2iTile: Vector2i in dicTiles.keys() + dicBaking.keys():
			_drop(vc2iTile)
		return
	if is_in_place(nodAround.global_position):
		return
	_look_at_districts(vc2At)
	_drop_far(vc2At)
	while dicBaking.size() < INT_AT_ONCE:
		if not _start_next(vc2At):
			break


func _cell_size() -> float:
	return nodStreamer.objLayout.fltCell


## Forgets the districts that are gone or were made again, with their tiles, and sorts the next.
func _look_at_districts(vc2At: Vector2) -> void:
	var vc2iHere: Vector2i = Vector2i((vc2At / _cell_size()).floor())
	for vc2iCell: Vector2i in dicSorted.keys():
		var objSorted: Sorted = dicSorted[vc2iCell]
		if objSorted.intTask >= 0:
			if not WorkerThreadPool.is_task_completed(objSorted.intTask):
				continue
			WorkerThreadPool.wait_for_task_completion(objSorted.intTask)
			objSorted.intTask = -1
			objSorted.arrFaces.clear()
			bolSorting = false
		var vc2iOff: Vector2i = (vc2iCell - vc2iHere).abs()
		var nodChunk: CityChunk = nodStreamer.dicChunks.get(vc2iCell)
		if maxi(vc2iOff.x, vc2iOff.y) > INT_CELLS or nodChunk == null:
			dicSorted.erase(vc2iCell)
		elif nodChunk.get_instance_id() != objSorted.intChunk:
			for vc2iTile: Vector2i in objSorted.dicTiles:
				_drop(vc2iTile)
			dicSorted.erase(vc2iCell)
	if bolSorting:
		return
	var vc2iBest: Vector2i = Vector2i.MAX
	var fltBest: float = INF
	for intZ: int in range(-INT_CELLS, INT_CELLS + 1):
		for intX: int in range(-INT_CELLS, INT_CELLS + 1):
			var vc2iCell: Vector2i = vc2iHere + Vector2i(intX, intZ)
			var fltFar: float = _outside(vc2At, Vector2(vc2iCell) * _cell_size(), _cell_size())
			if fltFar < fltBest and not dicSorted.has(vc2iCell) and fltFar < _cell_size() + FLT_REACH and _is_solid(vc2iCell):
				fltBest = fltFar
				vc2iBest = vc2iCell
	if vc2iBest != Vector2i.MAX:
		_sort_district(vc2iBest)


func _is_solid(vc2iCell: Vector2i) -> bool:
	return nodStreamer.dicChunks.has(vc2iCell) and nodStreamer.dicChunks[vc2iCell].has_collision()


## How far a spot is outside a square, metres.
static func _outside(vc2At: Vector2, vc2Corner: Vector2, fltSize: float) -> float:
	return vc2At.distance_to(vc2At.clamp(vc2Corner, vc2Corner + Vector2(fltSize, fltSize)))


func _sort_district(vc2iCell: Vector2i) -> void:
	var nodChunk: CityChunk = nodStreamer.dicChunks[vc2iCell]
	var objSorted: Sorted = Sorted.new()
	objSorted.intChunk = nodChunk.get_instance_id()
	objSorted.vc2iFrom = Vector2i((Vector2(vc2iCell) * _cell_size() / FLT_TILE).round())
	if nodChunk.nodBody != null:
		for nodChild: Node in nodChunk.nodBody.get_children():
			objSorted.arrFaces.append(((nodChild as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces())
	dicSorted[vc2iCell] = objSorted
	bolSorting = true
	objSorted.intTask = WorkerThreadPool.add_task(_sort.bind(objSorted), false, "NavTiles sort")


## On a worker thread.
static func _sort(objSorted: Sorted) -> void:
	for pckFaces: PackedVector3Array in objSorted.arrFaces:
		for intI: int in range(0, pckFaces.size() - 2, 3):
			var vc3A: Vector3 = pckFaces[intI]
			var vc3B: Vector3 = pckFaces[intI + 1]
			var vc3C: Vector3 = pckFaces[intI + 2]
			var vc3Low: Vector3 = vc3A.min(vc3B).min(vc3C)
			var vc3High: Vector3 = vc3A.max(vc3B).max(vc3C)
			for intX: int in range(floori((vc3Low.x - FLT_BORDER) / FLT_TILE), floori((vc3High.x + FLT_BORDER) / FLT_TILE) + 1):
				for intZ: int in range(floori((vc3Low.z - FLT_BORDER) / FLT_TILE), floori((vc3High.z + FLT_BORDER) / FLT_TILE) + 1):
					var vc2iTile: Vector2i = objSorted.vc2iFrom + Vector2i(intX, intZ)
					if not objSorted.dicTiles.has(vc2iTile):
						objSorted.dicTiles[vc2iTile] = PackedVector3Array()
					var vc3Corner: Vector3 = Vector3(float(intX), 0.0, float(intZ)) * FLT_TILE
					objSorted.dicTiles[vc2iTile].append(vc3A - vc3Corner)
					objSorted.dicTiles[vc2iTile].append(vc3B - vc3Corner)
					objSorted.dicTiles[vc2iTile].append(vc3C - vc3Corner)


func _drop_far(vc2At: Vector2) -> void:
	if dicDistricts.size() > 400:
		dicDistricts.clear()
	for vc2iTile: Vector2i in dicTiles.keys():
		if _middle(vc2iTile).distance_to(vc2At) > FLT_REACH + FLT_SPARE:
			_drop(vc2iTile)


func _drop(vc2iTile: Vector2i) -> void:
	dicBaking.erase(vc2iTile) # If it is being baked, that is thrown away.
	if dicTiles.has(vc2iTile):
		dicTiles[vc2iTile].queue_free()
		dicTiles.erase(vc2iTile)


static func _middle(vc2iTile: Vector2i) -> Vector2:
	return (Vector2(vc2iTile) + Vector2(0.5, 0.5)) * FLT_TILE


## Starts on the nearest missing tile whose districts are all sorted. False if there is none.
func _start_next(vc2At: Vector2) -> bool:
	var vc2iHere: Vector2i = Vector2i((vc2At / FLT_TILE).floor())
	var intReach: int = ceili(FLT_REACH / FLT_TILE)
	var vc2iBest: Vector2i = Vector2i.MAX
	var fltBest: float = FLT_REACH
	for intZ: int in range(-intReach, intReach + 1):
		for intX: int in range(-intReach, intReach + 1):
			var vc2iTile: Vector2i = vc2iHere + Vector2i(intX, intZ)
			var fltFar: float = _middle(vc2iTile).distance_to(vc2At)
			if fltFar < fltBest and not dicTiles.has(vc2iTile) and not dicBaking.has(vc2iTile) and _is_sorted(vc2iTile):
				fltBest = fltFar
				vc2iBest = vc2iTile
	if vc2iBest == Vector2i.MAX:
		return false
	_bake(vc2iBest)
	return true


## Every district that might have something in a tile: they are not square, so the ones all round it.
func _cells_of(vc2iTile: Vector2i) -> Array[Vector2i]:
	var vc2iCell: Vector2i = Vector2i((_middle(vc2iTile) / _cell_size()).floor())
	var arrOut: Array[Vector2i] = []
	for intZ: int in range(-1, 2):
		for intX: int in range(-1, 2):
			arrOut.append(vc2iCell + Vector2i(intX, intZ))
	return arrOut


## The districts it lies in, looked up at a grid of spots across it and just outside.
func _districts_of(vc2iTile: Vector2i) -> Array[Vector2i]:
	if not dicDistricts.has(vc2iTile):
		var arrOut: Array[Vector2i] = []
		for intZ: int in range(INT_SPOTS + 1):
			for intX: int in range(INT_SPOTS + 1):
				var vc2At: Vector2 = Vector2(vc2iTile) * FLT_TILE + Vector2(float(intX), float(intZ)) / float(INT_SPOTS) * (FLT_TILE + FLT_ROUND * 2.0) - Vector2(FLT_ROUND, FLT_ROUND)
				var vc2iCell: Vector2i = nodStreamer.objLayout.cell_at(vc2At.x, vc2At.y)
				if not arrOut.has(vc2iCell):
					arrOut.append(vc2iCell)
		dicDistricts[vc2iTile] = arrOut
	return dicDistricts[vc2iTile]


func _is_sorted(vc2iTile: Vector2i) -> bool:
	for vc2iCell: Vector2i in _districts_of(vc2iTile):
		if not dicSorted.has(vc2iCell) or dicSorted[vc2iCell].intTask >= 0:
			return false
	return true


func _bake(vc2iTile: Vector2i) -> void:
	var resSource: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	for vc2iCell: Vector2i in _cells_of(vc2iTile):
		if dicSorted.has(vc2iCell) and dicSorted[vc2iCell].intTask < 0 and dicSorted[vc2iCell].dicTiles.has(vc2iTile):
			resSource.add_faces(dicSorted[vc2iCell].dicTiles[vc2iTile], Transform3D.IDENTITY)
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2Part: Vector2 in [Vector2(0.5, 0.5), Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var vc2At: Vector2 = (Vector2(vc2iTile) + vc2Part) * FLT_TILE
		var fltGround: float = CityGen.ground_height(vc2At.x, vc2At.y)
		fltLow = minf(fltLow, fltGround)
		fltHigh = maxf(fltHigh, fltGround)
	var resMesh: NavigationMesh = NavigationMesh.new()
	resMesh.cell_size = FLT_CELL
	resMesh.cell_height = FLT_CELL_HIGH
	resMesh.agent_radius = FLT_RADIUS
	resMesh.agent_height = FLT_HEIGHT
	resMesh.agent_max_climb = FLT_CLIMB
	resMesh.agent_max_slope = FLT_SLOPE
	resMesh.region_min_size = 8.0 # No islands smaller than 4 square metres.
	resMesh.edge_max_error = 1.0 # Any more, and neighbouring tiles don't meet.
	resMesh.border_size = FLT_BORDER
	# On whole cells upwards too, so that neighbours on a hill get the same heights.
	fltLow = snappedf(fltLow - FLT_UNDER, 1.0)
	fltHigh = snappedf(fltHigh + FLT_OVER, 1.0)
	resMesh.filter_baking_aabb = AABB(Vector3(-FLT_BORDER, fltLow, -FLT_BORDER), Vector3(FLT_TILE + FLT_BORDER * 2.0, fltHigh - fltLow, FLT_TILE + FLT_BORDER * 2.0))
	var intStarted: int = Time.get_ticks_msec()
	dicBaking[vc2iTile] = intStarted
	NavigationServer3D.bake_from_source_geometry_data_async(resMesh, resSource, _on_baked.bind(vc2iTile, resMesh, intStarted))


func _on_baked(vc2iTile: Vector2i, resMesh: NavigationMesh, intStarted: int) -> void:
	if not is_inside_tree() or dicBaking.get(vc2iTile, -1) != intStarted:
		return
	dicBaking.erase(vc2iTile)
	intMade += 1
	fltTook += float(Time.get_ticks_msec() - intStarted)
	fltWorst = maxf(fltWorst, float(Time.get_ticks_msec() - intStarted))
	var nodRegion: NavigationRegion3D = NavigationRegion3D.new()
	nodRegion.navigation_mesh = resMesh
	nodRegion.position = Vector3(nodOrigin.scene_x(float(vc2iTile.x) * FLT_TILE), 0.0, nodOrigin.scene_z(float(vc2iTile.y) * FLT_TILE))
	add_child(nodRegion)
	dicTiles[vc2iTile] = nodRegion
	if bolDebug:
		_draw_tile(nodRegion)


# ---------------------------------------------------------------- F4

func set_debug(bolOn: bool) -> void:
	bolDebug = bolOn
	for vc2iTile: Vector2i in dicTiles:
		for nodChild: Node in dicTiles[vc2iTile].get_children():
			nodChild.queue_free()
		if bolOn:
			_draw_tile(dicTiles[vc2iTile])


func _draw_tile(nodRegion: NavigationRegion3D) -> void:
	if matDebug == null:
		matDebug = StandardMaterial3D.new()
		matDebug.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		matDebug.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		matDebug.cull_mode = BaseMaterial3D.CULL_DISABLED
		matDebug.vertex_color_use_as_albedo = true
	var resMesh: NavigationMesh = nodRegion.navigation_mesh
	var pckVerts: PackedVector3Array = resMesh.get_vertices()
	if resMesh.get_polygon_count() == 0:
		return
	var objFill: SurfaceTool = SurfaceTool.new()
	objFill.begin(Mesh.PRIMITIVE_TRIANGLES)
	objFill.set_color(Color(0.1, 0.9, 0.7, 0.08))
	var objLines: SurfaceTool = SurfaceTool.new()
	objLines.begin(Mesh.PRIMITIVE_LINES)
	objLines.set_color(Color(0.2, 1.0, 0.8, 0.8))
	var vc3Up: Vector3 = Vector3.UP * 0.06
	for intPoly: int in range(resMesh.get_polygon_count()):
		var pckPoly: PackedInt32Array = resMesh.get_polygon(intPoly)
		for intI: int in range(pckPoly.size()):
			objLines.add_vertex(pckVerts[pckPoly[intI]] + vc3Up)
			objLines.add_vertex(pckVerts[pckPoly[(intI + 1) % pckPoly.size()]] + vc3Up)
			if intI >= 2:
				objFill.add_vertex(pckVerts[pckPoly[0]] + vc3Up)
				objFill.add_vertex(pckVerts[pckPoly[intI - 1]] + vc3Up)
				objFill.add_vertex(pckVerts[pckPoly[intI]] + vc3Up)
	var mshOut: ArrayMesh = objFill.commit()
	objLines.commit(mshOut)
	mshOut.surface_set_material(0, matDebug)
	mshOut.surface_set_material(1, matDebug)
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.mesh = mshOut
	nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodRegion.add_child(nodMesh)
