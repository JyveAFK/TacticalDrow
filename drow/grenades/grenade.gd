class_name Grenade
extends WebGasCanister
## One grenade, thrown: it flies, bounces and rolls by itself, and Grenades does the rest once its time has come. The canister of addons/web_gas, with its
## trail for smoke and tear gas, but told which cloud to fill.

const FLT_RADIUS: float = 0.045
## A gas grenade that has touched nothing by now lets go in the air, seconds.
const FLT_LATEST: float = 5.0

var enmKind: Grenades.Kind = Grenades.Kind.EXPLOSIVE
var nodGrenades: Grenades
var nodCloud: GasCloud
var fltAge: float = 0.0
var fltFuse: float = 1.0
## Fired from a launcher: an explosive one goes off at the first thing it touches, people too. Its damage and reach, as a share of a thrown one's.
var bolFired: bool = false
var fltPower: float = 1.0
var _vc3Was: Vector3 = Vector3.INF
var nodClink: AudioStreamPlayer3D


func make(enmNewKind: Grenades.Kind, nodNewGrenades: Grenades, nodNewCloud: GasCloud) -> void:
	enmKind = enmNewKind
	nodGrenades = nodNewGrenades
	nodCloud = nodNewCloud
	_nodField = nodCloud
	fltTrailSize = 0.28
	fltTrailSpacing = 0.3 if nodCloud != null else INF
	fltTrailSeconds = 1.3
	fltRemoveSeconds = 25.0
	collision_layer = 0
	collision_mask = Grenades.INT_MASK
	mass = 0.4
	angular_damp = 2.0
	var resTouch: PhysicsMaterial = PhysicsMaterial.new()
	resTouch.bounce = 0.32
	resTouch.friction = 0.8
	physics_material_override = resTouch
	var shpBall: SphereShape3D = SphereShape3D.new()
	shpBall.radius = FLT_RADIUS
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpBall
	add_child(nodShape)
	add_child(look_of(enmKind))
	nodClink = AudioStreamPlayer3D.new()
	nodClink.stream = load("res://drow/sound/bounce.wav") as AudioStream
	nodClink.bus = &"Effects"
	nodClink.unit_size = 5.0
	add_child(nodClink)


func _ready() -> void:
	super()
	body_entered.connect(func(_nodOn: Node) -> void:
		if linear_velocity.length() > 0.8:
			nodClink.pitch_scale = randf_range(0.9, 1.1)
			nodClink.play())


## Its time has come. Not as the canister's: each kind has its own.
func _physics_process(fltDelta: float) -> void:
	fltAge += fltDelta
	if bolReleased:
		return
	if _bolTouched:
		linear_damp = 1.4
		_fltSinceTouch += fltDelta
	if nodCloud == null:
		if fltAge >= fltFuse or (bolFired and (_bolTouched or _is_in_somebody())):
			bolReleased = true
			nodGrenades.go_off(self)
	elif _fltSinceTouch >= fltFuse or fltAge > FLT_LATEST:
		bolReleased = nodGrenades.let_out(self)


## It went into somebody since the last tick: thrown ones go past people, and so do all gas grenades.
func _is_in_somebody() -> bool:
	var vc3From: Vector3 = _vc3Was
	_vc3Was = global_position
	if vc3From == Vector3.INF or vc3From.is_equal_approx(_vc3Was):
		return false
	var dicHit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, _vc3Was, Combat.INT_LAYER))
	if dicHit.is_empty():
		return false
	global_position = dicHit["position"] as Vector3
	return true


func shift(vc3Offset: Vector3) -> void:
	position -= vc3Offset
	_vc3Was -= vc3Offset
	_vc3LastPuff -= vc3Offset
	for intI: int in range(_vc3PuffArray.size()):
		_vc3PuffArray[intI] -= vc3Offset


## The placeholder: a dark can or ball with a band in the colour of its kind. intLayers: the render layers it is on.
static func look_of(enmWhich: Grenades.Kind, intLayers: int = 1) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	var matDark: StandardMaterial3D = StandardMaterial3D.new()
	matDark.albedo_color = Color(0.12, 0.13, 0.13)
	matDark.metallic = 0.4
	matDark.roughness = 0.5
	var matBand: StandardMaterial3D = StandardMaterial3D.new()
	matBand.albedo_color = Grenades.ARR_COLOURS[enmWhich]
	matBand.emission_enabled = true
	matBand.emission = Grenades.ARR_COLOURS[enmWhich]
	var fltLong: float = 0.085 if enmWhich == Grenades.Kind.EXPLOSIVE else 0.13
	for vc3Part: Vector3 in [Vector3(0.033, fltLong, 0.0), Vector3(0.0345, 0.014, 0.0), Vector3(0.012, 0.03, fltLong * 0.5 + 0.012)] as Array[Vector3]: # Radius, length, how high.
		var mshPart: CylinderMesh = CylinderMesh.new()
		mshPart.top_radius = vc3Part.x
		mshPart.bottom_radius = vc3Part.x
		mshPart.height = vc3Part.y
		mshPart.radial_segments = 12
		mshPart.rings = 0
		mshPart.material = matBand if is_equal_approx(vc3Part.y, 0.014) else matDark
		var nodPart: MeshInstance3D = MeshInstance3D.new()
		nodPart.mesh = mshPart
		nodPart.position.y = vc3Part.z
		nodPart.layers = intLayers
		nodPart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodOut.add_child(nodPart)
	return nodOut
