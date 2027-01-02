class_name GuardTorch
extends Node3D
## The torch on a guard's chest: a child of the CorpGuard, made the first time it gets dark (Blackout). It shines where the guard looks; whoever stands in its light is seen from as
## far as ever (TowerLights.is_torchlit). Walls, doors and what stands about stop it: the light by a shadow that only the floor and its doors throw, which is a few draw calls and no more,
## the beam in the air by ending there. People throw none. Only the nearest few really light things up (bolBright); all show their beam.

const FLT_EVERY: float = 0.12
const COL_LIGHT: Color = Color(1.0, 0.95, 0.82)
const FLT_BRIGHT: float = 7.0
## It hangs this far up, as a share of how tall they are now, and before them, metres.
const FLT_UP: float = 0.72
const FLT_AHEAD: float = 0.3
## The beam in the air fades out this far off, metres.
const FLT_BEAM: float = 3.5
## The beam is this much as wide as the light, and looked along at its edge this many times.
const FLT_SLIM: float = 0.6
const INT_EDGES: int = 4
## The lens stays this far from a wall the guard stands against, metres, or it would shine from behind it.
const FLT_OFF_WALL: float = 0.1

var nodGuard: CorpGuard
var nodLights: TowerLights
var resDark: DarkSettings = DarkSettings.shared()
var bolOn: bool = false
var bolBright: bool = false
## Seconds until it does what it was told.
var fltSwitch: float = 0.0
var fltWait: float = 0.0
## How far it gets now, metres.
var fltFree: float = 1.0
var nodLight: SpotLight3D
var nodLens: MeshInstance3D
var nodBeam: MeshInstance3D
static var mshBeam: ArrayMesh
static var mshLens: SphereMesh


func setup(nodNewGuard: CorpGuard, nodNewLights: TowerLights) -> void:
	name = "Torch"
	nodGuard = nodNewGuard
	nodLights = nodNewLights
	if mshLens == null:
		mshLens = SphereMesh.new()
		mshLens.radius = 0.035
		mshLens.height = 0.07
		mshLens.radial_segments = 8
		mshLens.rings = 4
		mshLens.material = Tower._glow(COL_LIGHT, 5.0)
		mshBeam = _beam(resDark.fltTorchHalf * FLT_SLIM)
	nodLens = MeshInstance3D.new()
	nodLens.mesh = mshLens
	nodLens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodLens)
	nodBeam = MeshInstance3D.new()
	nodBeam.mesh = mshBeam
	nodBeam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodBeam)
	nodLight = SpotLight3D.new()
	nodLight.spot_range = resDark.fltTorchFar
	nodLight.spot_angle = resDark.fltTorchHalf
	nodLight.spot_attenuation = 0.7
	nodLight.spot_angle_attenuation = 0.6
	nodLight.light_color = COL_LIGHT
	nodLight.light_energy = FLT_BRIGHT
	nodLight.light_specular = 0.3
	nodLight.shadow_enabled = true
	nodLight.shadow_caster_mask = Tower.ARR_RENDER_LAYERS[nodGuard.intLevel % 2] | TowerDoors.INT_TORCH_LAYER
	nodLight.light_cull_mask = 1 | RifleModel.INT_RENDER_LAYER | Tower.ARR_RENDER_LAYERS[nodGuard.intLevel % 2]
	add_child(nodLight)
	nodLights.arrTorches.append(self)
	nodGuard.nodBody.downed.connect(func(_objHit: ShotHit) -> void: _set_on(false))
	hide()


func _exit_tree() -> void:
	if is_instance_valid(nodLights):
		nodLights.arrTorches.erase(self)


## In a moment, each in their own time.
func want(bolWants: bool) -> void:
	if bolWants == bolOn:
		fltSwitch = 0.0
	elif fltSwitch <= 0.0:
		fltSwitch = nodLights.objRandom.randf_range(resDark.vc2TorchAfter.x, resDark.vc2TorchAfter.y)


func _set_on(bolNow: bool) -> void:
	bolOn = bolNow and not nodGuard.nodBody.bolDown
	visible = bolOn


func _physics_process(fltDelta: float) -> void:
	if fltSwitch > 0.0:
		fltSwitch -= fltDelta
		if fltSwitch <= 0.0:
			_set_on(not bolOn)
	if not bolOn:
		return
	fltWait -= fltDelta
	if fltWait > 0.0 and not bolBright: # Those that are near do it all the time, or you would see the beam get through while they turn.
		return
	fltWait = FLT_EVERY
	_hang()
	rotation.x = -0.06 if nodGuard.nodFoe == null or not nodGuard.bolSees else clampf(asin(clampf(global_position.direction_to(nodGuard.nodFoe.chest()).y, -1.0, 1.0)), -0.7, 0.7)
	nodLight.visible = bolBright
	fltFree = _free(global_position, -global_basis.z, resDark.fltTorchFar)
	nodLight.spot_range = minf(fltFree + 2.5, resDark.fltTorchFar) # What is further can't be lit: fewer things to draw.
	var fltBeam: float = minf(fltFree, FLT_BEAM)
	var vc3Edge: Vector3 = (-global_basis.z).rotated(global_basis.x, deg_to_rad(resDark.fltTorchHalf * FLT_SLIM))
	for intI: int in range(INT_EDGES):
		fltBeam = _free(global_position, vc3Edge.rotated(global_basis.z, TAU * float(intI) / float(INT_EDGES)), fltBeam)
	nodBeam.scale = Vector3.ONE * maxf(fltBeam / FLT_BEAM, 0.01)


## On the guard's chest, but on this side of a wall right in front of them.
func _hang() -> void:
	var vc3Chest: Vector3 = Vector3(0.0, nodGuard.nodBody.fltHigh * FLT_UP, 0.0)
	var vc3Lens: Vector3 = vc3Chest + Vector3(-0.13, 0.0, -FLT_AHEAD)
	var vc3From: Vector3 = nodGuard.to_global(vc3Chest)
	var vc3Way: Vector3 = nodGuard.to_global(vc3Lens) - vc3From
	var fltOut: float = vc3Way.length()
	var fltRoom: float = _free(vc3From, vc3Way / fltOut, fltOut + FLT_OFF_WALL) - FLT_OFF_WALL
	position = vc3Chest.lerp(vc3Lens, clampf(fltRoom / fltOut, 0.0, 1.0))


## How far it is from there to the first thing in the way, but no more than fltMost, metres.
func _free(vc3From: Vector3, vc3Way: Vector3, fltMost: float) -> float:
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3From + vc3Way * fltMost, 1))
	return fltMost if dicHit.is_empty() else vc3From.distance_to(dicHit["position"] as Vector3)


## Whether it lights that spot: in its beam, and nothing in between.
func shines_on(vc3At: Vector3) -> bool:
	if not bolOn or not nodGuard.is_visible_in_tree():
		return false
	var vc3Off: Vector3 = vc3At - global_position
	if vc3Off.length() > resDark.fltTorchFar or (-global_basis.z).angle_to(vc3Off) > deg_to_rad(resDark.fltTorchHalf):
		return false
	return nodGuard.nodFight.is_clear(nodGuard.nodBody.eye(), vc3At) # From the eyes, so that what they see past a corner is lit too.


## Light in dusty air: a cone that is brightest at the lens.
static func _beam(fltHalf: float) -> ArrayMesh:
	var stlBeam: SurfaceTool = SurfaceTool.new()
	stlBeam.begin(Mesh.PRIMITIVE_TRIANGLES)
	const INT_ROUND: int = 14
	var fltWide: float = tan(deg_to_rad(fltHalf)) * FLT_BEAM
	for intI: int in range(INT_ROUND):
		for intCorner: int in range(3):
			var fltTurn: float = TAU * float(intI + int(intCorner == 2)) / float(INT_ROUND)
			stlBeam.set_color(Color(COL_LIGHT, 0.16) if intCorner == 0 else Color(COL_LIGHT, 0.0))
			stlBeam.add_vertex(Vector3.ZERO if intCorner == 0 else Vector3(cos(fltTurn) * fltWide, sin(fltTurn) * fltWide, -FLT_BEAM))
	var matBeam: StandardMaterial3D = StandardMaterial3D.new()
	matBeam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matBeam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matBeam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	matBeam.cull_mode = BaseMaterial3D.CULL_DISABLED
	matBeam.vertex_color_use_as_albedo = true
	stlBeam.set_material(matBeam)
	return stlBeam.commit()
