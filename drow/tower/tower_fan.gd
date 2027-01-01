class_name TowerFan
extends StaticBody3D
## A big fan in a wall, blowing along +z. Nothing stays in the air right in front of it; smoke and tear gas let out further along its wind spread down the wind, hardly
## against it, and are over sooner (GasCloud). So throw from its side. Shooting it breaks it for good, which everybody hears; the button under it stops it quietly,
## and starts it again. WidePlan says where they hang (TowerPlan.Fan, which also keeps what you did to it).

const STR_GROUP: StringName = &"drow_fans"
const FLT_RADIUS: float = 0.95
## How far its wind reaches, and how wide it is there to either side: at the fan, and for each metre further; metres.
const FLT_REACH: float = 14.0
const FLT_HALF: float = 1.5
const FLT_WIDENS: float = 0.1
## Up and down.
const FLT_HIGH: float = 2.6
## The part that nothing stays in, and the longest it is.
const FLT_HOLE: float = 1.3
const FLT_HOLE_LONG: float = 6.0
## Radians a second, and how long it takes to start or stop, seconds.
const FLT_SPIN: float = 15.0
const FLT_RUNS_UP: float = 2.0
const FLT_HEALTH: float = 90.0
const FLT_BUTTON_UNDER: float = 1.3
const FLT_HEARD: float = 17.0

static var mshHousing: ArrayMesh
static var mshBlades: ArrayMesh

var objFan: TowerPlan.Fan
var arrLooks: Array[Material] = []
var intLayer: int = 1
var fltHealth: float = FLT_HEALTH
## 0 standing to 1 at full speed.
var fltSpeed: float = 0.0
var nodBlades: MeshInstance3D
var nodLight: MeshInstance3D
var nodButton: HoldButton
var nodStream: FanStream
var nodDust: CPUParticles3D
var nodHum: AudioStreamPlayer3D


func setup(objNewFan: TowerPlan.Fan, arrNewLooks: Array[Material], intNewLayer: int) -> void:
	objFan = objNewFan
	arrLooks = arrNewLooks
	intLayer = intNewLayer
	position = objFan.vc3At
	rotation.y = objFan.fltYaw


func _ready() -> void:
	add_to_group(STR_GROUP)
	collision_layer = Combat.INT_LAYER
	collision_mask = 0
	var shpBox: BoxShape3D = BoxShape3D.new()
	shpBox.size = Vector3(FLT_RADIUS * 2.2, FLT_RADIUS * 2.2, 0.3)
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpBox
	nodShape.position.z = 0.15
	add_child(nodShape)
	if mshHousing == null:
		_make_meshes()
	_show_mesh(mshHousing, arrLooks[TowerPlan.Look.METAL])
	nodBlades = _show_mesh(mshBlades, arrLooks[TowerPlan.Look.DARK])
	nodBlades.position.z = 0.14
	var mshLight: BoxMesh = BoxMesh.new()
	mshLight.size = Vector3(0.5, 0.05, 0.03)
	nodLight = _show_mesh(mshLight, null)
	nodLight.position = Vector3(0.0, FLT_RADIUS + 0.06, 0.315)
	nodButton = HoldButton.new()
	nodButton.position = Vector3(0.0, -FLT_BUTTON_UNDER, 0.02)
	nodButton.pressed.connect(_switch)
	add_child(nodButton)
	_make_stream()
	nodHum = AudioStreamPlayer3D.new()
	var resLoop: AudioStreamWAV = (load("res://drow/sound/rotor.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	resLoop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	resLoop.loop_end = floori(resLoop.get_length() * float(resLoop.mix_rate))
	nodHum.stream = resLoop
	nodHum.bus = &"Effects"
	nodHum.unit_size = 2.5
	nodHum.max_db = -14.0
	nodHum.max_distance = FLT_HEARD
	add_child(nodHum)
	fltSpeed = 1.0 if is_running() else 0.0
	if objFan.bolBroken:
		_droop()
	_show_state()


func _show_mesh(mshOne: Mesh, matLook: Material) -> MeshInstance3D:
	var nodOut: MeshInstance3D = MeshInstance3D.new()
	nodOut.mesh = mshOne
	nodOut.material_override = matLook
	nodOut.layers = intLayer
	add_child(nodOut)
	return nodOut


## The hole in the gas, and dust that shows you which way it blows.
func _make_stream() -> void:
	nodStream = FanStream.new()
	nodStream.fltRadius = FLT_HOLE
	nodStream.fltStrength = 0.0
	nodStream.bolPushClouds = false
	nodStream.fltLong = FLT_HOLE_LONG
	nodStream.position.z = 0.3
	add_child(nodStream)
	nodDust = CPUParticles3D.new()
	nodDust.amount = 16
	nodDust.lifetime = 1.3
	nodDust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	nodDust.emission_box_extents = Vector3(0.7, 0.7, 0.05)
	nodDust.position.z = 0.4
	nodDust.direction = Vector3.BACK
	nodDust.spread = 5.0
	nodDust.gravity = Vector3.ZERO
	nodDust.initial_velocity_min = 4.5
	nodDust.initial_velocity_max = 7.0
	var mshSpeck: BoxMesh = BoxMesh.new()
	mshSpeck.size = Vector3(0.008, 0.3, 0.008)
	var matSpeck: StandardMaterial3D = StandardMaterial3D.new()
	matSpeck.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matSpeck.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matSpeck.albedo_color = Color(0.8, 0.85, 0.95, 0.22)
	mshSpeck.material = matSpeck
	nodDust.mesh = mshSpeck
	nodDust.particle_flag_align_y = true
	nodDust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodDust.emitting = false
	add_child(nodDust)


# ---------------------------------------------------------------- its wind

func is_running() -> bool:
	return objFan.bolOn and not objFan.bolBroken


## Whether a spot is in its wind, with nothing in between.
func blows_on(vc3At: Vector3) -> bool:
	var vc3Here: Vector3 = to_local(vc3At)
	if vc3Here.z < 0.0 or vc3Here.z > FLT_REACH or absf(vc3Here.y) > FLT_HIGH or absf(vc3Here.x) > FLT_HALF + vc3Here.z * FLT_WIDENS:
		return false
	# Over what stands on the floor, at the height it blows at; from there down to the spot.
	var vc3Over: Vector3 = to_global(Vector3(vc3Here.x, maxf(vc3Here.y, 0.0), vc3Here.z))
	return _is_open(to_global(Vector3(0.0, 0.0, 0.35)), vc3Over) and (vc3Here.y > -0.1 or _is_open(vc3Over, vc3At + Vector3.UP * 0.1))


func _is_open(vc3From: Vector3, vc3To: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(vc3From, vc3To, 1 | Tower.INT_GLASS_LAYER)).is_empty()


## Which way a fan blows at a spot, one metre long, or zero where none does. nodAny: any node in the scene.
static func wind_at(nodAny: Node, vc3At: Vector3) -> Vector3:
	for nodOne: Node in nodAny.get_tree().get_nodes_in_group(STR_GROUP):
		var nodFan: TowerFan = nodOne as TowerFan
		if nodFan.is_running() and nodFan.blows_on(vc3At):
			return nodFan.global_basis.z.normalized()
	return Vector3.ZERO


# ---------------------------------------------------------------- stopping it

## The button.
func _switch() -> void:
	objFan.bolOn = not objFan.bolOn
	_show_state()


## A bullet (Combat) or an explosion (Grenades).
func take_hit(objHit: ShotHit) -> void:
	if objFan.bolBroken:
		return
	fltHealth -= objHit.fltDamage
	if fltHealth > 0.0:
		return
	objFan.bolBroken = true
	_droop()
	_show_state()


## Off its axle.
func _droop() -> void:
	nodBlades.rotation = Vector3(0.16, 0.1, nodBlades.rotation.z)
	nodBlades.position.y = -0.07


func _show_state() -> void:
	nodButton.strWhat = "stop the fan" if objFan.bolOn else "start the fan"
	nodButton.bolOn = not objFan.bolBroken
	nodLight.material_override = arrLooks[TowerPlan.Look.DARK if objFan.bolBroken else (TowerPlan.Look.TRIM if objFan.bolOn else TowerPlan.Look.ALARM)]
	nodDust.emitting = is_running()


func _process(fltDelta: float) -> void:
	fltSpeed = move_toward(fltSpeed, 1.0 if is_running() else 0.0, fltDelta / (0.5 if objFan.bolBroken else FLT_RUNS_UP))
	nodStream.fltStrength = fltSpeed
	if fltSpeed <= 0.0:
		if nodHum.playing:
			nodHum.stop()
		return
	nodBlades.rotate_object_local(Vector3.BACK, fltDelta * FLT_SPIN * fltSpeed)
	if not nodHum.playing:
		nodHum.play()
	nodHum.pitch_scale = lerpf(0.5, 1.5, fltSpeed)


# ---------------------------------------------------------------- what it looks like

## The placeholder, made once for all: a square frame round a dark hole with bars across, and five blades.
static func _make_meshes() -> void:
	var fltOut: float = FLT_RADIUS * 1.1
	var srfHousing: SurfaceTool = SurfaceTool.new()
	srfHousing.begin(Mesh.PRIMITIVE_TRIANGLES)
	_put_box(srfHousing, Vector3(fltOut * 2.0, fltOut * 2.0, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.015)))
	for intI: int in range(4):
		var basTurn: Basis = Basis(Vector3.BACK, PI * 0.5 * float(intI))
		_put_box(srfHousing, Vector3(fltOut * 2.0 - 0.12, 0.12, 0.3), Transform3D(basTurn, basTurn * Vector3(0.06, fltOut - 0.06, 0.15)))
		# The corners, so that the hole looks round.
		_put_box(srfHousing, Vector3(0.5, 0.16, 0.27), Transform3D(basTurn * Basis(Vector3.BACK, -PI * 0.25), basTurn * Vector3(0.74, 0.74, 0.145)))
	for intI: int in range(5):
		_put_box(srfHousing, Vector3(fltOut * 2.0 - 0.2, 0.025, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, (float(intI) - 2.0) * 0.34, 0.285)))
	mshHousing = srfHousing.commit()
	var srfBlades: SurfaceTool = SurfaceTool.new()
	srfBlades.begin(Mesh.PRIMITIVE_TRIANGLES)
	_put_box(srfBlades, Vector3(0.26, 0.26, 0.16), Transform3D.IDENTITY)
	for intI: int in range(5):
		var basBlade: Basis = Basis(Vector3.BACK, TAU / 5.0 * float(intI))
		_put_box(srfBlades, Vector3(0.3, FLT_RADIUS - 0.14, 0.02), Transform3D(basBlade * Basis(Vector3.UP, 0.5), basBlade * Vector3(0.0, FLT_RADIUS * 0.5 + 0.03, 0.0)))
	mshBlades = srfBlades.commit()


static func _put_box(srfTo: SurfaceTool, vc3Size: Vector3, trnAt: Transform3D) -> void:
	var mshBox: BoxMesh = BoxMesh.new()
	mshBox.size = vc3Size
	srfTo.append_from(mshBox, 0, trnAt)
