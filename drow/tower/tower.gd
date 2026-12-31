class_name Tower
extends Node3D
## The top floors of a skyscraper, from TowerPlan, standing on a real one of the city's (DrowStreamer finds it and takes that much off its top):
## what you see, what is solid, the lamps, the lift, and a walkable map for bots (added to NavTiles as a place of its own).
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

var objPlan: TowerPlan
var nodNav: NavTiles
var nodCamera: Node3D
var nodRegion: NavigationRegion3D
var nodLift: TowerLift
var arrLamps: Array[Node3D] = []
var arrLooks: Array[Material] = []
var bolNavReady: bool = false
var fltWait: float = 0.0


func setup(objNewPlan: TowerPlan, nodNewNav: NavTiles, nodNewCamera: Node3D) -> void:
	objPlan = objNewPlan
	nodNav = nodNewNav
	nodCamera = nodNewCamera
	_make_looks()
	var nodSolid: StaticBody3D = _body(1)
	var nodGlass: StaticBody3D = _body(INT_GLASS_LAYER)
	var pckFaces: PackedVector3Array = PackedVector3Array()
	for intLevel: int in range(objPlan.arrLevels.size()):
		var objLevel: TowerPlan.Level = objPlan.arrLevels[intLevel]
		_draw_level(objLevel, ARR_RENDER_LAYERS[intLevel % 2])
		_hang_lamps(objLevel, ARR_RENDER_LAYERS[intLevel % 2])
		for objPart: TowerPlan.Part in objLevel.arrParts:
			if not objPart.bolSolid:
				continue
			var bolGlass: bool = objPart.intLook == TowerPlan.Look.GLASS or objPart.intLook == TowerPlan.INT_UNSEEN_GLASS
			_add_shape(nodGlass if bolGlass else nodSolid, objPart)
			_add_faces(pckFaces, objPart)
	# Where the lift only passes, its shaft is not to be walked in. At its two ends it is, to get out of it again; is_in_lift() keeps others out there.
	for intLevel: int in range(1, objPlan.intFloors):
		const FLT_WIDE: float = TowerPlan.FLT_LIFT_HALF * 2.0 + 0.3
		# In layers, or the map would have a floor inside the box.
		for intI: int in range(5):
			var objFull: TowerPlan.Part = TowerPlan.Part.new()
			objFull.vc3Size = Vector3(FLT_WIDE, 0.5, FLT_WIDE)
			objFull.vc3At = Vector3(0.0, objPlan.height_of(intLevel) + 0.25 + float(intI) * 0.5, TowerPlan.FLT_LIFT_Z)
			_add_faces(pckFaces, objFull)
	nodLift = TowerLift.new()
	nodLift.name = "Lift"
	add_child(nodLift)
	nodLift.setup(self)
	_bake(pckFaces)


func _exit_tree() -> void:
	if nodNav != null and nodRegion != null:
		nodNav.drop_place(nodRegion)


func shift(vc3Offset: Vector3) -> void:
	position -= vc3Offset


# ---------------------------------------------------------------- asking

## Which floor a spot in the world is on: 0 the roof, objPlan.intFloors the lowest; -1 outside.
func level_of(vc3At: Vector3) -> int:
	var vc3Here: Vector3 = to_local(vc3At)
	if absf(vc3Here.x) > TowerPlan.FLT_LONG * 0.5 + 0.5 or absf(vc3Here.z) > TowerPlan.FLT_DEEP * 0.5 + 0.5 or vc3Here.y < TowerPlan.FLT_FOOT - 1.0:
		return -1
	return clampi(ceili((objPlan.top() - vc3Here.y - 1.0) / TowerPlan.FLT_STOREY), 0, objPlan.intFloors)


func name_of(intLevel: int) -> String:
	return objPlan.arrLevels[intLevel].strName


func stairs_top(intLevel: int) -> Vector3:
	return to_global(objPlan.stairs_top(intLevel))


func stairs_foot(intLevel: int) -> Vector3:
	return to_global(objPlan.stairs_foot(intLevel))


## Where you stand to switch a floor's cameras off, or Vector3.INF if it has none.
func switch_at(intLevel: int) -> Vector3:
	var vc3At: Vector3 = objPlan.arrLevels[intLevel].vc3Switch
	return to_global(vc3At) if vc3At != Vector3.INF else Vector3.INF


func goal() -> Vector3:
	return to_global(objPlan.vc3Goal)


## Where the gunship lands: on the roof's surface, -z the way its nose should point.
func pad() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(TowerPlan.VC2_PAD.x, objPlan.top(), TowerPlan.VC2_PAD.y))


## In the lift or its doorway, on any floor: nowhere to stand about or hide.
func is_in_lift(vc3At: Vector3) -> bool:
	var vc3Here: Vector3 = to_local(vc3At)
	return absf(vc3Here.x) < TowerPlan.FLT_LIFT_HALF + 0.2 and absf(vc3Here.z - TowerPlan.FLT_LIFT_Z) < TowerPlan.FLT_LIFT_HALF + 0.3


## A random spot on a floor that can be walked to from the stairs, or Vector3.INF if none came up. Not until bolNavReady.
func random_spot(intLevel: int) -> Vector3:
	var vc3Want: Vector3 = to_global(Vector3(randf_range(-1.0, 1.0) * (TowerPlan.FLT_LONG * 0.5 - 1.5), objPlan.height_of(intLevel), randf_range(-1.0, 1.0) * (TowerPlan.FLT_DEEP * 0.5 - 1.5)))
	var vc3On: Vector3 = nodNav.nearest(vc3Want)
	if absf(vc3On.y - vc3Want.y) > 0.5 or level_of(vc3On) != intLevel or is_in_lift(vc3On):
		return Vector3.INF
	var vc3Door: Vector3 = stairs_foot(intLevel - 1) if intLevel > 0 else stairs_top(0)
	return vc3On if nodNav.walk(vc3Door, vc3On, 90.0) < INF else Vector3.INF


func _process(fltDelta: float) -> void:
	if not bolNavReady and nodRegion != null and _is_on_map():
		bolNavReady = true
		nav_ready.emit()
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = 0.2
	var intHere: int = level_of(nodCamera.global_position)
	for intLevel: int in range(arrLamps.size()):
		arrLamps[intLevel].visible = intHere < 0 or absi(intLevel - intHere) <= INT_LIT


## Godot takes a baked floor into its map in the background, some frames later. Asks for this tower's own: one just taken down may still be on it.
func _is_on_map() -> bool:
	return NavigationServer3D.map_get_closest_point_owner(get_world_3d().navigation_map, pad().origin) == nodRegion.get_rid()


# ---------------------------------------------------------------- making

func _body(intLayer: int) -> StaticBody3D:
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.collision_layer = intLayer
	nodBody.collision_mask = 0
	add_child(nodBody)
	return nodBody


static func _place_of(objPart: TowerPlan.Part) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, objPart.fltLean), objPart.vc3At)


func _add_shape(nodBody: StaticBody3D, objPart: TowerPlan.Part) -> void:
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


## All of a floor in one mesh: a surface for all the looks that are on the city's texture sheet (SheetParts), and one for each of the others.
func _draw_level(objLevel: TowerPlan.Level, intLayer: int) -> void:
	var mshAll: ArrayMesh = ArrayMesh.new()
	var objSheet: SheetParts.Builder = SheetParts.Builder.new()
	for intLook: int in range(arrLooks.size()):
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
			objSheet.add(pckVerts, (arrLooks[intLook] as StandardMaterial3D).albedo_color, intArea)
			continue
		var arrSurface: Array = []
		arrSurface.resize(Mesh.ARRAY_MAX)
		arrSurface[Mesh.ARRAY_VERTEX] = pckVerts
		arrSurface[Mesh.ARRAY_NORMAL] = pckNormals
		mshAll.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrSurface)
		mshAll.surface_set_material(mshAll.get_surface_count() - 1, arrLooks[intLook])
	objSheet.put(mshAll)
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.name = objLevel.strName
	nodMesh.mesh = mshAll
	nodMesh.layers = intLayer
	add_child(nodMesh)


func _hang_lamps(objLevel: TowerPlan.Level, intLayer: int) -> void:
	var nodAll: Node3D = Node3D.new()
	add_child(nodAll)
	arrLamps.append(nodAll)
	for vc3At: Vector3 in objLevel.arrLamps:
		var nodLamp: OmniLight3D = OmniLight3D.new()
		nodLamp.position = vc3At
		nodLamp.light_color = objLevel.colLamp
		nodLamp.light_energy = 4.0
		nodLamp.omni_attenuation = 0.8
		nodLamp.omni_range = FLT_LAMP_REACH
		nodLamp.light_specular = 0.3
		nodLamp.light_cull_mask = 1 | RifleModel.INT_RENDER_LAYER | intLayer
		nodAll.add_child(nodLamp)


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


func _bake(pckFaces: PackedVector3Array) -> void:
	var resSource: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	resSource.add_faces(pckFaces, Transform3D.IDENTITY)
	var resMesh: NavigationMesh = NavigationMesh.new()
	resMesh.cell_size = NavTiles.FLT_CELL
	resMesh.cell_height = NavTiles.FLT_CELL_HIGH
	resMesh.agent_radius = NavTiles.FLT_RADIUS
	resMesh.agent_height = NavTiles.FLT_HEIGHT
	resMesh.agent_max_climb = NavTiles.FLT_CLIMB
	resMesh.agent_max_slope = NavTiles.FLT_SLOPE
	resMesh.region_min_size = 8.0
	NavigationServer3D.bake_from_source_geometry_data_async(resMesh, resSource, _on_baked.bind(resMesh))


func _on_baked(resMesh: NavigationMesh) -> void:
	if not is_inside_tree():
		return
	nodRegion = NavigationRegion3D.new()
	nodRegion.navigation_mesh = resMesh
	add_child(nodRegion)
	var vc3Half: Vector3 = Vector3(TowerPlan.FLT_LONG * 0.5 + 0.5, 0.0, TowerPlan.FLT_DEEP * 0.5 + 0.5)
	nodNav.add_place(nodRegion, AABB(Vector3(-vc3Half.x, TowerPlan.FLT_FOOT - 1.0, -vc3Half.z), Vector3(vc3Half.x * 2.0, objPlan.top() - TowerPlan.FLT_FOOT + 9.0, vc3Half.z * 2.0)))
