class_name Tower
extends Node3D
## The top floors of a skyscraper, from TowerPlan, standing on a real one of the city's (DrowStreamer finds it and takes that much off its top):
## what you see, what is solid, the lamps, the lift, and a walkable map for bots (added to NavTiles as a place of its own). All at once, but for the raid
## (DungeonPlan): that goes on down inside the skyscraper, and TowerFloors makes its floors as you get near them.
##
## Turned the way the building stands. Ask it for heights and spots in the world; the floors are numbered as in TowerPlan, 0 is the roof.

signal nav_ready

## Windows and glass walls: people stop at them, bullets and looks don't.
const INT_GLASS_LAYER: int = 1 << 7
## The floors' own render layers, taken in turn, so that a floor's lamps don't light the next one through the slab.
const ARR_RENDER_LAYERS: Array[int] = [1 << 10, 1 << 11]
const FLT_LAMP_REACH: float = 10.0
## Lamps are lit this many floors away from the camera.
const INT_LIT: int = 1
## In a wide building, the lamps of the floors next to yours are lit only this near: all you see of those floors is what the stairs show.
const FLT_LIT_NEAR: float = 16.0
## The corridors' lamps.
const FLT_DIM_REACH: float = 7.0
const FLT_DIM: float = 2.2
## The navigation layer of the ways through locked doors: on the map, but only those who ask for it get them.
const INT_LOCKED_WAY: int = 2

var objPlan: TowerPlan
var nodNav: NavTiles
var nodCamera: Node3D
var nodRegion: NavigationRegion3D
## The lift that takes you out, and those part of the way down, by the floor they start from.
var nodLift: TowerLift
var dicLifts: Dictionary[int, TowerLift] = {}
var nodDoors: TowerDoors
var dicLamps: Dictionary[int, Node3D] = {}
var arrLooks: Array[Material] = []
## The wide building's maps, one for each floor, and how many are done.
var arrMaps: Array[NavigationMesh] = []
var intMapped: int = 0
var arrFloorMaps: Array[NavigationRegion3D] = []
## The raid's floors, or null.
var nodFloors: TowerFloors
var bolNavReady: bool = false
var fltWait: float = 0.0


func setup(objNewPlan: TowerPlan, nodNewNav: NavTiles, nodNewCamera: Node3D) -> void:
	objPlan = objNewPlan
	nodNav = nodNewNav
	nodCamera = nodNewCamera
	_make_looks()
	nodDoors = TowerDoors.new()
	add_child(nodDoors)
	nodDoors.setup(objPlan, ARR_RENDER_LAYERS)
	nodLift = _make_lift(_on_floor(objPlan.shaft_of(objPlan.intFloors), objPlan.intFloors), _on_floor(objPlan.shaft_of(0), 0), 0)
	var objWide: WidePlan = objPlan as WidePlan
	if objWide != null:
		for intLevel: int in range(objPlan.intFloors):
			if objWide.arrLinks[intLevel].enmWay == TowerPlan.Way.LIFT:
				dicLifts[intLevel] = _make_lift(_on_floor(objWide.cabin_of(intLevel, false), intLevel), _on_floor(objWide.cabin_of(intLevel, true), intLevel + 1), intLevel + 1)
				dicLifts[intLevel].unlock()
	if objPlan is DungeonPlan:
		_put_place(_put_stairs(objWide))
		nodFloors = TowerFloors.new()
		add_child(nodFloors)
		nodFloors.setup(self)
		return
	var nodSolid: StaticBody3D = _body(1)
	var nodGlass: StaticBody3D = _body(INT_GLASS_LAYER)
	for intLevel: int in range(objPlan.arrLevels.size()):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		_draw_level(objLevel, ARR_RENDER_LAYERS[intLevel % 2])
		_hang_lamps(intLevel, self)
		hang_fans(intLevel, self)
		nodDoors.make_floor(intLevel)
		for objPart: TowerPlan.Part in objLevel.arrParts:
			if objPart.bolSolid:
				_add_shape(nodGlass if is_glass(objPart) else nodSolid, objPart)
	if objWide == null:
		var resMesh: NavigationMesh = new_map()
		NavigationServer3D.bake_from_source_geometry_data_async(resMesh, solid_of(objPlan), _on_baked.bind(resMesh))
		return
	for intLevel: int in range(objPlan.arrLevels.size()):
		var resFloor: NavigationMesh = WideMap.floor_map(objWide, intLevel)
		arrMaps.append(resFloor)
		NavigationServer3D.bake_from_source_geometry_data_async(resFloor, WideMap.floor_solid(objWide, intLevel), _on_floor_baked)


func _on_floor(vc2At: Vector2, intLevel: int) -> Vector3:
	return Vector3(vc2At.x, objPlan.height_of(intLevel), vc2At.y)


## intTo: the floor it goes to.
func _make_lift(vc3From: Vector3, vc3To: Vector3, intTo: int) -> TowerLift:
	var nodNew: TowerLift = TowerLift.new()
	nodNew.name = "Lift"
	add_child(nodNew, true)
	nodNew.setup(self, vc3From, vc3To)
	nodNew.cbReady = is_floor_ready.bind(intTo)
	return nodNew


func _exit_tree() -> void:
	if nodNav != null and nodRegion != null:
		nodNav.drop_place(nodRegion)


func shift(vc3Offset: Vector3) -> void:
	position -= vc3Offset


# ---------------------------------------------------------------- asking

## Which floor a spot in the world is on: 0 the roof, objPlan.intFloors the lowest; -1 outside.
func level_of(vc3At: Vector3) -> int:
	var vc3Here: Vector3 = to_local(vc3At)
	var intOn: int = objPlan.level_at(vc3Here.y)
	var vc2Size: Vector2 = objPlan.size_of(intOn)
	return intOn if absf(vc3Here.x) < vc2Size.x * 0.5 + 0.5 and absf(vc3Here.z) < vc2Size.y * 0.5 + 0.5 and vc3Here.y > objPlan.bottom() - 1.0 else -1


## Whether a floor is there, all of it: only the raid's come and go.
func is_floor_ready(intLevel: int) -> bool:
	return nodFloors == null or nodFloors.is_ready(intLevel)


## Opens a locked door, for good.
func unlock(intLevel: int, objDoor: TowerPlan.Door) -> void:
	objDoor.enmLock = TowerPlan.Lock.NONE
	if nodFloors != null:
		nodFloors.open_gate(intLevel, objDoor)


func name_of(intLevel: int) -> String:
	return objPlan.arrLevels[intLevel].strName


func stairs_top(intLevel: int) -> Vector3:
	return to_global(objPlan.stairs_top(intLevel))


func stairs_foot(intLevel: int) -> Vector3:
	return to_global(objPlan.stairs_foot(intLevel))


## The way down from a floor: where the stairs begin, or the inside of the lift.
func way_down(intLevel: int) -> Vector3:
	return dicLifts[intLevel].entrance() if dicLifts.has(intLevel) else stairs_top(intLevel)


func kind_down(intLevel: int) -> TowerPlan.Way:
	return objPlan.arrLevels[intLevel].enmDown


## As lifts count them: how many floors under the roof.
func storey_of(intLevel: int) -> int:
	return objPlan.storey_of(intLevel)


## Where you stand to switch a floor's cameras off, or Vector3.INF if it has none.
func switch_at(intLevel: int) -> Vector3:
	var vc3At: Vector3 = objPlan.arrLevels[intLevel].vc3Switch
	return to_global(vc3At) if vc3At != Vector3.INF else Vector3.INF


func goal() -> Vector3:
	return to_global(objPlan.vc3Goal)


## Where the gunship lands: on the roof's surface, -z the way its nose should point.
func pad() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(objPlan.vc2Pad.x, objPlan.top(), objPlan.vc2Pad.y))


## In a lift or its doorway, on any floor: nowhere to stand about or hide.
func is_in_lift(vc3At: Vector3) -> bool:
	var vc3Here: Vector3 = to_local(vc3At)
	var vc2Shaft: Vector2 = objPlan.shaft_of(objPlan.level_at(vc3Here.y))
	if absf(vc3Here.x - vc2Shaft.x) < TowerPlan.FLT_LIFT_HALF + 0.2 and absf(vc3Here.z - vc2Shaft.y) < TowerPlan.FLT_LIFT_HALF + 0.3:
		return true
	for intLevel: int in dicLifts:
		if dicLifts[intLevel].is_in(vc3At):
			return true
	return false


## A random spot on a floor that can be walked to from the stairs (once its locked doors are open), or Vector3.INF if none came up; within fltFar of vc3Round, if given. Not until bolNavReady.
func random_spot(intLevel: int, vc3Round: Vector3 = Vector3.INF, fltFar: float = 0.0) -> Vector3:
	var vc2Half: Vector2 = objPlan.size_of(intLevel) * 0.5 - Vector2(1.5, 1.5)
	var vc3Want: Vector3 = to_global(Vector3(randf_range(-1.0, 1.0) * vc2Half.x, objPlan.height_of(intLevel), randf_range(-1.0, 1.0) * vc2Half.y))
	if vc3Round != Vector3.INF:
		var vc3Off: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * fltFar
		vc3Want = Vector3(vc3Round.x + vc3Off.x, vc3Want.y, vc3Round.z + vc3Off.z)
	var vc3On: Vector3 = nodNav.nearest(vc3Want)
	if absf(vc3On.y - vc3Want.y) > 0.5 or level_of(vc3On) != intLevel or is_in_lift(vc3On):
		return Vector3.INF
	var vc3Door: Vector3 = stairs_foot(intLevel - 1) if intLevel > 0 else stairs_top(0)
	return vc3On if nodNav.walk(vc3Door, vc3On, (objPlan.fltLong + objPlan.fltDeep) * 1.5, 1 | INT_LOCKED_WAY) < INF else Vector3.INF


func _process(fltDelta: float) -> void:
	if not bolNavReady and nodRegion != null and _is_on_map():
		bolNavReady = true
		nav_ready.emit()
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = 0.2
	var intHere: int = level_of(nodCamera.global_position)
	nodDoors.intHere = maxi(intHere, 0)
	for intLevel: int in dicLamps:
		dicLamps[intLevel].visible = intHere < 0 or absi(intLevel - intHere) <= INT_LIT
		if objPlan is WidePlan:
			for nodLamp: OmniLight3D in dicLamps[intLevel].get_children():
				var vc3Off: Vector3 = nodLamp.global_position - nodCamera.global_position
				nodLamp.visible = intHere < 0 or intLevel == intHere or Vector2(vc3Off.x, vc3Off.z).length() < FLT_LIT_NEAR


## Godot takes a baked floor into its map in the background, some frames later. Asks for this tower's own: one just taken down may still be on it.
func _is_on_map() -> bool:
	if nodFloors != null:
		return nodFloors.is_ready(0) and nodFloors.is_ready(1)
	var ridMap: RID = get_world_3d().navigation_map
	if NavigationServer3D.map_get_closest_point_owner(ridMap, pad().origin) != nodRegion.get_rid():
		return false
	for intLevel: int in range(1, arrFloorMaps.size()):
		if NavigationServer3D.map_get_closest_point_owner(ridMap, stairs_foot(intLevel - 1)) != arrFloorMaps[intLevel].get_rid():
			return false
	return true


# ---------------------------------------------------------------- making

func _body(intLayer: int) -> StaticBody3D:
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.collision_layer = intLayer
	nodBody.collision_mask = 0
	add_child(nodBody)
	return nodBody


## People stop at it, bullets don't.
static func is_glass(objPart: TowerPlan.Part) -> bool:
	return objPart.intLook == TowerPlan.Look.GLASS or objPart.intLook == TowerPlan.INT_UNSEEN_GLASS


static func _place_of(objPart: TowerPlan.Part) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, objPart.fltLean), objPart.vc3At)


static func _add_shape(nodBody: StaticBody3D, objPart: TowerPlan.Part) -> void:
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = objPart.vc3Size
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpBox
	nodShape.transform = _place_of(objPart)
	nodBody.add_child(nodShape)


## A box's faces: the way out, then the two ways along it.
const ARR_FACES: Array[Array] = [
	[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
	[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
	[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]


static func _add_faces(pckTo: PackedVector3Array, objPart: TowerPlan.Part) -> void:
	var trnPart: Transform3D = _place_of(objPart)
	var vc3Half: Vector3 = objPart.vc3Size * 0.5
	for arrFace: Array in ARR_FACES:
		var vc3Out: Vector3 = (arrFace[0] as Vector3) * vc3Half
		var vc3U: Vector3 = (arrFace[1] as Vector3) * vc3Half
		var vc3V: Vector3 = (arrFace[2] as Vector3) * vc3Half
		# Clockwise from outside, as Godot has it.
		for vc3P: Vector3 in [vc3Out - vc3U - vc3V, vc3Out + vc3U - vc3V, vc3Out + vc3U + vc3V, vc3Out - vc3U - vc3V, vc3Out + vc3U + vc3V, vc3Out - vc3U + vc3V] as Array[Vector3]:
			pckTo.append(trnPart * vc3P)


func _draw_level(objLevel: TowerPlan.Level, intLayer: int) -> void:
	add_child(_show_mesh(objLevel, mesh_of(objLevel, arrLooks), intLayer))


static func _show_mesh(objLevel: TowerPlan.Level, mshAll: ArrayMesh, intLayer: int) -> MeshInstance3D:
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.name = objLevel.strName
	nodMesh.mesh = mshAll
	nodMesh.layers = intLayer
	return nodMesh


## All of a floor in one mesh: a surface for all the looks that are on the city's texture sheet (SheetParts), and one for each of the others.
static func mesh_of(objLevel: TowerPlan.Level, arrLooksOf: Array[Material]) -> ArrayMesh:
	var mshAll: ArrayMesh = ArrayMesh.new()
	var objSheet: SheetParts.Builder = SheetParts.Builder.new()
	for intLook: int in range(arrLooksOf.size()):
		var intArea: int = SheetParts.area(SheetParts.RES_LOOKS.dicTower.get(intLook, ""))
		var pckVerts: PackedVector3Array = PackedVector3Array()
		var pckNormals: PackedVector3Array = PackedVector3Array()
		for objPart: TowerPlan.Part in objLevel.arrParts:
			if objPart.intLook != intLook:
				continue
			_add_faces(pckVerts, objPart)
			var basPart: Basis = Basis(Vector3.RIGHT, objPart.fltLean)
			for arrFace: Array in ARR_FACES:
				for intI: int in range(6):
					pckNormals.append(basPart * (arrFace[0] as Vector3))
		if pckVerts.is_empty():
			continue
		if intArea >= 0:
			objSheet.add(pckVerts, (arrLooksOf[intLook] as StandardMaterial3D).albedo_color, intArea)
			continue
		var arrSurface: Array = []
		arrSurface.resize(Mesh.ARRAY_MAX)
		arrSurface[Mesh.ARRAY_VERTEX] = pckVerts
		arrSurface[Mesh.ARRAY_NORMAL] = pckNormals
		mshAll.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrSurface)
		mshAll.surface_set_material(mshAll.get_surface_count() - 1, arrLooksOf[intLook])
	objSheet.put(mshAll)
	return mshAll


func _hang_lamps(intLevel: int, nodIn: Node3D) -> void:
	var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
	var intLayer: int = ARR_RENDER_LAYERS[intLevel % 2]
	var nodAll: Node3D = Node3D.new()
	nodIn.add_child(nodAll)
	dicLamps[intLevel] = nodAll
	for vc3At: Vector3 in objLevel.arrLamps + objLevel.arrDim:
		var bolDim: bool = objLevel.arrDim.has(vc3At)
		var nodLamp: OmniLight3D = OmniLight3D.new()
		nodLamp.position = vc3At
		nodLamp.light_color = objLevel.colLamp
		nodLamp.light_energy = FLT_DIM if bolDim else 4.0
		nodLamp.omni_attenuation = 0.8
		nodLamp.omni_range = FLT_DIM_REACH if bolDim else FLT_LAMP_REACH
		nodLamp.light_specular = 0.3
		nodLamp.light_cull_mask = 1 | RifleModel.INT_RENDER_LAYER | intLayer
		nodAll.add_child(nodLamp)


func hang_fans(intLevel: int, nodIn: Node3D) -> void:
	for objFan: TowerPlan.Fan in objPlan.arrLevels[intLevel].arrFans:
		var nodFan: TowerFan = TowerFan.new()
		nodFan.setup(objFan, arrLooks, ARR_RENDER_LAYERS[intLevel % 2])
		nodIn.add_child(nodFan)


func _make_looks() -> void:
	arrLooks.resize(TowerPlan.Look.size())
	arrLooks[TowerPlan.Look.FLOOR] = _look(Color(0.2, 0.2, 0.24), 0.35, 0.1)
	arrLooks[TowerPlan.Look.WALL] = _look(Color(0.48, 0.49, 0.55), 0.8)
	arrLooks[TowerPlan.Look.DARK] = _look(Color(0.16, 0.16, 0.2), 0.55, 0.3)
	arrLooks[TowerPlan.Look.METAL] = _look(Color(0.27, 0.29, 0.33), 0.45, 0.6)
	arrLooks[TowerPlan.Look.WOOD] = _look(Color(0.24, 0.15, 0.1), 0.5)
	arrLooks[TowerPlan.Look.PLANT] = _look(Color(0.1, 0.26, 0.16), 0.9)
	arrLooks[TowerPlan.Look.CEILING] = _look(Color(0.42, 0.42, 0.47), 0.9)
	arrLooks[TowerPlan.Look.PAD] = _look(Color(0.26, 0.26, 0.29), 0.8)
	arrLooks[TowerPlan.Look.LAMP] = _glow(Color(0.85, 0.92, 1.0), 2.2)
	arrLooks[TowerPlan.Look.TRIM] = _glow(Color(0.1, 0.75, 1.0), 2.0)
	arrLooks[TowerPlan.Look.ALARM] = _glow(Color(1.0, 0.16, 0.1), 2.5)
	arrLooks[TowerPlan.Look.SCREEN] = _glow(Color(0.2, 0.65, 0.95), 1.0)
	var matGlass: StandardMaterial3D = _look(Color(0.3, 0.45, 0.6, 0.12), 0.05, 0.4)
	matGlass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matGlass.cull_mode = BaseMaterial3D.CULL_DISABLED
	arrLooks[TowerPlan.Look.GLASS] = matGlass
	arrLooks[TowerPlan.Look.WHITE] = _look(Color(0.72, 0.75, 0.78), 0.4)
	arrLooks[TowerPlan.Look.CLOTH] = _look(Color(0.27, 0.1, 0.34), 0.95)
	arrLooks[TowerPlan.Look.GOO] = _glow(Color(0.25, 1.0, 0.45), 1.6)


static func _look(colLook: Color, fltRough: float, fltMetal: float = 0.0) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = StandardMaterial3D.new()
	matOut.albedo_color = colLook
	matOut.roughness = fltRough
	matOut.metallic = fltMetal
	return matOut


static func _glow(colLook: Color, fltBright: float) -> StandardMaterial3D:
	var matOut: StandardMaterial3D = _look(colLook, 0.6)
	matOut.emission_enabled = true
	matOut.emission = colLook
	matOut.emission_energy_multiplier = fltBright
	return matOut


## All that is solid, for the walkable map.
static func solid_of(objPlanOf: TowerPlan) -> NavigationMeshSourceGeometryData3D:
	var pckFaces: PackedVector3Array = PackedVector3Array()
	for objLevel: TowerPlan.Level in objPlanOf.arrLevels:
		for objPart: TowerPlan.Part in objLevel.arrParts:
			if objPart.bolSolid:
				_add_faces(pckFaces, objPart)
	# Where the lift only passes, its shaft is not to be walked in. At its two ends it is, to get out of it again; is_in_lift() keeps others out there.
	for intLevel: int in range(1, objPlanOf.intFloors):
		const FLT_WIDE: float = TowerPlan.FLT_LIFT_HALF * 2.0 + 0.3
		fill_faces(pckFaces, Vector3(objPlanOf.vc2Lift.x, objPlanOf.height_of(intLevel), objPlanOf.vc2Lift.y), Vector3(FLT_WIDE, 0.0, FLT_WIDE))
	var resSource: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	resSource.add_faces(pckFaces, Transform3D.IDENTITY)
	return resSource


## A block nobody can walk in, from the middle of its foot. In layers, or the map would have a floor inside the box.
static func fill_faces(pckTo: PackedVector3Array, vc3Foot: Vector3, vc3Size: Vector3) -> void:
	for intI: int in range(5):
		var objFull: TowerPlan.Part = TowerPlan.Part.new()
		objFull.vc3Size = Vector3(vc3Size.x, 0.5, vc3Size.z)
		objFull.vc3At = vc3Foot + Vector3.UP * (0.25 + float(intI) * 0.5)
		_add_faces(pckTo, objFull)


static func new_map() -> NavigationMesh:
	var resMesh: NavigationMesh = NavigationMesh.new()
	resMesh.cell_size = NavTiles.FLT_CELL
	resMesh.cell_height = NavTiles.FLT_CELL_HIGH
	resMesh.agent_radius = NavTiles.FLT_RADIUS
	resMesh.agent_height = NavTiles.FLT_HEIGHT
	resMesh.agent_max_climb = NavTiles.FLT_CLIMB
	resMesh.agent_max_slope = NavTiles.FLT_SLOPE
	resMesh.region_min_size = 8.0
	return resMesh


## All floors first, so that they get into Godot's map together.
func _on_floor_baked() -> void:
	intMapped += 1
	if intMapped < arrMaps.size() or not is_inside_tree():
		return
	var objWide: WidePlan = objPlan as WidePlan
	for resFloor: NavigationMesh in arrMaps:
		WideMap.keep_biggest(resFloor)
		arrFloorMaps.append(_put_map(resFloor))
	_put_stairs(objWide)
	_put_place(arrFloorMaps[0])


## The stairs' own map, and what joins it to the floors'.
func _put_stairs(objWide: WidePlan) -> NavigationRegion3D:
	for pckJoin: PackedVector3Array in WideMap.joins(objWide):
		add_child(make_join(pckJoin))
	return _put_map(WideMap.stairs_map(objWide))


static func make_join(pckJoin: PackedVector3Array) -> NavigationLink3D:
	var nodJoin: NavigationLink3D = NavigationLink3D.new()
	nodJoin.start_position = pckJoin[0]
	nodJoin.end_position = pckJoin[1]
	return nodJoin


func _put_map(resMesh: NavigationMesh) -> NavigationRegion3D:
	var nodNew: NavigationRegion3D = NavigationRegion3D.new()
	nodNew.navigation_mesh = resMesh
	add_child(nodNew)
	return nodNew


func _on_baked(resMesh: NavigationMesh) -> void:
	if not is_inside_tree():
		return
	_put_place(_put_map(resMesh))


## Tells NavTiles that there is a map here. nodNew: the roof's, or that of everything, or of the raid's stairs: one that stays.
func _put_place(nodNew: NavigationRegion3D) -> void:
	nodRegion = nodNew
	var vc3Half: Vector3 = Vector3(objPlan.fltLong * 0.5 + 0.5, 0.0, objPlan.fltDeep * 0.5 + 0.5)
	nodNav.add_place(nodRegion, AABB(Vector3(-vc3Half.x, objPlan.bottom() - 1.0, -vc3Half.z), Vector3(vc3Half.x * 2.0, objPlan.top() - objPlan.bottom() + 9.0, vc3Half.z * 2.0)))
