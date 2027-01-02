class_name SnareField
extends MultiMeshInstance3D
## A patch of floor that holds the feet of the other side: sticky foam, or the snare spell's thorns. It goes only where there is floor with no wall in between, and
## holds whoever stands where you see it. Made at the start and used again (Spells). How big, how long and how much: MagicSettings.

const INT_SPOTS: int = 70
## So many bubbles or thorns at each spot.
const INT_EACH: int = 3
## The golden angle: spots laid out by it are evenly spread.
const FLT_TURN: float = 2.399963
## Spots are looked for from this high over the middle, and the floor may be this far under that, metres.
const FLT_OVER: float = 1.0
const FLT_DEEP: float = 2.0
## Standing this near to a spot, and no more than so far over or under it, somebody is held, metres.
const FLT_HOLDS: float = 0.75
const FLT_HIGH: float = 1.3
const FLT_EVERY: float = 0.1
## They are held until this long after they are out of it, seconds.
const FLT_STICKS: float = 0.4
## How long it takes to come up at one spot and to be gone again, seconds, and how fast it spreads, metres a second.
const FLT_COMES: float = 0.35
const FLT_GOES: float = 1.2
const FLT_SPREADS: float = 9.0
const INT_MASK: int = 1 | 4 | Tower.INT_GLASS_LAYER

static var mshFoam: SphereMesh
static var mshThorn: CylinderMesh

var nodFight: Fight
var enmBy: HitBody.Party = HitBody.Party.TEAM
var fltAge: float = 0.0
var fltLasts: float = 0.0
var fltShare: float = 0.0
var fltWait: float = 0.0
var pckSpots: PackedVector3Array = PackedVector3Array()
var arrLooks: Array[Transform3D] = []


func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	visible = false
	if mshFoam != null:
		return
	mshFoam = SphereMesh.new()
	mshFoam.radius = 0.5
	mshFoam.height = 1.0
	mshFoam.radial_segments = 12
	mshFoam.rings = 6
	var matFoam: StandardMaterial3D = StandardMaterial3D.new()
	matFoam.albedo_color = Color(0.85, 0.72, 0.38)
	matFoam.roughness = 0.35
	matFoam.emission_enabled = true # So that it is to be seen in the dark too.
	matFoam.emission = Color(0.5, 0.36, 0.1)
	matFoam.emission_energy_multiplier = 0.25
	mshFoam.material = matFoam
	mshThorn = CylinderMesh.new()
	mshThorn.top_radius = 0.0
	mshThorn.bottom_radius = 0.045
	mshThorn.height = 1.0
	mshThorn.radial_segments = 5
	mshThorn.rings = 0
	var matThorn: StandardMaterial3D = StandardMaterial3D.new()
	matThorn.albedo_color = Color(0.12, 0.04, 0.2)
	matThorn.roughness = 0.4
	matThorn.emission_enabled = true
	matThorn.emission = Color(0.6, 0.12, 0.9)
	matThorn.emission_energy_multiplier = 0.9
	mshThorn.material = matThorn


func is_idle() -> bool:
	return not visible


## vc3At: on the floor. In a physics tick, because it looks where the floor is.
func lay(vc3At: Vector3, fltReach: float, fltNewLasts: float, fltNewShare: float, enmNewBy: HitBody.Party, bolFoam: bool) -> void:
	global_transform = Transform3D(Basis.IDENTITY, vc3At)
	enmBy = enmNewBy
	fltLasts = fltNewLasts
	fltShare = fltNewShare
	fltAge = 0.0
	fltWait = 0.0
	pckSpots.clear()
	arrLooks.clear()
	for intI: int in range(INT_SPOTS):
		var vc2Off: Vector2 = Vector2.from_angle(float(intI) * FLT_TURN) * fltReach * sqrt((float(intI) + 0.3) / float(INT_SPOTS))
		var vc3Spot: Vector3 = _floor_at(vc3At + Vector3(vc2Off.x, 0.0, vc2Off.y))
		if vc3Spot == Vector3.INF:
			continue
		pckSpots.append(vc3Spot - vc3At)
		for intJ: int in range(INT_EACH):
			arrLooks.append(_bubble(pckSpots[-1]) if bolFoam else _thorn(pckSpots[-1]))
	multimesh.instance_count = 0
	if bolFoam:
		multimesh.mesh = mshFoam
	else:
		multimesh.mesh = mshThorn
	multimesh.instance_count = arrLooks.size()
	custom_aabb = AABB(Vector3(-fltReach - 1.0, -FLT_DEEP, -fltReach - 1.0), Vector3(fltReach * 2.0 + 2.0, FLT_DEEP * 2.0, fltReach * 2.0 + 2.0))
	show()
	_grow()


## The floor at a spot, or INF if there is a wall before it or none.
func _floor_at(vc3Spot: Vector3) -> Vector3:
	var vc3Over: Vector3 = vc3Spot + Vector3.UP * FLT_OVER
	var phyHere: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not phyHere.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * FLT_OVER, vc3Over, INT_MASK)).is_empty():
		return Vector3.INF
	var dicFloor: Dictionary = phyHere.intersect_ray(PhysicsRayQueryParameters3D.create(vc3Over, vc3Over + Vector3.DOWN * FLT_DEEP, INT_MASK))
	return dicFloor["position"] as Vector3 if not dicFloor.is_empty() and (dicFloor["normal"] as Vector3).y > 0.7 else Vector3.INF


static func _aside(fltFar: float) -> Vector3:
	return Vector3(randf_range(-fltFar, fltFar), 0.0, randf_range(-fltFar, fltFar))


static func _bubble(vc3Spot: Vector3) -> Transform3D:
	var fltBig: float = randf_range(0.28, 0.62)
	return Transform3D(Basis.from_scale(Vector3(fltBig, fltBig * randf_range(0.4, 0.65), fltBig)), vc3Spot + _aside(0.3))


static func _thorn(vc3Spot: Vector3) -> Transform3D:
	var fltLong: float = randf_range(0.25, 0.75)
	var basLean: Basis = Basis.from_euler(Vector3(randf_range(-0.7, 0.7), randf() * TAU, randf_range(-0.7, 0.7))) * Basis.from_scale(Vector3(1.0, fltLong, 1.0))
	return Transform3D(basLean, vc3Spot + _aside(0.35) + basLean.y * 0.45)


func clear() -> void:
	hide()


## It goes before its time.
func wither() -> void:
	fltAge = maxf(fltAge, fltLasts - FLT_GOES)


func holds(vc3Feet: Vector3) -> bool:
	if not visible:
		return false
	var vc3In: Vector3 = vc3Feet - global_position
	for vc3Spot: Vector3 in pckSpots:
		if absf(vc3Spot.y - vc3In.y) < FLT_HIGH and Vector2(vc3Spot.x - vc3In.x, vc3Spot.z - vc3In.z).length_squared() < FLT_HOLDS * FLT_HOLDS:
			return true
	return false


func _physics_process(fltDelta: float) -> void:
	if not visible:
		return
	fltAge += fltDelta
	if fltAge > fltLasts:
		hide()
		return
	fltWait -= fltDelta
	if fltWait > 0.0 or nodFight == null:
		return
	fltWait = FLT_EVERY
	for nodBody: HitBody in nodFight.arrBodies:
		if nodBody.enmSide != enmBy and not nodBody.bolDown and not nodBody.bolAbsent and holds(nodBody.global_position):
			nodBody.objHinders.put(Hindrance.Kind.SNARE, fltShare, FLT_STICKS)


func _process(_fltDelta: float) -> void:
	if visible and (fltAge < FLT_COMES + 1.0 or fltAge > fltLasts - FLT_GOES - 0.1):
		_grow()


## Out from the middle as it comes, and all of it down as it goes.
func _grow() -> void:
	var fltLeft: float = clampf((fltLasts - fltAge) / FLT_GOES, 0.0, 1.0)
	for intI: int in range(arrLooks.size()):
		@warning_ignore("integer_division") # Which spot it is at.
		var vc3Spot: Vector3 = pckSpots[intI / INT_EACH]
		var fltBig: float = smoothstep(0.0, 1.0, (fltAge - vc3Spot.length() / FLT_SPREADS) / FLT_COMES) * fltLeft
		multimesh.set_instance_transform(intI, Transform3D(arrLooks[intI].basis * maxf(fltBig, 0.001), vc3Spot.lerp(arrLooks[intI].origin, fltBig)))
